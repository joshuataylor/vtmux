#!/usr/bin/env bash
# Build a Debian (.deb) package from a vtmux Linux release tarball.
# Runs on Debian/Ubuntu (uses dpkg-deb, preinstalled on GitHub Actions
# ubuntu-* runners) with no third-party packaging tools required.
#
#   packaging/deb/build-deb.sh <tag> <tarball> <out-dir> [revision]
#
# Example:
#   packaging/deb/build-deb.sh v3.8a dist/vtmux-v3.8a-x86_64-unknown-linux-gnu.tar.gz dist
set -euo pipefail

tag=${1:?usage: build-deb.sh <tag> <tarball> <out-dir> [revision]}
tarball=${2:?usage: build-deb.sh <tag> <tarball> <out-dir> [revision]}
out_dir=${3:?usage: build-deb.sh <tag> <tarball> <out-dir> [revision]}
revision=${4:-1}

if ! command -v dpkg-deb >/dev/null 2>&1; then
  echo "build-deb.sh: dpkg-deb not found (run on Debian/Ubuntu)" >&2
  exit 1
fi

case "$(basename "$tarball")" in
*-x86_64-unknown-linux-*) arch=amd64 ;;
*-aarch64-unknown-linux-*) arch=arm64 ;;
*)
  echo "build-deb.sh: cannot determine Debian arch from $tarball" >&2
  exit 1
  ;;
esac

version=${tag#v}
# In Debian version ordering, '~' sorts before the final release while '-'
# starts the Debian revision. Map e.g. 3.8-rc1 -> 3.8~rc1-1.
deb_upstream=${version//-/\~}
deb_version="${deb_upstream}-${revision}"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

tar -xzf "$tarball" -C "$work"
src_dir=$(find "$work" -mindepth 1 -maxdepth 1 -type d | head -1)
if [ -z "$src_dir" ] || [ ! -x "$src_dir/vtmux" ]; then
  echo "build-deb.sh: unexpected tarball layout in $tarball" >&2
  exit 1
fi

pkg_root="$work/pkg"
install -d -m 755 \
  "$pkg_root/DEBIAN" \
  "$pkg_root/usr/bin" \
  "$pkg_root/usr/share/doc/vtmux"

install -m 755 "$src_dir/vtmux" "$pkg_root/usr/bin/vtmux"
install -m 644 "$src_dir/README.md" "$pkg_root/usr/share/doc/vtmux/README.md"
install -m 644 "$src_dir/CHANGELOG.md" "$pkg_root/usr/share/doc/vtmux/CHANGELOG.md"
install -m 644 "$src_dir/LICENSE" "$pkg_root/usr/share/doc/vtmux/copyright"
install -m 644 "$src_dir/licenses/libghostty-rs-LICENSE" "$pkg_root/usr/share/doc/vtmux/libghostty-rs-LICENSE"
install -m 644 "$src_dir/licenses/ghostty-LICENSE" "$pkg_root/usr/share/doc/vtmux/ghostty-LICENSE"

installed_kb=$(du -sk "$pkg_root/usr" | awk '{ print $1 }')

# Static musl builds have no libc6 dependency; gnu builds target glibc >= 2.35
# (Ubuntu 22.04+, Debian 12+).
case "$(basename "$tarball")" in
*-linux-musl.tar.gz) depends_line="" ;;
*) depends_line="Depends: libc6 (>= 2.35)" ;;
esac

{
  cat <<EOF
Package: vtmux
Version: ${deb_version}
Architecture: ${arch}
Maintainer: Martin Trojer <martin.trojer@gmail.com>
Section: admin
Priority: optional
Homepage: https://github.com/martintrojer/vtmux
Installed-Size: ${installed_kb}
EOF
  if [ -n "$depends_line" ]; then
    printf '%s\n' "$depends_line"
  fi
  cat <<'EOF'
Description: Drop-in tmux 3.8a replacement in Rust on Ghostty's libghostty-vt
 vtmux reimplements tmux 3.8a in Rust using Ghostty's libghostty-vt terminal
 engine: same CLI, config, formats, hooks and control mode, with lower
 scrollback memory, synchronized frame rendering, and live server upgrades.
 .
 Installs as /usr/bin/vtmux so it can sit alongside tmux.
EOF
} >"$pkg_root/DEBIAN/control"

mkdir -p "$out_dir"
deb_name="vtmux_${deb_version}_${arch}.deb"
deb_path="${out_dir}/${deb_name}"
dpkg-deb --root-owner-group --build "$pkg_root" "$deb_path" >/dev/null
(cd "$out_dir" && sha256sum "$deb_name" >"${deb_name}.sha256")
printf '%s\n' "$deb_path"
