{ pkgs, ... }:
{
  system.stateVersion = "26.11";

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nixpkgs.config.allowUnfree = true;
  nix.settings.fsync-store-paths = true;

  i18n.defaultLocale = "C.UTF-8";
  time.timeZone = "Asia/Shanghai";
  documentation.enable = false;
  services.getty.autologinUser = "root";

  networking.hostName = "ufi003";
  networking.firewall.enable = false;
  networking.networkmanager = {
    enable = true;
    wifi.scanRandMacAddress = false;
    wifi.macAddress = "preserve";
    ethernet.macAddress = "permanent";
    settings.main.no-auto-default = "usb0,";
    settings.main.ignore-carrier = "usb0,";
  };
  networking.modemmanager.enable = true;

  services.udev.extraRules = ''
    SUBSYSTEM=="net", ENV{DEVTYPE}=="gadget", ENV{NM_UNMANAGED}="0"
  '';
  networking.networkmanager.ensureProfiles.profiles.usb0 = {
    connection = {
      id = "usb0";
      type = "ethernet";
      interface-name = "usb0";
      autoconnect = "true";
      autoconnect-priority = "100";
    };
    ipv4 = {
      method = "shared";
      address1 = "192.168.68.1/24";
    };
    ipv6.method = "ignore";
  };
  environment.etc."usb-gadget.sh" = {
    mode = "0755";
    source = ./scripts/usb-gadget.sh;
  };
  systemd.services.rndis = {
    description = "rndis USB gadget";
    wantedBy = [ "multi-user.target" ];
    before = [ "network-pre.target" ];
    after = [ "sys-kernel-config.mount" ];
    requires = [ "sys-kernel-config.mount" ];
    path = [
      pkgs.util-linux
      pkgs.coreutils
    ];
    environment = {
      MOUNT = "${pkgs.util-linux}/bin/mount";
      MOUNTPOINT = "${pkgs.util-linux}/bin/mountpoint";
    };
    unitConfig.StartLimitIntervalSec = 0;
    serviceConfig = {
      Type = "exec";
      RemainAfterExit = true;
      ExecStart = "${pkgs.bash}/bin/bash /etc/usb-gadget.sh all";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  systemd.services.wlan-mac = {
    description = "Give wlan0 a deterministic locally-administered MAC";
    wantedBy = [ "multi-user.target" ];
    before = [ "NetworkManager.service" ];
    after = [ "systemd-udevd.service" ];
    path = [
      pkgs.iproute2
      pkgs.coreutils
      pkgs.gnused
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      serial=$(cat /sys/class/block/mmcblk0/device/serial 2>/dev/null | tr -d '\n')
      [ -n "$serial" ] || exit 0
      hex=$(printf '%s' "$serial" | sha256sum | cut -c1-10)
      mac="02:$(printf '%s' "$hex" | sed 's/../&:/g' | cut -c1-14)"
      for i in $(seq 1 50); do
        [ -e /sys/class/net/wlan0 ] && break
        sleep 0.2
      done
      if [ -e /sys/class/net/wlan0 ]; then
        ip link set wlan0 address "$mac"
        ip link set wlan0 up
      fi
    '';
  };

  systemd.services.rmtfs = {
    description = "Qualcomm Remote Filesystem Service";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.rmtfs}/bin/rmtfs -P -r -s -v";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
  systemd.services.ModemManager = {
    wantedBy = [ "multi-user.target" ];
    after = [ "rmtfs.service" ];
    wants = [ "rmtfs.service" ];
  };

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "yes";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };
  users.users.root = {
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOqNxUrlnSLf8Vr0RPOPydlwRltW0kMboxtxwLV/gBTV YukiChan"
    ];
  };
  security.sudo.wheelNeedsPassword = false;

  zramSwap.enable = true;

  nix.settings = {
    substituters = [
      "https://mirror.sjtu.edu.cn/nix-channels/store"
      "https://nix-community.cachix.org"
    ];
    trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  programs.fish.enable = true;
  users.users.root.shell = pkgs.fish;


}
