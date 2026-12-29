# Upstream-ready package expression for NixOS/nixpkgs:
#   pkgs/by-name/vt/vtmux/package.nix
#
# Before opening the nixpkgs PR:
#   1. Update `version` / `tag` to the tagged GitHub release.
#   2. Replace the placeholder `hash` and `cargoHash` using `nix-build` (or
#      `nix-update --version=skip vtmux`).
#   3. Add your handle to `meta.maintainers` (after adding yourself to
#      maintainers/maintainer-list.nix if not already present).
{
  lib,
  darwin,
  fetchFromGitHub,
  fetchurl,
  gitMinimal,
  nix-update-script,
  rustPlatform,
  stdenv,
  versionCheckHook,
  zig_0_17,
}:

let
  # Must match GHOSTTY_VERSION and GHOSTTY_*_SHA256 in
  # third_party/libghostty-rs/libghostty-vt-sys/build.rs.
  ghosttyVersion = "1.1.0";

  ghosttySourceTarball = fetchurl {
    url = "https://release.files.ghostty.org/libghostty-vt/${ghosttyVersion}/libghostty-vt-${ghosttyVersion}.tar.gz";
    hash = "sha256-5rx/Epm1fHTGH7+NigXMECl00KhIcx2uVou3o2Lu5XA=";
  };

  ghosttyDepsTarball = fetchurl {
    url = "https://release.files.ghostty.org/libghostty-vt/${ghosttyVersion}/libghostty-vt-${ghosttyVersion}-deps.tar.gz";
    hash = "sha256-pBZaOtFhk6B0Drd9GxN51Dz9kPQtQqib90ziF5TrWsg=";
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "vtmux";
  version = "3.8a-1";

  src = fetchFromGitHub {
    owner = "martintrojer";
    repo = "vtmux";
    tag = "v${finalAttrs.version}";
    hash = "sha256-EuJGptAy7hjEqt+wO7KK0/vawIv36TiqCowDoMcV9pQ=";
  };

  cargoHash = "sha256-iPU8nvtYg/tD/thXdF002OlB5FkqkzYl69SS44FzJrQ=";

  strictDeps = true;

  nativeBuildInputs = [
    gitMinimal
    zig_0_17
  ]
  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    darwin.cctools
  ];

  # Zig's setup hook overrides configure/build/check/install phases; Cargo
  # drives Zig via vtmux-ghostty-vt-sys's build.rs instead.
  dontUseZigConfigure = true;
  dontUseZigBuild = true;
  dontUseZigCheck = true;
  dontUseZigInstall = true;

  cargoBuildFlags = [
    "--package"
    "vtmux"
  ];

  # The integration and oracle test suites require a reference tmux 3.8a build.
  doCheck = false;

  env = {
    GHOSTTY_SOURCE_TARBALL = ghosttySourceTarball;
    GHOSTTY_DEPS_TARBALL = ghosttyDepsTarball;
  };

  nativeInstallCheckInputs = [ versionCheckHook ];
  versionCheckProgramArg = "-V";
  doInstallCheck = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Drop-in tmux 3.8a replacement in Rust on Ghostty's libghostty-vt";
    homepage = "https://github.com/martintrojer/vtmux";
    changelog = "https://github.com/martintrojer/vtmux/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = [
      lib.licenses.isc
      lib.licenses.mit
    ];
    maintainers = with lib.maintainers; [ martintrojer ];
    mainProgram = "vtmux";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
})
