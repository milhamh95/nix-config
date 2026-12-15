# AGENTS.md

Personal nix-darwin config. Two macs (`mbp`, `mac-desktop`), one user
(`milhamh95`), flake-parts + home-manager + sops-nix, built on
[denful/den](https://github.com/denful/den).

Recipes + commands for this repo. Generated aspect diagrams: `docs/diagrams/den/`.
Concepts: [den docs](https://den.denful.dev/explanation/core-principles/).

**Trap:** content on a host aspect's `homeManager` is silently inert — never
reaches the user config, no error. Put user-facing content on the `user`
aspect or route via `provides.to-users`.

**Staging:** nix only evaluates git-tracked files. New `.nix`/dotfile/secret
→ `git add <path>` by name (never `-A`/`.`) before `nix eval` will see it.
Symptom of forgetting: `error: attribute ... missing`.

**Checking:**

```bash
nix eval .#darwinConfigurations.<host>.system.drvPath --raw >/dev/null && echo OK   # seconds, use while iterating
nix build .#darwinConfigurations.<host>.system --no-link                            # minutes, before done
nix flake check                                                                     # builds both hosts, see modules/checks.nix
nix eval .#darwinConfigurations.<host>.config.home-manager.users.milhamh95.<opt>     # inspect one built value
nix run .#write-diagrams                                                            # regen docs/diagrams/den after aspect changes
```

**Dotfile paths:** use `inputs.self + "/dotfiles/..."`, never a relative path.

**Packages:** llm-agents.nix packages are exposed as `pkgs.<name>` by an overlay
in `modules/defaults.nix` (e.g. `pkgs.claude-code`, `pkgs.pi`, `pkgs.amp-cli`).
A name that exists in both nixpkgs and llm-agents takes the llm-agents version.
Before adding a package, dry-run it: `nix build .#darwinConfigurations.<host>.system --dry-run`.
A long list of `.drv` lines means a source build (slow). The llm-agents cache
(`cache.numtide.com`) is not in `nix.settings` yet, so a fresh machine may build
llm-agents packages from source.

**Apps:** GUI apps go in Homebrew casks, not Nix. macOS expects them in
`/Applications`, FlashSpace maps apps by that path, and vendor auto-updates
work. Nix is for CLI tools. One cask per aspect file, e.g.
`modules/features/herdr-app.nix`, then add the aspect to `layers/common.nix`.

## Recipe: new host

1. Copy `modules/hosts/mbp.nix` → `modules/hosts/<host>.nix`.
2. `modules/hosts.nix`: `den.hosts.aarch64-darwin.<host>.users.milhamh95 = { };`
3. Keep exactly one of `den.aspects.nix-gc` (regular Nix, copied from `mbp`)
   or `den.aspects.nix-determinate` (below) in the host's includes.
4. Stage both by name, verify with `nix eval .#darwinConfigurations.<host>.system.drvPath --raw`.

## Recipe: host with Determinate Nix

Only for a Mac where Determinate Nix is installed (e.g. by company IT, with
or without MDM). Hosts with regular Nix use `den.aspects.nix-gc` instead.

In `modules/hosts/<host>.nix`:

```nix
den.aspects.<host>.provides.to-users.includes = [ den.aspects.nix-determinate ];
```

Add it to the existing list if the host already has one, and remove
`den.aspects.nix-gc` from it (with both, the build fails: `nix.gc.automatic
requires nix.enable`). It sets `nix.enable = false`, so `nix.*` settings
(`modules/defaults.nix`) are silently ignored there.

First switch: `nix run nix-darwin -- switch` (under `sudo`), then
`darwin-rebuild`. The `make install-*` scripts are for the personal hosts only.

## Recipe: new company layer

Gives one employer its own git identity: dedicated SSH key, git email
scoped to `~/work/<company>/`, optional company-only packages. `gclone
<url> <company>` then clones into `~/work/<company>` with that identity —
`gclone` reads company names from `~/.ssh/config` at runtime, so nothing
else needs editing once this exists.

```bash
ssh-keygen -t ed25519 -C "you@company.example" -f secrets/raw/id_github_<company>
sops --encrypt secrets/raw/id_github_<company> > secrets/id_github_<company>.enc
mv secrets/raw/id_github_<company>.pub dotfiles/ssh/id_github_<company>.pub   # public key: not encrypted
rm secrets/raw/id_github_<company>   # plaintext private key — never commit
```

Then add `dotfiles/ssh/id_github_<company>.pub` to the **second** GitHub account
(Settings → SSH and GPG keys → New SSH key). Without this, GitHub rejects the
key and nothing else works.

`modules/layers/<company>.nix`:

```nix
{ inputs, ... }:
{
  den.aspects.<company>.homeManager =
    { config, lib, ... }:
    let
      enableSecrets = (builtins.getEnv "NIX_SKIP_SECRETS") != "1";
    in
    {
      sops.secrets.id_github_<company> = lib.mkIf enableSecrets {
        sopsFile = inputs.self + "/secrets/id_github_<company>.enc";
        format = "binary";
        path = "${config.home.homeDirectory}/.ssh/id_github_<company>";
        mode = "0600";
      };

      home.file.".ssh/id_github_<company>.pub".source =
        inputs.self + "/dotfiles/ssh/id_github_<company>.pub";

      home.file.".gitconfig-<company>".text = "[user]\n  email = you@company.example\n";

      programs.git.includes = lib.mkAfter [
        { condition = "gitdir:~/work/<company>/**"; path = "~/.gitconfig-<company>"; }
      ];

      programs.ssh.settings."<company>" = {
        HostName = "ssh.github.com";
        Port = 443;
        User = "git";
        IdentityFile = "~/.ssh/id_github_<company>";
        IdentitiesOnly = true;
        UseKeychain = "yes";
      };
    };
}
```

Company-only tooling in the same file: GUI app/CLI → `darwin.homebrew.casks`
(removed on unplug via `homebrew-engine.nix`'s `cleanup = "uninstall"`).
Language/runtime version → usually `.mise.toml` in that company's own repo
instead (mise is already active, scopes per-directory) — only add to nix if
the tool must exist outside any repo.

Plug in: add `den.aspects.<company>` to a host's
`provides.to-users.includes` (`modules/hosts/<host>.nix`). Stage new files
by name. Verify:
```bash
nix eval .#darwinConfigurations.<host>.config.home-manager.users.milhamh95.programs.ssh.settings --apply builtins.attrNames
nix eval .#darwinConfigurations.<host>.config.home-manager.users.milhamh95.sops.secrets.id_github_<company>.path
ssh -T git@<company>   # after switch: should greet the second account's username
```

Clone work repos with `gclone`, or the `git@<company>:` alias. HTTPS GitHub
URLs are rewritten to `git@github.com:` (`git.nix`), which uses the personal key.

Remove: delete the plug line. `Host` block disappears from `~/.ssh/config`,
`gclone` stops offering it. Aspect/secret/dotfile files can stay (dead,
harmless) or be deleted.
