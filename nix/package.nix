# credentialsd built for NixOS: trusted caller paths point at the patched
# xdg-desktop-portal in the Nix store, Zen app IDs are treated as privileged
# callers, and libwebauthn reads the publicsuffix dat from the Nix store
# instead of /usr/share. Everything else is the plain upstream tree.
{
  lib,
  stdenv,
  rustPlatform,
  cargo,
  rustc,
  meson,
  ninja,
  pkg-config,
  python3,
  zip,
  wrapGAppsHook4,
  glib,
  gtk4,
  libadwaita,
  dbus,
  libnfc,
  pcsclite,
  openssl,
  systemd,
  gettext,
  blueprint-compiler,
  glib-networking,
  appstream,
  desktop-file-utils,
  libxml2,
  publicsuffix-list,
  xdg-desktop-portal-credentials,
  src ? ../.,
}: let
  python = python3.withPackages (ps: [ps.dbus-next]);
  pslPath = "${publicsuffix-list}/share/publicsuffix/public_suffix_list.dat";
  # The portal binary is a wrapProgram launcher; /proc/<pid>/exe resolves to
  # the wrapped ELF, so trust that path (the launcher never appears as a
  # running process image).
  portalExe = "${xdg-desktop-portal-credentials}/libexec/.xdg-desktop-portal-wrapped";
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "credentialsd";
    # Keep in sync with project() in meson.build.
    version = "0.4.0";

    inherit src;

    cargoDeps = rustPlatform.fetchCargoVendor {
      inherit (finalAttrs) pname version src;
      hash = "sha256-hZzFXHUZ5D9geNyBZSvBUoIFhdfhSVzhtTFBayndGu8=";
    };

    # Upstream's Meson rules mark the cargo targets always-stale and remove the
    # output before relinking, which breaks the sandboxed install step.
    patches = [./credentialsd-no-rebuild.patch];

    postPatch = ''
      patchShebangs credentialsd-ui/data/resources/icons/copy-icons.py

      # Trusted portal caller: NixOS installs the portal binary in the store.
      substituteInPlace credentialsd/src/gateway/mod.rs \
        --replace-fail 'PathBuf::from("/usr/lib/xdg-desktop-portal"),' 'PathBuf::from("${portalExe}"),' \
        --replace-fail 'PathBuf::from("/usr/libexec/xdg-desktop-portal"),' "" \
        --replace-fail 'PathBuf::from("/usr/local/lib/xdg-desktop-portal"),' "" \
        --replace-fail 'PathBuf::from("/usr/local/libexec/xdg-desktop-portal"),' ""

      # NixOS does not ship /usr/share/publicsuffix/public_suffix_list.dat.
      substituteInPlace credentialsd/src/gateway/util.rs \
        --replace-fail 'use libwebauthn::ops::webauthn::psl::SystemPublicSuffixList;' \
          'use libwebauthn::ops::webauthn::psl::dat::DatFilePublicSuffixList;' \
        --replace-fail 'Result<SystemPublicSuffixList, WebAuthnError>' \
          'Result<DatFilePublicSuffixList, WebAuthnError>' \
        --replace-fail 'SystemPublicSuffixList::auto()' \
          'DatFilePublicSuffixList::from_path("${pslPath}")' \
        --replace-fail "psl: &'a SystemPublicSuffixList," "psl: &'a DatFilePublicSuffixList,"
    '';

    nativeBuildInputs = [
      meson
      ninja
      pkg-config
      rustPlatform.cargoSetupHook
      cargo
      rustc
      python
      zip
      wrapGAppsHook4
      gettext
      blueprint-compiler
      glib
      appstream
      desktop-file-utils
      libxml2
      rustPlatform.bindgenHook
    ];

    buildInputs = [
      glib
      gtk4
      libadwaita
      dbus
      libnfc
      pcsclite
      openssl
      systemd
      glib-networking
    ];

    mesonFlags = [
      "-Dprofile=release"
      "-Dcargo_locked=true"
      "-Dcargo_offline=true"
      "-Dfeature_demo_client=disabled"
    ];

    preConfigure = ''
      export CARGO_HOME="$TMPDIR/cargo-home"
    '';

    postInstall = ''
      patchShebangs "$out/bin/credentialsd-firefox-helper"
    '';

    meta = {
      description = "WebAuthn credential portal backend for Linux";
      homepage = "https://github.com/linux-credentials/credentialsd";
      license = lib.licenses.lgpl3Only;
      platforms = lib.platforms.linux;
      mainProgram = "credentialsd";
    };
  })
