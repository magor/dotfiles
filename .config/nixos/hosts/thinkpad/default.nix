{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
  ];

  services = {
    fprintd.enable = true; # fingerprint reader
    # Exits on start: "Thermald can't run on this platform" (Lenovo DYTC owns thermals).
    thermald.enable = lib.mkForce false;
    btrfs.autoScrub = {
      enable = true;
      fileSystems = [ "/" ];
    };
  };

  # Skip the fingerprint prompt when the lid is closed (docked, reader out of reach): a lid
  # check placed right before pam_fprintd jumps over it unless the lid is open.
  security.pam.services =
    let
      lidOpen = pkgs.writeShellScript "lid-open" ''
        exec ${pkgs.gnugrep}/bin/grep -qs open /proc/acpi/button/lid/*/state
      '';
    in
    lib.genAttrs [ "sudo" "su" "systemd-run0" "polkit-1" ] (name: {
      rules.auth.lid-open = {
        order = config.security.pam.services.${name}.rules.auth.fprintd.order - 10;
        control = "[success=ignore default=1]";
        modulePath = "${pkgs.linux-pam}/lib/security/pam_exec.so";
        args = [
          "quiet"
          "${lidOpen}"
        ];
      };
    })
    // {
      # Noctalia's lock screen checks the password against "login" and reads the fingerprint
      # itself over D-Bus; pam_fprintd here would grab the reader and stall the password
      # check for its 30 s timeout. (Its source claims to strip pam_fprintd but doesn't.)
      login.fprintAuth = false;
    };

  # Wake from suspend with the lid closed (power button sits under the lid): let the Logitech
  # Unifying receiver (mouse) signal remote wakeup. Only the device's own flag matters; the hubs
  # above it can stay disabled.
  # Keep the Intel Bluetooth adapter out of it: with wakeup enabled it woke the system seconds
  # after nearly every suspend (bluetoothd "wake event 0x1"), even with only the Corne keyboard
  # allowed to wake via WakeAllowed. Disable it explicitly, btusb may enable it by default.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="046d", ATTR{idProduct}=="c52b", TEST=="power/wakeup", ATTR{power/wakeup}="enabled"
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="8087", ATTR{idProduct}=="0033", TEST=="power/wakeup", ATTR{power/wakeup}="disabled"
  '';

  boot.loader.timeout = 3;

  # Pass TRIM through LUKS, otherwise fstrim.timer is a no-op.
  boot.initrd.luks.devices."luks-97ec0d64-8f62-4f0f-a24b-413f572311de" = {
    allowDiscards = true;
    bypassWorkqueues = true;
  };

  fileSystems."/".options = [
    "compress=zstd:1"
    "noatime"
  ];

  zramSwap.enable = true;

  # musnix forces "performance"; leave the governor to intel_pstate + tuned (EPP).
  powerManagement.cpuFreqGovernor = lib.mkForce null;

  # sched_ext: keep the compositor/input responsive under build load (EEVDF let
  # wakeups slip 12-15 ms). RT audio threads (FIFO) sit above sched_ext, unaffected.
  # flash won the A/B (2026-11-01) vs bpfland/lavd: tightest tail latency, same throughput.
  # "-I -1": flash defaults to a 32 us idle-resume QoS on every CPU, which blocks
  # C6/C8/C10 (170-230 us) and burns battery at idle.
  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_flash";
      default_mode = "Auto";
      scheds.scx_flash.auto_mode = [
        "-I"
        "-1"
      ];
    };
  };

  # After resume the EC leaves the MMIO package PL1 at 12 W while DYTC's MSR PL1 says
  # 64 W; the lower one wins and starves CPU + iGPU (GPU stuck at 100-200 MHz, laggy UI).
  # The EC rewrites it some seconds after resume (a one-shot resume hook lost the race),
  # so keep mirroring the firmware's own MSR limit into MMIO, logging each correction.
  systemd.services.rapl-mmio-sync = {
    description = "Keep MMIO RAPL PL1 in sync with MSR PL1";
    wantedBy = [ "multi-user.target" ];
    serviceConfig.Restart = "always";
    script = ''
      msr=/sys/class/powercap/intel-rapl:0/constraint_0_power_limit_uw
      mmio=/sys/class/powercap/intel-rapl-mmio:0/constraint_0_power_limit_uw
      while true; do
        want=$(< $msr) have=$(< $mmio)
        if [ "$want" != "$have" ]; then
          echo "MMIO PL1 $((have / 1000000)) W -> $((want / 1000000)) W"
          echo "$want" > $mmio
        fi
        sleep 5
      done
    '';
  };

  services.syncthing.cluster.folders = [
    "doc"
    "dl"
    "config"
    "pics"
    "ebooks"
    "plugins"
    "whipped-like-cream-mira"
    "whipped-like-cream-vinc"
  ];
  # Don't sync on battery or over the phone hotspot.
  services.syncthing.gate = {
    enable = true;
    meteredConnections = [ "mg phone" ];
  };

  # Cap charging at 80% to slow battery wear.
  systemd.tmpfiles.rules = [
    "w /sys/class/power_supply/BAT0/charge_control_end_threshold - - - - 80"
  ];

  networking = {
    hostName = "thinkpad";
  };

  users.users.mirek.extraGroups = [
    "video"
    "i2c"
  ];

  # External monitor brightness over DDC/CI: Noctalia drives it (brightness.enable_ddcutil in
  # modules/home/thinkpad.nix) and needs ddcutil on PATH plus /dev/i2c-* access.
  hardware.i2c.enable = true;
  environment.systemPackages = [ pkgs.ddcutil ];

  # Force the system to use the Intel Media Driver (iHD)
  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "iHD";
  };

  hardware.graphics.extraPackages = with pkgs; [
    vpl-gpu-rt # For newer QSV (Quick Sync Video) support
  ];

  # 0.55.x drops output disable requests (kanshi, wlr-randr, hyprctl keyword) — needed for
  # turning the panel off with the lid closed; fixed in 0.56 (hyprwm/Hyprland#14547).
  # Mesa stays on stable: nixpkgs' split mesa-libgbm loads the system driver fine.
  # TODO: drop once stable ships >= 0.56.
  programs.hyprland = {
    package = pkgs.unstable.hyprland;
    portalPackage = pkgs.unstable.xdg-desktop-portal-hyprland;
  };

  services.journald.settings.Journal.SystemMaxUse = "300M";

  # Do NOT change this value
  # unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "23.11"; # Did you read the comment?
}
