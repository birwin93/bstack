#!/bin/bash
# Drives an app on a simulator: tap, type, swipe, screenshot, read the screen. Run one step per call, or source it in
# bash (not zsh) and call the functions:
#
#   export SIM_BUNDLE=com.example.app
#   sim-ui.sh launch_app
#   sim-ui.sh tap_id composer-input; sim-ui.sh type_text "Hello"; sim-ui.sh shot hello
#   sim-ui.sh soft_keyboard on; sim-ui.sh tap_id composer-input; sim-ui.sh soft_type "hello"; sim-ui.sh shot keyboard-up
#
# It boots SIM_DEVICE (a UDID or name), or else this checkout's own simulator, through sim-boot.sh. Every step exits
# non-zero when it did not work. Run sim_done when finished.
if [[ -z "${BASH_VERSION:-}" ]]; then echo "sim-ui.sh is bash: run it as a command instead of sourcing it from another shell." >&2; return 1; fi
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"
# A failure stops here: exit when run, return when sourced.
_sim_setup() {
    AXE="${AXE:-$(tool_path axe)}" && [[ -n "$AXE" ]] || return 1
    SIM_DEVICE="${SIM_DEVICE:-$(task_device)}" && [[ -n "$SIM_DEVICE" ]] || return 1
    # Finishing must not boot a simulator that is already shut down.
    [[ "${1:-}" == sim_done ]] || SIM_DEVICE="$(/bin/bash "$SIM_SCRIPTS/sim-boot.sh" "$SIM_DEVICE")" || return 75
    SIM_OUT="${SIM_OUT:-$IOS_SIM_HOME/shots/$SIM_DEVICE}"
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then _sim_setup "${1:-}" || exit; else _sim_setup || return; fi
# Every helper names the simulator through sim_udid, which also marks it used for the idle rule.
sim_udid() { touch_simulator "$SIM_DEVICE"; echo "$SIM_DEVICE"; }
# Restarts SIM_BUNDLE; arguments go to the app. Then wait for an element with tap_id rather than sleeping.
launch_app() {
    [[ -n "${SIM_BUNDLE:-}" ]] || { echo "Set SIM_BUNDLE to the app's bundle id." >&2; return 2; }
    xcrun simctl terminate "$(sim_udid)" "$SIM_BUNDLE" 2> /dev/null
    xcrun simctl launch "$SIM_DEVICE" "$SIM_BUNDLE" "$@" > /dev/null
}
shot() { mkdir -p "$SIM_OUT" && xcrun simctl io "$(sim_udid)" screenshot "$SIM_OUT/$1.png" > /dev/null 2>&1 || { echo "Screenshot $1 failed." >&2; return 1; }; echo "$SIM_OUT/$1.png"; }
tap_id() { "$AXE" tap --id "$1" --udid "$(sim_udid)" --wait-timeout 8 --post-delay 1 > /dev/null 2>&1 || { echo "MISSING id $1" >&2; return 1; }; }
tap_label() { "$AXE" tap --label "$1" --udid "$(sim_udid)" --wait-timeout 8 --post-delay 1 > /dev/null 2>&1 || { echo "MISSING label $1" >&2; return 1; }; }
tap_xy() { "$AXE" tap -x "$1" -y "$2" --udid "$(sim_udid)" --post-delay 1 > /dev/null 2>&1; }
# Types into the focused field, then checks that some field holds exactly what was typed and says so when none does.
# A simulator can be left with Shift held down: every later key then arrives shifted ("HELLO< WORLD?") and pressing
# Shift again does not release it. It survives relaunching the app. reset_keyboard clears it. A secure field, or text
# that autocorrection rewrites, also reports MISTYPED, since the tree does not hold what was typed.
type_text() {
    printf '%s' "$1" | "$AXE" type --stdin --udid "$(sim_udid)" > /dev/null 2>&1
    # AXe 2.2 returns once the keys are sent; iOS may still be inserting a long text, so poll for up to 8 s.
    local tries
    for tries in {1..16}; do
        sleep 0.5
        screen | TYPED="$1" python3 -I -c 'import json, os, sys
def values(node):
    if isinstance(node, list):
        for child in node: yield from values(child)
    elif isinstance(node, dict):
        yield str(node.get("AXValue") or "")
        yield from values(node.get("children") or [])
sys.exit(0 if any(os.environ["TYPED"] in value for value in values(json.load(sys.stdin))) else 1)' 2>/dev/null && return 0
    done
    echo "MISTYPED: no field holds '$1'. If the text arrived shifted, run reset_keyboard and launch the app again." >&2
    return 1
}
# A simulator booted without the Simulator app counts a hardware keyboard as attached, so the on-screen one never
# shows, and a restart attaches it again. `soft_keyboard on` detaches it (`off` attaches it again); run it after each boot. type_text sends hardware key presses; soft_type taps the
# on-screen keys instead: lowercase letters and spaces, with iOS capitalizing as it does for a person.
soft_keyboard() {
    local tool="$IOS_SIM_HOME/cache/sim-keyboard"
    if [[ ! -x "$tool" || "$SIM_SCRIPTS/sim-keyboard.m" -nt "$tool" ]]; then
        mkdir -p "${tool%/*}" && clang -fobjc-arc -framework Foundation -o "$tool" "$SIM_SCRIPTS/sim-keyboard.m" || return 1
    fi
    case "$1" in on) "$tool" "$(sim_udid)" off ;; off) "$tool" "$(sim_udid)" on ;; *) echo "usage: soft_keyboard on|off" >&2; return 2 ;; esac
}
soft_type() {
    screen | TYPED="$1" AXE="$AXE" UDID="$(sim_udid)" python3 -I -c 'import json, os, subprocess, sys
keys = {}
def walk(node):
    if isinstance(node, list):
        for child in node: walk(child)
    elif isinstance(node, dict):
        label, frame = (node.get("AXLabel") or "").strip().lower(), node.get("frame") or {}
        if (len(label) == 1 or label == "space") and frame.get("width"):
            center = (frame["x"] + frame["width"] / 2, frame["y"] + frame["height"] / 2)
            # The keyboard sits lowest on screen, so a key wins over a button with the same one-letter label.
            if label not in keys or center[1] > keys[label][1]: keys[label] = center
        walk(node.get("children") or [])
walk(json.load(sys.stdin))
text = os.environ["TYPED"]
missing = sorted({c for c in text if ("space" if c == " " else c.lower()) not in keys})
if missing: sys.exit("NO KEY for " + "".join(missing) + ": run soft_keyboard on and focus a field first.")
for typed, c in enumerate(text):
    x, y = keys["space" if c == " " else c.lower()]
    tap = subprocess.run([os.environ["AXE"], "tap", "-x", str(int(x)), "-y", str(int(y)), "--udid", os.environ["UDID"]], capture_output=True, text=True)
    if tap.returncode != 0: sys.exit("TAP FAILED after " + repr(text[:typed]) + ": " + (tap.stderr or tap.stdout).strip())'
}
# Restarts the simulator, which is the only thing that releases a stuck Shift key. The app has to be launched again after it.
reset_keyboard() { xcrun simctl shutdown "$SIM_DEVICE"; /bin/bash "$SIM_SCRIPTS/sim-boot.sh" "$SIM_DEVICE" > /dev/null; }
# Shuts the simulator down when the check is finished, so it stops holding a simulator slot and its memory.
sim_done() { xcrun simctl shutdown "$SIM_DEVICE" 2>/dev/null || true; }
# Keep swipes in the middle of the screen. A swipe that starts near the bottom edge sends the app to the home screen.
swipe() { "$AXE" swipe --start-x "$1" --start-y "$2" --end-x "$3" --end-y "$4" --duration 0.4 --udid "$(sim_udid)" > /dev/null 2>&1 && sleep 1.5; }
screen() { "$AXE" describe-ui --udid "$(sim_udid)" 2>/dev/null; }
# Scrolls up the screen until the element with this accessibility id is visible (at most 10 swipes).
scroll_to() { "$AXE" swipe --start-x 200 --start-y 600 --end-x 200 --end-y 300 --duration 0.4 --until-id "$1" --udid "$(sim_udid)" > /dev/null 2>&1 || { echo "MISSING id $1" >&2; return 1; }; }
# Switches the simulator to the dark or light theme, so a visual change is checked in both.
appearance() { "$AXE" settings set --appearance "$1" --udid "$(sim_udid)" > /dev/null 2>&1 || { echo "appearance $1 failed" >&2; return 1; }; }
app_alive() {
    [[ -n "${SIM_BUNDLE:-}" ]] || { echo "Set SIM_BUNDLE to the app's bundle id." >&2; return 2; }
    xcrun simctl spawn "$(sim_udid)" launchctl list 2> /dev/null | grep -F "$SIM_BUNDLE"
}
# Lists the Mac's crash reports for an executable name, such as MyApp. Compare before and after a run.
crash_reports() { find "$HOME/Library/Logs/DiagnosticReports" -name "$1*" 2> /dev/null | sort; }

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    case "${1:-}" in
        launch_app | shot | tap_id | tap_label | tap_xy | type_text | soft_keyboard | soft_type | reset_keyboard | sim_done | \
            swipe | screen | scroll_to | appearance | app_alive | crash_reports | sim_udid) "$@" ;;
        *) echo "Unknown step: ${1:-}" >&2; exit 2 ;;
    esac
fi
