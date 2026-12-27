# Setting up a Mac

Nothing is required beyond Xcode, `jq` and [mise](https://mise.jdx.dev), which installs the tools pinned in `scripts/mise.toml` on first use and checks them against `scripts/mise.lock` (Apple silicon only). Without mise the helpers use `axe`, `xcbeautify` and `simslim` from `PATH`.

## Settings

Put this Mac's settings in `~/.config/ios-sim/config`, one `NAME=value` per line. Values are literal, so write full paths. An environment variable of the same name wins.

| Name | Default | Meaning |
| --- | --- | --- |
| `IOS_SIM_HOME` | `~/.ios-sim` | Locks, ledger, caches and screenshots |
| `IOS_SIM_RECORD` | `ios-sim-simulators` | File in a checkout's Git directory that lists its simulators, one UDID per line |
| `IOS_SIM_CAP` | `2` | Most simulators booted at once |
| `IOS_SIM_NEED_MB`, `IOS_SIM_RESERVE_MB` | `1536`, `4096` | Free memory a boot needs, and what must stay free on top |
| `IOS_SIM_WAIT`, `IOS_SIM_BUILD_WAIT` | `1200`, `3600` | Seconds to wait for a boot, and for the build slot |
| `IOS_SIM_IDLE_MINUTES` | `10` | How long a simulator sits unused before the sweep shuts it down |
| `IOS_SIM_SLIM` | `1` | `0` keeps simulators stock |
| `IOS_SIM_PROFILE` | `scripts/simslim-profile.json` | Which services slimming keeps |
| `IOS_SIM_BUILD_ROOT` | none | One folder outside checkouts that `-derivedDataPath` may use |

If another tool on the Mac already runs a copy of these helpers, point `IOS_SIM_HOME` and `IOS_SIM_RECORD` at its folder and file name. The locks only work when everyone opens the same ones.

## Slimming

[simslim](https://github.com/MobAI-App/simslim) turns off background services in the simulators `task-simulator.sh` makes: about 95 processes instead of 300. The App Store and Photos services stay on. If a feature under test needs another one, make that simulator with `IOS_SIM_SLIM=0`, and boot it with the same setting.

## Shared simulators

Some hosts ask a person to approve every new simulator. There, list existing ones in `$IOS_SIM_HOME/shared-simulators`, one `<UDID> <iphone|ipad> <name>` per line. `task-simulator.sh` then hands those out and creates nothing. A checkout keeps the one it was given. The sweep never shuts down or deletes them.

## Sweep on a schedule

`sim-boot.sh` sweeps only when there is no room. To free memory sooner, have launchd run `sim-sweep.sh` every 5 minutes, with a `PATH` that has `jq`.
