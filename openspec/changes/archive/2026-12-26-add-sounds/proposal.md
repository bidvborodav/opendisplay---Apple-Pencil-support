# Proposal

## Why

OpenDisplay One changes state while the person looks at another screen: a device connects, falls asleep or drops out. Today only the sheet shows it. Short sounds let a person hear what happened, and which of the two Macs it is about.

## What Changes

- Nine short sounds, s1 to s9, at key moments in OpenDisplay One. One phrase runs across both Macs: the transmitter starts it, the receiver answers.
- A sound follows the state of a session, never a button. When the app cannot tell why something ended, it stays silent.
- Each note has a place between left and right, so a phrase to the receiver moves to the right and a goodbye moves back. The sounds use the normal volume.
- A switch, "sounds", on the app page of the transmitter and of the receiver. It is on at first.
- A new optional message, `ending`, from the sender to the receiver just before a session closes. It says whether the person ended the session or it restarts. Older apps ignore it. The protocol version stays the same.
- VoiceOver speaks a new state after its sound, not over it.

Out of scope:

- Sounds on iPhone, iPad, Android, Linux and Windows. With those receivers only the transmitter's half is heard.
- Sounds in the two separate Mac apps, `OpenDisplay` and `OpenDisplay Receiver`.
- Placing the sounds where the devices really stand. Left and right are fixed.
- The long signature sound, which is meant for films and the website.

## Capabilities

### New Capabilities
- `sounds`: which sound a Mac plays at which moment, when it stays silent, and the switch that turns sounds off.
- `session-ending`: how a receiver learns why the sender closes a session.

### Modified Capabilities

None.

## Impact

- New: `One/Sound/` (rules and player), `One/Sounds/` (12 audio files, about 1.1 MB), `tools/sounds/` (the score and the script that renders the files).
- Edited in `One/`: the app page, the start of the app, and the VoiceOver announcements.
- Edited in the shared engine, in small steps: `Mac/SenderController.swift` (why a session ended), `Mac/MacSender.swift` (sends `ending`), `Shared/Protocol.swift` and `Shared/StreamReceiver.swift` (reads it), `MacReceiver/` (passes it on).
- `PROTOCOL.md`: section 6.2, the table of the wire and the document history.
- The separate Mac apps share the engine, so the sender app also sends `ending`. They behave as before.
