{
  lib,
  stdenvNoCC,
  gcc-arm-embedded,
  dtc,
  gnumake,
  python3,
  qtestsign,
  src,
  board ? "msm8916-512mb-mtp.dtb",
  compatible ? "thwc,ufi001c",
}:

stdenvNoCC.mkDerivation {
  pname = "lk1st";
  version = "unstable";

  inherit src;

  nativeBuildInputs = [
    gcc-arm-embedded
    dtc
    gnumake
    python3
    qtestsign
  ];

  makeFlags = [
    "TOOLCHAIN_PREFIX=arm-none-eabi-"
    "LK2ND_BUNDLE_DTB=${board}"
    "LK2ND_COMPATIBLE=${compatible}"
  ];

  buildPhase = ''
    runHook preBuild
    make lk1st-msm8916 $makeFlags
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp build-lk1st-msm8916/emmc_appsboot.mbn $out/aboot-unsigned.mbn

    qtestsign aboot -o $out/aboot.mbn $out/aboot-unsigned.mbn
    runHook postInstall
  '';

  dontFixup = true;

  meta = {
    description = "lk1st for MSM8916";
    platforms = lib.platforms.all;
  };
}
