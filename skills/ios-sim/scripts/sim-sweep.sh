#!/bin/bash
# Cleans up what the helpers leave behind. Of the simulators, it touches only the ones task-simulator.sh made:
#   - shuts down a booted one nothing has used for IOS_SIM_IDLE_MINUTES (default 10): no helper touched it, it has not
#     booted since, and no process outside the simulator names its UDID. sim-boot.sh boots it again.
#   - deletes one whose checkout is gone, while the folder that held the checkout's Git directory is still there.
# It also ends the `log stream` processes xcodebuild starts and leaves running when it exits (parent launchd): each
# one otherwise runs until a reboot.
#
#   sim-sweep.sh
#
# sim-boot.sh runs it when there is no room. Run it on a schedule to free memory sooner.
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
[[ $# -eq 0 ]] || { echo "usage: ${0##*/}" >&2; exit 2; }
idle_minutes="${IOS_SIM_IDLE_MINUTES:-10}"
SIM_TMP="${IOS_SIM_TMP:-/private/var/tmp}"

ps -axo pid=,ppid=,command= | while read -r pid ppid command; do
    [[ $ppid == 1 && "$command" == '/usr/bin/log stream --predicate process contains "Xcode" '* ]] || continue
    kill "$pid" 2> /dev/null && echo "Ended the orphaned Xcode log stream $pid."
done

[[ -f "$SIM_LEDGER" ]] || exit 0
rows="$(simulator_rows)" || { echo "Could not read the simulator list; left every simulator alone." >&2; exit 75; }
take_slot 5 ledger 30 || exit 75

kept="$(mktemp)" || exit 1
while IFS="$(printf '\t')" read -r id gitdir created; do
    if [[ $id =~ $UDID_PATTERN && -n "$gitdir" && ! -d "$gitdir" && -d "$(dirname "$(dirname "$gitdir")")" ]]; then
        if printf '%s\n' "$rows" | cut -f1 | grep -qx "$id"; then
            xcrun simctl shutdown "$id" > /dev/null 2>&1 5>&-
            if xcrun simctl delete "$id" 5>&-; then echo "Deleted simulator $id: its checkout $gitdir is gone."
            else printf '%s\t%s\t%s\n' "$id" "$gitdir" "$created" >> "$kept"; continue; fi
        fi
        rm -f "${SIM_USE:?}/${id:?}"
        rm -rf "${SIM_TMP:?}/com.apple.CoreSimulator.SimDevice.${id:?}"
    else
        printf '%s\t%s\t%s\n' "$id" "$gitdir" "$created" >> "$kept"
    fi
done < "$SIM_LEDGER"
cat "$kept" > "$SIM_LEDGER"

# A process that names the UDID and does not run inside the simulator (its path holds CoreSimulator/Devices/) uses it.
busy="$(ps -axo command= | grep -v 'CoreSimulator/Devices/' | grep -oE '[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}' | sort -u)"
now=$(date +%s)
printf '%s\n' "$rows" | awk -F'\t' '$2 == "Booted" { print $1 "\t" $4 "\t" $3 }' |
    while IFS="$(printf '\t')" read -r id last name; do
        cut -f1 "$kept" | grep -qx "$id" || continue
        if printf '%s\n' "$busy" | grep -qx "$id"; then touch_simulator "$id"; continue; fi
        (( last > 0 && now - last >= idle_minutes * 60 )) || continue
        [[ -z "$(find "$SIM_USE/$id" -mmin "-$idle_minutes" 2> /dev/null)" ]] || continue
        xcrun simctl shutdown "$id" 5>&- && echo "Shut down $name ($id), unused for $idle_minutes minutes or more."
    done
rm -f "${kept:?}"
exit 0
