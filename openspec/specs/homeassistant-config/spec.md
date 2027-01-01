# homeassistant-config Specification

## Purpose

define which parts of Home Assistant's configuration come from the repo, so green can be rebuilt with the same automations, scenes, scripts and integrations, and a change to them is reviewed and can be rolled back.

## Requirements

### Requirement: Configuration comes from the repo
the container's `configuration.yaml`, `automations.yaml`, `scenes.yaml`, `scripts.yaml` and `pyscript` directory SHALL be the files in the repo, mounted read-only.

#### Scenario: files match the repo
- **WHEN** the container's `/config/automations.yaml` is read
- **THEN** it is the same file as `homeassistant/automations.yaml` in the repo at the deployed revision

#### Scenario: UI edits do not persist
- **WHEN** an automation, scene or script is saved from the Home Assistant UI
- **THEN** Home Assistant refuses the save and the repo's file is unchanged

#### Scenario: a repo change reaches Home Assistant
- **WHEN** a change to `homeassistant/scripts.yaml` is deployed
- **THEN** the changed script is present after Home Assistant restarts

### Requirement: Custom integrations are pinned
the `frigate`, `dreame_vacuum` and `pyscript` custom integrations SHALL come from a pinned upstream revision, mounted read-only under `custom_components`.

#### Scenario: versions match
- **WHEN** the integration versions are read from their `manifest.json`
- **THEN** they are 5.15.6, v2.0.3 and 2.1.1

#### Scenario: integrations load
- **WHEN** Home Assistant has restarted after the deploy
- **THEN** the Frigate, Dreame Vacuum and Pyscript integrations are loaded and report no errors

### Requirement: State and secrets stay out of the repo
`secrets.yaml`, the `.storage` directory and the recorder database SHALL remain on disk only. the repo SHALL NOT hold them and the deploy SHALL NOT replace them.

#### Scenario: state survives a deploy
- **WHEN** the config is deployed
- **THEN** dashboards, helpers, integration entries and entity history are unchanged

#### Scenario: UI-managed dashboards survive a deploy
- **WHEN** the config is deployed
- **THEN** the UI-managed `Overview` and `Map` dashboards are still listed and unchanged

### Requirement: The public dashboard comes from the repo
the `home-overview` dashboard SHALL be a YAML dashboard whose file is in the repo, mounted read-only, and its cards SHALL refer only to entities that exist.

#### Scenario: file matches the repo
- **WHEN** the dashboard's file in the container is read
- **THEN** it is the same file as `homeassistant/dashboards/home-overview.yaml` in the repo at the deployed revision

#### Scenario: no stale entities
- **WHEN** the dashboard is opened after the deploy
- **THEN** no card shows an entity as unavailable because its id does not exist, except entities listed as unresolved in the change's design

#### Scenario: a repo change reaches the dashboard
- **WHEN** a card is changed in the repo and deployed
- **THEN** the changed card appears after the dashboard is refreshed

### Requirement: Private cards stay out of the repo
cards that show account balances, the vehicle, or other personal data SHALL NOT be in the repo. they SHALL stay in a UI-managed dashboard.

#### Scenario: the repo has no private entities
- **WHEN** the files under `homeassistant/dashboards/` are searched for account, balance, vehicle or `simplefin` entity ids
- **THEN** none are found

#### Scenario: private cards keep working
- **WHEN** the UI-managed `Overview` dashboard is opened after the deploy
- **THEN** its finance and vehicle cards are as before

### Requirement: The custom card is pinned
the `weather-radar-card` custom card SHALL come from a pinned upstream revision, mounted read-only, and SHALL be registered from the YAML resources list.

#### Scenario: the card loads
- **WHEN** the public dashboard is opened after the deploy
- **THEN** the weather radar card renders and the browser console shows no failed resource load

### Requirement: The button panel survives a rejoin
the button panel automation SHALL trigger on the device's MQTT action topic, not on a Home Assistant registry device id.

#### Scenario: panel pressed
- **WHEN** the button panel reports a single press of button 1 or button 2
- **THEN** the matching scene runs

#### Scenario: panel rejoined
- **WHEN** the panel is removed and rejoined under the same friendly name
- **THEN** the automation still triggers without being edited

### Requirement: The change can be rolled back
the files on disk SHALL be left as they were before the deploy, so removing the mounts restores them.

#### Scenario: rollback
- **WHEN** the mounts are removed and green is switched
- **THEN** Home Assistant reads the files on disk as they were before the deploy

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

### Requirement: Unavailable home devices are reported
a home device that stays unavailable SHALL raise an alert that reaches the same notification channel as the other host alerts, one alert per device, and a healthy device SHALL NOT raise one.

#### Scenario: a device goes quiet
- **WHEN** a Zigbee home device has been unavailable in Home Assistant for one hour
- **THEN** an alert fires naming the device

#### Scenario: a sleeping sensor reports on its usual schedule
- **WHEN** a battery sensor reports once an hour
- **THEN** it is not marked unavailable between reports and no alert fires

#### Scenario: a dead battery
- **WHEN** a sensor's battery has died and the sensor has been silent past its availability timeout
- **THEN** the unavailable-device alert fires, although `LowSensorBattery` cannot

#### Scenario: personal devices are not alerted
- **WHEN** a phone, tablet, laptop or kiosk becomes unavailable
- **THEN** no alert fires

### Requirement: A down Zigbee bridge is one alert
when the zigbee2mqtt bridge or the Zigbee radio is unreachable for five minutes, one critical alert SHALL fire, and the per-device alerts SHALL be suppressed while it is firing.

#### Scenario: the bridge stops
- **WHEN** zigbee2mqtt stops and every Zigbee device becomes unavailable
- **THEN** one critical alert fires and no per-device alert is sent

#### Scenario: the bridge returns
- **WHEN** the bridge is reachable again
- **THEN** the critical alert resolves and device alerts resume for any device still unavailable
