# Installing vtmux

Prebuilt binaries are published for macOS 15+ (Apple silicon) and Linux (`x86_64`, `aarch64`).

## Homebrew (macOS and Linux)

```sh
brew install martintrojer/tap/vtmux
```

After `brew upgrade vtmux`, live-upgrade a running server with:

```sh
vtmux vtmux-upgrade -b "$(brew --prefix vtmux)/bin/vtmux"
```

## Debian 12+ and Ubuntu 22.04+ (APT)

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

Individual `.deb` packages are also attached to each [GitHub release](https://github.com/martintrojer/vtmux/releases).

## Fedora and EPEL 9/10 (Copr)

```sh
sudo dnf copr enable martintrojer/vtmux
sudo dnf install vtmux
```

EPEL 9 uses the static musl build automatically (glibc 2.34); Fedora and EPEL 10 use the glibc build.

## Arch Linux (Pacman)

Signed binary packages (`x86_64` and `aarch64`), compatible with `pacman`, `paru`, and `yay`:

```sh
curl -fsSL https://martintrojer.github.io/arch/martintrojer.asc | sudo pacman-key --add -
sudo pacman-key --lsign-key 93E2ECB818B105C553936FE2D588210C663CD427
cat <<'EOF' | sudo tee -a /etc/pacman.conf >/dev/null

[martintrojer]
Server = https://martintrojer.github.io/arch/$arch
EOF
sudo pacman -Syu vtmux
```

## mise

```sh
mise use -g github:martintrojer/vtmux
```

On Linux with glibc older than 2.35 (EL9, Debian 11) or musl hosts, use the static build:

```sh
mise use -g "github:martintrojer/vtmux[matching=musl]"
```

(The static musl binary has no NSS: user names from sssd or LDAP need `nscd`.)

## Nix (Linux and macOS)

```sh
nix profile install github:martintrojer/vtmux                # vtmux only
nix profile install github:martintrojer/vtmux#vtmux-as-tmux  # vtmux + tmux symlink
```

`flake.nix` also provides `overlays.default` and `devShells.default`; use `packages.<system>.vtmux-as-tmux` for Home Manager's `programs.tmux.package`.

## Cargo (from source)

Requires Rust as pinned in `rust-toolchain.toml` and Zig 0.17:

```sh
cargo install --locked vtmux
```

To match the release tarball profile (fat LTO, single codegen unit, stripped), see [RELEASING.md](RELEASING.md#what-cargo-install-vtmux-gets).

## Release tarballs

Prebuilt `.tar.gz` archives (`gnu`, static `musl`, and `aarch64-apple-darwin`) with `SHA256SUMS` are on the [releases page](https://github.com/martintrojer/vtmux/releases).

## Running vtmux as `tmux`

vtmux goes by the name it is started under:

- As **`vtmux`**, it sits next to your existing `tmux` with its own socket directory (`vtmux-<uid>`).
- As **`tmux`**, it is a drop-in replacement: `tmux -V` prints `tmux 3.8a` and it uses tmux's socket directory (`tmux-<uid>`).

Use a symlink on your `PATH`:

```sh
ln -sf "$(command -v vtmux)" ~/.local/bin/tmux
```

A simple shell alias (`alias tmux=vtmux`) runs it under `argv[0] = vtmux`, which keeps vtmux's name and sockets. If you prefer a shell function over a symlink, set `argv[0]` explicitly:

```sh
tmux() { (exec -a tmux vtmux "$@"); }   # bash, zsh
```

Inside a vtmux pane, `tmux` reaches its own server either way.

For upgrading a running server without closing panes, see [LIVE-UPGRADE.md](LIVE-UPGRADE.md).
