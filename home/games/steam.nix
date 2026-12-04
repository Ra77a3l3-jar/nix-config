{ config, pkgs, ... }:

let
  steam = pkgs.writeShellScriptBin "steam" ''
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
