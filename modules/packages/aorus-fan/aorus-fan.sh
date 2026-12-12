#!/usr/bin/env bash
set -euo pipefail

SYSFS_DIR="/sys/devices/platform/aorus_laptop"
DEFAULTS_FILE="/etc/aorus-fan/defaults.env"
CONFIG_DIR="/etc/aorus-fan"
CONFIG_FILE="${CONFIG_DIR}/config.env"
STATE_DIR="/run/aorus-fan"
PREV_STATE_FILE="${STATE_DIR}/prev-state"

# Built-in fallback defaults (overridden by defaults.env then config.env)
HOTKEY_MODE=5
HOTKEY_CUSTOM_SPEED=229
QUIET_THERMAL_TARGET=1

load_config() {
  if [[ -f "$DEFAULTS_FILE" ]]; then
    # shellcheck source=/dev/null
    source "$DEFAULTS_FILE"
  fi
  if [[ -f "$CONFIG_FILE" ]]; then
    # shellcheck source=/dev/null
    source "$CONFIG_FILE"
  fi
}

save_config() {
  @mkdir@ -p "$CONFIG_DIR"
  @cat@ >"$CONFIG_FILE" <<EOF
HOTKEY_MODE=${HOTKEY_MODE}
HOTKEY_CUSTOM_SPEED=${HOTKEY_CUSTOM_SPEED}
QUIET_THERMAL_TARGET=${QUIET_THERMAL_TARGET}
EOF
}

ensure_root() {
  if [[ ! -w "${SYSFS_DIR}/fan_mode" && "$EUID" -ne 0 ]]; then
    exec /run/wrappers/bin/sudo "$0" "$@"
  fi
}

ensure_driver() {
  if [[ ! -d "$SYSFS_DIR" ]]; then
    @modprobe@ aorus-laptop 2>/dev/null || true
  fi

  if [[ ! -d "$SYSFS_DIR" ]]; then
    @gum@ style --foreground 196 \
      "Error: ${SYSFS_DIR} is not available." \
      "Enable 'hardware.aorus-fan.enable = true;' (and load the 'aorus-laptop' kernel module) in your NixOS config."
    exit 1
  fi
}

read_node() {
  local node="$1"
  local path="${SYSFS_DIR}/${node}"
  if [[ -r "$path" ]]; then
    @tr@ -d '\000\r\n' <"$path" 2>/dev/null || echo "N/A"
  else
    echo "N/A"
  fi
}

write_node() {
  local node="$1"
  local value="$2"
  local path="${SYSFS_DIR}/${node}"
  if [[ ! -w "$path" ]]; then
    @gum@ style --foreground 196 "Error: ${path} is not writable."
    exit 1
  fi
  printf '%s' "$value" >"$path"
}

find_hwmon_dir() {
  local d
  for d in /sys/class/hwmon/hwmon*; do
    if [[ -r "${d}/name" ]] && [[ "$(@tr@ -d '\000\r\n' <"${d}/name" 2>/dev/null || true)" == "aorus_laptop" ]]; then
      echo "$d"
      return 0
    fi
  done
  return 1
}

read_hwmon_node() {
  local dir="$1" node="$2"
  local path="${dir}/${node}"
  if [[ -r "$path" ]]; then
    @tr@ -d '\000\r\n' <"$path" 2>/dev/null || echo "N/A"
  else
    echo "N/A"
  fi
}

write_hwmon_node() {
  local dir="$1" node="$2" value="$3"
  local path="${dir}/${node}"
  if [[ ! -w "$path" ]]; then
    @gum@ style --foreground 196 "Error: ${path} is not writable."
    exit 1
  fi
  printf '%s' "$value" >"$path"
}

hwmon_enable_label() {
  case "$1" in
  0) echo "Full speed (100%)" ;;
  1) echo "Manual PWM" ;;
  2) echo "Auto BIOS curve" ;;
  *) echo "Unknown ($1)" ;;
  esac
}

format_temp_mc() {
  local raw="$1"
  if [[ "$raw" =~ ^-?[0-9]+$ ]]; then
    local abs="$raw"
    ((abs < 0)) && abs=$((-abs))
    printf '%d.%d°C' "$((raw / 1000))" "$((abs % 1000 / 100))"
  else
    echo "$raw"
  fi
}

mode_name() {
  case "$1" in
  0) echo "Normal" ;;
  1) echo "Silent" ;;
  2) echo "Gaming" ;;
  3) echo "Custom" ;;
  4) echo "Auto" ;;
  5) echo "Fixed" ;;
  *) echo "Unknown ($1)" ;;
  esac
}

