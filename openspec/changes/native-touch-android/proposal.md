# Proposal

## Why

On an iPad, real touch on macOS 27.4 passed its first trial (see the change `native-touch`). Android phones and tablets can't use Sidecar at all, so they gain the most from it. The Mac and the protocol are ready: any receiver that announces `touches` gets it.

## What Changes

- The Android app sets `touches` in `hello`, follows `touchConfig`, and sends every finger as `touches` (PROTOCOL.md 6.9).
- Without `touchConfig`, which is every sender today unless started with `-nativeTouch YES`, taps and scrolls go out as before.

Out of scope: changes on the Mac, the stylus, a switch in the interface, a release.

## Capabilities

### New Capabilities

- `native-touch-android`: how fingers on Android reach a sender that asks for them.

### Modified Capabilities

None.

## Impact

- New: `Android/.../protocol/FingerTracker.kt`, the same rules as `iOS/FingerTracker.swift`.
- `Messages.kt`, `ReceiverServer.kt` and `MainActivity.kt`: one field, two messages, one hook in the touch code.
- Other senders (older Mac apps, Linux, Windows) ignore the new `hello` field and never send `touchConfig`.
