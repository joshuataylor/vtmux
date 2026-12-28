#!/usr/bin/env bash
# Render vtmux.spec for Fedora Copr (Fedora + EPEL 9/10, x86_64 and aarch64)
# from a release tag.
#
#   packaging/copr/render.sh <tag> [out-file] [release]
#
# Example:
#   packaging/copr/render.sh v3.8a packaging/copr/vtmux.spec
set -euo pipefail

tag=${1:?usage: render.sh <tag> [out-file] [release]}
out=${2:-}
rel=${3:-1}

version=${tag#v}
# RPM forbids hyphens in Version; map pre-releases with '~' (e.g. 3.8~rc1).
rpm_version=${version//-/\~}
date_str=$(LC_ALL=C date '+%a %b %d %Y')

render() {
  cat <<EOF
%global debug_package %{nil}
%global upstream_tag ${tag}

Name:           vtmux
Version:        ${rpm_version}
Release:        ${rel}%{?dist}
Summary:        Drop-in tmux 3.8a replacement in Rust on Ghostty's libghostty-vt
License:        ISC AND MIT
URL:            https://github.com/martintrojer/vtmux
ExclusiveArch:  x86_64 aarch64

# All four Linux tarballs are listed as Sources so a single SRPM builds cleanly
# on every Copr chroot: Fedora and EPEL 10+ (glibc >= 2.35) use gnu; EPEL 9
# (glibc 2.34) uses static musl.
Source0:        https://github.com/martintrojer/vtmux/releases/download/%{upstream_tag}/vtmux-%{upstream_tag}-x86_64-unknown-linux-gnu.tar.gz
Source1:        https://github.com/martintrojer/vtmux/releases/download/%{upstream_tag}/vtmux-%{upstream_tag}-aarch64-unknown-linux-gnu.tar.gz
Source2:        https://github.com/martintrojer/vtmux/releases/download/%{upstream_tag}/vtmux-%{upstream_tag}-x86_64-unknown-linux-musl.tar.gz
Source3:        https://github.com/martintrojer/vtmux/releases/download/%{upstream_tag}/vtmux-%{upstream_tag}-aarch64-unknown-linux-musl.tar.gz

%description
vtmux reimplements tmux 3.8a in Rust using Ghostty's libghostty-vt terminal
engine: same CLI, config, formats, hooks and control mode, with lower
scrollback memory, synchronized frame rendering, and live server upgrades.

Installs as /usr/bin/vtmux so it can sit alongside tmux.

%prep
%if 0%{?rhel} == 9
%ifarch x86_64
%setup -q -T -b 2 -n vtmux-%{upstream_tag}-x86_64-unknown-linux-musl
%endif
%ifarch aarch64
%setup -q -T -b 3 -n vtmux-%{upstream_tag}-aarch64-unknown-linux-musl
%endif
%else
%ifarch x86_64
%setup -q -T -b 0 -n vtmux-%{upstream_tag}-x86_64-unknown-linux-gnu
%endif
%ifarch aarch64
%setup -q -T -b 1 -n vtmux-%{upstream_tag}-aarch64-unknown-linux-gnu
%endif
%endif

%build
# Prebuilt release binary from GitHub Releases; see packaging/README.md.

%install
install -Dm755 vtmux %{buildroot}%{_bindir}/vtmux

%check
test "\$(%{buildroot}%{_bindir}/vtmux -V)" = "vtmux ${version}"

%files
%license LICENSE licenses/libghostty-rs-LICENSE licenses/ghostty-LICENSE
%doc README.md CHANGELOG.md
%{_bindir}/vtmux

%changelog
* ${date_str} Martin Trojer <martin.trojer@gmail.com> - ${rpm_version}-${rel}
- Release ${version}
EOF
}

if [ -n "$out" ]; then
  mkdir -p "$(dirname "$out")"
  render >"$out"
else
  render
fi