parse_mode() {
  local raw="${1,,}"
  case "$raw" in
  0 | normal) echo "0" ;;
  1 | silent | quiet) echo "1" ;;
  2 | gaming) echo "2" ;;
  3 | custom) echo "3" ;;
  4 | auto) echo "4" ;;
  5 | fixed | max) echo "5" ;;
  *)
    echo "Invalid fan mode: $1 (expected 0-5 or normal|silent|gaming|custom|auto|fixed)" >&2
    exit 2
    ;;
  esac
}

validate_range() {
  local val="$1" min="$2" max="$3" label="$4"
  if [[ ! "$val" =~ ^[0-9]+$ ]] || ((val < min || val > max)); then
    echo "Invalid ${label}: ${val} (must be integer between ${min} and ${max})" >&2
    exit 2
  fi
}

set_thermal_target() {
  local val="$1"
  validate_range "$val" 0 1 "nv_thermal_target"
  if [[ -e "${SYSFS_DIR}/nv_thermal_target" ]]; then
    write_node "nv_thermal_target" "$val"
  fi
}

apply_fan_mode() {
  local target_mode="$1"
  local custom_speed="${2:-}"
  validate_range "$target_mode" 0 5 "fan_mode"

  write_node "fan_mode" "$target_mode"

  if [[ -n "$custom_speed" ]] && ((target_mode == 4 || target_mode == 5)); then
    validate_range "$custom_speed" 0 229 "fan_custom_speed"
    write_node "fan_custom_speed" "$custom_speed"
  fi

  # Quiet mode thermal policy: auto-enable nv_thermal_target in Silent (1), auto-disable outside Silent
  if [[ "${QUIET_THERMAL_TARGET}" == "1" ]]; then
    if ((target_mode == 1)); then
      set_thermal_target 1
    else
      set_thermal_target 0
    fi
  fi
}

toggle_hotkey_profile() {
  @mkdir@ -p "$STATE_DIR"

  if [[ -f "$PREV_STATE_FILE" ]]; then
    local PREV_MODE=0 PREV_CUSTOM_SPEED=114 PREV_THERMAL_TARGET=0
    # shellcheck source=/dev/null
    source "$PREV_STATE_FILE"
    write_node "fan_mode" "$PREV_MODE"
    if ((PREV_MODE == 4 || PREV_MODE == 5)); then
      write_node "fan_custom_speed" "$PREV_CUSTOM_SPEED"
    fi
    if [[ -e "${SYSFS_DIR}/nv_thermal_target" ]]; then
      write_node "nv_thermal_target" "$PREV_THERMAL_TARGET"
    fi
    @rm@ -f "$PREV_STATE_FILE"
    echo "Restored previous profile: $(mode_name "$PREV_MODE") (mode=${PREV_MODE}, nv_thermal_target=${PREV_THERMAL_TARGET})"
    return 0
  fi

  local cur_mode cur_speed cur_thermal
  cur_mode="$(read_node "fan_mode")"
  cur_speed="$(read_node "fan_custom_speed")"
  cur_thermal="$(read_node "nv_thermal_target")"
  [[ "$cur_mode" =~ ^[0-5]$ ]] || cur_mode=0
  [[ "$cur_speed" =~ ^[0-9]+$ ]] || cur_speed=114
  [[ "$cur_thermal" =~ ^[01]$ ]] || cur_thermal=0

  @cat@ >"$PREV_STATE_FILE" <<EOF
PREV_MODE=${cur_mode}
PREV_CUSTOM_SPEED=${cur_speed}
PREV_THERMAL_TARGET=${cur_thermal}
EOF

  apply_fan_mode "$HOTKEY_MODE" "$HOTKEY_CUSTOM_SPEED"
  echo "Hotkey active: switched to $(mode_name "$HOTKEY_MODE") (mode=${HOTKEY_MODE}, speed=${HOTKEY_CUSTOM_SPEED}); saved $(mode_name "$cur_mode")"
}

