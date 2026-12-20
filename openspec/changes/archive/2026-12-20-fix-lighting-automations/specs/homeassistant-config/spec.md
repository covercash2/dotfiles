# Spec Delta

## ADDED Requirements

### Requirement: Lighting scenes do what their names say
the scenes in the repo SHALL be defined by hand with explicit ids, SHALL NOT carry `unavailable` states, and every scene entity an automation calls SHALL exist.

#### Scenario: shut it down
- **WHEN** the `shut it down` scene is turned on
- **THEN** every light in the house is off, and `remote.imax` and `media_player.imax` are off

#### Scenario: dim lights
- **WHEN** the `dim lights` scene is turned on
- **THEN** each light it names ends up on at its dim brightness, not skipped

#### Scenario: automations call existing scenes
- **WHEN** the Home Assistant log is read after each automation has run
- **THEN** it has no error about a missing scene

### Requirement: Leaving turns the lights off
the lights SHALL turn off when the person leaves home.

#### Scenario: leaving
- **WHEN** `person.chris_overcash` changes from `home` to `not_home`
- **THEN** the `shut it down` scene runs with a 20 second transition

### Requirement: Arriving turns the lights on only after dark
the lights SHALL turn on when the person arrives home, and only when the sun is below the horizon.

#### Scenario: arriving after dark
- **WHEN** the person changes from `not_home` to `home` and the sun is below the horizon
- **THEN** the `full lights` scene runs with a 30 second transition

#### Scenario: arriving in daylight
- **WHEN** the person changes from `not_home` to `home` and the sun is above the horizon
- **THEN** no scene runs

### Requirement: Night turns the lights off and morning fades them in
the lights SHALL turn off at 22:00 and fade in at 05:14, every day.

#### Scenario: night
- **WHEN** the time is 22:00
- **THEN** the `shut it down` scene runs with a 60 second transition

#### Scenario: morning
- **WHEN** the time is 05:14
- **THEN** the `full lights` scene runs with a 60 second transition, so the lights rise gradually

### Requirement: Low sensor batteries are reported
a battery below 20 percent in a home sensor SHALL raise an alert that reaches the same notification channel as the other host alerts.

#### Scenario: low battery
- **WHEN** a home sensor reports a battery level under 20 percent for 30 minutes
- **THEN** an alert fires naming the sensor

#### Scenario: personal devices are not alerted
- **WHEN** a phone, tablet or laptop reports a low battery to Home Assistant
- **THEN** no alert fires
