# Spec Delta

## ADDED Requirements

### Requirement: Unavailable home devices are reported
a home device that stays unavailable SHALL raise an alert that reaches the same notification channel as the other host alerts, one alert per device, and a healthy device SHALL NOT raise one.

#### Scenario: a device goes quiet
- **WHEN** a Zigbee or Z-Wave home device has been unavailable in Home Assistant for one hour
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
