{
  lib,
  stdenv,
  buildPackages,
  bison,
  flex,
  perl,
  bc,
  gnumake,
  linuxManualConfig,
  linux_testing,
  ...
}:
let
  kernelConfig = stdenv.mkDerivation {
    pname = "kernel-config";
    version = "7.4.0-rc3";

    inherit (linux_testing) src;

    nativeBuildInputs = [
      bison
      flex
      perl
      bc
      gnumake
    ];

    makeFlags = [
      "ARCH=arm64"
      "CROSS_COMPILE=${stdenv.cc.targetPrefix}"
      "CC=${lib.getExe stdenv.cc.cc}"
      "HOSTCC=${lib.getExe' buildPackages.stdenv.cc "cc"}"
    ];

    dontConfigure = true;

    buildPhase = ''
      runHook preBuild
      make $makeFlags defconfig
      scripts/kconfig/merge_config.sh -m -O . .config ${./kernel.config}
      make $makeFlags olddefconfig
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -m444 .config $out
      runHook postInstall
    '';

    meta.description = "kernel .config for UFI00x";
  };
in
linuxManualConfig {
  pname = "kernel-ufi00x";
  inherit (linux_testing) src;

  version = "7.4.0-rc3";
  modDirVersion = "7.4.0-rc3-ufi00x";

  configfile = kernelConfig;

  config = {
    CONFIG_MODULES = "y";
    CONFIG_FW_LOADER = "y";
    CONFIG_RUST = "n";
  };

  buildDTBs = false;

  extraMeta = {
    branch = "7.4";
    description = "mainline kernel for THWC UFI00x";
  };
}
