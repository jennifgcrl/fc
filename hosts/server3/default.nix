{
  config,
  pkgs,
  ...
}:
{
  imports = [
    ./hardware.nix
    ./data1-mount.nix
    ../../profiles/nixos
    ../../profiles/nixos/secureboot.nix
    ../../profiles/nixos/nvidia.nix
    ../../profiles/nixos/nvidia-p2p.nix
    ../../profiles/nixos/gpu-unlock.nix
    ../../profiles/nixos/graphical.nix
    ../../profiles/home
  ];

  environment.etc.nixos.source = "/home/jennifer/code/fc";
  system.stateVersion = "26.11";
  boot.supportedFilesystems = [ "bcachefs" ];
  services.smartd = {
    enable = true;
    autodetect = true;
    notifications = {
      systembus-notify.enable = true;
      wall.enable = true;
      x11.enable = false;
      mail.enable = false;
    };
  };

  services.udev.extraRules = ''
    SUBSYSTEM=="i2c-dev", ACTION=="add", ATTR{name}=="NVIDIA i2c adapter*", TAG+="systemd", ENV{SYSTEMD_WANTS}+="ddcci@%k.service"
  '';

  systemd.services."ddcci@" = {
    scriptArgs = "%i";
    script = ''
      bus=''${1#i2c-}
      for _ in 1 2 3 4 5; do
        if ${pkgs.ddcutil}/bin/ddcutil getvcp 10 -b "$bus"; then
          echo ddcci 0x37 > "/sys/bus/i2c/devices/$1/new_device"
          exit 0
        fi
        sleep 2
      done
    '';
    serviceConfig.Type = "oneshot";
  };

  boot.kernel.sysctl = {
    "net.ipv4.conf.all.arp_ignore" = 1;
    "net.ipv4.conf.all.arp_announce" = 2;
    "net.ipv4.conf.default.arp_ignore" = 1;
    "net.ipv4.conf.default.arp_announce" = 2;
  };

  environment.sessionVariables = {
    TORCH_CUDA_ARCH_LIST = "8.9";
  };
}