decode_light_sensor() {
  local raw="$1"
  local parts
  read -r -a parts <<<"$raw"
  if ((${#parts[@]} == 4)); then
    local low="${parts[1]}" med="${parts[2]}" high="${parts[3]}"
    local val=$(((high << 16) | (med << 8) | low))
    echo "${val} (4-byte: header=${parts[0]}, low=${low}, med=${med}, high=${high})"
  else
    echo "${raw}"
  fi
}

print_status() {
  local mode speed thermal pwm charge_mode charge_limit gpu_boost cycle s3 s4 power_on light
  mode="$(read_node "fan_mode")"
  speed="$(read_node "fan_custom_speed")"
  thermal="$(read_node "nv_thermal_target")"
  pwm="$(read_node "fan_pwm")"
  charge_mode="$(read_node "charge_mode")"
  charge_limit="$(read_node "charge_limit")"
  gpu_boost="$(read_node "gpu_boost")"
  cycle="$(read_node "battery_cycle")"
  s3="$(read_node "usb_charge_s3_toggle")"
  s4="$(read_node "usb_charge_s4_toggle")"
  power_on="$(read_node "power_on_time")"
  light="$(decode_light_sensor "$(read_node "light_sensor")")"

  local toggle_state="Inactive"
  if [[ -f "$PREV_STATE_FILE" ]]; then
    toggle_state="Active (saved previous state)"
  fi

  local hwmon_block="  HWMON Interface    : not found (/sys/class/hwmon/hwmonX)"
  local hwmon_dir=""
  if hwmon_dir="$(find_hwmon_dir)"; then
    local p1 p1e f1 p2 p2e f2 t1 t2 t3
    p1="$(read_hwmon_node "$hwmon_dir" "pwm1")"
    p1e="$(read_hwmon_node "$hwmon_dir" "pwm1_enable")"
    f1="$(read_hwmon_node "$hwmon_dir" "fan1_input")"
    p2="$(read_hwmon_node "$hwmon_dir" "pwm2")"
    p2e="$(read_hwmon_node "$hwmon_dir" "pwm2_enable")"
    f2="$(read_hwmon_node "$hwmon_dir" "fan2_input")"
    t1="$(format_temp_mc "$(read_hwmon_node "$hwmon_dir" "temp1_input")")"
    t2="$(format_temp_mc "$(read_hwmon_node "$hwmon_dir" "temp2_input")")"
    t3="$(format_temp_mc "$(read_hwmon_node "$hwmon_dir" "temp3_input")")"
    hwmon_block="  HWMON (${hwmon_dir##*/})   : CPU ${f1} RPM (pwm1=${p1}/255, $(hwmon_enable_label "$p1e"))
                       GPU ${f2} RPM (pwm2=${p2}/255, $(hwmon_enable_label "$p2e"))
  HWMON Temps        : temp1=${t1} · temp2=${t2} · temp3=${t3}"
  fi

  @cat@ <<EOF
AORUS Laptop EC Status (${SYSFS_DIR})
  Fan Mode           : $(mode_name "$mode") [${mode}]
  Custom Fan Speed   : ${speed} / 229
  CPU Fan PWM (EC)   : ${pwm} / 229
${hwmon_block}
  Thermal Target     : ${thermal} ($([[ "$thermal" == "1" ]] && echo "~55C Active" || echo "Disabled"))
  Charging Mode      : ${charge_mode} ($([[ "$charge_mode" == "1" ]] && echo "Custom" || echo "Normal"))
  Charging Limit     : ${charge_limit}%
  GPU Boost          : ${gpu_boost}
  Battery Cycles     : ${cycle}
  USB Charge S3 / S4 : ${s3} / ${s4}
  Power On Time      : ${power_on}
  Light Sensor       : ${light}
Hotkey Policy (KEY_PROG2 / XF86Launch2):
  Target Profile     : $(mode_name "$HOTKEY_MODE") [${HOTKEY_MODE}] (custom speed: ${HOTKEY_CUSTOM_SPEED})
  Quiet ~55C Policy  : $([[ "$QUIET_THERMAL_TARGET" == "1" ]] && echo "Auto-enable in Silent & auto-disable outside" || echo "Manual")
  Hotkey Toggle State: ${toggle_state}
EOF
}

run_monitor() {
  local interval="${1:-1}"
  if [[ ! "$interval" =~ ^[0-9]+([.][0-9]+)?$ ]] || [[ "$interval" == "0" ]]; then
    echo "Invalid monitor interval: ${interval} (expected positive number of seconds)" >&2
    exit 2
  fi

  local hwmon_dir=""
  hwmon_dir="$(find_hwmon_dir)" || true

  local use_alt=0
  if [[ -t 1 ]]; then
    use_alt=1
    printf '\033[?1049h\033[?25l'
    trap 'printf "\033[?25h\033[?1049l"' EXIT INT TERM
  fi

  while true; do
    load_config
    local now mode speed pwm thermal charge_mode charge_limit gpu_boost cycle toggle_state
    printf -v now '%(%H:%M:%S)T' -1
    mode="$(read_node "fan_mode")"
    speed="$(read_node "fan_custom_speed")"
    pwm="$(read_node "fan_pwm")"
    thermal="$(read_node "nv_thermal_target")"
    charge_mode="$(read_node "charge_mode")"
    charge_limit="$(read_node "charge_limit")"
    gpu_boost="$(read_node "gpu_boost")"
    cycle="$(read_node "battery_cycle")"

    toggle_state="Standby"
    if [[ -f "$PREV_STATE_FILE" ]]; then
      toggle_state="Active (KEY_PROG2 toggled)"
    fi

    local p1="N/A" p1e="N/A" f1="N/A" p2="N/A" p2e="N/A" f2="N/A" t1="N/A" t2="N/A" t3="N/A"
    if [[ -n "$hwmon_dir" || -d /sys/class/hwmon ]]; then
      hwmon_dir="$(find_hwmon_dir)" || hwmon_dir=""
      if [[ -n "$hwmon_dir" ]]; then
        p1="$(read_hwmon_node "$hwmon_dir" "pwm1")"
        p1e="$(hwmon_enable_label "$(read_hwmon_node "$hwmon_dir" "pwm1_enable")")"
        f1="$(read_hwmon_node "$hwmon_dir" "fan1_input")"
        p2="$(read_hwmon_node "$hwmon_dir" "pwm2")"
        p2e="$(hwmon_enable_label "$(read_hwmon_node "$hwmon_dir" "pwm2_enable")")"
        f2="$(read_hwmon_node "$hwmon_dir" "fan2_input")"
        t1="$(format_temp_mc "$(read_hwmon_node "$hwmon_dir" "temp1_input")")"
        t2="$(format_temp_mc "$(read_hwmon_node "$hwmon_dir" "temp2_input")")"
        t3="$(format_temp_mc "$(read_hwmon_node "$hwmon_dir" "temp3_input")")"
      fi
    fi

    if ((use_alt == 1)); then
      printf '\033[H\033[J'
    fi

    @gum@ style \
      --border rounded \
      --border-foreground 111 \
      --padding "0 2" \
      "AORUS Fan & Thermal Monitor (${now} · ${interval}s)" \
      "Fan Mode      : $(mode_name "$mode") [${mode}] (custom_speed=${speed}/229, raw EC fan_pwm=${pwm}/229)" \
      "CPU Fan (pwm1): ${f1} RPM · ${p1}/255 [${p1e}]" \
      "GPU Fan (pwm2): ${f2} RPM · ${p2}/255 [${p2e}]" \
      "Temperatures  : temp1=${t1} · temp2=${t2} · temp3=${t3}" \
      "Thermal (~55C): $([[ "$thermal" == "1" ]] && echo "Enabled (1)" || echo "Disabled (0)") · Quiet Auto: $([[ "$QUIET_THERMAL_TARGET" == "1" ]] && echo "ON" || echo "OFF")" \
      "KEY_PROG2     : ${toggle_state} -> Target: $(mode_name "$HOTKEY_MODE") [${HOTKEY_MODE}] (${HOTKEY_CUSTOM_SPEED})" \
      "Power / GPU   : Charge $([[ "$charge_mode" == "1" ]] && echo "Custom ${charge_limit}%" || echo "Normal") · GPU Boost ${gpu_boost} · Cycles ${cycle}"

    printf 'Press q or Ctrl+C to exit\n'

    local key=""
    if [[ -t 0 ]]; then
      if read -rsn1 -t "$interval" key; then
        if [[ "$key" == "q" || "$key" == "Q" ]]; then
          break
        fi
      fi
    else
      @sleep@ "$interval"
    fi
  done

  if ((use_alt == 1)); then
    printf '\033[?25h\033[?1049l'
    trap - EXIT INT TERM
  fi
}

tui_set_mode() {
  local choice target
  choice=$(@gum@ choose \
    --header "Select Fan Mode (Quiet Thermal Auto-Target: $([[ "$QUIET_THERMAL_TARGET" == "1" ]] && echo "ON" || echo "OFF")):" \
    "0 - Normal" \
    "1 - Silent (Quiet)" \
    "2 - Gaming" \
    "3 - Custom (Fan Curve)" \
    "4 - Auto (Custom Speed)" \
    "5 - Fixed (Custom Speed)")
  target="${choice%% - *}"
  @rm@ -f "$PREV_STATE_FILE"
  if ((target == 4 || target == 5)); then
    local cur_speed new_speed
    cur_speed="$(read_node "fan_custom_speed")"
    new_speed=$(@gum@ input --value "$cur_speed" --header "Custom fan speed (0-229, ~114 = 50%, 229 = Max):")
    apply_fan_mode "$target" "$new_speed"
  else
    apply_fan_mode "$target"
  fi
  @gum@ style --foreground 82 "✔ Fan mode set to $(mode_name "$target") (nv_thermal_target=$(read_node "nv_thermal_target"))"
}

tui_set_speed() {
  local cur_mode cur_speed new_speed
  cur_mode="$(read_node "fan_mode")"
  cur_speed="$(read_node "fan_custom_speed")"
  if ((cur_mode != 4 && cur_mode != 5)); then
    if @gum@ confirm "Custom speed only applies in Auto (4) or Fixed (5) mode. Switch to Fixed (5) mode?"; then
      apply_fan_mode 5
    else
      return 0
    fi
  fi
  new_speed=$(@gum@ input --value "$cur_speed" --header "Enter custom fan speed (0-229):")
  validate_range "$new_speed" 0 229 "fan_custom_speed"
  write_node "fan_custom_speed" "$new_speed"
  @gum@ style --foreground 82 "✔ fan_custom_speed updated to ${new_speed}/229"
}

tui_edit_curve() {
  local idx temp speed encoded
  idx=$(@gum@ input --value "0" --header "Select fan curve index (0-14 modifiable of 255):")
  validate_range "$idx" 0 14 "fan_curve_index"
  temp=$(@gum@ input --value "55" --header "Temperature threshold in Celsius (0-100, strictly non-decreasing):")
  validate_range "$temp" 0 100 "temperature"
  speed=$(@gum@ input --value "127" --header "Fan speed value (0-255, strictly non-decreasing):")
  validate_range "$speed" 0 255 "fan speed"
  encoded=$((speed * 256 + temp))
  write_node "fan_curve_index" "$idx"
  write_node "fan_curve_data" "$encoded"
  if @gum@ confirm "Switch to Custom fan mode (3) so the fan curve takes effect?"; then
    @rm@ -f "$PREV_STATE_FILE"
    apply_fan_mode 3
  fi
  @gum@ style --foreground 82 "✔ Curve index ${idx} set to ${temp}C -> speed ${speed} (encoded ${encoded})"
}

tui_hwmon_control() {
  local hwmon_dir
  if ! hwmon_dir="$(find_hwmon_dir)"; then
    @gum@ style --foreground 196 "Error: aorus_laptop hwmon node not found under /sys/class/hwmon/."
    return 1
  fi

  local chan_choice channel="pwm1"
  chan_choice=$(@gum@ choose --header "Select HWMON fan channel (${hwmon_dir}):" \
    "pwm1 - CPU Fan" \
    "pwm2 - GPU Fan (dual-fan models)")
  channel="${chan_choice%% - *}"

  if [[ ! -e "${hwmon_dir}/${channel}" ]]; then
    @gum@ style --foreground 196 "Error: ${hwmon_dir}/${channel} is not exposed on this model."
    return 1
  fi

  local mode_choice mode_val
  mode_choice=$(@gum@ choose --header "Select ${channel} control mode:" \
    "0 - Full speed (100% duty)" \
    "1 - Manual PWM (0-255, auto-scales to 0-229 EC)" \
    "2 - Automatic BIOS fan curve")
  mode_val="${mode_choice%% - *}"

  if ((mode_val == 1)); then
    local cur_pwm new_pwm
    cur_pwm="$(read_hwmon_node "$hwmon_dir" "$channel")"
    [[ "$cur_pwm" =~ ^[0-9]+$ ]] || cur_pwm=128
    new_pwm=$(@gum@ input --value "$cur_pwm" --header "Enter ${channel} duty cycle (0-255, ~128 = 50%):")
    validate_range "$new_pwm" 0 255 "$channel"
    write_hwmon_node "$hwmon_dir" "$channel" "$new_pwm"
    @gum@ style --foreground 82 "✔ ${channel} set to ${new_pwm}/255 (manual PWM enabled)"
  else
    write_hwmon_node "$hwmon_dir" "${channel}_enable" "$mode_val"
    @gum@ style --foreground 82 "✔ ${channel}_enable set to ${mode_val} ($(hwmon_enable_label "$mode_val"))"
  fi
}

tui_charge_settings() {
  local mode_choice limit
  mode_choice=$(@gum@ choose --header "Select charging mode:" "0 - Normal (100%)" "1 - Custom (enforce charge limit)")
  local cmode="${mode_choice%% - *}"
  write_node "charge_mode" "$cmode"
  if ((cmode == 1)); then
    local cur_limit
    cur_limit="$(read_node "charge_limit")"
    limit=$(@gum@ input --value "$cur_limit" --header "Charging limit percentage (60-100):")
    validate_range "$limit" 60 100 "charge_limit"
    write_node "charge_limit" "$limit"
    @gum@ style --foreground 82 "✔ Charging set to Custom with ${limit}% limit"
  else
    @gum@ style --foreground 82 "✔ Charging set to Normal"
  fi
}

tui_configure_policy() {
  local choice
  choice=$(@gum@ choose \
    --header "Configure Hotkey & Quiet Mode Policy:" \
    "Set KEY_PROG2 target profile (currently $(mode_name "$HOTKEY_MODE") @ ${HOTKEY_CUSTOM_SPEED})" \
    "Toggle Quiet mode auto nv_thermal_target (currently $([[ "$QUIET_THERMAL_TARGET" == "1" ]] && echo "Enabled" || echo "Disabled"))" \
    "Manual toggle nv_thermal_target now (currently $(read_node "nv_thermal_target"))" \
    "Back")

  case "$choice" in
  Set\ KEY_PROG2*)
    local mchoice new_mode
    mchoice=$(@gum@ choose \
      --header "Choose profile activated by KEY_PROG2 / XF86Launch2:" \
      "5 - Fixed (Max / Custom Speed)" \
      "2 - Gaming" \
      "4 - Auto (Custom Speed)" \
      "3 - Custom (Fan Curve)" \
      "1 - Silent" \
      "0 - Normal")
    new_mode="${mchoice%% - *}"
    HOTKEY_MODE="$new_mode"
    if ((new_mode == 4 || new_mode == 5)); then
      HOTKEY_CUSTOM_SPEED=$(@gum@ input --value "$HOTKEY_CUSTOM_SPEED" --header "Custom speed for hotkey profile (0-229, 229 = max):")
      validate_range "$HOTKEY_CUSTOM_SPEED" 0 229 "HOTKEY_CUSTOM_SPEED"
    fi
    save_config
    @gum@ style --foreground 82 "✔ Saved KEY_PROG2 target: $(mode_name "$HOTKEY_MODE") (speed ${HOTKEY_CUSTOM_SPEED})"
    ;;
  Toggle\ Quiet*)
    if [[ "$QUIET_THERMAL_TARGET" == "1" ]]; then
      QUIET_THERMAL_TARGET=0
    else
      QUIET_THERMAL_TARGET=1
    fi
    save_config
    @gum@ style --foreground 82 "✔ Quiet mode auto nv_thermal_target is now $([[ "$QUIET_THERMAL_TARGET" == "1" ]] && echo "Enabled" || echo "Disabled")"
    ;;
  Manual\ toggle*)
    local cur
    cur="$(read_node "nv_thermal_target")"
    if [[ "$cur" == "1" ]]; then
      set_thermal_target 0
      @gum@ style --foreground 82 "✔ nv_thermal_target set to 0 (Disabled)"
    else
      set_thermal_target 1
      @gum@ style --foreground 82 "✔ nv_thermal_target set to 1 (Enabled ~55C)"
    fi
    ;;
  esac
}

