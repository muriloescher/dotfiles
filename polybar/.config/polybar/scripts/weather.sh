#!/usr/bin/env bash

set -u

WIDTH=20
STEP_DELAY=0.3
REFRESH_SECONDS=900
LOCATION_ICON=""

# Use Munich when the desktop has no usable city-level location.
FALLBACK_LOCATION="Munich,%20Germany"

current_coordinates() {
  timeout 8s /usr/bin/python3 - 2>/dev/null <<'PYTHON'
import gi

gi.require_version("Geoclue", "2.0")
from gi.repository import Geoclue

client = Geoclue.Simple.new_sync("polybar-weather", Geoclue.AccuracyLevel.CITY)
location = client.get_location()
if location is None or not 0 <= location.get_accuracy() <= 15_000:
    raise SystemExit(1)

latitude = location.get_latitude()
longitude = location.get_longitude()
if not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
    raise SystemExit(1)

print(f"~{latitude:.2f},{longitude:.2f}")
PYTHON
}

fetch_weather() {
  local lookup response reading

  if ! command -v curl >/dev/null 2>&1; then
    return 1
  fi

  lookup="$(current_coordinates)" || lookup="$FALLBACK_LOCATION"
  response="$(curl -fsS --max-time 8 "https://wttr.in/${lookup}?format=j1" 2>/dev/null)" || return 1

  reading="$(/usr/bin/python3 -c '
import json
import sys

try:
    weather = json.load(sys.stdin)
    city = weather["nearest_area"][0]["areaName"][0]["value"].strip()
    temperature = int(weather["current_condition"][0]["temp_C"])
except (ValueError, KeyError, TypeError, IndexError, AttributeError):
    raise SystemExit(1)

if not city:
    raise SystemExit(1)
print(f"{city} {temperature}°C")
' <<< "$response")" || return 1

  printf '%s %s' "$LOCATION_ICON" "$reading"
}

render_window() {
  local text="$1"
  local pos="$2"

  if [ -z "$text" ]; then
    printf '%-*s\n' "$WIDTH" ''
    return
  fi

  if [ "${#text}" -le "$WIDTH" ]; then
    printf '%-*s\n' "$WIDTH" "$text"
    return
  fi

  local doubled="${text}${text}"
  printf '%s\n' "${doubled:$pos:$WIDTH}"
}

current_text=""
last_refresh=0
pos=0
last_text=""

while true; do
  now="$(date +%s)"

  if [ -z "$current_text" ] || [ $((now - last_refresh)) -ge "$REFRESH_SECONDS" ]; then
    new_text="$(fetch_weather)" || new_text=""
    last_refresh="$now"

    if [ -n "$new_text" ]; then
      current_text="$new_text"
    elif [ -z "$current_text" ]; then
      current_text="${LOCATION_ICON} weather N/A"
    fi
  fi

  if [ "$current_text" != "$last_text" ]; then
    pos=0
    last_text="$current_text"
  fi

  render_window "$current_text" "$pos"

  if [ "${#current_text}" -gt "$WIDTH" ]; then
    cycle_len=${#current_text}
    pos=$(((pos + 1) % cycle_len))
  else
    pos=0
  fi

  sleep "$STEP_DELAY"
done
