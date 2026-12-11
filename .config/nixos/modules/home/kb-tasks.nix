{ pkgs, ... }:

# kb-tasks: scheduled shell + Claude tasks defined as markdown notes in the KB (`~/doc/**/tasks/*.md`).
# Code: ~/dev/kb-tasks (README there describes the task format). Adding a task = writing a note, no rebuild.
# Enable only on the ThinkPad (same node as backup-doc.nix; results get committed by the hourly KB backup).
#
#   kb-tasks list                       # tasks, last/next run
#   kb-tasks run research/new-bike/tasks/scout
#   systemctl --user list-timers | grep kb-tasks
#   journalctl --user -u kb-tasks.service -e

let
  repo = "path:/home/mirek/dev/kb-tasks"; # path: – run the working tree, not only committed files
  kb-tasks = pkgs.writeShellScriptBin "kb-tasks" ''
    exec ${pkgs.nix}/bin/nix run "${repo}" -- "$@"
  '';
  # tasks run shell (`pre`, `when`) and `claude`; give them a sane PATH
  runtimePath = pkgs.lib.makeBinPath (
    with pkgs;
    [
      kb-tasks
      nix
      git
      jq
      curl
      coreutils
      bash
      gnugrep
      gnused
      findutils
      systemd # systemd-analyze
      libnotify # notify-send
    ]
  );
in
{
  home.packages = [ kb-tasks ];

  systemd.user.services.kb-tasks = {
    Unit = {
      Description = "kb-tasks: run due tasks from ~/doc/**/tasks/*.md";
      After = [ "network-online.target" ];
    };
    Service = {
      Type = "oneshot";
      Nice = 10;
      TimeoutStartSec = "6h"; # tasks run sequentially, each has its own timeout
      # claude comes from the system profile (modules/ai.nix)
      Environment = [ "PATH=${runtimePath}:/etc/profiles/per-user/mirek/bin:/run/current-system/sw/bin" ];
      ExecStart = "${kb-tasks}/bin/kb-tasks tick";
    };
  };

  systemd.user.timers.kb-tasks = {
    Unit.Description = "Check ~/doc tasks every 15 minutes";
    Timer = {
      OnCalendar = "*:0/15";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
