# AGENTS.md

Personal nix-darwin config. Two macs (`mbp`, `mac-desktop`), one user
(`milhamh95`), flake-parts + home-manager + sops-nix, built on
[denful/den](https://github.com/denful/den).

Recipes + commands for this repo. Generated host/user diagram: `docs/diagrams/den/`.
Concepts: [den docs](https://den.denful.dev/explanation/core-principles/).

**Trap:** content on a host aspect's `homeManager` is silently inert — never
reaches the user config, no error. Put user-facing content on the `user`
aspect or route via `provides.to-users`.

**Staging:** nix only evaluates git-tracked files. New `.nix`/dotfile/secret
→ `git add <path>` by name (never `-A`/`.`) before `nix eval` will see it.
Symptom of forgetting: `error: attribute ... missing`.

**No switching:** don't run `darwin-rebuild switch` or `make switch` unless
asked. It needs `sudo`, and `cleanup = "uninstall"` removes any Homebrew app
not listed in the config.

**Checking:**

```bash
nix eval .#darwinConfigurations.<host>.system.drvPath --raw >/dev/null && echo OK   # seconds, use while iterating
nix build .#darwinConfigurations.<host>.system --no-link                            # minutes, before done
nix flake check                                                                     # builds both hosts, see modules/checks.nix
nix eval .#darwinConfigurations.<host>.config.home-manager.users.milhamh95.<opt>     # inspect one built value
nix run .#write-diagrams                                                            # regen docs/diagrams/den after host/user changes
```

**Dotfile paths:** use `inputs.self + "/dotfiles/..."`, never a relative path.
That copy is read-only. For a file the app rewrites itself (Karabiner,
FlashSpace), use `self.lib.dotfileWritable` (`modules/lib.nix`).

**Packages:** llm-agents.nix packages are `pkgs.<name>` (overlay in
`modules/defaults.nix`) and win over nixpkgs on a name clash. Dry-run before
adding one (`nix build ...system --dry-run`): many `.drv` lines means a slow
source build. `cache.numtide.com` is not in `nix.settings`, so a fresh machine
may build llm-agents packages from source.

**Apps:** GUI apps go in Homebrew casks, not Nix. macOS expects them in
`/Applications`, FlashSpace maps apps by that path, and vendor auto-updates
work. Nix is for CLI tools. Add a cask to a fitting `modules/features/` file,
or give it its own (e.g. `herdr-app.nix`) and add that aspect to
`layers/common.nix`.

## Recipe: new host

1. Copy `modules/hosts/mbp.nix` → `modules/hosts/<host>.nix`.
2. `modules/hosts.nix`: `den.hosts.aarch64-darwin.<host>.users.milhamh95 = { };`
3. Keep exactly one of `den.aspects.nix-gc` (regular Nix, copied from `mbp`)
   or `den.aspects.nix-determinate` (below) in the host's includes.
4. Create `dotfiles/<host>/` with every file the copied host links, and point
   its paths there. A missing file leaves a dangling symlink, not an error.
5. Rename the rebuild abbreviation (`nixmbp`) to the new host.
6. Fresh personal Mac: copy `scripts/install-mbp.sh` for the host and add
   `install-<host>` (and `-nosecrets`) targets to the `Makefile`.
7. Stage new files by name, verify with `nix eval .#darwinConfigurations.<host>.system.drvPath --raw`.

The config sets the Mac's hostname to `<host>`, which `make switch` relies on.

## Recipe: host with Determinate Nix

Only where Determinate Nix is already installed (e.g. by company IT). In
`modules/hosts/<host>.nix`, add `den.aspects.nix-determinate` to
`den.aspects.<host>.provides.to-users.includes` and remove `den.aspects.nix-gc`
(with both, the build fails: `nix.gc.automatic requires nix.enable`). It sets
`nix.enable = false`, so `nix.*` settings (`modules/defaults.nix`) are silently
ignored there.

First switch: `nix run nix-darwin -- switch` (under `sudo`), then
`darwin-rebuild`. The `make install-*` scripts are for the personal hosts only.

## Recipe: new company layer

Per-employer git identity, SSH key and packages: see `docs/company-layer.md`.
