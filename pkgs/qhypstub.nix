{
  lib,
  stdenv,
  qtestsign,
  src,
}:

stdenv.mkDerivation {
  pname = "qhypstub";
  version = "unstable";

  inherit src;

  nativeBuildInputs = [ qtestsign ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp qhypstub.elf $out/
    qtestsign hyp -o $out/hyp.mbn $out/qhypstub.elf
    runHook postInstall
  '';

  meta = {
    description = "Minimal EL2 stub";
    platforms = lib.platforms.all;
  };
}
