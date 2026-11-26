{
  lib,
  stdenv,
  buildPackages,
  src,
  bison,
  flex,
  bc,
  dtc,
  python3,
  swig,
  openssl,
  gnutls,
  libuuid,
  xxd
}:

stdenv.mkDerivation {
  pname = "u-boot-ufi00x";
  version = "unstable";

  inherit src;

  nativeBuildInputs = [
    bison
    flex
    bc
    dtc
    python3
    swig
    openssl
    xxd
  ];
  buildInputs = [
    gnutls
    libuuid
  ];

  postPatch = ''
    patchShebangs .

    substituteInPlace arch/arm/cpu/armv8/start.S \
      --replace-fail "reset:
	/* Allow the board to save important registers */" "reset:
	movz	x9, #0x8ff0, lsl #16
	mov	sp, x9
	/* Allow the board to save important registers */"
  '';

  buildPhase = ''
    runHook preBuild

    makeOpts=(
      "CROSS_COMPILE=${stdenv.cc.targetPrefix}"
      "HOSTCC=${buildPackages.gcc}/bin/gcc"
      "HOSTCXX=${buildPackages.gcc}/bin/g++"
      "HOSTAR=${buildPackages.binutils}/bin/ar"
      "HOSTLD=${buildPackages.binutils}/bin/ld"
      "HOSTCFLAGS=-I${buildPackages.openssl.dev}/include -I${buildPackages.gnutls.dev}/include"
      "HOSTLDLIBS=-L${buildPackages.openssl.out}/lib -L${buildPackages.gnutls.out}/lib -lcrypto -lgnutls"
    )

    make qcom_defconfig O=out "''${makeOpts[@]}"
    scripts/kconfig/merge_config.sh -m -O out out/.config ${./uboot.config}
    make O=out olddefconfig "''${makeOpts[@]}" < /dev/null
    make O=out syncconfig "''${makeOpts[@]}" < /dev/null
    make O=out -j$NIX_BUILD_CORES u-boot-nodtb.bin "''${makeOpts[@]}" < /dev/null

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp out/u-boot-nodtb.bin $out/
    gzip -9n -c out/u-boot-nodtb.bin > $out/u-boot-nodtb.bin.gz
    runHook postInstall
  '';

  meta = {
    description = "U-Boot for UFI00x";
    platforms = lib.platforms.all;
  };
}
