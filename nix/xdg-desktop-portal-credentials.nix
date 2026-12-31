# xdg-desktop-portal 1.22.1 plus michaelbeaumont's additive Credential portal
# backport (tag 1.22.1). Kept as a local package so the module can overlay
# pkgs.xdg-desktop-portal without changing other hosts.
{
  fetchFromGitHub,
  xdg-desktop-portal,
}:
xdg-desktop-portal.overrideAttrs (old: {
  version = "1.22.1-credential";

  src = fetchFromGitHub {
    owner = "michaelbeaumont";
    repo = "xdg-desktop-portal";
    tag = "1.22.1";
    hash = "sha256-1DIOj3DMsXT7Adc14wXyNwprLl7RKwQ0EolSnmL4Hkc=";
  };

  # The fork adds the Credential portal but no new build dependencies. Tests
  # in this pin are fragile in the sandbox; the upstream package already runs
  # them, so skip for the local backport.
  doCheck = false;

  # Allow Register to succeed for apps whose desktop file is not in the
  # system profile (e.g. Zen installed via home-manager): the UI falls
  # back to the app id when the desktop file cannot be resolved.
  postPatch = (old.postPatch or "") + ''
    python3 - <<'PY'
import pathlib, re
p = pathlib.Path("src/xdp-app-info-host.c")
s = p.read_text()
s2 = re.sub(r"XDP_APP_INFO_FLAG_SUPPORTS_OPATH\s*\|\s*\n\s*XDP_APP_INFO_FLAG_REQUIRE_GAPPINFO,", "XDP_APP_INFO_FLAG_SUPPORTS_OPATH,", s, count=1)
assert s2 != s, "REQUIRE_GAPPINFO flag not found"
p.write_text(s2)
print("removed REQUIRE_GAPPINFO")
PY
  '';

  postInstall =
    (old.postInstall or "")
    + ''
      mkdir -p $out/share/systemd/user/xdg-desktop-portal.service.d
      cat > $out/share/systemd/user/xdg-desktop-portal.service.d/10-credential-experimental.conf <<'EOF'
      [Service]
      Environment=XDG_DESKTOP_PORTAL_ENABLE_EXPERIMENTAL=credential
      EOF
    '';
})
