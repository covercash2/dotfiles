# Design

## Context

the radio is `iot-radio` (`100.93.62.11`), reached as `iot-radio.faun-truck.ts.net` by `modules/zigbee_receiver.nix`, `modules/thread.nix`, and `nuenv/slzb.nu`. it is registered to the operator's account, so today it falls under `autogroup:member`. the committed policy is in `docs/network-runbook.md`. green connects to the radio's Zigbee port (6638) and Thread port (7638), and operators use its web UI on port 80. nothing needs the radio to open connections to the tailnet.

## Goals / Non-Goals

**Goals:**
- the radio cannot reach any other tailnet node
- the radio cannot expire off the tailnet
- every flow into the radio keeps working
- a bad edit fails loudly

**Non-Goals:**
- tailnet DNS or exit-node behaviour
- the radio's own Tailscale settings (its auth key is already invalidated)
- restricting which of the operator's devices may reach the radio

## Decisions

**Tag with no grants.** `tag:iot` has no rule of its own, and grants only add access, so a tagged device can initiate nothing. inbound access is unchanged: the member grant's destination is `*`, which includes tagged nodes.

**Tag through the console.** an admin adds the tag on an existing device from Machines, Edit ACL tags, with no sign-in on the radio. tagged nodes do not expire, so expiry needs no separate step.

**Policy first, tag second.** saving the policy changes nothing until the tag is applied, so the `tests` can be checked before any device is affected. the tag step is done with `journalctl -fu zigbee2mqtt` open.

**`tests` for both directions.** the radio is denied green's 5432, 22, and 443 and hoss's 22 and 11434. green is accepted to the radio's 6638, 7638, and 80.

## Risks / Trade-offs

- [the radio drops off the tailnet when tagged and Zigbee stops] → the tag is applied with z2m logs open. green's `ss` shows whether the connections survive. if they do not, see undo below
- [undoing the tag is not just removing it] → Tailscale does not let a tagged device simply become user-owned again: tag changes need a re-sign-in, and removing every tag is not allowed. the undo is a grant that gives `tag:iot` the access wanted, which is also how access is restored if the policy is too tight. re-signing the radio in would need a new auth key in its own settings
- [the same applies to `tag:foundry`] → the undo note in `docs/network-runbook.md` says removing the tag gives foundry full access again. it should say a grant is the way, so that note is corrected in this change
- [a flow into the radio is blocked] → inbound is unchanged and the `tests` include green's three ports, so this is unlikely. a failure shows up as z2m or `otbr` disconnecting

## Rollback

add a grant for `tag:iot` to the policy (for example `src autogroup:member, dst tag:iot` is already covered; to give the radio outbound access, add `src tag:iot` to the destinations needed). do not rely on removing the tag.
