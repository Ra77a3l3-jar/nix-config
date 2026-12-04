{ pkgs-unstable, ... }:

{
  imports = [
    ./steam.nix
  ];

  home.packages = with pkgs-unstable; [
    lutris
    heroic
    epic-games-launcher
  ];
}
