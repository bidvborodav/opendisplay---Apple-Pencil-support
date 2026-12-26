# Tasks

- [x] 1.1 Add `Mac/StaleService.swift`; verify with unit tests for the record's name, with an umlaut, a dot, and a name that is too long
- [x] 1.2 Ask for the check when a dial times out, and 5 seconds after a session was closed or lost; verify with a unit test that a dial without an answer reports its timeout
- [x] 1.3 End a session that never connected when its receiver is no longer announced; verify with unit tests for this, and for one that waits for a device to wake
- [x] 1.4 Verify against a receiver that is announced but does not exist, on this Mac's network, that it leaves the list, and that one that answers stays
- [ ] 1.5 Verify that all unit tests pass, and that the sender and OpenDisplay One build
