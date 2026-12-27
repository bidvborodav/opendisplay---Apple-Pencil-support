# Touch spike

Tests whether macOS 27 treats a virtual touch screen on a virtual display as real touch. Plan: `openspec/changes/spike-native-touch/`. Not part of any app.

> **Save your work first.** `--attach`, `--run`, `--hold` and `--cycle` feed data straight to WindowServer. Bad data there can end the login session and close every app. Quit other OpenDisplay copies, and keep your hands off the mouse during a run.

## Build

```bash
tools/touch-spike/build.sh --unsigned   # enough for --selftest and --control
tools/touch-spike/build.sh              # signed, for everything else
```

The signed build needs a paid team in Xcode. It creates an App ID and a development profile in that account and adds this Mac to its devices. If the profile lacks the capability, turn on "HID Virtual Device (development)" for the App ID under Certificates, Identifiers & Profiles, then build again. Xcode only fetches the profile; the script signs with `codesign`, because Xcode 27.0 refuses the development capability. The last line printed is the path of the app.

## Run

Open the signed app with `open`; macOS checks the permission of the program that starts it.

```bash
open -W "$HOME/Library/Developer/OD-touch-spike/signed/Build/Products/Debug/OpenDisplay Touch Spike.app" --args --permission
```

| Option | Does | Touch screen |
|---|---|---|
| `--selftest` | checks the report format, without a window | no |
| `--control` | sends the taps as mouse clicks; checks 2 and 3 must say FAIL | no |
| `--permission` | says whether macOS lets the app make a device | no |
| `--displays` | lists the displays with their IDs | no |
| `--attach` | makes the touch screen, sends no finger, removes it (check 1) | yes |
| `--run` | all checks: tap, press, pinch, and a held finger on a close button, also in TextEdit | yes |
| `--hold` | keeps the touch screen for 30 seconds; rotate the device meanwhile, it taps after each change | yes |
| `--cycle` | makes and removes the touch screen five times on one display | yes |
| `--display <id>` | with the last four: use an existing display | |

On macOS 27.3 and later, add the app by hand under System Settings > Privacy & Security > System & App Protection Override and choose "Override System Protections". Then open it again.

Logs and pictures go to `~/Library/Logs/OpenDisplay Touch Spike/`. The app ends by itself after 60 seconds.
