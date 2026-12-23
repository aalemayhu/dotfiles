# New machine checklist

Everything `./bootstrap.sh` can't do by itself. Work top to bottom; each step
is safe to repeat. (Claude: do what you can from the terminal, and for steps
that need a GUI or a password, tell me exactly what to click or type.)

## Bootstrap

1. `./bootstrap.sh`. It asks for your password once, at the start (Homebrew
   and the login shell need root), then runs without any further input.

## After bootstrap

2. Open Bitwarden (installed by the `Brewfile`) and sign in. The secrets below
   come from it.
3. SSH: copy `~/.ssh/config.d/private` (the ssh hosts) from the old machine or
   Bitwarden.
   GitHub: `gh auth login`, then `gh ssh-key add ~/.ssh/id_ed25519.pub --title "$(hostname -s)"`.
   Signed commits (per machine, once GitHub knows the key as a signing key):
   ```sh
   gh auth refresh -h github.com -s admin:ssh_signing_key
   gh ssh-key add ~/.ssh/id_ed25519.pub --type signing --title "$(hostname -s)"
   echo "$(git config user.email) $(cat ~/.ssh/id_ed25519.pub)" >> ~/.ssh/allowed_signers
   git config --global commit.gpgsign true
   git config --global tag.gpgsign true
   ```
4. Claude Code: run `claude` and log in. Plugins listed in
   `claude/settings.json` come from the marketplaces there; install any that
   are missing with `/plugin`. Recreate the graphify skill with
   `graphify install --platform claude`. Claude Code works without
   `~/.claude/settings.private.json` (bootstrap starts it empty); you only get
   permission prompts for the 2anki.net ssh rules it would hold. To add them,
   put the rules in that file and run `bin/claude-settings build`.
5. Fill in `~/.shell/local` (not in git). Current machine has:
   ```sh
   export ASC_KEY_ID=...        # App Store Connect API (Bitwarden)
   export ASC_ISSUER_ID=...
   # Google Cloud SDK, if installed to ~/google-cloud-sdk
   . "$HOME/google-cloud-sdk/path.bash.inc"
   . "$HOME/google-cloud-sdk/completion.bash.inc"
   ```
   and copy `~/.appstoreconnect/private_keys/AuthKey_*.p8` from Bitwarden.
6. Mail: copy `~/.config/himalaya/config.toml` from the old machine; on macOS
   its passwords live in the Keychain (`security add-generic-password ...`).
7. macOS: grant Accessibility / Input Monitoring when asked: Raycast, Rectangle,
   Hidden Bar. Raycast: import settings (Raycast →
   Settings → Advanced → Import) or sign in for cloud sync.
8. macOS: apps Homebrew can't install. By hand: DaVinci Resolve (no cask;
   download from Blackmagic). On a Mac where the other apps were installed by
   hand into `/Applications`, delete those copies first: the `Brewfile` puts
   casks in `~/Applications` and would add a second one.
   App Store only (nothing installs these automatically, so no Apple ID
   prompts): Xcode, Developer, Kindle, Microsoft Office, OneDrive, RetroArch.
9. Optional Rust development: install [rustup](https://rustup.rs/), select
   the stable toolchain with `rustup default stable`, then run
   `rustup component add rust-analyzer` for Neovim.
10. Docker Desktop (macOS, installed by the `Brewfile`): open it once to accept the
    license. On Linux, Docker comes from the distro packages (`docker.io` or
    `docker-ce`) and your user must be in the `docker` group; the Docker Desktop
    cask is macOS only. AWS: `aws configure sso` signs the CLI in; `kubectl` and `tofu` need
    no setup.
    Neovim: the first eslint or prettier use in a project asks to trust it (type `trust` and Enter), because
    both run the project's own config code. "Not now" lasts one session (`:ProjectTrust` / `:ProjectDistrust`).
