{ pkgs, ... }:

{
  imports = [ ./claude-remote.nix ];

  environment.systemPackages = with pkgs; [
    unstable.opencode
    unstable.claude-code
  ];
}
