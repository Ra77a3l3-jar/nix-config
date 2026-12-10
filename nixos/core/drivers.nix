{ lib, ... }:

{
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    open = true; # RTX 30 (Ampere) = Turing or newer → open module
    modesetting.enable = true;
    powerManagement.enable = true;
    nvidiaSettings = true;
    # package: leave unset, the EAC module picks the matching version
  };

  hardware.graphics = {
    enable = lib.mkDefault true;
    enable32Bit = lib.mkDefault true; # needed for 32-bit games via Proton
  };
}
