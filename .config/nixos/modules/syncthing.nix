{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.syncthing.gate;
  clusterCfg = config.services.syncthing.cluster;
  self = config.networking.hostName;
  home = config.users.users.mirek.home;

  # Every device in the cluster. Device IDs are public-key hashes, not secrets.
  allDevices = {
    gajdos.id = "HKTNOPT-YWVD75I-2RCBHTL-HHHS5FR-7OZNQUJ-ZRZJD2Q-66AJ633-UAQP6AN";
    shathak.id = "YPHNXGF-F5TMVFX-77NFEY6-27KLT5B-5I45UDD-KH62IMR-OFQG2ZC-GMHW5QW";
    nixodeos.id = "O3NAEZY-VZ6DW6Q-AU2SAYC-UN7U3ZM-CVL2ALA-W2WJ4SV-XNLXPV5-7RZNGAC";
    thinkpad.id = "ZPSYR7E-P7CHBN3-CAHWPD4-GTWVPMO-XBK2QZI-TYZZ3WF-XPONK4F-V7YXLAT";
    homes.id = "Q2WFASJ-WHLHAIU-UBZXDIN-FE3CQQK-EKI3ZAO-6VNR3IG-UFSTPWY-X3EY7Q4";
  };

  # Every folder a desktop host may sync. `peers` lists the devices that share it.
  # Keep the IDs: a changed ID makes syncthing treat it as a brand new folder.
  # nixodeos is managed through its web GUI, so its side of each folder lives there.
  desktops = [
    "gajdos"
    "shathak"
    "thinkpad"
  ];
  allFolders = {
    doc = {
      id = "ypk6z-ngiwu";
      path = "${home}/doc";
      peers = desktops ++ [
        "nixodeos"
        "homes"
      ];
      # .stignore is not synced; syncthing-init writes it on every host from here.
      ignorePatterns = [
        "/.git"
        "ftp-service/data/etc/pureftpd.passwd"
        "ftp-service/data/etc/pureftpd.pdb"
        ".direnv"
      ];
    };
    dl = {
      id = "ammqs-tyqph";
      path = "${home}/dl";
      peers = desktops ++ [ "nixodeos" ];
    };
    config = {
      id = "brtsi-mr4wn";
      path = "${home}/sync/config";
      peers = desktops ++ [ "nixodeos" ];
    };
    pics = {
      id = "vwpir-ukxks";
      path = "${home}/sync/pics";
      peers = desktops ++ [ "nixodeos" ];
    };
    ebooks = {
      id = "prv9s-t1ayy";
      path = "${home}/media/ebooks";
      peers = desktops ++ [ "nixodeos" ];
    };
    plugins = {
      id = "gwuxa-g7h23";
      path = "${home}/sync/plugins";
      peers = [
        "thinkpad"
        "nixodeos"
      ];
    };
    # ~/media/music/whipped-like-cream is a symlink to this folder.
    whipped-like-cream-mira = {
      id = "whipped-like-cream-mira";
      path = "${home}/sync/whipped-like-cream-mira";
      type = "sendonly";
      peers = [
        "thinkpad"
        "nixodeos"
      ];
    };
    whipped-like-cream-vinc = {
      id = "zbxqk-finar";
      path = "${home}/sync/whipped-like-cream-vinc";
      type = "receiveonly";
      peers = [
        "thinkpad"
        "nixodeos"
      ];
    };
  };

  enabledFolders = lib.getAttrs clusterCfg.folders allFolders;
  # Peers that share at least one of this host's folders, plus the host itself.
  usedDevices = lib.unique ([ self ] ++ lib.concatMap (f: f.peers) (lib.attrValues enabledFolders));

  # Exit 0 when syncthing may run: on AC and not on a metered link (phone hotspot).
  check = pkgs.writeShellApplication {
    name = "syncthing-gate-check";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      networkmanager
    ];
    text = ''
      on_ac=1
      if [ -r /sys/class/power_supply/AC/online ]; then
        on_ac=$(cat /sys/class/power_supply/AC/online)
      fi

      metered=0
      # "yes" or "yes (guessed)" on any device; Android hotspots usually advertise this.
      if nmcli -t -f GENERAL.METERED dev show 2>/dev/null | grep -q '^GENERAL.METERED:yes'; then
        metered=1
      fi
      always_metered=(${lib.escapeShellArgs cfg.meteredConnections})
      while IFS= read -r name; do
        for m in "''${always_metered[@]}"; do
          [ "$name" = "$m" ] && metered=1
        done
      done < <(nmcli -t -f NAME con show --active 2>/dev/null)

      echo "on_ac=$on_ac metered=$metered"
      [ "$on_ac" = 1 ] && [ "$metered" = 0 ]
    '';
  };

  # Start or stop syncthing to match the current power/network state.
  gate = pkgs.writeShellApplication {
    name = "syncthing-gate";
    runtimeInputs = [
      check
      pkgs.systemd
    ];
    text = ''
      if syncthing-gate-check; then
        echo "starting syncthing"
        # syncthing-init pushes the declarative settings once the API is up.
        systemctl start syncthing.service syncthing-init.service
      else
        echo "stopping syncthing"
        systemctl stop syncthing.service
      fi
    '';
  };
