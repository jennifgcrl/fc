{
  pkgs,
  config,
  ...
}:
{
  imports = [
    ../common/graphical.nix
  ];

  programs.nix-ld = {
    libraries = with pkgs; [
      # for Mission Center
      systemd
      musl
      libgbm
      vulkan-loader

      alsa-lib
    ];
  };

  # wifi
  networking.wireless.iwd.enable = true;
  networking.wireless.iwd.settings = {
    IPv6 = {
      Enabled = true;
    };
    Settings = {
      AutoConnect = true;
    };
  };

  # sound
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    #jack.enable = true;
  };

  # display
  hardware.i2c.enable = true;

  boot.extraModulePackages = [ config.boot.kernelPackages.ddcci-driver ];
  boot.kernelModules = [ "ddcci-backlight" ];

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

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # display manager
  services.displayManager.ly = {
    enable = true;
    settings = {
      clock = "%c %z";
      brightness_down_key = "null";
      brightness_up_key = "null";
    };
    x11Support = false;
  };

  fonts.packages = with pkgs; [
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    babelstone-han
  ];

  services.flatpak.enable = true;

  # Flatpak apps only look for host fonts in standard paths (/usr/share/fonts,
  # ~/.local/share/fonts, ...) which NixOS doesn't populate.
  # Bind-mount our configured fonts into /usr/share/fonts where the
  # sandbox can see them. resolve-symlinks is required so the /nix/store symlinks
  # are dereferenced (the sandbox can't read /nix/store).
  # https://wiki.nixos.org/wiki/Fonts#Flatpak_applications_can't_find_system_fonts
  system.fsPackages = [ pkgs.bindfs ];
  fileSystems."/usr/share/fonts" =
    let
      aggregatedFonts = pkgs.buildEnv {
        name = "system-fonts";
        paths = config.fonts.packages;
        pathsToLink = [ "/share/fonts" ];
      };
    in
    {
      device = "${aggregatedFonts}/share/fonts";
      fsType = "fuse.bindfs";
      options = [
        "ro"
        "resolve-symlinks"
        "x-gvfs-hide"
      ];
    };

  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  programs.niri = {
    enable = true;
  };

  home-manager.users.jennifer = { lib, ... }: {
    xdg.portal = {
      enable = true;
      xdgOpenUsePortal = true;
      extraPortals = with pkgs; [
        xdg-desktop-portal-gnome
        xdg-desktop-portal-gtk
      ];
      configPackages = [
        pkgs.niri
      ];
    };

    xdg.mimeApps = {
      enable = true;
      # check ~/.local/share/flatpak/exports/share
      defaultApplications =
        let
          webBrowser = [ "com.google.Chrome.desktop" ];
        in
        {
          "text/html" = webBrowser;
          "x-scheme-handler/http" = webBrowser;
          "x-scheme-handler/https" = webBrowser;
          "x-scheme-handler/about" = webBrowser;
          "x-scheme-handler/unknown" = webBrowser;
        };
    };

    home.packages = with pkgs; [
      # desktop environment
      xwayland-satellite # niri uses this for xwayland
      xlsclients
      nautilus # gnome or gtk portal uses this for dialogs
      gnome-keyring # niri
      j4-dmenu-desktop
      bemenu
      wl-clipboard-rs
      ddcutil
      zed-editor-fhs
      wayle
      apple-cursor
      adwaita-icon-theme

      # apps
      imv
    ];

    programs = {
      nushell = {
        shellAliases = {
          zed = "zeditor";
        };
        extraConfig = lib.mkOrder 501 ''
          $env.XDG_DATA_DIRS = ($env | get --optional XDG_DATA_DIRS | default [] | split row (char esep) | append /usr/share | append /var/lib/flatpak/exports/share | append $"($env.HOME)/.local/share/flatpak/exports/share")
          $env.NIXOS_XDG_OPEN_USE_PORTAL = true
        '';
      };
      ghostty = {
        enable = true;
        settings = {
          theme = "Nvim Dark";
          font-family = "Departure Mono";
          font-size = 11;
          #background-opacity = 0.80;
          #background-blur = true;
          window-step-resize = true;
          window-padding-x = 0;
          window-padding-y = 0;
          window-padding-balance = true;
          #minimum-contrast = 1.3;
          cursor-style = "block";
          shell-integration = "none";
          window-decoration = "none";
        };
      };
      swaylock.enable = true;
      zathura = {
        enable = true;
        options = {
          selection-clipboard = "clipboard";
        };
      };
    };

    services = {
      awww.enable = true;

      udiskie = {
        enable = true;
        automount = true;
        notify = true;
        tray = "auto";
        settings.program_options = {
          password_cache = 30;
        };
      };
      espanso = {
        # maybe broken? https://github.com/NixOS/nixpkgs/pull/328890
        enable = false;
        configs = {
          default = {
            keyboard_layout = {
              layout = "us";
              variant = "dvorak";
            };
          };
        };
        matches = {
          base = {
            matches = [
              {
                trigger = "`e";
                replace = "jennifer@jezh.me";
              }
              {
                trigger = "`j";
                replace = "jennifer";
              }
            ];
          };
        };
      };
      gammastep = {
        enable = true;
        # san francisco https://www.latlong.net/
        longitude = -122.431297;
        latitude = 37.773972;
      };
      wob.enable = true;
      playerctld.enable = true;
    };
  };
}