run_tui() {
  local mode pwm thermal charge_mode charge_limit cycle
  mode="$(read_node "fan_mode")"
  pwm="$(read_node "fan_pwm")"
  thermal="$(read_node "nv_thermal_target")"
  charge_mode="$(read_node "charge_mode")"
  charge_limit="$(read_node "charge_limit")"
  cycle="$(read_node "battery_cycle")"

  @gum@ style \
    --border rounded \
    --border-foreground 212 \
    --padding "0 2" \
    --margin "1 0" \
    "AORUS Laptop — Fan, Thermal & Power Control" \
    "Fan Mode      : $(mode_name "$mode") [${mode}] (PWM: ${pwm})" \
    "Thermal (~55C): $([[ "$thermal" == "1" ]] && echo "Active (1)" || echo "Off (0)") · Quiet Auto: $([[ "$QUIET_THERMAL_TARGET" == "1" ]] && echo "ON" || echo "OFF")" \
    "Hotkey Target : $(mode_name "$HOTKEY_MODE") [${HOTKEY_MODE}] (Speed ${HOTKEY_CUSTOM_SPEED})" \
    "Battery       : $([[ "$charge_mode" == "1" ]] && echo "Custom ${charge_limit}%" || echo "Normal") · Cycles: ${cycle}"

  local action
  action=$(@gum@ choose \
    --header "Select operation:" \
    "Switch fan mode" \
    "Toggle hotkey profile (KEY_PROG2)" \
    "Set custom fan speed (0-229)" \
    "Control HWMON CPU/GPU fans (pwm1/pwm2)" \
    "Edit fan curve point (0-14)" \
    "Configure hotkey & Quiet thermal target" \
    "Charging mode & limit (60-100%)" \
    "GPU boost level (0-3)" \
    "Live hardware monitor" \
    "Show all sensor nodes" \
    "Exit")

  case "$action" in
  "Switch fan mode") tui_set_mode ;;
  "Toggle hotkey profile (KEY_PROG2)")
    local msg
    msg="$(toggle_hotkey_profile)"
    @gum@ style --foreground 82 "✔ ${msg}"
    ;;
  "Set custom fan speed (0-229)") tui_set_speed ;;
  "Control HWMON CPU/GPU fans (pwm1/pwm2)") tui_hwmon_control ;;
  "Edit fan curve point (0-14)") tui_edit_curve ;;
  "Configure hotkey & Quiet thermal target") tui_configure_policy ;;
  "Charging mode & limit (60-100%)") tui_charge_settings ;;
  "GPU boost level (0-3)")
    local boost
    boost=$(@gum@ choose --header "Select GPU boost mode:" "0" "1" "2" "3")
    write_node "gpu_boost" "$boost"
    @gum@ style --foreground 82 "✔ gpu_boost set to ${boost}"
    ;;
  "Live hardware monitor") run_monitor 1 ;;
  "Show all sensor nodes") print_status ;;
  *) exit 0 ;;
  esac
}

