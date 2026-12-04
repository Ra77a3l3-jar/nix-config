{ inputs, pkgs, ... }:

let
  hyprPackages = inputs.hyprnix.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages = [
    hyprPackages.default
    hyprPackages.xdg-desktop-portal-hyprland
    hyprPackages.hyprland-guiutils
  ];

  # Run the Hyprland portal backend as a user service; it does not start on its own on Fedora
  systemd.user.services.xdg-desktop-portal-hyprland = {
    Unit.Description = "Hyprland backend for xdg-desktop-portal";
    Install.WantedBy = [ "graphical-session.target" ];
    Service = {
      ExecStart = "${hyprPackages.xdg-desktop-portal-hyprland}/libexec/xdg-desktop-portal-hyprland";
      Restart = "on-failure";
    };
  };

  # GTK backend serves ScreenCast works on Hyprland con wlr screencopy
  xdg.configFile."xdg-desktop-portal/hyprland-portals.conf".text = ''
    [preferred]
    default=gtk;hyprland
    org.freedesktop.impl.portal.ScreenCast=gtk;hyprland
  '';
}
