# zigbee

green runs `zigbee2mqtt` (z2m) against the SLZB-MR1U's Zigbee radio, over the
network. see [`modules/zigbee_receiver.nix`](../modules/zigbee_receiver.nix)
for the config and [matter-thread.md](./matter-thread.md) for the other radio.

## radios

the SLZB-MR1U carries two chips, and which role each plays is firmware on the
radio, set in its web UI, not in this repo:

- **EFR32MG21** runs Zigbee. z2m talks to it with the `ember` adapter.
- **CC2652P7** runs Thread. `otbr` talks to it
  ([`modules/thread.nix`](../modules/thread.nix)).

ports and baud rates are in those two modules. a mismatch between the baud
rate there and the one the radio shows for that port makes `otbr` fail with
`Init() ... Failure` and no other hint. the radio is reached by its tailnet
name, see [network-runbook.md](./network-runbook.md).

## what is in the config, and what is not

- **in the repo:** channel, PAN ID, extended PAN ID, and every device's address
  with its friendly name. rebuilding from the repo gives z2m the same network
  and the same names.
- **in `sops`:** the network key (`zigbee_network_key`, a list of 16 numbers,
  rendered into the data directory as `zigbee-network.yaml`).
- **by hand:** the MQTT login, in `secret.yaml` in z2m's data directory.
- **not declarable:** which devices have joined. that is `database.db` in the
  data directory, and it is rebuilt by rejoining devices.

## rebuilding the network

if `database.db` is gone, or the coordinator is replaced:

1. stop z2m (`sudo systemctl stop zigbee2mqtt`) before touching its data
   directory, and copy the directory first (`sudo cp -a`).
2. start z2m. with the same channel, PAN ID, extended PAN ID and key, it
   brings the network up with `Currently 0 devices are joined`.
3. enable "Permit join (All)" in the z2m frontend. the window is a few minutes.
4. power-cycle each mains device (lights, plugs), a few at a time. press the
   pairing button on battery devices. each shows up under its friendly name.
5. check the joined count against the number of devices in the config.

lights that do not rejoin on their own need a factory reset, which is
device-specific.

## gotchas

- **moving `coordinator_backup.json` while z2m is running.** a crash-looping
  z2m picks the change up within seconds. with no backup it forms a new random
  network and clears `database.db`. always stop z2m first.
- **Z-Stack backups don't restore onto Ember.** z2m refuses with
  `Current backup file is not for EmberZNet stack`. that is why the network
  settings are in the config instead.
- **a reset clears the device list.** `zigbee-herdsman started (reset)` in the
  log means the database was cleared, even though the network parameters are
  unchanged.
- **power and energy sensors stay unavailable after a restart** until the
  device next reports.
- **availability timeouts.** mains devices are pinged and marked offline after
  10 minutes, battery devices after 25 hours, since they only report when they
  wake. a 1 minute timeout marked a sensor that reports hourly offline for most
  of every hour. the alerts are in [homeassistant.md](./homeassistant.md).
