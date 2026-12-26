# Proposal

## Why

A receiver that goes away without a goodbye on the network, for example because its Mac was shut down, stays on the list of devices for up to 75 minutes. macOS keeps the announcement that long. A press then only runs into timeouts.

## What Changes

- After a session was closed by the receiver or was lost, the sender asks macOS to check that receiver's announcement again.
- It asks the same when a connection attempt to a listed receiver times out.
- A session that never connected ends when its receiver is no longer announced. Today it tries forever.

Out of scope: checking devices that nobody tries to connect to.

## Capabilities

### New Capabilities
- `receiver-discovery`: which receivers on the network the sender lists, and when it forgets one.

### Modified Capabilities

None.

## Impact

- New: `Mac/StaleService.swift`, a small wrapper around the system call `DNSServiceReconfirmRecord`.
- Edited in the shared engine: `Mac/SenderController.swift` and `Mac/MacSender.swift`. The separate sender app and OpenDisplay One both change.
- The protocol and the receivers stay the same.
