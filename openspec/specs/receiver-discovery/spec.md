# receiver-discovery Specification

## Purpose

Lets a person trust the list of devices: a receiver on it can be reached, and one that has gone leaves the list soon.

## Requirements

### Requirement: A receiver that has gone leaves the list
The sender SHALL have the announcement of a receiver checked again when a session with it was closed or lost, and when a connection attempt to it times out. A receiver that does not answer the check SHALL leave the list.

#### Scenario: A press on a receiver that has gone
- **WHEN** a connection attempt to a listed receiver times out and the receiver does not answer
- **THEN** the receiver leaves the list within 20 seconds after the timeout

#### Scenario: The receiver's Mac is shut down
- **WHEN** a session was closed by the receiver, and its Mac no longer answers 5 seconds later
- **THEN** the receiver leaves the list within 20 seconds after that

#### Scenario: The receiver is still there
- **WHEN** the check runs and the receiver answers
- **THEN** it stays on the list

### Requirement: An attempt ends with its receiver
A session on the network that has not connected yet SHALL end when its receiver is no longer announced for 3 seconds.

#### Scenario: Connected by itself to a receiver that has gone
- **WHEN** the sender tries to connect and the receiver leaves the list
- **THEN** the attempt ends, and the sender connects again by itself when the receiver returns

#### Scenario: Waiting for a device to wake
- **WHEN** the device sleeps and is not announced
- **THEN** the session keeps waiting for it, as before
