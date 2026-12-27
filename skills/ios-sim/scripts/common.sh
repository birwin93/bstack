# Shared by the ios-sim helpers. Source it; do not run it.
# The state every checkout on this Mac shares lives in IOS_SIM_HOME:
#   locks/                 the build and simulator-boot slots    simulators.tsv   the simulators task-simulator.sh made
#   cache/SourcePackages/  Swift packages shared by checkouts    simulator-use/   <UDID> files touched on each use
#   shared-simulators      optional: hand out these simulators instead of creating any (see task-simulator.sh)
# Settings are IOS_SIM_* variables. An optional ~/.config/ios-sim/config holds this Mac's own, one NAME=value per line,
# taken literally; the environment wins. Every helper on one Mac must use the same IOS_SIM_HOME, or each folder gets
# its own build slot.
# Written for macOS's /bin/bash 3.2: no {fd} redirections, mapfile or associative arrays.
IOS_SIM_CONFIG="${IOS_SIM_CONFIG:-$HOME/.config/ios-sim/config}"
if [[ -f "$IOS_SIM_CONFIG" ]]; then
    while IFS='=' read -r _name _value || [[ -n "$_name" ]]; do
        [[ "$_name" =~ ^IOS_SIM_[A-Z_]+$ ]] || continue
        [[ -n "${!_name:-}" ]] || export "$_name=$_value"
    done < "$IOS_SIM_CONFIG"
    unset _name _value
fi
export IOS_SIM_HOME="${IOS_SIM_HOME:-$HOME/.ios-sim}"
# Each checkout also lists its own simulators, one UDID per line, in this file of its Git directory.
SIM_RECORD="${IOS_SIM_RECORD:-ios-sim-simulators}"
SIM_LOCKS="$IOS_SIM_HOME/locks"
SIM_LEDGER="$IOS_SIM_HOME/simulators.tsv"
SIM_USE="$IOS_SIM_HOME/simulator-use"
SIM_SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# The most simulators booted at once. Free memory decides below that: a boot also waits until the Mac has room for one
# more simulator (SIM_NEED_MB) on top of a reserve kept for builds and everything else (SIM_RESERVE_MB).
SIM_CAP="${IOS_SIM_CAP:-2}"
SIM_NEED_MB="${IOS_SIM_NEED_MB:-1536}"
SIM_RESERVE_MB="${IOS_SIM_RESERVE_MB:-4096}"
UDID_PATTERN='^[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}$'

# The selected Xcode, or /Applications/Xcode.app when xcode-select points at the Command Line Tools.
if [[ -z "${DEVELOPER_DIR:-}" ]]; then
    DEVELOPER_DIR="$(xcode-select -p 2> /dev/null || true)"
    case "$DEVELOPER_DIR" in '' | */CommandLineTools*) DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer ;; esac
fi
export DEVELOPER_DIR

# The mise.toml beside these scripts pins each tool and mise.lock holds each download's SHA-256 (macos-arm64 only).
# The user's global mise config is ignored. MISE_EXPERIMENTAL makes mise 2026.1 check downloads against mise.lock.
pinned_mise() {
    MISE_TRUSTED_CONFIG_PATHS="$SIM_SCRIPTS${MISE_TRUSTED_CONFIG_PATHS:+:$MISE_TRUSTED_CONFIG_PATHS}" \
        MISE_IGNORED_CONFIG_PATHS="$HOME/.config/mise" MISE_EXPERIMENTAL=1 mise -C "$SIM_SCRIPTS" "$@"
}

# Prints the path of a tool (simslim, xcbeautify, axe): the pinned one, installed with mise when it is missing, or
# without mise whatever is on PATH.
tool_path() {
    local key
    case "$1" in
        simslim) key="github:MobAI-App/simslim" ;;
        xcbeautify) key="github:cpisciotta/xcbeautify" ;;
        axe) key="github:cameroncooke/AXe" ;;
        *) echo "Unknown tool: $1" >&2; return 1 ;;
    esac
    if ! command -v mise > /dev/null; then
        command -v "$1" && return 0
        echo "$1 is missing. Install mise (https://mise.jdx.dev) for the pinned one, or put $1 on PATH." >&2
        return 1
    fi
    pinned_mise which "$1" 2> /dev/null && return 0
    pinned_mise install --quiet "$key" >&2 && pinned_mise which "$1"
}