usage() {
  cat <<'EOF'
Usage: aorus-fan [COMMAND]

Commands:
  (no args)                      Launch interactive Gum TUI
  status                         Print all fan, thermal, hwmon, charge, and sensor nodes
  monitor [seconds]              Live terminal monitor for RPM, temps, PWM, and mode (default 1s)
  toggle                         Toggle between previous state and configured KEY_PROG2 profile
  mode <0..5|name>               Switch fan mode (normal|silent|gaming|custom|auto|fixed)
  speed <0..229>                 Set custom fan speed (effective in auto/fixed mode)
  hwmon <cpu|gpu> <0..255|auto|full> Control hwmon pwm1/pwm2 (0-255) or pwm*_enable (auto=2, full=0)
  curve <idx 0..14> <temp> <spd> Write fan curve point (temp 0..100, speed 0..255)
  thermal <0|1|on|off>           Set nv_thermal_target (~55C limit) directly
  charge <normal|custom> [limit] Set charging mode and optional 60-100% limit
  gpu-boost <0..3>               Set discrete GPU Dynamic Boost level
  config show                    Print configured hotkey profile and Quiet thermal policy
  config set-hotkey <mode> [spd] Update KEY_PROG2 target profile and custom speed
  config set-quiet-thermal <0|1> Enable/disable automatic nv_thermal_target in Silent mode
EOF
}

