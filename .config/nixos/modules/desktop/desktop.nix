{
  config,
  pkgs,
  ...
}:

{

  # Enable Avahi for mDNS/ZeroConf service discovery
  services.avahi = {
    enable = true;
    nssmdns4 = true; # Allows resolving .local hostnames
    openFirewall = true; # Automatically opens UDP 5353
  };

  # Open Spotify Connect's local synchronization port
  networking.firewall.allowedTCPPorts = [ 57621 ];

  programs = {
    hyprland.enable = true;
    firefox = {
      enable = true;
      # Applied to all profiles via autoconfig (no per-profile paths needed).
      # VA-API H.264 encode for WebRTC (Meet etc.); VP8/VP9 still encode in software.
      preferences = {
        "media.hardware-video-encoding.enabled" = true;
        "media.webrtc.hw.h264.enabled" = true;
      };
    };
  };

  environment.systemPackages = with pkgs; [
    chromium
    waybar
    socat # noctalia hypr-submap plugin listens on hyprland's event socket
    hypridle
    hyprpaper
    hyprcursor
    rose-pine-hyprcursor
    # for other cursor themes, check these:
    # https://sakshatshinde.github.io/hyprcursor-themes/
    # https://github.com/phisch/phinger-cursors
    # https://github.com/search?q=hyprcursor&type=repositories
    hyprlock
    # xdg-desktop-portal-hyprland comes from programs.hyprland
    hyprpolkitagent
    fuzzel
    brightnessctl
    networkmanagerapplet
    nautilus
    corefonts
    feh
    nwg-look
    wofi
    snapshot
    pinta
    libgourou # toolset for ebook drm removal
  ];

  # Skip start (don't fail) when dbus-activated without a compositor display.
  systemd.user.services.xdg-desktop-portal-gtk.unitConfig = {
    ConditionEnvironment = "WAYLAND_DISPLAY";
  };

  services = {
    blueman.enable = config.hardware.bluetooth.enable;
    gvfs.enable = true;
  };

  security = {
    polkit.enable = true;
  };
}
