{pkgs, pkgs-unstable, ... }:

{

  home.packages = with pkgs; [
    # chromium
    libreoffice
    obs-studio
  ] ++ (with pkgs-unstable; [
    fluffychat
    keepassxc
    vesktop
  ]);
  
}
