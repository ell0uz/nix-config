#!/usr/bin/env bash
set -euo pipefail

ACPI_CALL="/proc/acpi/call"
READ_CMD='\_SB.PCI0.AMW0.WMBC 0x00 0xE6 0x00'
WRITE_PREFIX='\_SB.PCI0.AMW0.WMBD 0x00 0xE6'

ensure_ready() {
  if [[ ! -w "$ACPI_CALL" && "$EUID" -ne 0 ]]; then
    exec /run/wrappers/bin/sudo "$0" "$@"
  fi

  if [[ ! -e "$ACPI_CALL" ]]; then
    @modprobe@ acpi_call 2>/dev/null || true
  fi

  if [[ ! -e "$ACPI_CALL" ]]; then
    @gum@ style --foreground 196 \
      "Error: $ACPI_CALL is not available." \
      "Enable 'hardware.aorus-mux.enable = true;' (or add 'acpi_call' to boot.extraModulePackages) in your NixOS config."
    exit 1
  fi
}

get_state() {
  echo "$READ_CMD" >"$ACPI_CALL"
  @tr@ -d '\000\n ' <"$ACPI_CALL"
}

get_active_pci() {
  if @lspci@ -d 8086: -s 00:02.0 2>/dev/null | @grep@ -q "VGA"; then
    echo "intel"
  else
    echo "nvidia"
  fi
}

apply_mode() {
  local target_hex="$1"
  local target_label="$2"
  local auto_reboot="${3:-ask}"

  local current
  current=$(get_state)

  if [[ "$current" == "0x0" && "$target_hex" == "0x00" ]] ||
    [[ "$current" == "0x1" && "$target_hex" == "0x01" ]]; then
    @gum@ style --foreground 214 "CMOS is already set to $target_label. No write needed."
    exit 0
  fi

  echo "$WRITE_PREFIX $target_hex" >"$ACPI_CALL"
  local verify
  verify=$(get_state)

  @gum@ style --foreground 82 "✔ CMOS updated to $target_label (verified: $verify)"

  if [[ "$auto_reboot" == "yes" ]]; then
    @systemctl@ reboot
  elif [[ "$auto_reboot" == "ask" ]]; then
    if @gum@ confirm "Reboot now to apply the hardware MUX switch?"; then
      @systemctl@ reboot
    else
      @gum@ style --foreground 214 "Remember to reboot (not full power-off) for the MUX change to take effect."
    fi
  fi
}

case "${1:-}" in
-h | --help)
  cat <<EOF
Usage: aorus-mux [COMMAND]

Commands:
  (no args)       Launch interactive gum TUI
  nvidia | dgpu   Switch hardware MUX to NVIDIA Graphics (dGPU-only)
  intel  | hybrid Switch hardware MUX to Intel Graphics (MSHybrid)
  status          Print current booted GPU & pending CMOS state
EOF
  exit 0
  ;;
status)
  ensure_ready "$@"
  cmos=$(get_state)
  booted=$(get_active_pci)
  echo "Booted GPU: $booted | CMOS (0x12): $cmos"
  exit 0
  ;;
nvidia | dgpu)
  ensure_ready "$@"
  apply_mode "0x01" "NVIDIA Graphics (dGPU-only)" "${2:-ask}"
  ;;
intel | hybrid)
  ensure_ready "$@"
  apply_mode "0x00" "Intel Graphics (MSHybrid)" "${2:-ask}"
  ;;
"")
  ensure_ready "$@"
  CURRENT=$(get_state)
  BOOTED=$(get_active_pci)

  case "$CURRENT" in
  0x0) CMOS_LABEL="Intel Graphics (MSHybrid)" ;;
  0x1) CMOS_LABEL="NVIDIA Graphics (dGPU-only)" ;;
  *) CMOS_LABEL="Unknown ($CURRENT)" ;;
  esac

  @gum@ style \
    --border rounded \
    --border-foreground 212 \
    --padding "0 2" \
    --margin "1 0" \
    "AORUS 15P KC — Hardware GPU MUX" \
    "Booted Routing : ${BOOTED^^}" \
    "Pending CMOS   : $CMOS_LABEL"

  CHOICE=$(@gum@ choose \
    --header "Select target GPU routing mode:" \
    "NVIDIA Graphics (dGPU-only)" \
    "Intel Graphics (MSHybrid)" \
    "Exit")

  case "$CHOICE" in
  "NVIDIA Graphics (dGPU-only)")
    apply_mode "0x01" "NVIDIA Graphics (dGPU-only)" "ask"
    ;;
  "Intel Graphics (MSHybrid)")
    apply_mode "0x00" "Intel Graphics (MSHybrid)" "ask"
    ;;
  *)
    exit 0
    ;;
  esac
  ;;
*)
  echo "Unknown command: $1 (try --help)" >&2
  exit 1
  ;;
esac
