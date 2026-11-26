{
  stdenv,
  dtc,
  kernelSrc,
}:

stdenv.mkDerivation {
  pname = "ufi00x-dtb";
  version = "1";

  dontUnpack = true;

  nativeBuildInputs = [
    dtc
  ];

  buildCommand = ''
    mkdir -p $out
    ${stdenv.cc.targetPrefix}cpp -nostdinc -undef -x assembler-with-cpp \
      -I${kernelSrc}/arch/arm64/boot/dts/qcom \
      -I${kernelSrc}/include \
      ${kernelSrc}/arch/arm64/boot/dts/qcom/msm8916-thwc-ufi001c.dts -o board.dts

    dtc -I dts -O dtb -o $out/board.dtb board.dts
  '';

  meta.description = "dtb for UFI00x";
}
