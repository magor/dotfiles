{
  pkgs,
  ...
}:

{
  users.users.mirek.extraGroups = [ "audio" ];

  services.pipewire = {
    enable = true;
    alsa = {
      enable = true;
      support32Bit = true;
    };
    pulse.enable = true;
    # jack.enable is deprecated (sets a global LD_LIBRARY_PATH). JACK apps in
    # modules/music.nix are wrapped with PipeWire's libjack instead.
  };

  # sound/pipewire: rtkit is optional but recommended
  security.rtkit.enable = true;

  environment.systemPackages = with pkgs; [
    spotify
    vlc
  ];
}
