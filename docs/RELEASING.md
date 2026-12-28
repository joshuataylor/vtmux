# Releasing

A release is a version, a GitHub release with prebuilt tarballs and `.deb` packages, distribution package updates, and the crates on crates.io. Publishing is the owner's call; everything before it can be tried any time.

## Version

vtmux's version is the tmux release it is tested against (D25), with optional vtmux-only patch suffixes (`3.8a-1`, `3.8a-2`, …). `DISPLAY_VERSION` in `crates/vtmux-core/src/version.rs` sets what `vtmux -V` and `#{vtmux_version}` print; `version` in `[workspace.package]` of `Cargo.toml` carries the monotonic Cargo semver (`3.8.1`, `3.8.2`, …). A bump changes it in every place a crate names it, which `cargo test -p xtask publish` checks:

- `DISPLAY_VERSION` in `crates/vtmux-core/src/version.rs`;

- `[workspace.package] version` and the `=` requirements in `[workspace.dependencies]` (`Cargo.toml`);
- `version` of the two forks and the `=` requirements on them (`third_party/libghostty-rs/libghostty-vt-sys/Cargo.toml`, `libghostty-vt/Cargo.toml`, `crates/vtmux-vt/Cargo.toml`);
- `Cargo.lock` (any cargo build rewrites it).
- the two tests that pin the printed version, `own_name` and `version_formats` in `crates/vtmux/tests/cli.rs` (`cargo test -p vtmux --test cli` fails until they say the new one).

Add the version's section to `CHANGELOG.md`, and the release page's text to `docs/release-notes/<version>.md` (e.g. `3.8a.md`): short, about 1,500 characters, what is new and how to install. The release uses it as its notes; without it, the CHANGELOG section.

## GitHub release

Run `scripts/release-tarball.sh x86_64-unknown-linux-gnu v<version>` (`v3.8a`) locally, then push the tag `v<version>`: `.github/workflows/release.yml` builds the tarballs for Linux (x86_64, aarch64; glibc and static musl) and macOS (Apple silicon), wraps the Linux glibc tarballs into `amd64` and `arm64` `.deb` packages (`packaging/deb/build-deb.sh`), and publishes the release with `docs/release-notes/<version>.md` (else the tag's CHANGELOG section) as its notes. `mise use -g github:martintrojer/vtmux` installs from it (the gnu tarball on a glibc host, the default there; the musl one on a musl host or with `[matching=musl]`, for hosts the gnu build won't run on: musl has no NSS, so sssd/LDAP users without nscd may not resolve). A musl tarball builds the same way (`rustup target add x86_64-unknown-linux-musl`; `zig cc` links it); ci.yml's `musl` jobs build both musl tarballs on every push, so a broken static link fails before the tag.

## Distribution packages

Packaging files and render scripts live in [`packaging/`](../packaging/README.md). Every package installs `vtmux` alone so it does not conflict with a distribution's `tmux` package; users who want drop-in `tmux` add a symlink.

| Channel | Files | Mode | Automation in `release.yml` (stable tags) |
|---|---|---|---|
| **Homebrew tap** (`martintrojer/homebrew-tap`) | `packaging/homebrew/{vtmux.rb,render.sh}` | Prebuilt binary Formula (macOS 15+ arm64, Linux x86_64/arm64) | `publish-homebrew` when `HOMEBREW_TAP_TOKEN` is set |
| **Arch AUR** (`vtmux-bin`, `vtmux`) | `packaging/aur/vtmux-bin/`, `packaging/aur/vtmux/PKGBUILD` | Prebuilt binary (`vtmux-bin`) and offline-capable source build (`vtmux`, needs Zig 0.17) | `publish-aur` (`vtmux-bin`) when `AUR_SSH_PRIVATE_KEY` is set |
| **Debian / Ubuntu APT** (`martintrojer/apt`) | `packaging/deb/{build-deb.sh,update-apt-repo.sh}` | `.deb` packages (`amd64`, `arm64`, glibc ≥ 2.35) on GitHub Pages, GPG-signed | `publish-apt` when `APT_REPO_TOKEN`, `APT_GPG_PRIVATE_KEY` and `APT_GPG_KEY_ID` are set |
| **Fedora Copr** (`martintrojer/vtmux`) | `packaging/copr/{vtmux.spec,render.sh}` | SRPM bundling Linux `gnu` (Fedora, EPEL 10) and `musl` (EPEL 9) tarballs | `publish-copr` when `COPR_CONFIG` is set |
| **Nix / `nixpkgs`** | `flake.nix`, `packaging/nixpkgs/package.nix` | Source build (`zig_0_17`, offline Ghostty tarballs) | Flake checked by `.github/workflows/nix.yml`; `nixpkgs` updated via PR |

Any downstream job whose secret is unset exits 0 and skips cleanly, so a tag never fails while channels are being brought up. See [`packaging/README.md`](../packaging/README.md) for one-time setup per channel.

## For packagers

What a distribution package or a security review needs to know. `flake.nix` packages vtmux for Nix (Linux and macOS) using the offline tarball flow below and is checked by `.github/workflows/nix.yml`, and [`packaging/`](../packaging/README.md) holds the definitions for `nixpkgs`, Fedora Copr, Arch AUR, Debian/Ubuntu APT and Homebrew.

