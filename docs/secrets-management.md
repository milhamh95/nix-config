# Secrets Management

Secrets (SSH keys, API keys) are encrypted with [sops](https://github.com/getsops/sops)
and [age](https://age-encryption.org), then decrypted by
[sops-nix](https://github.com/Mic92/sops-nix) on `darwin-rebuild switch`.
Encrypted `.enc` files are safe to commit. Plain files in `secrets/raw/` are not.

## How it works

- One age key (the master key) lives at
  `~/Library/Application Support/sops/age/keys.txt`. It decrypts every secret.
  **Back it up to your password manager.** Lose it and the secrets are gone.
- `make setup-secrets` encrypts everything in `secrets/raw/` into `secrets/*.enc`.
- `modules/features/sops.nix` maps each secret to a path on disk.
- Live today: `id_github_personal` → `~/.ssh/id_github_personal`.

## Add a secret

1. Put the plain value in `secrets/raw/<name>`. Use an editor, not `echo`,
   so the value stays out of shell history.
2. Run `make setup-secrets`.
3. Add an entry to `modules/features/sops.nix`:

   Add it inside the existing `sops = lib.mkIf enableSecrets { ... }` block,
   next to `secrets.id_github_personal`:

   ```nix
   secrets.<name> = {
     sopsFile = inputs.self + "/secrets/<name>.enc";
     format = "binary";
     path = "${config.home.homeDirectory}/<where it should appear>";
     mode = "0600";
   };
   ```

4. `git add secrets/<name>.enc` (and `.sops.yaml` if it changed), then commit.
5. `make switch`, and check the file exists with mode 600.

For an API key, the path is usually something like `~/.config/secrets/<name>`.
Read it in your shell with `$(cat ~/.config/secrets/<name>)`.

## Host-only secrets

A secret for one machine (for example, a work SSH key on `mac-desktop` only)
goes in that host's file, not `sops.nix`. This follows the pattern in
`modules/hosts/mac-desktop.nix`, but it hasn't been tested as a recipe:

```nix
# modules/hosts/mac-desktop.nix
den.aspects.mac-desktop.provides.to-users.homeManager = {
  sops.secrets.<name> = { ... };   # same fields as above
};
```

It must go through `provides.to-users`. Plain `homeManager` on a host aspect
is ignored without an error. See [architecture.md](architecture.md#rules-that-arent-obvious-from-the-code).

## Skip secrets

No age key, or trying the config on a throwaway Mac? Use the `-nosecrets`
targets, for example `make install-mbp-nosecrets` or `make switch-nosecrets`.
Everything else still builds. The secret files just aren't written.

A plain `darwin-rebuild switch --flake .` keeps secrets on, so forgetting
the flag never skips them silently. See `modules/features/sops.nix`.

## New machine

1. Clone the repo.
2. Copy the age key from your password manager to `secrets/age/keys.txt`
   (gitignored). It starts with `AGE-SECRET-KEY-`.
3. Run `make install-desktop` or `make install-mbp`. This sets up Nix and
   Homebrew. `scripts/setup-nix.sh` copies the key to
   `~/Library/Application Support/sops/age/keys.txt`, then the config is applied.
4. Check: `ls -la ~/.ssh/id_github_personal` should show mode 600.

## Setup from scratch (first time only)

```sh
mkdir -p secrets/raw
cp ~/.ssh/id_github_personal secrets/raw/id_github_personal
make setup-secrets        # generates the age key, updates .sops.yaml, encrypts
make export-age-key       # copy the key for backup, then store it in your password manager
git add secrets/*.enc .sops.yaml
```

## Troubleshooting

- **"No matching creation rules found"**: `.sops.yaml` is missing your age
  public key. Run `make setup-secrets` again.
- **"Failed to decrypt"**: the key at
  `~/Library/Application Support/sops/age/keys.txt` doesn't match the public
  key in `.sops.yaml`. Compare them with `age-keygen -y`.
- **File is empty or missing after rebuild**: check the `.enc` file exists, then
  run `sops --decrypt secrets/<name>.enc` to test decryption by hand.
- **SSH key rejected**: check the mode with `ls -la ~/.ssh/id_github_personal`.
  It should be 600. Fix it with `chmod 600`.
