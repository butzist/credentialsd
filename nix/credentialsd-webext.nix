# The credentialsd browser helper extension XPI. Installed into the
# system-wide Mozilla extensions directory so Zen can load it as a pinned
# sideloaded extension.
{
  lib,
  fetchurl,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "credentialsd-webext";
  version = "0.2.0";

  src = fetchurl {
    url = "https://github.com/linux-credentials/credentialsd/releases/download/v0.4.0/credentialsd-helper@iinuwa.xyz-0.2.0.xpi";
    hash = "sha256-khoKFbCsCg/YO1bCqY9kYTVVQ3O6KKHgXB9g37yhM9I=";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm444 "$src" \
      "$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/credentialsd-helper@iinuwa.xyz.xpi"
    runHook postInstall
  '';

  meta = {
    description = "credentialsd Firefox helper extension";
    homepage = "https://github.com/linux-credentials/credentialsd";
    license = lib.licenses.lgpl3Only;
    platforms = lib.platforms.linux;
  };
}
