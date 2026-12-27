---
name: ios-sim
description: "Use whenever you build an Apple app with xcodebuild, run its tests, or create, boot, drive, screenshot or clean up an iOS simulator on a Mac. Covers the shared build slot, the simulator cap and memory check, one simulator per checkout, UI driving with AXe, and cleanup. It overrides any other skill that says to run xcodebuild or boot a simulator directly."
---

# iOS simulators

Agents working side by side share one Mac's cores and memory. A stock booted simulator costs 2 to 3 GB, about 1 GB slimmed, and a handful at once swaps the Mac to a crawl. These helpers hold the limit across every repository: **one xcodebuild at a time, and at most two booted simulators, fewer when memory is short.** They only work if everyone uses them, so never go around them.

Below, `$S` is this skill's `scripts/` folder. Run the helpers from the checkout you work in. They need Xcode, `jq` and, for the pinned tools, [mise](https://mise.jdx.dev).

## Build

```sh
$S/xcb.sh -workspace App.xcworkspace -scheme App -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build/iOS build
```

- Never run `xcodebuild` itself, or a tool that wraps it, such as `expo run:ios` or XcodeBuildMCP's build tools.
- Keep `-derivedDataPath` inside the checkout and out of Git. Anywhere else exits 64.
- Exit 75 means the slot stayed busy for an hour. Do other work, then try again. Never kill another agent's build.
- It prints warnings and errors, then the path of the full log. For structured errors add `-resultBundlePath build/Result.xcresult`, then run `xcrun xcresulttool get build-results --path build/Result.xcresult`, or `get test-results summary` for tests.
- For `test`, pass `-destination "platform=iOS Simulator,id=$UDID"`. It boots that simulator within the cap first.

## Simulator

```sh
UDID=$($S/task-simulator.sh "<short name>")   # this checkout's own; the same name gives the same simulator
$S/sim-boot.sh "$UDID"                        # waits for room, returns once it is ready
xcrun simctl install "$UDID" build/iOS/Build/Products/Debug-iphonesimulator/App.app
```

- Never use `xcrun simctl boot`, `open -a Simulator`, or another tool's boot command.
- Use only the simulator `task-simulator.sh` prints. Never shut down, erase or delete one it did not print to you.
- Exit 75 means there was no room for 20 minutes; the output names what is booted and whose it is. Do work that needs no simulator, or report it. Do not shut down someone else's to make room.

## Drive

```sh
export SIM_BUNDLE=com.example.app
$S/sim-ui.sh launch_app
$S/sim-ui.sh tap_id composer-input
$S/sim-ui.sh type_text "Hello"
$S/sim-ui.sh shot hello            # prints the screenshot's path
```

Each step exits non-zero when it did not work. Prefer accessibility ids over labels, and labels over coordinates. Check a visual change in both `appearance dark` and `appearance light`, and check text entry with the on-screen keyboard up. [The driving guide](references/drive.md) lists every step, the keyboard steps, and using AXe directly.

## Finish

Run `$S/sim-ui.sh sim_done` as soon as you stop using the simulator, even mid-task; `sim-boot.sh` brings it back. Leave the simulator itself: `$S/sim-sweep.sh` deletes it once the checkout is gone, and shuts down any that sat unused for 10 minutes. `sim-boot.sh` runs the sweep when there is no room.

To change the limits, share existing simulators instead of creating them, or run the sweep on a schedule, see [the setup guide](references/setup.md).
