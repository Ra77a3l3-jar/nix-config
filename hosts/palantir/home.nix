{
  pkgs,
  zen-browser,
  helium,
  system,
  ...
}:

{
  imports = [
    ../../home/core/default.nix
    ../../home/desktop/default.nix
    ../../home/apps/default.nix
    ../../home/terminal/default.nix
    ../../home/shell/default.nix
    ../../home/editor/default.nix
    ../../home/tools/default.nix
    ../../home/dev/default.nix
    ../../home/games/default.nix
  ];

  home.username = "raffaele";
  home.homeDirectory = "/home/raffaele";
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;

  home.shellAliases = {
    hms = "sudo nixos-rebuild switch --flake ~/.config/nix-config#palantir";
    hmb = "sudo nixos-rebuild build --flake ~/.config/nix-config#palantir";
    nrs = "sudo nixos-rebuild switch --flake ~/.config/nix-config#palantir";
    nrb = "sudo nixos-rebuild build --flake ~/.config/nix-config#palantir";
    nrt = "sudo nixos-rebuild test --flake ~/.config/nix-config#palantir";
    nrd = "sudo nixos-rebuild dry-activate --flake ~/.config/nix-config#palantir";
  };

  home.packages =
    (with pkgs; [
      curl
      wget
      man
      man-pages
      # nh
      btop
      gnomeExtensions.blur-my-shell
      gnomeExtensions.keep-pinned-apps-in-appgrid
    ])
    ++ [
      zen-browser.packages.${system}.default
      helium.packages.${system}.default
    ];

  dconf.settings."org/gnome/shell".enabled-extensions = [
    "blur-my-shell@aunetx"
    "pinned-apps-in-appgrid@brunosilva.io"
  ];
}
