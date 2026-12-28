#!/usr/bin/env bash
# Render PKGBUILD and .SRCINFO for the AUR `vtmux-bin` package from a release
# tag and its SHA256SUMS file.
#
#   packaging/aur/vtmux-bin/render.sh <tag> <SHA256SUMS> <out-dir> [pkgrel]
#
# Example:
#   packaging/aur/vtmux-bin/render.sh v3.8a dist/SHA256SUMS packaging/aur/vtmux-bin
set -euo pipefail

tag=${1:?usage: render.sh <tag> <SHA256SUMS> <out-dir> [pkgrel]}
sums=${2:?usage: render.sh <tag> <SHA256SUMS> <out-dir> [pkgrel]}
out_dir=${3:?usage: render.sh <tag> <SHA256SUMS> <out-dir> [pkgrel]}
pkgrel=${4:-1}

version=${tag#v}
# Arch pkgver forbids hyphens; map e.g. 3.8-rc1 -> 3.8_rc1 while keeping
# _tag for the upstream release URL.
pkgver=${version//-/_}

sha_for() {
  local asset="vtmux-${tag}-${1}.tar.gz"
  local hash
  hash=$(awk -v f="$asset" '$2 == f || $2 == "*" f { print $1; exit }' "$sums")
  if [ -z "$hash" ]; then
    echo "render.sh: missing checksum for $asset in $sums" >&2
    exit 1
  fi
  printf '%s' "$hash"
}

sha_x86_64=$(sha_for x86_64-unknown-linux-gnu)
sha_aarch64=$(sha_for aarch64-unknown-linux-gnu)

mkdir -p "$out_dir"

cat >"$out_dir/PKGBUILD" <<EOF
# Maintainer: Martin Trojer <martin.trojer@gmail.com>
pkgname=vtmux-bin
pkgver=${pkgver}
pkgrel=${pkgrel}
_tag=${tag}
pkgdesc="Drop-in tmux 3.8a replacement in Rust on Ghostty's libghostty-vt (prebuilt binary)"
arch=('x86_64' 'aarch64')
url="https://github.com/martintrojer/vtmux"
license=('ISC' 'MIT')
depends=('glibc')
provides=('vtmux')
conflicts=('vtmux')
options=('!strip')
source_x86_64=("https://github.com/martintrojer/vtmux/releases/download/\${_tag}/vtmux-\${_tag}-x86_64-unknown-linux-gnu.tar.gz")
source_aarch64=("https://github.com/martintrojer/vtmux/releases/download/\${_tag}/vtmux-\${_tag}-aarch64-unknown-linux-gnu.tar.gz")
sha256sums_x86_64=('${sha_x86_64}')
sha256sums_aarch64=('${sha_aarch64}')

package() {
  local _dir="\${srcdir}/vtmux-\${_tag}-\${CARCH}-unknown-linux-gnu"
  install -Dm755 "\${_dir}/vtmux" "\${pkgdir}/usr/bin/vtmux"
  install -Dm644 "\${_dir}/README.md" "\${pkgdir}/usr/share/doc/\${pkgname}/README.md"
  install -Dm644 "\${_dir}/CHANGELOG.md" "\${pkgdir}/usr/share/doc/\${pkgname}/CHANGELOG.md"
  install -Dm644 "\${_dir}/LICENSE" "\${pkgdir}/usr/share/licenses/\${pkgname}/LICENSE"
  install -Dm644 "\${_dir}/licenses/libghostty-rs-LICENSE" "\${pkgdir}/usr/share/licenses/\${pkgname}/libghostty-rs-LICENSE"
  install -Dm644 "\${_dir}/licenses/ghostty-LICENSE" "\${pkgdir}/usr/share/licenses/\${pkgname}/ghostty-LICENSE"
}
EOF

cat >"$out_dir/.SRCINFO" <<EOF
pkgbase = vtmux-bin
	pkgdesc = Drop-in tmux 3.8a replacement in Rust on Ghostty's libghostty-vt (prebuilt binary)
	pkgver = ${pkgver}
	pkgrel = ${pkgrel}
	url = https://github.com/martintrojer/vtmux
	arch = x86_64
	arch = aarch64
	license = ISC
	license = MIT
	depends = glibc
	provides = vtmux
	conflicts = vtmux
	options = !strip
	source_x86_64 = https://github.com/martintrojer/vtmux/releases/download/${tag}/vtmux-${tag}-x86_64-unknown-linux-gnu.tar.gz
	sha256sums_x86_64 = ${sha_x86_64}
	source_aarch64 = https://github.com/martintrojer/vtmux/releases/download/${tag}/vtmux-${tag}-aarch64-unknown-linux-gnu.tar.gz
	sha256sums_aarch64 = ${sha_aarch64}

pkgname = vtmux-bin
EOF