# Takes a Mac-wide slot on file descriptor $1, named $2, waiting at most $3 seconds, and records who holds it.
# Answers 75 (EX_TEMPFAIL) when the slot stayed busy. The lock is the kernel's flock on the open file, so it frees
# itself when this shell exits, however it exits. Close the descriptor in children: run them with `N>&-`.
# It polls with `lockf -t 0` every two seconds: macOS's `lockf -t N` busy-waits, a whole core per waiter.
take_slot() {
    local fd="$1" name="$2" wait="$3" deadline
    mkdir -p "$SIM_LOCKS"
    eval "exec $fd>> \"\$SIM_LOCKS/\$name.lock\""
    if ! lockf -s -t 0 "$fd"; then
        echo "Waiting up to ${wait}s for the $name slot. Holder: $(cat "$SIM_LOCKS/$name.holder" 2> /dev/null || echo unknown)" >&2
        deadline=$((SECONDS + wait))
        until lockf -s -t 0 "$fd"; do
            if (( SECONDS >= deadline )); then
                echo "The $name slot stayed busy for ${wait}s. Holder: $(cat "$SIM_LOCKS/$name.holder" 2> /dev/null || echo unknown). Try again later." >&2
                eval "exec $fd>&-"
                return 75
            fi
            sleep 2
        done
    fi
    printf '%s, pid %s, in %s, since %s\n' "${SLOT_LABEL:-${0##*/}}" "$$" "$PWD" "$(date '+%H:%M:%S')" > "$SIM_LOCKS/$name.holder"
}

drop_slot() { eval "exec $1>&-"; }

# Every simulator as "udid<TAB>state<TAB>name<TAB>last boot, in Unix seconds or 0" lines. Fails, rather than printing
# nothing, when simctl cannot answer: an unreadable list must never read as "nothing is booted".
# A Mac with no simulators answers with no lines.
simulator_rows() {
    local json
    json="$(xcrun simctl list -j devices 2> /dev/null)" && [[ -n "$json" ]] || return 1
    printf '%s' "$json" | jq -r '.devices[][] | [.udid, .state, .name, ((.lastUsedAt // "") | try fromdateiso8601 catch 0)] | @tsv'
}

# Whether a simulator has simslim's disabled services in its launchd overrides, booted or not.
is_slim() {
    local overrides="/private/var/tmp/com.apple.CoreSimulator.SimDevice.$1/disabled.plist" count
    [[ -f "$overrides" ]] || return 1
    count="$(plutil -convert json -o - "$overrides" 2> /dev/null | jq '[.[] | select(. == true)] | length' 2> /dev/null)" || return 1
    (( ${count:-0} >= 50 ))
}

# Slims a simulator with the profile beside these scripts. Extra arguments go to `simslim on`.
slim_simulator() {
    local simslim
    simslim="$(tool_path simslim)" || return 1
    "$simslim" on "$1" --profile "${IOS_SIM_PROFILE:-$SIM_SCRIPTS/simslim-profile.json}" "${@:2}" >&2
}

# Memory the Mac can hand out without swapping, in MB: free, inactive and speculative pages. Purgeable pages are left
# out: they are already counted as active or inactive. IOS_SIM_AVAILABLE_MB overrides it for tests. Fails when vm_stat
# cannot be read.
available_memory_mb() {
    [[ -n "${IOS_SIM_AVAILABLE_MB:-}" ]] && { echo "$IOS_SIM_AVAILABLE_MB"; return 0; }
    vm_stat 2> /dev/null | awk '
        /page size of/ { for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+$/) size = $i }
        /^Pages (free|inactive|speculative):/ { gsub(/\./, "", $NF); pages += $NF }
        END { if (size == 0) exit 1; print int(pages * size / 1048576) }'
}

