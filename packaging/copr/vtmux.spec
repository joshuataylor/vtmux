%global debug_package %{nil}
%global upstream_tag v3.8a-1

Name:           vtmux
Version:        3.8a.1
Release:        1%{?dist}
Summary:        Drop-in tmux 3.8a replacement in Rust on Ghostty's libghostty-vt
License:        ISC AND MIT
URL:            https://github.com/martintrojer/vtmux
ExclusiveArch:  x86_64 aarch64

Source0:        https://github.com/martintrojer/vtmux/releases/download/%{upstream_tag}/vtmux-%{upstream_tag}-x86_64-unknown-linux-gnu.tar.gz
Source1:        https://github.com/martintrojer/vtmux/releases/download/%{upstream_tag}/vtmux-%{upstream_tag}-aarch64-unknown-linux-gnu.tar.gz
Source2:        https://github.com/martintrojer/vtmux/releases/download/%{upstream_tag}/vtmux-%{upstream_tag}-x86_64-unknown-linux-musl.tar.gz
Source3:        https://github.com/martintrojer/vtmux/releases/download/%{upstream_tag}/vtmux-%{upstream_tag}-aarch64-unknown-linux-musl.tar.gz

%description
vtmux reimplements tmux 3.8a in Rust using Ghostty's libghostty-vt terminal engine: same CLI, config, formats, hooks and control mode, with lower scrollback memory, synchronized frame rendering, and live server upgrades.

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

%install
install -Dm755 vtmux %{buildroot}%{_bindir}/vtmux

%check
%{buildroot}%{_bindir}/vtmux -V

%files
%license LICENSE licenses/libghostty-rs-LICENSE licenses/ghostty-LICENSE
%doc README.md CHANGELOG.md
%{_bindir}/vtmux

%changelog
* Tue Dec 29 2026 Martin Trojer <martin.trojer@gmail.com> - 3.8a.1-1
- Release 3.8a-1
