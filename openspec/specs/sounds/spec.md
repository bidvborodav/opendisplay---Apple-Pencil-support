# sounds Specification

## Purpose

Lets a person hear what happens to a session, and which Mac it is about, without looking at the sheet of OpenDisplay One.

## Requirements

### Requirement: The transmitter plays its half of a sound
In transmitter mode the app SHALL play the transmitter's half of the sound that belongs to a change of a device's state.

#### Scenario: A press on connect
- **WHEN** the person presses connect or retry and the device starts
- **THEN** s2 "connect" plays

#### Scenario: The picture arrives
- **WHEN** a session that is not the continuation of an earlier one shows its first picture
- **THEN** the transmitter's half of s3 "live" plays

#### Scenario: The device falls asleep
- **WHEN** a device with a picture goes to sleep
- **THEN** s4 "asleep" plays

#### Scenario: The connection drops
- **WHEN** a session loses its connection and the app tries again
- **THEN** s5 "dropped" plays once, not once for each try

#### Scenario: It did not start
- **WHEN** a session changes to failed
- **THEN** s6 "failed" plays

#### Scenario: The person ends a session
- **WHEN** the person disconnects a device that had a picture
- **THEN** the transmitter's half of s8 "disconnect" plays

#### Scenario: The receiver app is quit
- **WHEN** a receiver app that had a picture says that it closes, and its session ends at once
- **THEN** the transmitter's half of s8 "disconnect" plays

#### Scenario: The app on an iPhone or iPad is quit
- **WHEN** the app on an iPhone or iPad is quit, and the session waits 12 seconds for it
- **THEN** s5 "dropped" plays at once, as the sheet shows reconnecting, and s9 "lost" plays if the app does not come back

#### Scenario: The transmitter is quit
- **WHEN** the person quits the app, changes its mode or reopens it while a device has a picture
- **THEN** the transmitter's half of s8 "disconnect" plays to its end before the app is gone, which takes at most one second

#### Scenario: A session is lost
- **WHEN** a session that had a picture ends because the app stopped trying, the cable was pulled or the capture cannot start again
- **THEN** s9 "lost" plays

#### Scenario: The pointer comes home
- **WHEN** the person's mouse and keyboard return from the receiver
- **THEN** the way back of s7 "cross" plays

### Requirement: The receiver plays its half of a sound
In receiver mode the app SHALL play the receiver's half of the sound that belongs to a change of its own state.

#### Scenario: The picture arrives
- **WHEN** a picture starts to arrive
- **THEN** the receiver's half of s3 "live" plays, after a wait of 300 ms

#### Scenario: The picture returns
- **WHEN** the picture returns after this Mac woke up or wifi came back
- **THEN** the receiver's half of s3 plays, and the transmitter stays silent

#### Scenario: The other Mac ends the session
- **WHEN** a picture is shown and the sender says that the person ended the session
- **THEN** the receiver's half of s8 "disconnect" plays

#### Scenario: Ended before the first picture
- **WHEN** the sender ends a session that never had a picture
- **THEN** neither Mac plays s8

#### Scenario: The pointer arrives
- **WHEN** the other Mac's mouse and keyboard start to work here
- **THEN** s7 "cross" plays

#### Scenario: The versions do not match
- **WHEN** the state changes to update needed
- **THEN** s6 "failed" plays

### Requirement: A new device is heard only while the sheet is open
The app SHALL play s1 "near" for a device that appears while the sheet is open, once for each device.

#### Scenario: A device appears
- **WHEN** the sheet is open and a device comes into sight for the first time
- **THEN** s1 plays

#### Scenario: Devices that were there before
- **WHEN** the person opens the sheet and devices are already in sight
- **THEN** no sound plays for them

#### Scenario: The sheet is closed
- **WHEN** a device comes into sight while no sheet is open
- **THEN** no sound plays

### Requirement: Silence when nothing needs saying
The app MUST stay silent for changes that the person asked for as a setting, that repair themselves, or whose reason is unknown.

#### Scenario: A setting changes
- **WHEN** the person changes extend, mirror or quality and the sessions restart
- **THEN** neither Mac plays a sound, neither when the picture ends nor when it returns within 10 seconds

#### Scenario: A setting change goes wrong
- **WHEN** a session that restarts for a setting fails
- **THEN** s6 "failed" plays

#### Scenario: The picture is built again
- **WHEN** a device turns, or the app starts its picture again, and the session goes on
- **THEN** no sound plays

#### Scenario: A device connects by itself
- **WHEN** a session starts without a press
- **THEN** s2 does not play, and s3 plays when the picture arrives

#### Scenario: A quiet state
- **WHEN** a device changes to silent, needs permission, recovering or check device
- **THEN** no sound plays

#### Scenario: A session moves
- **WHEN** a session is replaced by one over another connection to the same device
- **THEN** no sound plays for the end of the old one, and the new one sounds like any other session

#### Scenario: The reason is unknown
- **WHEN** the picture ends on the receiver and the sender did not say why
- **THEN** the receiver plays no sound

### Requirement: One sound at a time
Each Mac SHALL play at most one sound at a time.

#### Scenario: A newer sound
- **WHEN** a sound is due while another one plays
- **THEN** the new sound replaces the old one

#### Scenario: An error plays
- **WHEN** a sound is due while s6 or s9 plays
- **THEN** the error plays to its end and the new sound is dropped

#### Scenario: Several devices change together
- **WHEN** several devices change at the same moment
- **THEN** one sound plays, and an error comes before any other sound

#### Scenario: The pointer crosses often
- **WHEN** the pointer changes Macs again within 2 seconds
- **THEN** s7 does not play again

### Requirement: The person can turn sounds off
Each Mac SHALL have a switch "sounds" on its app page, which is on at first and is kept on that Mac.

#### Scenario: Off
- **WHEN** the switch is off
- **THEN** this Mac plays no sound, and the other Mac keeps its own choice

#### Scenario: The choice stays
- **WHEN** the person turns the switch off and opens the app again
- **THEN** the switch is still off

#### Scenario: Interface sounds are off in macOS
- **WHEN** "play user interface sound effects" is off in the sound settings of macOS
- **THEN** no sound plays

### Requirement: A sound never carries news alone
Every sound SHALL go with a change of the drawing and of the state word, and VoiceOver SHALL read the new state after the sound.

#### Scenario: Sounds are off
- **WHEN** sounds are off and a session is lost
- **THEN** the sheet and VoiceOver give the same news as with sounds

#### Scenario: VoiceOver
- **WHEN** a state change plays a sound while VoiceOver reads changes
- **THEN** VoiceOver starts to speak after the sound has ended

### Requirement: The sounds match the score
The audio files SHALL be rendered from one score that is kept in the repository.

#### Scenario: Length and level
- **WHEN** the files are compared with the score
- **THEN** every half of every sound has a file with the length and the peak level of the score

#### Scenario: Left and right
- **WHEN** a sound plays on stereo speakers
- **THEN** the note d comes from the left, a and g sharp from the middle, and e from the right

#### Scenario: The wait between two Macs
- **WHEN** the wait between the two Macs has to change
- **THEN** changing one number and rendering again changes it in every sound
