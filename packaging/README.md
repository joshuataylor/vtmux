# Distribution packaging

Packaging definitions and release scripts for `vtmux`. Every package installs `/usr/bin/vtmux` (or Homebrew's `bin/vtmux`) without conflicting with `tmux`; users who want `vtmux` as `tmux` add a symlink.

`.github/workflows/release.yml` automatically builds `.deb` packages on every `v*` tag and, for stable tags (no `-` pre-release suffix), pushes updates to any channel whose GitHub Actions secret is configured. Unconfigured channels are skipped without failing the release.

## 1. Homebrew tap (`martintrojer/homebrew-tap`)

- **Files:** `packaging/homebrew/vtmux.rb`, `packaging/homebrew/render.sh`
- **Target:** macOS 15+ (`arm64`) and Linux (`x86_64`, `arm64`) via a binary Formula (no Gatekeeper quarantine).
- **One-time setup:**
  1. Create a public repo `martintrojer/homebrew-tap` with `Formula/vtmux.rb` (copied from `packaging/homebrew/vtmux.rb`).
  2. Add a fine-grained PAT with `contents: write` on `martintrojer/homebrew-tap` as the `HOMEBREW_TAP_TOKEN` secret on `martintrojer/vtmux`.
- **User install:**
  ```sh
  brew install martintrojer/tap/vtmux
  ```

## 2. Arch Linux (AUR & self-hosted Pacman repo)

- **Current AUR status (Dec 2026):** New AUR account registrations have been closed since the June 2026 malicious-packages incident, so automated AUR publishing requires an existing AUR account. `vtmux-bin` is already maintained on the AUR by a community member (`Dominiquini`, currently at `3.8-3` as of 2026-11-26).
- **Files:**
  - `packaging/aur/render-bin.sh` and `packaging/aur/vtmux-bin/{PKGBUILD,.SRCINFO}` — prebuilt binary (`x86_64`, `aarch64`), usable directly via `makepkg -si`, for co-maintaining `vtmux-bin`, or for building `.pkg.tar.zst` for a self-hosted Pacman repo.
  - `packaging/aur/vtmux/PKGBUILD` — source build (`noextract` Ghostty tarballs, offline `cargo build --frozen`). Requires Zig 0.17.x (`zig>=0.17`, `zig<0.18`); if Arch's rolling `zig` moves past 0.17 before vtmux bumps its `libghostty-vt` pin, use `vtmux-bin`.
- **CI automation (`publish-aur`):** Skips cleanly while `AUR_SSH_PRIVATE_KEY` is unset. If you later gain co-maintainer access on `vtmux-bin` (or publish another package under an AUR account), register an SSH key on [aur.archlinux.org](https://aur.archlinux.org/) and set `AUR_SSH_PRIVATE_KEY`.
- **Alternative while AUR signups are closed:** Arch users can build locally from `packaging/aur/vtmux-bin/PKGBUILD` with `makepkg -si`, or install from a self-hosted Pacman repo if one is published.

## 3. GitHub-backed Debian/APT repo (Ubuntu 22.04+, Debian 12+)

- **Files:** `packaging/deb/build-deb.sh`, `packaging/deb/update-apt-repo.sh`
- **Target:** `amd64` and `arm64` `.deb` packages built from the `ubuntu-22.04` glibc (`>= 2.35`) release tarballs, published to the shared `martintrojer/apt` repo (`pool/main/v/vtmux/`). `.deb` files are also attached directly to every GitHub Release.
- **One-time setup:**
  1. Create a public repo `martintrojer/apt` and enable GitHub Pages from its `gh-pages` branch (`https://martintrojer.github.io/apt`).
  2. Generate a dedicated GPG signing key on your key-management machine (`gpg --quick-generate-key "Martin Trojer APT Repository <martin.trojer@gmail.com>" rsa4096 sign 5y`) and export the private key (`gpg --armor --export-secret-keys <KEY_ID>`).
  3. Add GitHub Actions secrets on `martintrojer/vtmux`:
     - `APT_REPO_TOKEN` — fine-grained PAT with `contents: write` on `martintrojer/apt`
     - `APT_GPG_PRIVATE_KEY` — ASCII-armored private key
     - `APT_GPG_KEY_ID` — signing key fingerprint / ID
     - `APT_GPG_PASSPHRASE` — passphrase (leave unset if the key has none)
- **User install:**
  ```sh
  curl -fsSL https://martintrojer.github.io/apt/martintrojer.gpg | sudo tee /usr/share/keyrings/martintrojer.gpg >/dev/null
  cat <<'EOF' | sudo tee /etc/apt/sources.list.d/martintrojer.sources >/dev/null
  Types: deb
  URIs: https://martintrojer.github.io/apt
  Suites: stable
  Components: main
  Signed-By: /usr/share/keyrings/martintrojer.gpg
  EOF
  sudo apt update && sudo apt install vtmux
  ```

## 4. Fedora Copr (Fedora + EPEL 9/10)

- **Files:** `packaging/copr/vtmux.spec`, `packaging/copr/render.sh`
- **Target:** `x86_64` and `aarch64`. Uses the `gnu` release tarball on Fedora and EPEL 10+, and the static `musl` tarball on EPEL 9 (glibc 2.34). All four Linux tarballs are declared as `Source0`–`Source3` so a single SRPM builds cleanly across all chroots.
- **One-time setup:**
  1. Create a Copr project `martintrojer/vtmux` on [copr.fedorainfracloud.org](https://copr.fedorainfracloud.org/) with chroots for current Fedora releases + `epel-9-{x86_64,aarch64}` and `epel-10-{x86_64,aarch64}`.
  2. Download your `~/.config/copr` API token and store its contents as the `COPR_CONFIG` secret on `martintrojer/vtmux`.
- **User install:**
  ```sh
  sudo dnf copr enable martintrojer/vtmux
  sudo dnf install vtmux
  ```

## 5. Official `nixpkgs`

- **Files:** `packaging/nixpkgs/package.nix` (and `flake.nix` at repo root)
- **Target:** Linux and macOS, built from source offline using `zig_0_17` and `fetchurl` for both `libghostty-vt` tarballs.
- **Submission steps:**
  1. Copy `packaging/nixpkgs/package.nix` to `pkgs/by-name/vt/vtmux/package.nix` in a `NixOS/nixpkgs` checkout.
  2. Add your maintainer entry in `maintainers/maintainer-list.nix` and `meta.maintainers`.
  3. Fill in `src.hash` and `cargoHash` (`nix-build -A vtmux` prints the expected hashes on mismatch).
  4. Test with `nix-build -A vtmux` and open a PR against `NixOS/nixpkgs` (`master`).
