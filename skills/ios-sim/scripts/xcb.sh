#!/bin/bash
# Runs xcodebuild through the Mac's one build slot.
#
#   xcb.sh <xcodebuild arguments>
#
# It waits up to IOS_SIM_BUILD_WAIT seconds (default 3600) for the slot and exits 75 if it stays busy. It adds
#   -skipMacroValidation -skipPackagePluginValidation COMPILER_INDEX_STORE_ENABLE=NO
#   ARCHS=arm64 ONLY_ACTIVE_ARCH=YES for an iOS Simulator build (Apple silicon only)
#   -clonedSourcePackagesDirPath IOS_SIM_HOME/cache/SourcePackages/<hash of Package.resolved>, one Swift
#     package checkout shared by every checkout on the same lock file, unless the arguments name their own
# A -derivedDataPath must lie inside the current Git worktree, so it goes when the worktree does, or under
# IOS_SIM_BUILD_ROOT when that is set; anywhere else it exits 64 before taking the slot. Outside any Git worktree it
# only warns.
# For `test` on an iOS Simulator destination (id= or name=) it first boots that simulator with sim-boot.sh, so a
# test run never boots one past the simulator cap.
# The full log goes to XCB_LOG (default <-derivedDataPath>/xcb.log, else a temporary file) and only warnings and
# errors are printed, through xcbeautify -q. The exit status is xcodebuild's.
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/common.sh"
[[ $# -gt 0 ]] || { echo "usage: ${0##*/} <xcodebuild arguments>" >&2; exit 2; }

args=("$@")
extra=(-skipMacroValidation -skipPackagePluginValidation COMPILER_INDEX_STORE_ENABLE=NO)
derived="" workspace="" project="" packages=0 destination="" destination_at=0 testing=0
for (( i = 0; i < ${#args[@]}; i++ )); do
    case "${args[$i]}" in
        test | test-without-building) testing=1 ;;
        -destination) destination="${args[$((i + 1))]:-}" destination_at=$((i + 1)) ;;
        -derivedDataPath) derived="${args[$((i + 1))]:-}" ;;
        -workspace) workspace="${args[$((i + 1))]:-}" ;;
        -project) project="${args[$((i + 1))]:-}" ;;
        -clonedSourcePackagesDirPath) packages=1 ;;
    esac
done
# Where a path would be once made: its nearest existing folder with symlinks resolved, then the rest, which holds no
# symlink yet, with its . and .. applied.
physical() {
    local dir rest="" part out
    dir="$1"; [[ "$dir" == /* ]] || dir="$PWD/$dir"
    while [[ ! -d "$dir" ]]; do rest="${dir##*/}/$rest"; dir="$(dirname "$dir")"; done
    out="$(cd "$dir" && pwd -P)"
    while IFS= read -r -d / part; do
        case "$part" in '' | .) ;; ..) out="$(dirname "$out")" ;; *) out="${out%/}/$part" ;; esac
    done <<< "$rest"
    echo "$out"
}
if [[ -n "$derived" ]]; then
    where="$(physical "$derived")"
    managed=""
    [[ -z "${IOS_SIM_BUILD_ROOT:-}" ]] || managed="$(physical "$IOS_SIM_BUILD_ROOT")"
    in_managed() { [[ -n "$managed" && "$where" == "$managed"/* ]]; }
    if top="$(git rev-parse --show-toplevel 2> /dev/null)"; then
        top="$(physical "$top")"
        if [[ "$where" != "$top"/* ]] && ! in_managed; then
            echo "xcb.sh: -derivedDataPath $derived is outside this worktree; use $top/build/<name> instead, which goes when the worktree does." >&2
            exit 64
        fi
    elif ! in_managed; then
        echo "xcb.sh: not in a Git worktree; nothing deletes -derivedDataPath $derived for you." >&2
    fi
fi
case " ${args[*]} " in *"iOS Simulator"* | *iphonesimulator*) extra+=(ARCHS=arm64 ONLY_ACTIVE_ARCH=YES) ;; esac
resolved=""
if [[ -n "$workspace" ]]; then resolved="$workspace/xcshareddata/swiftpm/Package.resolved"
elif [[ -n "$project" ]]; then resolved="$project/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"; fi
if [[ $packages == 0 && -n "$resolved" && -f "$resolved" ]]; then
    extra+=(-clonedSourcePackagesDirPath "$IOS_SIM_HOME/cache/SourcePackages/$(shasum -a 256 "$resolved" | cut -c1-16)")
fi

log="${XCB_LOG:-}"
if [[ -z "$log" && -n "$derived" ]]; then log="$derived/xcb.log"; fi
if [[ -z "$log" ]]; then log="$(mktemp -t xcb).log"; fi
mkdir -p "$(dirname "$log")"
if beautify="$(tool_path xcbeautify)"; then
    filter=("$beautify" -q --is-ci --disable-logging --disable-colored-output)
else
    echo "xcbeautify is unavailable; printing error lines only." >&2
    filter=(grep -E "error:|\*\* .* FAILED \*\*")
fi

# Tests run on a booted simulator. xcodebuild would boot a shut-down one itself, past the simulator cap, so the
# destination is booted through sim-boot.sh first. A name= destination becomes id=, so the running xcodebuild names
# the UDID and the idle rule sees the simulator in use.
if [[ $testing == 1 && "$destination" == *"platform=iOS Simulator"* ]]; then
    device=""
    if [[ "$destination" =~ (^|,)id=([^,]+) ]]; then device="${BASH_REMATCH[2]}"
    elif [[ "$destination" =~ (^|,)name=([^,]+) ]]; then device="${BASH_REMATCH[2]}"; fi
    if [[ -n "$device" ]]; then
        udid="$(/bin/bash "$SIM_SCRIPTS/sim-boot.sh" "$device")" || exit 75
        args[$destination_at]="${destination/"name=$device"/id=$udid}"
    fi
fi

SLOT_LABEL="xcb.sh in $(basename "$(git rev-parse --show-toplevel 2> /dev/null || pwd)")" take_slot 9 xcodebuild "${IOS_SIM_BUILD_WAIT:-3600}" || exit 75
echo "Building with the build slot. Full log: $log" >&2
xcodebuild "${args[@]}" "${extra[@]}" 9>&- 2>&1 | tee "$log" 9>&- | "${filter[@]}" 9>&-
status=${PIPESTATUS[0]}
drop_slot 9
if [[ $status == 0 ]]; then echo "xcodebuild succeeded." >&2
else echo "xcodebuild failed ($status). Full log: $log. For structured errors run: xcrun xcresulttool get build-results --path <the .xcresult the log names>" >&2; fi
exit "$status"
