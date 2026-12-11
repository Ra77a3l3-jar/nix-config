# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page and on
# https://search.nixos.org/options.
{ lib, pkgs, inputs, ... }:
let
  cachyos = inputs.cachyos-kernel;
  # Tools Epic's EAC installer expects on a FHS system (pkexec secure PATH,
  # and possibly absolute /usr/bin paths).
  eacFhsTools = pkgs.symlinkJoin {
    name = "eac-fhs-tools";
    paths = [
      pkgs.coreutils
      pkgs.systemd
      pkgs.findutils
      pkgs.gnugrep
      pkgs.gnused
      pkgs.gawk
      pkgs.sudo
      pkgs.util-linux
    ];
  };
  eacFhsToolNames = builtins.attrNames (builtins.readDir "${eacFhsTools}/bin");
in
{
  imports = [
    ./hardware-configuration.nix
    ../../nixos/core
    ../../nixos/core/drivers.nix # NVIDIA RTX 30: only this host, bobasek stays untouched
    ../../nixos/desktop
    ../../nixos/apps
    # CachyOS-signed EAC kernel + Epic EAC service modules (palantir only)
    cachyos.nixosModules.cachyos-eac
    cachyos.nixosModules.epic-eac
  ];

  # Provides pkgs.cachyosKernels: linux-cachyos-eac, the CachyOS-signed
  # systemd-boot and the official CachyOS EAC CA certificate.
  nixpkgs.overlays = [ cachyos.overlays.pinned ];

  # systemd-boot (enabled in nixos/core/boot.nix) replaces GRUB: EAC only
  # accepts a boot chain verified by the CachyOS EAC CA, i.e. the signed
  # systemd-boot. Fedora on the other NVMe stays bootable as its own entry.
  # mkForce: the cachyos-eac module also sets this when enableBootloader is on.
  boot.loader.systemd-boot.enable = lib.mkForce true;
  # Note: Fedora is NOT a systemd-boot menu entry — its shim lives on the
  # other NVMe's ESP, which systemd-boot cannot chainload across disks.
  # Boot it from the firmware one-time boot menu (Boot0004/0005 "Fedora").

  # Use the CachyOS-signed systemd-boot for the normal entry too.
  # cachyos-eac.enable itself is only true in the specialisation below.
  cachyos-eac.enableBootloader = true;

  environment.systemPackages = with pkgs; [
    sbctl # Secure Boot key management; enrolls the CachyOS EAC CA
    efibootmgr
    cachyosKernels.cachyos-eac-signing-key # official CachyOS EAC CA certificate
  ];

  # Let `sbctl enroll-keys --custom` pick up the official CachyOS EAC CA.
  # Must be a real file (C, not a symlink): sbctl only reads regular files
  # from the custom dir. Never re-sign the EAC kernel/bootloader with
  # self-generated keys.
  systemd.tmpfiles.rules =
    [
      "C /var/lib/sbctl/keys/custom/db/cachyos-eac-ca.der - - - - ${pkgs.cachyosKernels.cachyos-eac-signing-key}/cachyos-eac-ca.der"
    ]
    # Epic's EAC service installer (EasyAntiCheat_EOS_Setup) runs via pkexec
    # with a secure PATH (/usr/local/bin:/usr/bin:...), but on NixOS /usr/bin
    # only has `env`. Without systemctl/coreutils there it exits with code 2
    # ("service installation failed"). Link the tools into every standard
    # FHS bin dir (it may use absolute /bin/... paths too).
    ++ pkgs.lib.concatMap
      (dir: map (tool: "L+ ${dir}/${tool} - - - - ${eacFhsTools}/bin/${tool}") eacFhsToolNames)
      [ "/bin" "/sbin" "/usr/bin" "/usr/sbin" "/usr/local/bin" "/usr/local/sbin" ]
    # setuid pkexec wrapper, in case the installer calls it by absolute path
    ++ map
      (dir: "L+ ${dir}/pkexec - - - - /run/wrappers/bin/pkexec")
      [ "/bin" "/usr/bin" "/usr/local/bin" ];

  # Second boot entry "NixOS (eac)": CachyOS-signed EAC kernel with the
  # lockdown kernel params, the matching signed NVIDIA module and the Epic
  # EAC service. The default entry keeps linuxPackages_latest.
  # Activate the full chain with scripts/setup-eac-palantir.sh.
  specialisation.eac.configuration = {
    cachyos-eac.enable = true;
    services.epic-eac.enable = true;

    hardware.nvidia.open = lib.mkForce false;
  };

  # Secure Boot stays on for both entries, so every rebuild drops a new
  # (unsigned) normal kernel into the ESP. Sign it with our own sbctl key
  # right after activation (the bootloader is installed before activation
  # scripts run). The EAC entry (lockdown=integrity in its options) is skipped:
  # that kernel is signed by CachyOS and must never be re-signed by us.
  system.activationScripts.sbctlSignNormalKernels = ''
    # Activation scripts run with a minimal PATH: use absolute store paths.
    if [[ -f /var/lib/sbctl/keys/db/db.key ]]; then
      esp="$(${pkgs.systemd}/bin/bootctl --print-esp-path 2>/dev/null || echo /boot)"
      while IFS= read -r entry; do
        ${pkgs.gnugrep}/bin/grep -q 'lockdown=integrity' "$entry" && continue
        linux="$(${pkgs.gawk}/bin/awk '/^linux[[:space:]]/{print $2}' "$entry")"
        if [[ -n "$linux" && -f "$esp$linux" ]]; then
          ${pkgs.sbctl}/bin/sbctl sign -s "$esp$linux" || true
        fi
      done < <(${pkgs.findutils}/bin/find "$esp/loader/entries" -name '*.conf' 2>/dev/null)
    fi
  '';

  # polkit's pkexec helper complains (and may refuse) when the user's shell
  # is not in /etc/shells; raffaele's shell is the nix nushell.
  environment.etc."shells".text = ''
    /run/current-system/sw/bin/nu
    /bin/sh
  '';

  networking.hostName = "palantir";

  system.stateVersion = "26.11";
}
