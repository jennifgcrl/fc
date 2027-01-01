{
  self,
  home-manager,
  pkgs,
  lib,
  ...
}:
{
  imports = [
    home-manager.darwinModules.home-manager
    ../common
    ../common/graphical.nix
  ];

  # determinate
  nix.enable = false;
  nix.gc.automatic = lib.mkForce false;

  environment.etc.nix-darwin.source = "/Users/jennifer/code/fc";

  system.configurationRevision = self.rev or self.dirtyRev or null;
  # will be deprecated; currently needed for system.defaults.*
  system.primaryUser = "jennifer";
  nixpkgs.hostPlatform = "aarch64-darwin";

  home-manager.users.jennifer = {
    xdg.configFile."Hammerspoon2" = {
      source = ./hammerspoon2;
      recursive = true;
    };

    programs.nushell = {
      environmentVariables = {
        # SSH_SK_PROVIDER = "/usr/lib/ssh-keychain.dylib";
        SSH_AUTH_SOCK = "/Users/jennifer/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh";
      };
      extraConfig = lib.mkOrder 501 ''
        path add /opt/homebrew/bin
        # path add /opt/homebrew/share/google-cloud-sdk/bin
        if ($env.REX_BIN_DIR? | is-not-empty) { path add $env.REX_BIN_DIR }
      '';
    };
  };

  # macos
  system.defaults.NSGlobalDomain.NSWindowShouldDragOnGesture = true;
  system.defaults.NSGlobalDomain.NSScrollAnimationEnabled = false;
  homebrew = {
    enable = true;
    user = "jennifer";
    onActivation.autoUpdate = true;
    onActivation.upgrade = true;
    onActivation.cleanup = "zap";
    taps = [
      "hammerspoon/tap"
    ];
    masApps = {
      "Amphetamine" = 937984704;
      "Microsoft Excel" = 462058435;
      "Microsoft Word" = 462054704;
      "Synctrain" = 6553985316;
      "Xcode" = 497799835;
      "Trace" = 6768724888;
    };
    brews = [
      "mas"
    ];
    casks = [
      "antigravity"
      "bitwarden"
      "chatgpt"
      "claude"
      "discord"
      "google-chrome"
      "google-drive"
      "google-gemini"
      "hammerspoon/tap/hammerspoon2"
      "iina"
      "notion-calendar"
      "obsidian"
      "proton-mail"
      "rectangle"
      "rex-app"
      "secretive"
      "signal"
      "slack"
      "steermouse"
      "tailscale-app"
      "zed"
    ];
  };
}
