{
  config,
  pkgs,
  lib,
  ...
}:

{
  imports = [ ./kanshi.nix ];

  config = {
    # Hyprland inherits these too: it's started from ~/.zlogin, after zsh sourced hm-session-vars.
    # https://nixos.wiki/wiki/Wayland#Electron_and_Chromium
    # https://nixos.wiki/wiki/Visual_Studio_Code#Wayland
    home.sessionVariables = {
      NIXOS_OZONE_WL = "1";
      OPENER = "xdg-open";
      XCURSOR_SIZE = "24";
      GDK_SCALE = "2"; # scale xwayland apps
      HYPRCURSOR_THEME = "rose-pine-hyprcursor";
      HYPRCURSOR_SIZE = "28";
    };

    #wayland.windowManager.hyprland.enable = true;

    xdg.mimeApps = {
      enable = true;
      defaultApplications = {
        #"mimetype1" = [ "default1.desktop" "default2.desktop" ];
        "image/*" = [ "feh.desktop" ];
        "image/jpeg" = [ "feh.desktop" ];

        "text/html" = "firefox.desktop";
        "x-scheme-handler/http" = "firefox.desktop";
        "x-scheme-handler/https" = "firefox.desktop";
        "x-scheme-handler/ftp" = "firefox.desktop";
        "x-scheme-handler/chrome" = "firefox.desktop";
        "x-scheme-handler/about" = "firefox.desktop";
        "x-scheme-handler/unknown" = "firefox.desktop";
        "application/x-extension-htm" = "firefox.desktop";
        "application/x-extension-html" = "firefox.desktop";
        "application/x-extension-shtml" = "firefox.desktop";
        "application/xhtml+xml" = "firefox.desktop";
        "application/x-extension-xhtml" = "firefox.desktop";
        "application/x-extension-xht" = "firefox.desktop";
      };
      associations.removed = {
        "image/png" = [ "chromium-browser.desktop" ];
      };

      #defaultApplicationPackages = [ pkgs.feh ];
    };
    xdg.configFile."mimeapps.list".force = true;

    stylix.targets = {
      hyprpaper.enable = true;
      firefox.profileNames = [
        "default"
        "chyron"
      ];
    };

    home.packages = with pkgs; [
      # de
      # hyprland installed via system, workaround to 'DRI driver not from this Mesa build' problem
      grim
      slurp
      wl-clipboard
      kmonad # keyboard remapping

      zathura # pdf viewer

      # dev
      dbeaver-bin

      stremio-linux-shell
    ];

    programs = {
      noctalia = {
        enable = true;
        settings = {
          # night light via wlr-gamma-control (replaces wlsunset)
          nightlight = {
            enabled = true;
            temperature_day = 6500;
            temperature_night = 4000;
          };
          # manual coordinates (Brno); also feeds weather and theme auto mode
          location = {
            auto_locate = false;
            latitude = 49.2;
            longitude = 16.6;
          };
        };
      };
      alacritty = {
        enable = true;
      };
    };
    services = {
      udiskie = {
        enable = true;
        automount = true;
        notify = true;
        settings = {
          program_options = {
            file_manager = "${pkgs.xdg-utils}/bin/xdg-open";
          };
        };
        tray = "always";
      };
      syncthing = {
        enable = false; # service is managed by syncthing module on system level
        tray = {
          enable = true;
          # TODO: drop once nixos-26.11 has syncthingtray-minimal cached again; Hydra build
          # failed (syncthingconnector tests, 2026-12-05) so it compiled from source.
          package = pkgs.unstable.syncthingtray-minimal;
        };
      };
    };

    # Hyprland runs without UWSM, so nothing activates graphical-session.target (which refuses
    # manual start) and kanshi/udiskie/syncthingtray never start. Started from hypr/autostart.lua.
    systemd.user.targets.hyprland-session = {
      Unit = {
        Description = "Hyprland compositor session";
        BindsTo = [ "graphical-session.target" ];
        Wants = [ "graphical-session-pre.target" ];
        After = [ "graphical-session-pre.target" ];
      };
    };

    # Workaround for Failed to restart syncthingtray.service: Unit tray.target not found.
    # - https://github.com/nix-community/home-manager/issues/2064
    systemd.user.targets.tray = {
      Unit = {
        Description = "Home Manager System Tray";
        Requires = [ "graphical-session-pre.target" ];
      };
    };
  };
}
