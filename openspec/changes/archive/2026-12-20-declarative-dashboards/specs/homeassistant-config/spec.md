# Spec Delta

## ADDED Requirements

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

## MODIFIED Requirements

### Requirement: State and secrets stay out of the repo
`secrets.yaml`, the `.storage` directory and the recorder database SHALL remain on disk only. the repo SHALL NOT hold them and the deploy SHALL NOT replace them.

#### Scenario: state survives a deploy
- **WHEN** the config is deployed
- **THEN** dashboards, helpers, integration entries and entity history are unchanged

#### Scenario: UI-managed dashboards survive a deploy
- **WHEN** the config is deployed
- **THEN** the UI-managed `Overview` and `Map` dashboards are still listed and unchanged