# Marks a simulator as used now, so the idle rule in sim-sweep.sh leaves it booted. Every helper that uses one calls it.
touch_simulator() {
    [[ "$1" =~ $UDID_PATTERN ]] || return 0
    mkdir -p "$SIM_USE" 2> /dev/null && touch "$SIM_USE/$1" 2> /dev/null
    return 0
}

# How many simulators are booted or booting.
booted_count() {
    local rows
    rows="$(simulator_rows)" || return 1
    printf '%s\n' "$rows" | awk -F'\t' '$2 == "Booted" || $2 == "Booting" { n++ } END { print n + 0 }'
}

# The checkout a simulator belongs to, named by the Git directory that recorded it.
simulator_owner() {
    local gitdir=""
    [[ ! -f "$SIM_LEDGER" ]] || gitdir="$(awk -F'\t' -v id="$1" '$1 == id { print $2 }' "$SIM_LEDGER" | tail -1)"
    if [[ -z "$gitdir" ]]; then echo "no checkout"
    elif [[ "${gitdir##*/}" == .git ]]; then echo "checkout $(basename "$(dirname "$gitdir")")"
    else echo "worktree ${gitdir##*/}"; fi
}

describe_booted() {
    simulator_rows | awk -F'\t' '$2 == "Booted" || $2 == "Booting" { print $1 "\t" $3 }' |
        while IFS="$(printf '\t')" read -r id name; do printf '%s (%s); ' "$name" "$(simulator_owner "$id")"; done
}

# Waits, holding the boot slot on descriptor 8, until fewer than SIM_CAP simulators are booted and free memory has room
# for one more, for at most $1 seconds. Each minute it is full it sweeps idle simulators first.
wait_for_simulator_room() {
    local deadline=$(( $(date +%s) + $1 )) count free why booted next_note=0 swept=0
    while :; do
        count="$(booted_count)" || { echo "Could not read the simulator list, so the number booted is unknown. Not booting." >&2; return 75; }
        free="$(available_memory_mb)" || free=""
        if (( count >= SIM_CAP )); then
            why="$count of $SIM_CAP simulators are booted: $(describe_booted)"
        elif [[ -z "$free" ]]; then
            why="Could not read free memory (vm_stat). "
        elif (( free < SIM_NEED_MB + SIM_RESERVE_MB )); then
            booted="$(describe_booted)"
            why="Only ${free} MB of memory is free, and a simulator needs ${SIM_NEED_MB} MB on top of a ${SIM_RESERVE_MB} MB reserve. Booted: ${booted:-none; }"
        else
            return 0
        fi
        if (( $(date +%s) >= next_note && swept == 0 )); then
            swept=1
            /bin/bash "$SIM_SCRIPTS/sim-sweep.sh" >&2 8>&- || true
            continue
        fi
        if (( $(date +%s) >= deadline )); then
            echo "Still no room for a simulator after $1s. ${why}Shut down one of your own that is not in use, or try again later." >&2
            return 75
        fi
        if (( $(date +%s) >= next_note )); then
            echo "${why}Waiting." >&2
            next_note=$(( $(date +%s) + 60 ))
            swept=0
        fi
        sleep 10
    done
}

# This checkout's own simulator: the first one it recorded that still exists, or whatever task-simulator.sh gives it.
task_device() {
    local gitdir rows id
    gitdir="$(git rev-parse --absolute-git-dir 2> /dev/null)" || { echo "Not in a Git checkout: name a simulator yourself." >&2; return 1; }
    rows="$(simulator_rows)" || { echo "Could not read the simulator list." >&2; return 1; }
    for id in $(grep -E "$UDID_PATTERN" "$gitdir/$SIM_RECORD" 2> /dev/null); do
        printf '%s\n' "$rows" | cut -f1 | grep -qx "$id" && { echo "$id"; return 0; }
    done
    /bin/bash "$SIM_SCRIPTS/task-simulator.sh" "$(basename "$(git rev-parse --show-toplevel)")"
}
