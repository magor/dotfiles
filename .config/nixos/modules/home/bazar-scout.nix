{ pkgs, ... }:

# bazar-scout: crawl second-hand ads for every ~/doc/research/*/scout.yaml profile.
# Code + Claude skill: ~/doc/research/new-bike/bazar-scout (synced via Syncthing) (evaluation is on demand via the skill).
# Enable only on the ThinkPad (same node as backup-doc.nix; results get committed by the hourly KB backup).
#
#   systemctl --user list-timers | grep bazar-scout
#   systemctl --user start bazar-scout.service
#   journalctl --user -u bazar-scout.service -e

let
  repo = "path:/home/mirek/doc/research/new-bike/bazar-scout"; # path: – the KB is a git repo, don't restrict nix to committed files
  kb = "/home/mirek/doc";
in
{
  systemd.user.services.bazar-scout = {
    Unit = {
      Description = "bazar-scout: crawl marketplace ads for saved search profiles";
      After = [ "network-online.target" ];
    };
    Service = {
      Type = "oneshot";
      Nice = 10;
      TimeoutStartSec = "2h";
      ExecStart = "${pkgs.writeShellScript "bazar-scout-crawl" ''
        export PATH="${pkgs.nix}/bin:${pkgs.git}/bin:$PATH"
        set -u
        rc=0
        for profile in ${kb}/research/*/scout.yaml; do
          [ -e "$profile" ] || continue
          echo "== $profile"
          nix run "${repo}" -- crawl "$profile" || rc=1
          nix run "${repo}" -- prune "$profile" || true
        done
        exit $rc
      ''}";
    };
  };

  systemd.user.timers.bazar-scout = {
    Unit.Description = "Crawl bazaar search profiles twice a day";
    Timer = {
      OnCalendar = [
        "*-*-* 07:00"
        "*-*-* 18:00"
      ];
      RandomizedDelaySec = "30m";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
