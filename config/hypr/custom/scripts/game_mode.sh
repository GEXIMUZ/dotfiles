#!/usr/bin/env bash
set -euo pipefail

STATE_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/custom/.game_mode_state"
CPU_GOV_DIR="/sys/devices/system/cpu"
MODE="${1:-toggle}"

get_opt() {
  hyprctl -j getoption "$1" 2>/dev/null | python - "$1" <<'PY'
import json, sys
opt = sys.argv[1]
data = json.load(sys.stdin)
if "int" in data:
    print(data["int"])
elif "float" in data:
    print(data["float"])
elif "str" in data:
    print(data["str"])
else:
    print("")
PY
}

default_for_opt() {
  case "$1" in
    animations:enabled) echo "1" ;;
    decoration:blur:enabled) echo "1" ;;
    decoration:shadow:enabled) echo "1" ;;
    decoration:rounding) echo "18" ;;
    *) echo "" ;;
  esac
}

enable_mode() {
  if [ -f "$STATE_FILE" ]; then
    return 0
  fi

  : > "$STATE_FILE"
  for opt in animations:enabled decoration:blur:enabled decoration:shadow:enabled decoration:rounding; do
    val="$(get_opt "$opt" || true)"
    if [ -z "$val" ]; then
      val="$(default_for_opt "$opt")"
    fi
    printf '%s=%s\n' "$opt" "$val" >> "$STATE_FILE"
  done

  hyprctl keyword animations:enabled 0 >/dev/null
  hyprctl keyword decoration:blur:enabled 0 >/dev/null
  hyprctl keyword decoration:shadow:enabled 0 >/dev/null
  hyprctl keyword decoration:rounding 0 >/dev/null

  if command -v gamemoded >/dev/null 2>&1; then
    gamemoded -s >/dev/null 2>&1 || true
  elif command -v systemctl >/dev/null 2>&1; then
    if systemctl --user list-unit-files 2>/dev/null | rg -q "^gamemoded\\.service"; then
      systemctl --user start gamemoded.service >/dev/null 2>&1 || true
    elif systemctl list-unit-files 2>/dev/null | rg -q "^gamemoded\\.service"; then
      sudo -n systemctl start gamemoded.service >/dev/null 2>&1 || true
    fi
  fi

  if [ -d "$CPU_GOV_DIR" ]; then
    for gov_file in "$CPU_GOV_DIR"/cpu*/cpufreq/scaling_governor; do
      [ -f "$gov_file" ] || continue
      cpu_name="$(basename "$(dirname "$gov_file")")"
      cur_gov="$(cat "$gov_file" 2>/dev/null || true)"
      [ -n "$cur_gov" ] && printf 'cpu:%s=%s\n' "$cpu_name" "$cur_gov" >> "$STATE_FILE"
      if command -v sudo >/dev/null 2>&1; then
        printf '%s\n' "performance" | sudo -n tee "$gov_file" >/dev/null 2>&1 || true
      fi
    done
  fi
}

disable_mode() {
  if [ ! -f "$STATE_FILE" ]; then
    hyprctl keyword animations:enabled "$(default_for_opt animations:enabled)" >/dev/null
    hyprctl keyword decoration:blur:enabled "$(default_for_opt decoration:blur:enabled)" >/dev/null
    hyprctl keyword decoration:shadow:enabled "$(default_for_opt decoration:shadow:enabled)" >/dev/null
    hyprctl keyword decoration:rounding "$(default_for_opt decoration:rounding)" >/dev/null
    hyprctl dispatch submap global >/dev/null 2>&1 || true
    return 0
  fi

  while IFS='=' read -r opt val; do
    [ -n "$opt" ] || continue
    [ -n "$val" ] || continue
    case "$opt" in
      cpu:*)
        cpu_name="${opt#cpu:}"
        gov_file="$CPU_GOV_DIR/$cpu_name/cpufreq/scaling_governor"
        if [ -f "$gov_file" ] && command -v sudo >/dev/null 2>&1; then
          printf '%s\n' "$val" | sudo -n tee "$gov_file" >/dev/null 2>&1 || true
        fi
        ;;
      *)
        hyprctl keyword "$opt" "$val" >/dev/null
        ;;
    esac
  done < "$STATE_FILE"

  hyprctl dispatch submap global >/dev/null 2>&1 || true
  if command -v gamemoded >/dev/null 2>&1; then
    gamemoded -r >/dev/null 2>&1 || true
  elif command -v systemctl >/dev/null 2>&1; then
    if systemctl --user list-unit-files 2>/dev/null | rg -q "^gamemoded\\.service"; then
      systemctl --user stop gamemoded.service >/dev/null 2>&1 || true
    elif systemctl list-unit-files 2>/dev/null | rg -q "^gamemoded\\.service"; then
      sudo -n systemctl stop gamemoded.service >/dev/null 2>&1 || true
    fi
  fi

  rm -f "$STATE_FILE"
}

case "$MODE" in
  on)
    enable_mode
    hyprctl dispatch submap game >/dev/null 2>&1 || true
    ;;
  off) disable_mode ;;
  toggle)
    if [ -f "$STATE_FILE" ]; then
      disable_mode
    else
      enable_mode
      hyprctl dispatch submap game >/dev/null 2>&1 || true
    fi
    ;;
  *)
    printf 'Usage: %s {on|off|toggle}\n' "$0" >&2
    exit 2
    ;;
esac
