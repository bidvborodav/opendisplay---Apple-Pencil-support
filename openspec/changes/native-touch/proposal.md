# Proposal

## Why

Fingers on an iPad or iPhone reach the Mac as a simulated mouse: the pointer jumps to the finger, a drag or a long press starts up to 0.12 seconds late, and pinch does nothing. The spike showed that macOS 27.4 takes scripted fingers from a virtual touch screen as real touch ([result](../../../research/native-touch-2026-12-26/README.md), [#554](https://github.com/peetzweg/opendisplay/issues/554)). Real fingers on a live stream are the next proof.

Apple's Sidecar already has this from macOS 27 with iPadOS 27, but [only for an iPad signed in to the same Apple Account as the Mac, with two-factor authentication](https://support.apple.com/en-us/102597). Native touch in OpenDisplay is for everyone else: an iPhone, an iPad with another account such as a work or family one, an iPad before iPadOS 27, and later Android.

## What Changes

- On a Mac that can do it, a session in extend mode with a receiver that announces the feature gets a virtual touch screen for its display. Fingers from an iPhone or iPad then arrive as real touch.
- New optional field `touches` in `hello`: this receiver can send every finger.
- New message `touchConfig` (sender to receiver): send every finger, or go back to today's messages.
- New message `touches` (receiver to sender): every finger on the glass.
- New small helper program inside the Mac app. It alone carries the restricted entitlement.
- Everything else keeps today's mouse simulation: older apps, other Macs, a missing permission, a helper that fails.
- Off unless started with `-nativeTouch YES`. Turning it on for everyone is a later change, after the trial and Apple's approval.

The first two task groups are gates. If one fails, the change stops there with a written result.

Out of scope: Android, the Linux and Windows apps, mirror mode, Apple Pencil, a switch in the interface, release builds, macOS before 27.4.

## Overlap

- [#494](https://github.com/peetzweg/opendisplay/issues/494) has `touchConfig` and `touches` in an iPad branch and a Windows sender, unmerged. This change uses the same fields, so one receiver can serve both.
- [#545](https://github.com/peetzweg/opendisplay/pull/545), a draft, uses the name `touches` with other fields (`phase`, `points`) to reach Chrome. The two cannot both be merged as they are.
- [#482](https://github.com/peetzweg/opendisplay/pull/482) puts the pointer back after a touch. Native touch should not move it, so #482 matters only for the fallback.

## Capabilities

### New Capabilities

- `native-touch`: when fingers reach the Mac as real touch, how both apps agree on it, and how it falls back.

### Modified Capabilities

None.

## Impact

- `Mac/MacSender.swift`: small hooks where the display starts, changes and ends, and one more message.
- `iOS/OpenSidecarPhoneApp.swift` and `Shared/StreamReceiver.swift`: the second way to send fingers.
- New: `Mac/TouchSink.swift`, the helper in `TouchHelper/`, and its signing in `run.sh one`.
- `PROTOCOL.md`: one optional field and two additive messages, `pv` stays 3.
- The separate sender app shares the engine but has no helper, so nothing changes there.
- The helper needs a development profile, so it runs only on Macs in the developer account.