load_config

case "${1:-}" in
-h | --help | help)
  usage
  exit 0
  ;;
status)
  ensure_driver
  print_status
  ;;
monitor)
  ensure_driver
  run_monitor "${2:-1}"
  ;;
toggle)
  ensure_root "$@"
  ensure_driver
  toggle_hotkey_profile
  ;;
mode)
  (($# >= 2)) || {
    echo "Usage: aorus-fan mode <0..5|name>" >&2; exit 2
  }
  ensure_root "$@"
  ensure_driver
  target_mode="$(parse_mode "$2")"
  @rm@ -f "$PREV_STATE_FILE"
  apply_fan_mode "$target_mode" "${3:-}"
  echo "Fan mode set to $(mode_name "$target_mode") (nv_thermal_target=$(read_node "nv_thermal_target"))"
  ;;
speed)
  (($# >= 2)) || {
    echo "Usage: aorus-fan speed <0..229>" >&2; exit 2
  }
  ensure_root "$@"
  ensure_driver
  validate_range "$2" 0 229 "fan_custom_speed"
  write_node "fan_custom_speed" "$2"
  echo "fan_custom_speed set to $2"
  ;;
hwmon)
  (($# == 3)) || {
    echo "Usage: aorus-fan hwmon <cpu|gpu> <0..255|auto|full>" >&2; exit 2
  }
  ensure_root "$@"
  ensure_driver
  hwmon_dir="$(find_hwmon_dir)" || {
    echo "aorus_laptop hwmon interface not found" >&2; exit 1
  }
  case "${2,,}" in
  cpu | pwm1) channel="pwm1" ;;
  gpu | pwm2) channel="pwm2" ;;
  *)
    echo "Invalid hwmon channel: $2 (expected cpu|gpu|pwm1|pwm2)" >&2; exit 2
    ;;
  esac
  [[ -e "${hwmon_dir}/${channel}" ]] || {
    echo "${hwmon_dir}/${channel} is not available on this model" >&2; exit 1
  }
  case "${3,,}" in
  auto)
    write_hwmon_node "$hwmon_dir" "${channel}_enable" "2"
    echo "${channel}_enable set to 2 (Automatic BIOS fan curve)"
    ;;
  full)
    write_hwmon_node "$hwmon_dir" "${channel}_enable" "0"
    echo "${channel}_enable set to 0 (Full speed 100%)"
    ;;
  *)
    validate_range "$3" 0 255 "$channel"
    write_hwmon_node "$hwmon_dir" "$channel" "$3"
    echo "${channel} set to $3/255 (manual PWM enabled)"
    ;;
  esac
  ;;
