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

## Live upgrades

Swap the binary under a running server without closing shells, editors, or builds; clients stay attached and scrollback comes along.

- **In-place package managers (APT, Copr):**
  ```sh
  vtmux vtmux-upgrade
  ```
- **Versioned paths (Homebrew, mise, Nix):** pass the new binary with `-b`:
  ```sh
  brew upgrade vtmux && vtmux vtmux-upgrade -b "$(brew --prefix vtmux)/bin/vtmux"
  mise upgrade github:martintrojer/vtmux && vtmux vtmux-upgrade -b "$(mise which vtmux)"
  ```
  *(If linked as `tmux`, update the symlink and run `tmux vtmux-upgrade -b ...`.)*

### Details

- **Speed:** Between builds with the same Ghostty patch stack, 10 panes with 100k lines each move in under a second; an upgrade across a Ghostty pin uses the row format and takes about 10 s for 10 panes of 100k lines.
- **Default binary path:** Without `-b`, `vtmux-upgrade` uses the path the server started from, or—when the client's protocol differs from the server's—the client's own binary.
- **Exit status:** `0` upgraded, `1` not upgraded (the server keeps running as it was), `2` upgraded without a part that did not read (stderr says which).
- **Dry-run check and trust model:** The new binary must prove it read the server's state before taking over, so `-b` naming an unrelated executable (a typo'd `/bin/echo`, a script) is refused with exit `1`. The digest is a compatibility check, not authentication or sandboxing: the dry run executes `-b` as you, so name only binaries you trust.
- **Downgrades:** Live-downgrading to an earlier release works the same way.
- **Across reboots:** Saving sessions across a reboot is a plugin's job: `tmux-resurrect` and `tmux-continuum` work on vtmux as on tmux, and saves move both ways.
