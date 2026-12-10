{ lib, pkgs, ... }:
{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # mkDefault so hosts can override it (palantir's EAC specialisation sets
  # the CachyOS-signed kernel inside the specialisation only).
  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
}