curve)
  (($# == 4)) || {
    echo "Usage: aorus-fan curve <idx 0..14> <temp 0..100> <speed 0..255>" >&2; exit 2
  }
  ensure_root "$@"
  ensure_driver
  validate_range "$2" 0 14 "fan_curve_index"
  validate_range "$3" 0 100 "temperature"
  validate_range "$4" 0 255 "fan speed"
  encoded=$(($4 * 256 + $3))
  write_node "fan_curve_index" "$2"
  write_node "fan_curve_data" "$encoded"
  echo "Fan curve index $2 set to $3C @ speed $4 (encoded $encoded)"
  ;;
thermal)
  (($# == 2)) || {
    echo "Usage: aorus-fan thermal <0|1|on|off>" >&2; exit 2
  }
  ensure_root "$@"
  ensure_driver
  case "${2,,}" in
  1 | on | enable) set_thermal_target 1 ;;
  0 | off | disable) set_thermal_target 0 ;;
  *)
    echo "Invalid thermal value: $2" >&2; exit 2
    ;;
  esac
  echo "nv_thermal_target set to $(read_node "nv_thermal_target")"
  ;;
charge)
  (($# >= 2)) || {
    echo "Usage: aorus-fan charge <normal|custom> [60..100]" >&2; exit 2
  }
  ensure_root "$@"
  ensure_driver
  case "${2,,}" in
  0 | normal) write_node "charge_mode" "0" ;;
  1 | custom)
    write_node "charge_mode" "1"
    if (($# >= 3)); then
      validate_range "$3" 60 100 "charge_limit"
      write_node "charge_limit" "$3"
    fi
    ;;
  *)
    echo "Invalid charge mode: $2" >&2; exit 2
    ;;
  esac
  echo "Charge mode=$(read_node "charge_mode"), limit=$(read_node "charge_limit")%"
  ;;
gpu-boost)
  (($# == 2)) || {
    echo "Usage: aorus-fan gpu-boost <0..3>" >&2; exit 2
  }
  ensure_root "$@"
  ensure_driver
  validate_range "$2" 0 3 "gpu_boost"
  write_node "gpu_boost" "$2"
  echo "gpu_boost set to $2"
  ;;
config)
  sub="${2:-show}"
  case "$sub" in
  show)
    echo "HOTKEY_MODE=${HOTKEY_MODE} ($(mode_name "$HOTKEY_MODE"))"
    echo "HOTKEY_CUSTOM_SPEED=${HOTKEY_CUSTOM_SPEED}"
    echo "QUIET_THERMAL_TARGET=${QUIET_THERMAL_TARGET}"
    ;;
  set-hotkey)
    (($# >= 3)) || {
      echo "Usage: aorus-fan config set-hotkey <mode> [custom_speed]" >&2; exit 2
    }
    ensure_root "$@"
    HOTKEY_MODE="$(parse_mode "$3")"
    if (($# >= 4)); then
      validate_range "$4" 0 229 "HOTKEY_CUSTOM_SPEED"
      HOTKEY_CUSTOM_SPEED="$4"
    fi
    save_config
    echo "Saved hotkey target: $(mode_name "$HOTKEY_MODE") (speed ${HOTKEY_CUSTOM_SPEED})"
    ;;
  set-quiet-thermal)
    (($# == 3)) || {
      echo "Usage: aorus-fan config set-quiet-thermal <0|1>" >&2; exit 2
    }
    ensure_root "$@"
    validate_range "$3" 0 1 "QUIET_THERMAL_TARGET"
    QUIET_THERMAL_TARGET="$3"
    save_config
    echo "Saved QUIET_THERMAL_TARGET=${QUIET_THERMAL_TARGET}"
    ;;
  *)
    echo "Unknown config subcommand: $sub" >&2
    exit 2
    ;;
  esac
  ;;
"")
  ensure_root "$@"
  ensure_driver
  run_tui
  ;;
*)
  echo "Unknown command: $1 (try --help)" >&2
  exit 1
  ;;
esac
