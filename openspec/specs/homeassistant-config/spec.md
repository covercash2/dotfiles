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
