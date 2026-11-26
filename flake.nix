{
  description = "UFI003 images builder";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    lk2nd = {
      url = "github:msm8916-mainline/lk2nd";
      flake = false;
    };
    qtestsign = {
      url = "github:msm8916-mainline/qtestsign";
      flake = false;
    };
    qhypstub = {
      url = "github:msm8916-mainline/qhypstub";
      flake = false;
    };
    uboot = {
      url = "github:u-boot/u-boot";
      flake = false;
    };

    nixos = {
      url = "path:./nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      lk2nd,
      qtestsign,
      qhypstub,
      uboot,
      nixos,
    }:
    let
      hostSystem = "x86_64-linux";

      pkgs = import nixpkgs {
        system = hostSystem;
        config.allowUnfree = true;
      };
      crossStdenv = pkgs.pkgsCross.aarch64-multiplatform.stdenv;

      system = nixos.nixosConfigurations.ufi003;
      dtb = nixos.packages.aarch64-linux.dtb;

      qtestsignPkg = pkgs.callPackage ./pkgs/qtestsign.nix { src = qtestsign; };

      lk1st = pkgs.callPackage ./pkgs/lk1st.nix {
        src = lk2nd;
        qtestsign = qtestsignPkg;
      };

      hyp = pkgs.callPackage ./pkgs/qhypstub.nix {
        stdenv = crossStdenv;
        src = qhypstub;
        qtestsign = qtestsignPkg;
      };

      ubootPkg = pkgs.callPackage ./pkgs/uboot.nix {
        stdenv = crossStdenv;
        src = uboot;
      };

      bootImage = pkgs.callPackage ./pkgs/boot.nix {
        uboot = ubootPkg;
        inherit dtb;
      };

      rootfs = pkgs.callPackage ./pkgs/rootfs.nix {
        system = system.config.system.build.toplevel;
        populateBoot = system.config.boot.loader.generic-extlinux-compatible.populateCmd;
      };
    in
    {
      packages.${hostSystem} = {
        inherit lk1st hyp rootfs;
        uboot = bootImage;
      };

      devShells.${hostSystem}.default = pkgs.mkShell {
        name = "dev";
        packages = with pkgs; [
          edl
          android-tools
          python3

        ];
      };
    };
}
