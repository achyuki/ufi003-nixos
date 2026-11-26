{
  description = "NixOS for THWC UFI003 4G modem stick";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      system = "aarch64-linux";
      crossPkgs = nixpkgs.legacyPackages.x86_64-linux.pkgsCross.aarch64-multiplatform;

      kernel = crossPkgs.callPackage ./pkgs/kernel.nix { };
      dtb = crossPkgs.callPackage ./pkgs/dtb.nix { kernelSrc = kernel.src; };
    in
    {
      nixosConfigurations.ufi003 = lib.nixosSystem {
        inherit system;
        specialArgs = { inherit crossPkgs kernel dtb; };
        modules = [
          ./hardware.nix
          ./configuration.nix
        ];
      };

      packages.${system} = {
        inherit kernel dtb;
      };
    };
}
