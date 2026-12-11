{
  config,
  lib,
  pkgs,
  ...
}:

# Always-on Claude Code Remote Control server: sessions in `directory` show up in claude.ai/code
# and the Claude mobile app. Runs as the user so it reuses ~/.claude (login, settings, trust).
#
# One-time setup on each host (no terminal to answer the trust prompt from the service):
#   cd ~/claude && claude      # log in if needed, accept "trust this folder", exit
#
#   systemctl status claude-remote
#   journalctl -u claude-remote -f

let
  cfg = config.services.claude-remote;
  home = config.users.users.${cfg.user}.home;
in
{
  options.services.claude-remote = {
    enable = lib.mkEnableOption "an always-on Claude Code Remote Control server";

    user = lib.mkOption {
      type = lib.types.str;
      default = "mirek";
      description = "User the server runs as; its ~/.claude holds the login.";
    };

    directory = lib.mkOption {
      type = lib.types.str;
      default = "${home}/claude";
      defaultText = lib.literalExpression ''"''${home}/claude"'';
      description = "Working directory for the sessions. Created if missing.";
    };

    name = lib.mkOption {
      type = lib.types.str;
      default = config.networking.hostName;
      defaultText = lib.literalExpression "config.networking.hostName";
      description = "Name of the pre-created session shown in claude.ai/code.";
    };

    permissionMode = lib.mkOption {
      type = lib.types.nullOr (
        lib.types.enum [
          "acceptEdits"
          "auto"
          "bypassPermissions"
          "default"
          "dontAsk"
          "plan"
        ]
      );
      default = null;
      description = "Permission mode for new sessions; null keeps Claude's default.";
    };

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.unstable.claude-code;
      defaultText = lib.literalExpression "pkgs.unstable.claude-code";
      description = "Claude Code package.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.tmpfiles.rules = [ "d ${cfg.directory} 0755 ${cfg.user} users -" ];

    systemd.services.claude-remote = {
      description = "Claude Code Remote Control in ${cfg.directory}";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];

      # Tools sessions run: the user's profile first, then the system one.
      path = [
        "/etc/profiles/per-user/${cfg.user}"
        "/run/current-system/sw"
      ];
      environment = {
        HOME = home;
        DISABLE_AUTOUPDATER = "1"; # the package comes from nix
      };

      serviceConfig = {
        User = cfg.user;
        WorkingDirectory = cfg.directory;
        ExecStart = lib.escapeShellArgs (
          [
            (lib.getExe cfg.package)
            "remote-control"
            "--name"
            cfg.name
          ]
          ++ lib.optionals (cfg.permissionMode != null) [
            "--permission-mode"
            cfg.permissionMode
          ]
        );
        Restart = "always";
        RestartSec = 30;
      };
    };
  };
}
