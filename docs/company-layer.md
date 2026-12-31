# Recipe: new company layer

Gives one employer its own git identity: dedicated SSH key, git email
scoped to `~/work/<company>/`, optional company-only packages. `gclone
<url> <company>` then clones into `~/work/<company>` with that identity —
`gclone` reads company names from `~/.ssh/config` at runtime, so nothing
else needs editing once this exists.

```bash
mkdir -p secrets/raw   # gitignored, absent in a fresh clone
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
