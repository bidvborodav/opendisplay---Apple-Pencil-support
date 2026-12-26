# Design

## Context

- `NWBrowser` lists what macOS has stored. The entry of a receiver lives for 75 minutes, unless the receiver takes it back when it closes. That message is sent only once or twice, and it is lost if the Mac shuts down or leaves the network.
- Seen on 2026-12-26: a second Mac had closed its session. Six minutes later it was still on the list, and eight attempts had timed out after 5 seconds each. After `DNSServiceReconfirmRecord` macOS removed the entry within 7 seconds.
- With the fix, on the same day: a second Mac was shut down from the app page. The check ran 5 seconds after the session closed, and the Mac left the list 12 seconds after it closed.
- `NWBrowser` itself has no such check. A dial to a missing receiver does not start one either.

## Goals / Non-Goals

**Goals:** the list corrects itself with the evidence that the engine already has.

**Non-Goals:** a timer that checks every device, and an own list of devices that could not be reached.

## Decisions

**1. macOS decides, not the app.** `DNSServiceReconfirmRecord` asks the network again. A receiver that is there answers and stays. Hiding a device after a timeout would also hide one that is only slow.

**2. The check runs on the interfaces where the receiver was found,** and names the PTR record of its service, as in the test by hand.

**3. After an end the check waits 5 seconds.** Right after "closing" the other Mac still answers.

**4. A session that never connected ends with its receiver,** except one that waits for a device to wake. Discovery starts a new one when the receiver returns.

## Risks / Trade-offs

- [The Wi-Fi of this Mac drops, and every receiver leaves the list] → they return with the network, and the time to reconnect stays 10 seconds.
- [One more question on the network for each timeout, about every 6 seconds] → it is one small message, and it stops when the receiver leaves the list.
- [A name longer than 63 bytes cannot be a label] → Bonjour does not allow it either. The check is skipped.
