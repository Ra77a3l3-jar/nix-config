#!/usr/bin/env bash
# setup-eac-palantir.sh — activate the CachyOS-signed EAC boot chain on palantir (NixOS).
#
# Follows the official guides:
#   https://wiki.cachyos.org/configuration/easy_anti_cheat/  (systemd-boot path)
#   https://github.com/xddxdd/nix-cachyos-kernel/blob/master/docs/eac.md
#
# The EAC kernel (linux-cachyos-eac) and systemd-boot are signed by the official
# CachyOS EAC CA. This script NEVER generates keys for them and never re-signs
# them: it only adds the official CachyOS EAC CA certificate to the Secure Boot
# db, next to your own sbctl keys. Your normal kernel is signed with your own key.
#
# Safe to re-run: every step checks what is already done.
# Run on palantir:  sudo ./scripts/setup-eac-palantir.sh

set -euo pipefail

# The repo this script lives in (scripts/..), immune to sudo changing $HOME.
REPO="${NIX_CONFIG_REPO:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
ESP="$(bootctl --print-esp-path 2>/dev/null || echo /boot)"

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\n\033[1;33m!! %s\033[0m\n' "$*"; }
die()  { printf '\n\033[1;31m✗ %s\033[0m\n' "$*" >&2; exit 1; }
ask()  { read -r -p "$* [y/N] " ans; [[ "$ans" =~ ^[Yy]$ ]]; }

# ---------------------------------------------------------------- preflight
log "Preflight checks"
[[ $EUID -eq 0 ]] || die "run as root: sudo $0"
[[ "$(hostname)" == "palantir" ]] || die "this script is for the palantir host"
[[ -d /sys/firmware/efi ]] || die "not booted in UEFI mode"
[[ -d /sys/class/tpm/tpm0 ]] || warn "no TPM 2.0 found — EAC requires it"
if ! grep -qE 'intel_iommu=on|amd_iommu=on|iommu=pt' /proc/cmdline && [[ ! -d /sys/class/iommu ]]; then
  warn "IOMMU not detected — enable VT-d/AMD-Vi in the firmware"
fi
command -v sbctl >/dev/null || warn "sbctl not installed yet — the rebuild in step 1 will add it"
log "Preflight OK (ESP at $ESP)"

# ------------------------------------------------- 1. apply the NixOS config
log "Step 1: apply the palantir config (signed systemd-boot + 'NixOS (eac)' entry)"
if ask "Rebuild the palantir config now?"; then
  # When booted into the eac specialisation, a plain `nixos-rebuild switch` on
  # the flake would activate the BASE config and drop programs.nix-ld (set
  # only in the specialisation), breaking Epic's installer. Switch the
  # specialisation instead.
  if grep -q 'lockdown=integrity' /proc/cmdline \
     && [[ -x /run/booted-system/specialisation/eac/bin/switch-to-configuration ]]; then
    echo "booted into the eac specialisation: switching that config"
    /run/booted-system/specialisation/eac/bin/switch-to-configuration switch
  else
    nixos-rebuild switch --flake "$REPO#palantir"
  fi
else
  die "apply the config first (nixos-rebuild switch --flake $REPO#palantir), then re-run this script"
fi
command -v sbctl >/dev/null || die "sbctl still missing after rebuild — is the palantir config applied?"

# ------------------------------------- 2. CachyOS EAC CA for sbctl --custom
log "Step 2: install the official CachyOS EAC CA into sbctl's custom key dir"
CA_DIR=/var/lib/sbctl/keys/custom/db
CA_DER="$CA_DIR/cachyos-eac-ca.der"
mkdir -p "$CA_DIR"
# sbctl only reads REGULAR files from the custom dir — never leave a symlink
# here (the tmpfiles rule used to create one). -L dereferences the source.
if [[ ! -f $CA_DER || -L $CA_DER ]]; then
  src="$(find /nix/store -maxdepth 4 -path '*cachyos-eac-signing-key*/cachyos-eac-ca.der' 2>/dev/null | head -1)"
  [[ -n "$src" ]] || src=/run/current-system/sw/cachyos-eac-ca.der
  rm -f "$CA_DER"
  cp -L "$src" "$CA_DER" # -L: dereference, sbctl needs a regular file
  chmod 644 "$CA_DER"
fi
echo "installed: $CA_DER"
openssl x509 -inform DER -in "$CA_DER" -noout -subject 2>/dev/null || true

# ------------------------------------------------------- 3. enroll the keys
log "Step 3: enroll Secure Boot keys (CachyOS EAC CA goes into db)"
status="$(sbctl status 2>/dev/null || true)"
echo "$status"
if echo "$status" | grep -q 'Setup Mode:.*Enabled'; then
  # Fresh setup: create our own keys once, enroll them + Microsoft + firmware
  # built-ins + the CachyOS EAC CA (--custom reads /var/lib/sbctl/keys/custom).
  [[ -f /var/lib/sbctl/keys/db/db.key ]] || sbctl create-keys
  if ! sbctl enroll-keys --microsoft --firmware-builtin --custom; then
    warn "firmware-builtin enrollment failed, retrying without it (some ASUS/Gigabyte boards)"
    sbctl enroll-keys --microsoft --custom
  fi
elif [[ -f /var/lib/sbctl/keys/KEK/KEK.key ]]; then
  # sbctl keys already exist (Secure Boot on or off): just append the
  # CachyOS EAC CA to db, signed by our KEK. Run only once — sbctl does
  # not deduplicate db entries.
  if sbctl list-enrolled-keys 2>/dev/null | grep -qi 'CachyOS EAC CA'; then
    echo "CachyOS EAC CA already enrolled, skipping (appending twice wastes firmware space)"
  else
    sbctl enroll-keys --append --partial db --custom --ignore-immutable
  fi
else
  warn "Firmware is not in Setup Mode and no sbctl keys exist."
  echo "Reboot into the firmware setup, enable Setup Mode (keep Secure Boot OFF for now):"
  echo "  systemctl reboot --firmware-setup"
  echo "Then re-run this script."
  exit 0
fi
sbctl list-enrolled-keys | grep -i -A2 'db' | head -10
echo "$status" >/dev/null
sbctl list-enrolled-keys 2>/dev/null | grep -qi 'CachyOS EAC CA' \
  || die "CachyOS EAC CA is not in the db — check 'sbctl list-enrolled-keys'"
log "CachyOS EAC CA enrolled in db"

# ------------------------------------------- 4. install the signed bootloader
log "Step 4: (re)install the CachyOS-signed systemd-boot on the ESP"
bootctl install

# Make systemd-boot the first boot entry — an old GRUB entry ("NixOS-boot")
# often stays at the top of BootOrder and would keep booting GRUB.
sb_entry="$(efibootmgr | sed -n 's/^Boot\([0-9A-F]\{4\}\)\* Linux Boot Manager.*/\1/p' | head -1)"
if [[ -n "$sb_entry" ]]; then
  order="$(efibootmgr | sed -n 's/^BootOrder: //p')"
  rest="$(echo "$order" | tr ',' '\n' | grep -v "^$sb_entry$" | paste -sd,)"
  efibootmgr --bootorder "$sb_entry,$rest" && echo "BootOrder now starts with $sb_entry (Linux Boot Manager)"
fi

# Keep sbctl from ever re-signing the CachyOS-signed files with your own key.
for f in $(sbctl list-files 2>/dev/null | awk '{print $2}' | grep -iE 'cachyos-eac|systemd-bootx64\.efi|BOOTX64\.EFI' || true); do
  warn "removing $f from sbctl's database so it is not re-signed with your key"
  sbctl remove-file "$f" || true
done

# --------------------------------- 5. sign the NORMAL kernels with your key
log "Step 5: sign the normal boot entries with your own sbctl key (never the EAC one)"
signed=0
while IFS= read -r entry; do
  # The EAC specialisation entry carries the lockdown params — skip it, it is
  # already signed by CachyOS.
  grep -q 'lockdown=integrity' "$entry" && { echo "skip (EAC): $entry"; continue; }
  linux="$(awk '/^linux[[:space:]]/{print $2}' "$entry")"
  [[ -n "$linux" && -f "$ESP$linux" ]] || continue
  sbctl sign -s "$ESP$linux" && signed=$((signed + 1))
done < <(find "$ESP/loader/entries" -name '*.conf' 2>/dev/null)
echo "signed $signed normal kernel image(s)"

# --------------------------------------------------------- 6. verify setup
log "Step 6: verify the CachyOS signatures"
CA_CRT="$(dirname "$CA_DER")/cachyos-eac-ca.crt"
[[ -f "$CA_CRT" ]] || CA_CRT="$(find /nix/store -maxdepth 4 -path '*cachyos-eac-signing-key*/cachyos-eac-ca.crt' 2>/dev/null | head -1)"
for f in "$ESP/EFI/systemd/systemd-bootx64.efi" "$ESP/EFI/BOOT/BOOTX64.EFI"; do
  [[ -f "$f" ]] || continue
  echo "--- $f"
  if command -v sbverify >/dev/null && [[ -n "${CA_CRT:-}" && -f "$CA_CRT" ]]; then
    sbverify --list "$f" 2>/dev/null | tail -3
    sbverify --cert "$CA_CRT" "$f" 2>/dev/null | tail -1
  else
    # nixpkgs' sbctl does not ship sbverify: compare against the pristine
    # CachyOS-signed binary from the signed systemd package instead.
    src="$(dirname "$(readlink -f "$(command -v bootctl)")")/../lib/systemd/boot/efi/systemd-bootx64.efi"
    h1="$(sha256sum "$f" | cut -d' ' -f1)"
    h2="$(sha256sum "$src" 2>/dev/null | cut -d' ' -f1)"
    if [[ -n "$h2" && "$h1" == "$h2" ]]; then
      echo "OK: identical to the CachyOS-signed systemd-boot package file"
    else
      warn "hash mismatch (or source missing): $f vs $src"
    fi
  fi
done
warn "Each CachyOS-signed file must show exactly ONE signature, issued by 'CachyOS EAC CA'."
warn "Never run 'sbctl sign'/'sbctl-batch-sign' on them — that breaks EAC."

# ------------------------------------------------- 7. enable Secure Boot
log "Step 7: make sure Secure Boot is enabled in the firmware"
if sbctl status 2>/dev/null | grep -q 'Secure Boot:.*Enabled'; then
  echo "Secure Boot already enabled"
else
  warn "Have your BitLocker recovery key / LUKS passphrase at hand — changing"
  warn "Secure Boot keys changes the TPM measurements."
  echo "Reboot into firmware setup and enable Secure Boot:"
  echo "  systemctl reboot --firmware-setup"
fi

# ------------------------------------------------------- 8. boot the EAC entry
log "Step 8: boot the EAC entry once to test"
echo "systemd-boot entries:"
bootctl list --no-pager 2>/dev/null || true
eac_entry="$(bootctl list --json=short 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); print(next((e["id"] for e in d.get("entries",[]) if "(eac)" in e.get("title","")), ""))' 2>/dev/null || true)"
if [[ -n "$eac_entry" ]] && ask "Reboot into the EAC entry '$eac_entry' now?"; then
  systemctl reboot --boot-loader-entry="$eac_entry"
else
  echo "Pick the 'NixOS (eac)' entry in the systemd-boot menu when you want to play."
  echo "The default entry keeps booting the normal latest kernel."
fi

log "Done. In the EAC boot, start Fortnite via the Epic Games Launcher once and"
log "approve the EAC prompt (check: systemctl status easyanticheat_eos.socket)."
