#!/bin/bash
# Gives this checkout a simulator and prints its UDID. Boot it with sim-boot.sh.
#
#   task-simulator.sh <name> [device type] [runtime]
#
# A simulator of that name this checkout already made is reused. A new one is recorded in the checkout's Git directory
# and in the shared ledger, so sim-sweep.sh shuts it down when idle and deletes it once the checkout is gone, and it is
# slimmed with simslim, which boots it once through the simulator-boot slot. IOS_SIM_SLIM=0 skips that.
#
# Where IOS_SIM_HOME/shared-simulators exists it creates nothing and prints a simulator from that file, one
# "<UDID> <iphone|ipad> <name>" per line. Use that on a Mac where each new simulator needs a person's approval.
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"

if [[ $# -lt 1 || $# -gt 3 ]]; then
    echo "usage: ${0##*/} <name> [device type] [runtime]" >&2
    exit 2
fi
name=$1
device=${2:-iPhone 17}
runtime=${3:-}
gitdir=$(git rev-parse --absolute-git-dir 2> /dev/null) || {
    echo "Not in a Git checkout, so nothing would ever delete a new simulator. Run this from the checkout you work in." >&2
    exit 1
}
rows=$(simulator_rows) || { echo "Could not read the simulator list." >&2; exit 75; }

# A shared simulator of the asked kind: the same one each time for a checkout, otherwise one that is not booted. It is
# not recorded as the checkout's, so nothing deletes it.
shared_file="$IOS_SIM_HOME/shared-simulators"
if [[ -f $shared_file ]]; then
    kind=iphone
    [[ $device == *iPad* ]] && kind=ipad
    picked_file="$gitdir/ios-sim-shared-$kind"
    picked=$(cat "$picked_file" 2> /dev/null || true)
    first='' idle='' again=''
    while read -r id id_kind _ || [[ -n $id ]]; do
        [[ $id =~ $UDID_PATTERN && $id_kind == "$kind" ]] || continue
        state=$(printf '%s\n' "$rows" | awk -F '\t' -v id="$id" '$1 == id { print $2 }')
        [[ -n $state ]] || continue
        [[ -n $first ]] || first=$id
        [[ -n $idle || $state != Shutdown ]] || idle=$id
        [[ $id != "$picked" ]] || again=$id
    done < "$shared_file"
    udid=${again:-${idle:-$first}}
    if [[ -z $udid ]]; then
        echo "No shared $kind simulator in $shared_file exists. Ask the user; do not create one." >&2
        exit 1
    fi
    printf '%s\n' "$udid" > "$picked_file"
    touch_simulator "$udid"
    echo "Using shared simulator $udid instead of a new \"$name\" ($device)." >&2
    printf '%s\n' "$udid"
    exit 0
fi

record="$gitdir/$SIM_RECORD"
for id in $(grep -E "$UDID_PATTERN" "$record" 2> /dev/null || true); do
    if [[ "$(printf '%s\n' "$rows" | awk -F'\t' -v id="$id" '$1 == id { print $3 }')" == "$name" ]]; then
        touch_simulator "$id"
        echo "Reusing $name ($id)." >&2
        printf '%s\n' "$id"
        exit 0
    fi
done

# Without a runtime, simctl picks the newest one that supports the device type.
if [[ -n $runtime ]]; then
    udid=$(xcrun simctl create "$name" "$device" "$runtime")
else
    udid=$(xcrun simctl create "$name" "$device")
fi
if [[ ! $udid =~ $UDID_PATTERN ]]; then
    echo "Simulator creation returned an invalid uppercase UUID: $udid" >&2
    exit 1
fi
mkdir -p "$IOS_SIM_HOME"
if ! { take_slot 5 ledger 30 &&
    printf '%s\n' "$udid" >> "$record" &&
    printf '%s\t%s\t%s\n' "$udid" "$gitdir" "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" >> "$SIM_LEDGER"; }; then
    xcrun simctl delete "$udid" >&2 5>&- || true
    echo "Could not record simulator $udid; deleted it." >&2
    exit 1
fi
drop_slot 5
touch_simulator "$udid"

if [[ "${IOS_SIM_SLIM:-1}" != 0 ]]; then
    wait_for=${IOS_SIM_WAIT:-1200}
    if SLOT_LABEL="task-simulator.sh $name" take_slot 8 simulator-boot "$wait_for"; then
        if wait_for_simulator_room "$wait_for" && slim_simulator "$udid" --preserve-boot-state 8>&-; then
            echo "Slimmed $name ($udid)." >&2
        else
            echo "Could not slim $name ($udid); it stays stock until sim-boot.sh slims it." >&2
        fi
        drop_slot 8
    fi
fi
printf '%s\n' "$udid"
