# Tasks

## 1. Read and draft

- [x] 1.1 copy the current tailnet policy from the admin console into the scratch notes and verify it is the permissive default or note what restrictions exist
- [x] 1.2 draft the policy: a `tag:foundry` owner entry, foundry allowed only to `tcp:443`, `tcp:30000`, and `udp:5354` on green, and the existing reverse flows (Prometheus, AdGuard sync, SSH) kept; verify the draft validates in the console's policy editor

## 2. Tests and apply

- [x] 2.1 add `tests` for each required flow (foundry to green 443, 30000 and 5354) and each denied flow (foundry to green 5432, foundry to hoss, foundry to green 9090) and verify the editor reports them passing
- [x] 2.2 apply the policy first (foundry is still a member device, so nothing changes), then tag foundry in the console, with a second console session open, and verify `tailscale status` on foundry still shows green and hoss as peers

## 3. Verify

- [x] 3.1 load `https://covercash.dev` and `https://foundry.covercash.dev` and verify both still serve through foundry
- [x] 3.2 run `nc -zv -w 3 100.64.163.18 5432` from foundry and verify it fails, and `nc -zv -w 3 100.64.163.18 443` and `nc -zv -w 3 100.64.163.18 30000` and verify both succeed
- [x] 3.3 verify Prometheus shows the foundry target `up`, AdGuard sync still completes, and `{host="foundry"}` is still receiving lines in Loki

## 4. Record

- [x] 4.1 save the final policy text in `docs/network-runbook.md` (or `docs/tailscale-acl.md`) and verify it matches the console
