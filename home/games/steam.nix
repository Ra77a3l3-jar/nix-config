{ config, pkgs, isNixOS, ... }:

let
  # On Fedora (legion) Steam is the distro package or the ~/.local/share
  # bootstrap; the wrapper drops the nix VK ICD so Proton uses Fedora's driver.
  # On NixOS use the nixpkgs steam package: its steam-run FHS wrapper provides
  # the 32-bit libs and picks up the system NVIDIA driver via /run/opengl-driver.
  steam =
    if isNixOS then
      pkgs.steam
    else
      pkgs.writeShellScriptBin "steam" ''
        unset VK_ICD_FILENAMES
        unset VK_DRIVER_FILES
        if [ -x /usr/bin/steam ]; then
          exec /usr/bin/steam "$@"
        fi
        exec "${config.home.homeDirectory}/.local/share/Steam/steam.sh" "$@"
      '';
in
{
  home.packages = [
    steam
  ];

  xdg.desktopEntries.steam = {
    name = "Steam";
    exec = "${steam}/bin/steam %U";
    icon = "steam";
    terminal = false;
    categories = [
      "Network"
      "FileTransfer"
      "Game"
    ];
    mimeType = [
      "x-scheme-handler/steam"
      "x-scheme-handler/steamlink"
    ];
    prefersNonDefaultGPU = true;
  };
}
