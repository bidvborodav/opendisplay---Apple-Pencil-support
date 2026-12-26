# session-ending Specification

## Purpose

Lets a receiver tell a session that the person ended from one that restarts or broke, so that it can react in the right way.

## Requirements

### Requirement: The sender says why it closes a session
When the person ends a session, or a setting restarts it, the sender SHALL send the message `ending` before it closes the connection. Its field `why` is `ended` or `restart`.

#### Scenario: The person disconnects
- **WHEN** the person disconnects a device
- **THEN** the receiver gets `ending` with `ended` before the connection closes

#### Scenario: A setting restarts the sessions
- **WHEN** a new mode or quality restarts a session
- **THEN** the receiver gets `ending` with `restart` before the connection closes

#### Scenario: The sender quits
- **WHEN** the person quits OpenDisplay One, changes its mode or reopens it while a device is connected
- **THEN** the receiver gets `ending` with `ended`

#### Scenario: Any other end
- **WHEN** a session ends for another reason, is tried again, or moves to another connection
- **THEN** no `ending` is sent

#### Scenario: The connection is already gone
- **WHEN** the connection broke before the session ends
- **THEN** no message is sent, and closing the session takes no longer than before

### Requirement: The message is a courtesy
A receiver MUST NOT rely on `ending`, and MUST treat a connection that closes without it as before.

#### Scenario: An older sender
- **WHEN** a sender without this message closes the connection
- **THEN** the receiver returns to waiting as before, and the reason is unknown

#### Scenario: An unknown reason
- **WHEN** `why` is missing or has another value
- **THEN** the receiver treats the reason as unknown

#### Scenario: An older receiver
- **WHEN** a receiver without this message gets it
- **THEN** it ignores the message, and the session ends as before

### Requirement: The reason belongs to one session
A receiver SHALL forget the reason when the next session has started, or 10 seconds after a restart was announced.

#### Scenario: The session comes back after a restart
- **WHEN** a picture arrives within 10 seconds after `restart`
- **THEN** the receiver treats it as the same session, continued

#### Scenario: The restart never comes back
- **WHEN** a picture arrives later than 10 seconds after `restart`
- **THEN** the receiver treats it as a new session
