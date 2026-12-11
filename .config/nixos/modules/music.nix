{
  config,
  lib,
  pkgs,
  musnix,
  ...
}:

let
  # services.pipewire.jack.enable is deprecated (global LD_LIBRARY_PATH), so JACK
  # apps get PipeWire's libjack per binary instead, the same way `pw-jack` does.
  # Without it they load libjack2 and look for a jackd that isn't running.
  withPwJack =
    pkg:
    pkgs.symlinkJoin {
      name = "${lib.getName pkg}-pw-jack-${lib.getVersion pkg}";
      # The join has only `out`, so fold the man pages in and drop outputsToInstall.
      paths = [ pkg ] ++ lib.optional (pkg ? man) pkg.man;
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        for f in $out/bin/*; do
          wrapProgram "$f" --prefix LD_LIBRARY_PATH : ${config.services.pipewire.package.jack}/lib
        done
      '';
      meta = removeAttrs pkg.meta [ "outputsToInstall" ];
    };
in
{
  imports = [
    musnix.nixosModules.musnix
  ];

  musnix.enable = true;

  services.pipewire.extraConfig.pipewire."92-low-latency" = {
    "context.properties" = {
      #"default.clock.rate" = 48000; # default
      "default.clock.rate" = 44100; # fix rehearsal room drums jitter
      "default.clock.quantum" = 256;
      "default.clock.min-quantum" = 128;
      "default.clock.max-quantum" = 512;
    };
  };

  # UMC1820 reports a different iSerial on reconnect → Bitwig loses IO names.
  # Pin the serial so PipeWire node names (and Bitwig's mapping key) stay stable.
  # ID_ID matters most: PipeWire builds device.name from it, and 78-sound-card.rules
  # sets it from the original serial before this 99-local rule runs.
  # 3969025A = the ID that holds the named IO map in Bitwig prefs. See ~/doc/zkusebna/bitwig.md
  services.udev.extraRules = ''
    SUBSYSTEM=="sound", ATTRS{idVendor}=="1397", ATTRS{idProduct}=="0503", ENV{ID_SERIAL}="BEHRINGER_UMC1820_3969025A", ENV{ID_SERIAL_SHORT}="3969025A", ENV{ID_USB_SERIAL}="BEHRINGER_UMC1820_3969025A", ENV{ID_USB_SERIAL_SHORT}="3969025A", ENV{ID_ID}="usb-BEHRINGER_UMC1820_3969025A-00"
  '';

  environment.systemPackages =
    # Apps that talk to JACK themselves.
    map withPwJack (
      with pkgs;
      [
        unstable.bitwig-studio
        carla
        drumgizmo
        fluidsynth
        hydrogen
        qjackctl
        qsynth
        reaper
        sfizz
      ]
    )
    ++ (with pkgs; [
      crosspipe
      helm
      # Disabled: 0.2.3 fails to build with CMake 4.5 (invalid `source_group(<name> <dir> FILES ...)`).
      # Not needed for now; re-enable once fixed in nixpkgs.
      # neural-amp-modeler-lv2
      pavucontrol
      playerctl
      qpwgraph
      reaper-reapack-extension
      soundfont-fluid
      vital
      yabridge
      yabridgectl
    ]);
}