- **Sources.** The GitHub release's source archive for the tag, or the crates on crates.io (`cargo vendor` works on either). The release's tarballs are built by `.github/workflows/release.yml` with `scripts/release-tarball.sh` and listed with their SHA-256 in the release's `SHA256SUMS`.
- **Build.** Rust as pinned in `rust-toolchain.toml` (with the platform's linker) and Zig 0.17 (`mise.toml`), plus curl, tar and git (the build script checks for them). The build script of `vtmux-ghostty-vt-sys` builds libghostty-vt from its release tarballs. Without network, set `GHOSTTY_SOURCE_TARBALL` and `GHOSTTY_DEPS_TARBALL` to local copies of `libghostty-vt-1.1.0.tar.gz` and `libghostty-vt-1.1.0-deps.tar.gz`: their SHA-256s are pinned in `build.rs` and checked before anything is extracted, and Zig builds with `--system` on the deps tarball, so it fetches nothing (`third_party/libghostty-rs/VENDOR.md`).
- **libghostty-vt is bundled.** vtmux links its own copy statically, with 41 local patches, so it cannot use a distribution's `libghostty-vt.so.1`: some patches add C API the soname 1 library lacks, others change what existing calls return. `VENDOR.md` lists every patch and why. A libghostty-vt security fix reaches vtmux as a release with a new pin.
- **Licences.** vtmux is ISC (`LICENSE`). The vendored bindings are MIT (libghostty-rs's `LICENSE`), Ghostty is MIT (`third_party/libghostty-rs/libghostty-vt-sys/LICENSE-ghostty`). The Zig packages in the deps tarball carry their own licences; there is no full inventory yet.
- **Outputs.** One binary, `vtmux`; it behaves as tmux when invoked as `tmux` (a symlink), which a package may ship or leave to the user. The static musl tarballs have no NSS: user names from sssd or LDAP need nscd.
- **Security posture.** `SECURITY.md`: the socket and server-access model, what a live upgrade writes, the `unsafe` code (93 first-party blocks (90 in production code), all in `crates/vtmux-server/src/sys/` and `crates/vtmux-vt`), no external audit. Most of the code is written by AI agents under one maintainer (`docs/HOW-IT-WAS-BUILT.md`); the checks it passes are tmux's own regress suite and the oracle scenarios recorded from tmux 3.8a.
- **Tests.** The suites compare vtmux against a reference tmux 3.8a build (`cargo xtask ref-tmux`, which needs libevent and ncurses headers) and need no network once the Ghostty tarballs and that build are local, and the beta3 upgrade tests need `VTMUX_BETA3_BINARY=$(bash scripts/fetch-beta3.sh)` (offline: a 3.8-beta3 release binary), or they skip.

## crates.io

Eight crates, published in this order, each after the crates it depends on:

| Crate | What it is |
|---|---|
| `vtmux-ghostty-vt-sys` | Fork of libghostty-rs's `libghostty-vt-sys`: the FFI bindings, and the build script that downloads the pinned libghostty-vt release, applies `patches/` and builds it with Zig (`third_party/libghostty-rs/VENDOR.md`). MIT |
| `vtmux-ghostty-vt` | Fork of libghostty-rs's `libghostty-vt`: the safe API. MIT |
| `vtmux-vt`, `vtmux-core`, `vtmux-snapshot`, `vtmux-client`, `vtmux-server` | vtmux's own libraries (docs/ARCHITECTURE.md). ISC |
| `vtmux` | The binary: what `cargo install vtmux` builds. ISC |

The libraries promise no API: each depends on the exact version of the others (`=<version>`, e.g. `=3.8.0-rc.1`), and their descriptions send people to `vtmux`. The upstream names (`libghostty-vt`, `libghostty-vt-sys`) are upstream's. Each crate ships its sources only (`include` in its manifest: no tests, fixtures, examples or oracle traces) and its licence; the largest, `vtmux-server`, is about 800 KiB compressed, against crates.io's 10 MB limit.

### Dry run

```sh
mise exec -- bash scripts/publish.sh            # --dry-run is the default
```

It runs `cargo publish --dry-run` for `vtmux-ghostty-vt-sys` and `cargo package` for the rest, each verified by building it from its `.crate` file. The others can't take `cargo publish --dry-run` until their dependencies are on crates.io (cargo resolves them there), so the script resolves them to the `.crate` files just made: cargo's multi-package packaging for the workspace's members, `[patch.crates-io]` for the two forks, which sit outside the workspace. Then it unpacks every `.crate` into a temporary directory, runs `cargo install --offline` on the unpacked `vtmux` with the others patched in, and runs the binary: the build `cargo install vtmux` makes, from the packaged sources alone. 3 minutes on a 96-core host (about 1 of them each for the two Ghostty builds from unpacked sources; the sys crate's own verify build was cached from an earlier run, a cold one adds another). It needs Zig 0.17, and the libghostty-vt release files from release.files.ghostty.org or `GHOSTTY_SOURCE_TARBALL` and `GHOSTTY_DEPS_TARBALL` (local copies). Pass `--allow-dirty` to try it on uncommitted work.

### Publish

On the tagged commit, clean, after a dry run of it passed:

```sh
cargo login                                     # once, with a crates.io token
mise exec -- bash scripts/publish.sh --publish
```

`cargo publish` runs for each crate in order and waits until crates.io serves it before the next one. If one fails part way (crates.io limits how many new crates an account publishes in a short time: a 429 says when to retry), run it again: it skips the crates already on crates.io at this version. A version once published can't be replaced, only yanked. A pre-release (`3.8.0-rc.1`) is installed only when named: `cargo install vtmux@3.8.0-rc.1`; bump the README's install line with each pre-release.

### What `cargo install vtmux` gets

The binary as built from the crates, with cargo's default release profile: the workspace's `[profile.release]` (fat LTO, one codegen unit, stripped) is not part of a published crate, so it is not used. `CARGO_PROFILE_RELEASE_LTO=fat CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1 CARGO_PROFILE_RELEASE_STRIP=true cargo install --locked vtmux@<version>` (a pre-release needs it named) builds what the tarballs ship. The build downloads the libghostty-vt release's source and its Zig packages (4.5 MB and 5.9 MB of tarballs).
