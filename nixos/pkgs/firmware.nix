{ stdenvNoCC }:

stdenvNoCC.mkDerivation {
  pname = "ufi003-firmware";
  version = "1";

  src = ../firmware;

  dontFixup = true;

  installPhase = ''
    mkdir -p $out/lib/firmware
    cp -a $src/. $out/lib/firmware/
    chmod -R u+w $out/lib/firmware

    ln -sfn venus.mdt $out/lib/firmware/qcom/venus-1.8/venus.mbn
  '';

  meta.description = "firmware for UFI003";
}
