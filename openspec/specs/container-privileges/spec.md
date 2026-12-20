# container-privileges Specification

## Purpose

define which containers on green run with elevated privileges, so a compromise of a container that runs third-party code does not become root on the host.

## Requirements

### Requirement: Home Assistant is not privileged
the Home Assistant container SHALL NOT run in privileged mode, and SHALL be granted only the Linux capabilities and mounts that an integration in use has been shown to need.

#### Scenario: container flags
- **WHEN** the Home Assistant container's configuration is inspected
- **THEN** it is not privileged, and no capability or device is granted beyond the ones the configuration lists

#### Scenario: integrations keep working
- **WHEN** the container has been restarted without `privileged`
- **THEN** the MQTT, Matter, Thread (OTBR), and Prometheus integrations are loaded and report no permission errors

#### Scenario: a needed capability is missing
- **WHEN** an integration fails with a permission error after the change
- **THEN** only the capability that integration needs is added, not `privileged`

### Requirement: Home Assistant's dbus mount is usable
the dbus socket directory SHALL be mounted into the Home Assistant container at `/run/dbus`, the path the container's software reads.

#### Scenario: mount path
- **WHEN** the container's mounts are inspected
- **THEN** the host's `/run/dbus` appears inside the container at `/run/dbus`, read-only
