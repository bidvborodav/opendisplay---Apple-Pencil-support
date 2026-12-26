# Tasks

Tests come first in each task. No task before 6.2 connects a device.

## 1. Score and files

- [x] 1.1 Add `tools/sounds/score.mjs` (the manual's score) and `tools/sounds/render.mjs`; verify that it writes 12 WAV files to `One/Sounds/` and that a second run changes no byte
- [x] 1.2 Add `One/Sounds` to the app as a folder in `project.yml`; verify with a unit test that every half has a file with the length and peak of the score, within 1 ms and 0.1 dB
- [x] 1.3 Listening test with the person: a small command line tool plays the files; verify that the person chose how they are played, and that `design.md` has the choice

## 2. Rules

- [x] 2.1 Add `SoundCue` and `ReceiverSounds`; verify with unit tests for each receiver scenario in `specs/sounds/spec.md`, the unknown reason, an end before the first picture, and the restart within and after 10 seconds
- [x] 2.2 Add `TransmitterSounds`; verify with unit tests for each transmitter scenario, the way back after sleep and reconnecting, quiet states, a restart for a setting, a retry, a device that turns, an iPhone app that is quit, new devices with the sheet open and closed, and several devices at once
- [x] 2.3 Add `SoundPlayer` with a clock and an output from outside; verify with unit tests that a new sound replaces the old one, that s6 and s9 play to the end, that s7 waits 2 seconds, and that off means silent

## 3. Why a session ended

- [x] 3.1 Give `SenderController.end` a reason at each of its calls and publish it; verify with unit tests for the mapping in `design.md`, and that all existing tests pass
- [x] 3.2 Note the pressed device in `TransmitterModel`, so that only a press plays s2; verify with a unit test for a press, a retry and a start by itself

## 4. The message `ending`

- [x] 4.1 Add the type to `WireMessage` and document it in `PROTOCOL.md` (6.2, the state of the wire, the history); verify that the documentation site, which links to it, builds
- [x] 4.2 Read it in `StreamReceiver` and pass it to `ReceiverFacts`; verify with unit tests for `ended`, `restart`, an unknown value, a missing field and no message
- [x] 4.3 Send it from `MacSender` before the connection closes; verify with a test over a local connection, without a display, that it arrives before the end, that a dead connection adds no wait, and that a redial, a move to another connection and a retry send nothing
- [x] 4.4 Say goodbye when OpenDisplay One quits, changes its mode or reopens as a transmitter, for at most half a second, and play s8 to its end; verify with unit tests for the limits and the sound
- [x] 4.5 Build the sender, the Mac receiver, OpenDisplay One and the iOS app; verify that all four compile and that the unit tests pass

## 5. In the app

- [x] 5.1 Connect rules and player at the start of the app, beside `Announcer`, with `AVAudioPlayer` as the output; verify that a new sound stops the old one and that the macOS setting for interface sounds silences it, and verify by a unit test that one change gives one sound with the window and the menu bar sheet both open
- [x] 5.2 Let `Announcer` speak after the sound; verify with a unit test for the wait, and for no wait with sounds off
- [x] 5.3 Make the UI test build silent by its bundle ID; verify with unit tests for the bundle IDs and for the silent output
- [x] 5.4 Add the row "sounds", "short tones when a connection changes.", under "show app in" on both app pages, with sizes from the design tokens; verify with renders in three themes beside the manual and a UI test that the switch keeps its choice

## 6. Both Macs

- [x] 6.1 Ask the person, then run all UI tests; verify that they pass
- [ ] 6.2 Ask the person, who saves their work first, then check by ear on two Macs, by cable and on wifi: connect, disconnect, change the quality, pull the cable, sleep and wake, cross over and back, quit each app with its key, from the menu bar sheet and with ⌘Q, change its mode, and change the quality with an iPhone or iPad and with the separate sender app; verify that each quit takes about a second at most, and verify that no sound is wrong or doubled, and note the final wait between the Macs in the score
  Accepted by the person on 2026-12-26 ("all correct"); the wait between the Macs stays 300 ms. The log of the transmitter confirms cable, wifi, pulled cable, crossing, a sleeping iPad and quality changes with it. It shows no quit and no change of mode during a session, no sleep of the second Mac, and nothing about the separate sender app. The task stays open for these.

## Workflow follow-up

- Archive the change after the person has accepted the round on two Macs.
