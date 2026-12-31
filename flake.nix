{
  description = "credentialsd — WebAuthn credential portal backend for Linux";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {
    self,
    nixpkgs,
  }: let
    systems = ["x86_64-linux" "aarch64-linux"];
    forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
  in {
    packages = forAllSystems (pkgs: let
      system = pkgs.stdenv.hostPlatform.system;
      # xdg-desktop-portal carrying the Credential portal backend. NixOS pins
      # pkgs.xdg-desktop-portal, so downstream users install this through an
      # overlay; credentialsd bakes its store path for the caller check.
      xdg-desktop-portal-credentials =
        pkgs.callPackage ./nix/xdg-desktop-portal-credentials.nix {
          xdg-desktop-portal = pkgs.xdg-desktop-portal;
        };
    in {
      inherit xdg-desktop-portal-credentials;

      credentialsd = pkgs.callPackage ./nix/package.nix {
        src = self;
        inherit xdg-desktop-portal-credentials;
      };
      default = self.packages.${system}.credentialsd;

      # Prebuilt browser helper extension, sideloaded as a system extension.
      credentialsd-webext = pkgs.callPackage ./nix/credentialsd-webext.nix {};
    });

    devShells = forAllSystems (pkgs: {
      default = pkgs.mkShell {
        inputsFrom = [self.packages.${pkgs.stdenv.hostPlatform.system}.credentialsd];
        packages = [pkgs.rust-analyzer];
      };
    });
  };
}
