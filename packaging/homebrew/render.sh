#!/usr/bin/env bash
# Render Formula/vtmux.rb for martintrojer/homebrew-tap from a release tag
# and its SHA256SUMS file.
#
#   packaging/homebrew/render.sh <tag> <SHA256SUMS> [out-file]
#
# Example:
#   packaging/homebrew/render.sh v3.8a dist/SHA256SUMS packaging/homebrew/vtmux.rb
set -euo pipefail

tag=${1:?usage: render.sh <tag> <SHA256SUMS> [out-file]}
sums=${2:?usage: render.sh <tag> <SHA256SUMS> [out-file]}
out=${3:-}
version=${tag#v}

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

sha_darwin_arm64=$(sha_for aarch64-apple-darwin)
sha_linux_x86_64=$(sha_for x86_64-unknown-linux-gnu)
sha_linux_arm64=$(sha_for aarch64-unknown-linux-gnu)

render() {
  cat <<EOF
class Vtmux < Formula
  desc "Drop-in tmux 3.8a replacement in Rust on Ghostty's libghostty-vt"
  homepage "https://github.com/martintrojer/vtmux"
  version "${version}"
  license all_of: ["ISC", "MIT"]

  on_macos do
    depends_on macos: :sequoia
    depends_on arch: :arm64

    url "https://github.com/martintrojer/vtmux/releases/download/${tag}/vtmux-${tag}-aarch64-apple-darwin.tar.gz"
    sha256 "${sha_darwin_arm64}"
  end

  on_linux do
    on_intel do
      url "https://github.com/martintrojer/vtmux/releases/download/${tag}/vtmux-${tag}-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "${sha_linux_x86_64}"
    end

    on_arm do
      url "https://github.com/martintrojer/vtmux/releases/download/${tag}/vtmux-${tag}-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "${sha_linux_arm64}"
    end
  end

  def install
    bin.install "vtmux"
    doc.install "README.md", "CHANGELOG.md"
    prefix.install "LICENSE", "licenses"
  end
EOF
  cat <<'EOF'

  def caveats
    <<~EOS
      vtmux installs as `vtmux` so it can sit alongside tmux.
      To use it as a drop-in `tmux` replacement, symlink it on your PATH:
        ln -sf "#{opt_bin}/vtmux" /usr/local/bin/tmux

      After `brew upgrade vtmux`, live-upgrade a running server with:
        vtmux vtmux-upgrade -b "#{opt_bin}/vtmux"
    EOS
  end

  test do
    assert_equal "vtmux #{version}", shell_output("#{bin}/vtmux -V").strip
  end
end
EOF
}

if [ -n "$out" ]; then
  mkdir -p "$(dirname "$out")"
  render >"$out"
else
  render
fi
