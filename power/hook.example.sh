#!/usr/bin/env bash
# Example power hook — copy to power/hook and adapt.
#
# Tasmota HTTP API (replace the URL with your plug's address):
#   http://192.168.1.50/cm?cmnd=Power%20On
#   http://192.168.1.50/cm?cmnd=Power%20Off
#   http://192.168.1.50/cm?cmnd=Power%20Toggle
#
# Prefer putting credentials in a file readable only by you, e.g.
#   ~/.config/equipment-rig/power.env  (chmod 600)
set -euo pipefail

PLUG_URL="${PLUG_URL:-http://192.168.1.50/cm}"
USER_AGENT='equipment-rig/1.0'

case "${1:-status}" in
    on)     curl -fsS -m 5 -A "${USER_AGENT}" "${PLUG_URL}?cmnd=Power%20On" ;;
    off)    curl -fsS -m 5 -A "${USER_AGENT}" "${PLUG_URL}?cmnd=Power%20Off" ;;
    cycle)  "${BASH_SOURCE[0]}" off; sleep 5; "${BASH_SOURCE[0]}" on ;;
    status) curl -fsS -m 5 -A "${USER_AGENT}" "${PLUG_URL}?cmnd=Power" ;;
    *)      echo "usage: $0 {on|off|cycle|status}" >&2; exit 2 ;;
esac
