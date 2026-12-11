{ config, pkgs, ... }:

# kb-tasks: scheduled shell + Claude tasks defined as markdown notes in the KB (`~/doc/**/tasks/*.md`).
# Code: ~/dev/kb-tasks (README there describes the task format). Adding a task = writing a note, no rebuild.
# The code runs straight from the working tree: edits apply on the next tick, no rebuild. Only a new Python
# dependency needs a rebuild (add it to `python` below and to pyproject.toml).
# Enable only on the ThinkPad (same node as backup-doc.nix; results get committed by the hourly KB backup).
#
#   kb-tasks list                       # tasks, last/next run
#   kb-tasks run research/new-bike/tasks/scout
#   systemctl --user list-timers | grep kb-tasks
#   journalctl --user -u kb-tasks.service -e

let
  # a string, not a Nix path: not copied to the store, read live at run time
  src = "${config.home.homeDirectory}/dev/kb-tasks";
  python = pkgs.python3.withPackages (ps: [ ps.pyyaml ]);
  kb-tasks = pkgs.writeShellScriptBin "kb-tasks" ''
    export PYTHONPATH=${src}''${PYTHONPATH:+:$PYTHONPATH}
    exec ${python}/bin/python -m kb_tasks "$@"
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
      # after resume the network is often still down: wait up to 2 min, otherwise skip the tick (no failure)
      ExecStart = "${kb-tasks}/bin/kb-tasks tick --wait-online 120";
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
