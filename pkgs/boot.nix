{ stdenvNoCC, e2fsprogs, uboot, dtb }:

stdenvNoCC.mkDerivation {
  pname = "ufi003-boot";
  version = "1";

  nativeBuildInputs = [ e2fsprogs.bin ];

  buildCommand = ''
    mkdir -p stage/extlinux
    cp ${uboot}/u-boot-nodtb.bin.gz stage/
    cp ${dtb}/board.dtb stage/board.dtb

    cat > stage/extlinux/extlinux.conf <<EOF
default u-boot
label u-boot
	linux /u-boot-nodtb.bin.gz
	devicetree /board.dtb
EOF

    truncate -s 4M $out
    mkfs.ext2 -q -F -L boot -d stage $out
  '';

  meta.description = "ext2 image with uboot/dtb for UFI003";
}
