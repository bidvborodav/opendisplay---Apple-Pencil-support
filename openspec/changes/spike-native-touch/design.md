# Design

## Context

- This Mac runs macOS 27.4 (26D5036g). The installed SDK is 27.0. Vibepollo measured on 27.2.1, Virtual Touch on 27.2.1 and the 27.3 beta; nobody has published a result for 27.4.
- Creating the device needs the entitlement `com.apple.developer.hid.virtual.device` and the permission that `CGPreflightPostEventAccess` reports. On 27.3 and later a person has to add the app by hand; macOS shows no dialog.
- Xcode has one paid team. The second signing identity belongs to a free team, which cannot get the capability. All installed profiles are for iOS.
- Issue #554 describes Apple's own device for Screen Sharing (vendor `0x5ac`, 5 contacts, 0 to 65535). Vibepollo and Virtual Touch show that a device from another vendor works too.

## Goals / Non-Goals

**Goals:** an answer for each check that a simulated mouse could not also produce, and a run that leaves nothing behind on the Mac.

**Non-Goals:** code that moves into the app as it is. The spike is one process; splitting off a helper is a question for the real feature.

## Decisions

**1. A signed app with its own small XcodeGen project.** A restricted entitlement needs an embedded profile, so a command line tool built with `swiftc`, as in `tools/transport`, would not start. A target in the root `project.yml` would make every build of the project need the paid team. The team ID is passed at build time and never committed.

Measured on 2026-12-26: Xcode 27.0 (27A5209h) downloads a profile with the entitlement and then refuses to build with it, because it looks for the capability that Apple approves. `build.sh` therefore lets Xcode fetch the profile only, and signs with `codesign`, as Vibepollo does. macOS 27.4 opens the result.

**2. The app makes its own display,** with the private `CGVirtualDisplay` header from `Mac/`, and its own product ID and serial, so that macOS does not mix it up with a saved OpenDisplay arrangement. `--display <id>` points the same test at an existing display, to look at check 4 in a real OpenDisplay stream.

**3. `displayUUID` is checked before use.** It comes from `CGDisplayCreateUUIDFromDisplayID`, must parse as a UUID, and is passed as a string. A wrong type crashes WindowServer.

**4. The report follows Vibepollo:** 10 contacts of 6 bytes (tip, in range, confidence; id; x; y from 0 to 32767) and a contact count, plus the feature report for the maximum. An empty slot keeps its own id, because all zeros read as "finger 0, lifted". The source is credited in the file. Vibepollo and OpenDisplay are both GPL-3.0.

**5. Fixed order.** Display online → UUID → device → wait for "digitizer attached" → wait one more second, because macOS ignores the first moments of a new device → fingers. At the end: lift all fingers, cancel the device, wait for its cancel handler, release the display. A watchdog ends the app after 60 seconds; the kernel removes the device with its process.

**6. Evidence that a mouse cannot fake.**
- Check 1: `log stream` at debug level starts before the device exists.
- Checks 2 and 3: the window logs the type of each event and touch and the pointer's position before and after. A simulated click would show `leftMouseDown` and a moved pointer. A pinch with two fingers is a further proof, since the simulation has none.
- Check 4: the frame of the close button before and during a hold, and a picture of the test window. The size is 14 points on 27.2.1 without growth. An unchanged frame alone is not a fail; the picture decides. The same hold on a TextEdit window rules out that our app misses out because of the SDK it was built with.
- A control run without the device shows that the checks fail when they should.

**7. Every line goes to disk at once,** in `~/Library/Logs/OpenDisplay Touch Spike/`, so that a lost login session does not lose the result.

**8. Stop gates.** When signing, the permission or creating the device fails, that is the result of the spike. It is written down, not worked around.

## Risks / Trade-offs

- [WindowServer crashes and the login session ends] → everything is committed and pushed before the first run; the person saves their work, quits OpenDisplay One and says when to start.
- [Xcode cannot switch the capability on by itself] → the person turns it on for the App ID in the developer portal, as Vibepollo describes.
- [macOS keeps a permission per path and signature] → one copy, built to `~/Library/Developer/OD-touch-spike`, always opened with `open`, and not rebuilt between the permission and the runs unless needed.
- [A pass on 27.4 says nothing about distribution] → the README says so. A release build needs Apple's approval for the entitlement.

## Open Questions

- Whether Apple grants the distribution entitlement. It only matters after a pass.
