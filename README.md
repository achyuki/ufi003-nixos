## WTF
![](https://raw.githubusercontent.com/achyuki/ufi003-nixos/refs/heads/master/screenshot.png)
NixOS for THWC UFI003 4G modem stick  
理论上也适用于其它 UFI00x 设备，自行做相应调整。  
请自行做好备份。  
Making a backup in advance plz.

## Build & Flash
```bash
nix build --no-link .#lk1st .#hyp .#uboot .#rootfs

nix develop
# Adjust partition layout to free up space for rootfs
./scripts/partition.sh

./scripts/flash.sh aboot hyp uboot rootfs
./scripts/flash.sh reset

# Then, enjoy!
ssh root@192.168.68.1
```

## Credit
- **[lk2nd](https://github.com/msm8916-mainline/lk2nd)**
- **[qhypstub](https://github.com/msm8916-mainline/qhypstub)**
- **[U-Boot](https://github.com/u-boot/u-boot)**
- **[OpenStick](https://github.com/OpenStick/OpenStick)**
