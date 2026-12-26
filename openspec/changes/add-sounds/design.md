# Design

## Context

- The sound chapter of the operating manual defines nine sounds, their moments and a score in code. The score renders to 12 files: 9 halves for the transmitter (with the way back of s7) and 3 for the receiver.
- `TransmitterModel.devices` and `ReceiverController.facts` publish typed states. `Announcer` already watches both, away from the pages. The window and the menu bar can both show a page, so a page must not play anything.
- When a session ends, the device leaves the list or turns to ready, whatever the reason was. Every end goes through one private function, `SenderController.end`.
- An iPhone or iPad that quits its app keeps its session for 12 seconds. In that time its state is reconnecting, and then the session ends like a lost one.
- `applicationShouldTerminate` in `One/App/OneApp.swift` waits only for a receiver's goodbye. A transmitter quits at once. A mode change and "reopen" go through the same way out.
- `restartAll` ends every session and dials again. On the receiver, a restart, a disconnect and a wifi drop look the same: the connection closes.
- The receivers for iPhone and iPad, Mac, Android, Linux and Windows ignore message types they do not know (read in their code, 2026-12-26).
- Adding or removing a virtual display can freeze macOS on the Mac that is used for development, so rules must be testable without one.

## Goals / Non-Goals

**Goals:**
- Every rule about which sound plays is a pure function over typed values.
- The shared engine gets only what it alone knows: the reason a session ended, and one message.

**Non-Goals:**
- A synthesizer in the app.
- A general event system. Two small watchers are enough.
- Correcting for the travel time between two Macs. The wait starts as one fixed number.

## Decisions

**1. Files rendered ahead, not sounds made in the app.** `tools/sounds/score.mjs` is the manual's score, and `tools/sounds/render.mjs` writes stereo WAV files at 48 kHz into `One/Sounds/`. The files are committed, so a build needs no Node. The wait of 300 ms is silence at the start of the receiver's half and stays one number, `HANDOVER`.
Each note has a fixed `side` in the score, which the manual's demo does only for a whole Mac: d is left, a in the middle, e right. The level is measured before the notes are placed.
*Alternative:* port the renderer to Swift. More code in the app, and the score would exist twice.

**2. `AVAudioPlayer` plays them, at the normal volume.** The person compared four versions by ear on 2026-12-26 and chose stereo by note at the normal volume. The first version used `AudioServicesPlaySystemSound`. It follows the alert volume, and there the sounds were almost silent.
The player can stop a sound, so a new one can replace it. In return the app does two things itself: it reads the macOS setting for interface sounds (`com.apple.sound.uiaudio.enabled` in the global domain, on when missing), and it stays until its last sound has ended (decision 7).
macOS writes that key only once the switch has been changed. *Checked on 2026-12-26:* with the switch off a connection was silent, and with it on again the running app played "disconnect".
*Measured with the first version:* macOS reported the end of a sound 20 to 40 ms after its length. The strongest sounds are about as loud as Apple's alert sounds.

**3. Pure rules, one player.** `SoundCue` names the sounds. `TransmitterSounds` takes the devices, the reasons of ended sessions, the pressed device and whether the sheet is open. `ReceiverSounds` takes the receiver's state and the reason. Both return one cue or none. `SoundPlayer` owns the rules of time (one at a time, errors stay, s7 every 2 seconds) and gets its clock and its output from outside, so tests are silent and need no waiting.

**4. The engine says why a session ended.** `end` takes a reason, set where it is called:

| Reason | Where | Transmitter, at the end | Message | The next picture |
|---|---|---|---|---|
| asked | the person disconnects, also in the system's own menu, or quits | s8 | `ended` | s3 on both |
| closed | the receiver app quits (not iPhone and iPad) | s8 | none | s3 on both |
| gone | the app stopped trying, the cable was pulled, the capture was refused | s9 | none | s3 on both |
| restart | a new mode or quality | none | `restart` | silent on both for 10 seconds |
| retried | the person presses retry on a failed device | none, then s2 | none | s3 on both |
| asleep | the receiver sleeps, and a waiting session takes over | s4, from the new state | none | receiver's half only |
| replaced | another connection to the same device takes over | none | none | s3 on both |

s8 and s9 need a session that had a picture before, on the receiver too. A retry is not a restart: the person pressed, so both Macs answer.
*Alternative:* guess the reason from the states, as the manual's demo does. It cannot tell a lost session from one that the receiver closed.

**5. A message `ending` with `why`.** `MacSender.stop` sends it, and closes the connection when the message is out, or after half a second on a dying link. `stop` itself does not wait. The three other places that close a connection move or redial it, and send nothing. Closing a Network framework connection right after a send loses the message: a test showed it on 2026-12-26. Only `ended` and `restart` go over the wire: the receiver needs no more.
The protocol version stays at 3. `PROTOCOL.md` calls new message types free.
*Alternative A:* the receiver waits a moment to see whether the sender comes back. In s8 the receiver plays first, so a wait would break the phrase.
*Alternative B:* no goodbye sound on the receiver. Simple, but the phrase of s8 would lose its first half.

**The receiver's own news.** It keeps the shape of the last picture, so it counts as streaming as soon as a sender connects. `hasPicture` is new and means the first picture of this session. A session that moves to another connection keeps it, and stays silent.

**6. Restart is remembered for 10 seconds on both Macs,** as long as the sender's own time to reconnect. A picture within that time is silent.

**7. Quitting says goodbye too.** In transmitter mode `applicationShouldTerminate` now waits too, until the message is out and the connection is closed, or half a second has passed, so a dead connection never holds the app open. It also waits for the end of the last sound, at most one second in all. Every quit counts as `ended`, also a mode change and "reopen": the new copy of the app cannot know what the old one did, and s8 and then s3 tell what happens.

**8. VoiceOver waits for the sound.** `Announcer` asks the player how long the current sound still runs and speaks after that, at most about one second later. With sounds off there is no wait.

**9. The UI test build is silent.** The bundle ID that ends in `.uitest` gets an output that plays nothing. An argument would not reach the copies that the app starts itself, for example after a mode change, and the switch can be tested as it is.

## Risks / Trade-offs

- [A wrong sound is worse than none] → every reason that is not known gives silence, and each row of the manual's table is a unit test.
- [`MacSender.swift` is a busy file] → one function that sends the message, called from the existing stop. No other change there.
- [At the normal volume a sound can be loud while music plays loudly] → the levels stay near Apple's alert sounds, and one switch turns them off.
- [Left and right are fixed, and a receiver may stand on the left] → accepted by the person. Following the real arrangement would need its own change.
- [The wait of 300 ms was chosen on a Mac and an iPhone] → checked again on two Macs by cable and on wifi. It is one number.
- [The test on two Macs adds and removes virtual displays, which can freeze macOS] → the person agrees first and saves their work, and it happens once, at the end.
- [Quitting the app on an iPhone or iPad sounds like a lost connection: s5, then s9] → accepted, because the sheet shows the same. The sound follows the state.
- [The separate sender app also sends the message when it disconnects or restarts] → it plays nothing, and older receivers ignore it.
