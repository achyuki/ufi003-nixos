{
  stdenv,
  fakeroot,
  e2fsprogs,
  nix,
  nixos-install,
  closureInfo,
  system,
  populateBoot,
  volumeLabel ? "nixos",
  uuid ? "a7ab80e8-e9d1-e8cd-f157-93f69b1d141e",
  sizeMiB ? 3680,
}:

let
  closure = closureInfo { rootPaths = [ system ]; };
in
stdenv.mkDerivation {
  pname = "ufi003-rootfs";
  version = "1";

  nativeBuildInputs = [
    fakeroot
    e2fsprogs.bin
    nix
    nixos-install
  ];

  buildCommand = ''
        export HOME=$TMPDIR
        export NIX_STATE_DIR=$TMPDIR/state
        mkdir -p "$NIX_STATE_DIR"
        nix-store --load-db < ${closure}/registration

        mkdir -p root
        chmod 755 "$PWD" root
        fakeroot nixos-install \
          --root "$PWD/root" \
          --system ${system} \
          --no-bootloader \
          --no-root-passwd \
          --no-channel-copy \
          --substituters ""

        fakeroot ${populateBoot} -d "$PWD/root/boot" -c ${system}

        for d in bin dev home proc root run srv sys tmp usr var; do
          mkdir -p "root/$d"
        done
        chmod 1777 root/tmp
        mkdir -p root/var/{log,lib,tmp,cache}

        truncate -s ${toString sizeMiB}M $out
        fakeroot mkfs.ext4 \
          -q -F \
          -L ${volumeLabel} \
          -U ${uuid} \
          -N 200000 \
          -m 0 \
          -d root \
          $out

        resize2fs -M $out > /dev/null
        blocks=$(dumpe2fs -h $out 2>/dev/null | awk -F: "/^Block count/{gsub(/ /,\"\",\$2);print \$2}")
        bsize=$(dumpe2fs -h $out 2>/dev/null | awk -F: "/^Block size/{gsub(/ /,\"\",\$2);print \$2}")
        truncate -s $((blocks * bsize)) $out
  '';

  meta.description = "NixOS rootfs for UFI003";
}