in
{
  options.services.syncthing.cluster.folders = lib.mkOption {
    type = lib.types.listOf (lib.types.enum (lib.attrNames allFolders));
    default = [
      "doc"
      "dl"
      "config"
      "pics"
      "ebooks"
    ];
    description = "Folders from the cluster catalog in modules/syncthing.nix that this host syncs.";
  };

  options.services.syncthing.gate = {
    enable = lib.mkEnableOption "stopping syncthing on battery or metered connections";
    meteredConnections = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "NetworkManager connection names always treated as metered.";
    };
  };

  config = lib.mkMerge [
    {
      services.syncthing = {
        enable = true;
        openDefaultPorts = true;
        user = "mirek";
        dataDir = "/home/mirek/sync";

        # Applied by syncthing-init.service over the REST API. Devices and folders
        # added in the web GUI are deleted on the next run (override* default to true).
        settings = {
          # Introducers would keep re-adding devices that override then deletes.
          devices = lib.mapAttrs (_: d: d // { introducer = false; }) (lib.getAttrs usedDevices allDevices);
          folders = lib.mapAttrs (
            name: f:
            removeAttrs f [ "peers" ]
            // {
              label = name;
              devices = lib.remove self f.peers;
            }
          ) enabledFolders;
          options = {
            urAccepted = -1; # usage reporting declined
            # Peer addresses are "dynamic"; without these no host can find another.
            globalAnnounceEnabled = true;
            localAnnounceEnabled = true;
            relaysEnabled = true;
          };
        };
      };

      # https://wiki.nixos.org/wiki/Syncthing#Disable_default_sync_folder
      systemd.services.syncthing.environment.STNODEFAULTFOLDER = "true"; # Don't create default ~/Sync folder

      # ~/doc/.stignore used to be a home-manager symlink into the read-only store.
      # Let home-manager drop it before syncthing-init writes the real file.
      systemd.services.syncthing-init.after = [ "home-manager-mirek.service" ];
    }

    (lib.mkIf cfg.enable {
      # Skip (rather than fail) any start on battery or metered link: boot, switch, manual start.
      systemd.services.syncthing.serviceConfig.ExecCondition = lib.getExe check;
      # Without the daemon, syncthing-init waits for the API forever and hangs the switch.
      systemd.services.syncthing-init.serviceConfig.ExecCondition = lib.getExe check;

      systemd.services.syncthing-gate = {
        description = "Stop syncthing on battery or metered network";
        after = [
          "syncthing.service"
          "NetworkManager.service"
        ];
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe gate;
        };
      };

      # Re-evaluate on AC plug/unplug.
      services.udev.extraRules = ''
        SUBSYSTEM=="power_supply", KERNEL=="AC", ACTION=="change", RUN+="${pkgs.systemd}/bin/systemctl start --no-block syncthing-gate.service"
      '';

      # Re-evaluate whenever a connection goes up or down.
      networking.networkmanager.dispatcherScripts = [
        {
          type = "basic";
          source = pkgs.writeText "syncthing-gate-dispatcher" ''
            case "$2" in
              up|down|connectivity-change)
                ${pkgs.systemd}/bin/systemctl start --no-block syncthing-gate.service ;;
            esac
          '';
        }
      ];
    })
  ];
}
