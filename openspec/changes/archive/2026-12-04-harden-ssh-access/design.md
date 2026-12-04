# Design

## Context

all three hosts import `modules/openssh.nix`, which sets `PasswordAuthentication = true` and `KbdInteractiveAuthentication = true`. authorized keys come from `github.com/covercash2.keys`, pinned by hash in `configuration.nix`. fail2ban lists `green`, `hoss`, and `eve` by name in `ignoreIP`. `initialPassword` only takes effect when an account is first created, so the live accounts' passwords are unknown from the repo.

## Goals / Non-Goals

**Goals:**
- keys only, on all hosts, from the one shared module
- no secrets-shaped strings in the repo

**Non-Goals:**
- changing passwordless `sudo` (needed for remote `nixos-rebuild`)
- moving the SSH port or adding 2FA

## Decisions

**One setting in the shared module.** `modules/openssh.nix` is already imported everywhere, so the change is two lines and cannot drift between hosts.

**Remove `initialPassword` instead of replacing it.** with key-only SSH it is dead weight, and a plaintext password in a repo is a leak whether or not it is still valid. a fresh install authenticates with the pinned keys.

**Tailnet range, not hostnames, in `ignoreIP`.** hostnames resolve once at fail2ban start and silently fail if MagicDNS is not up yet. `100.64.0.0/10` and `fd7a:115c:a1e0::/48` are always correct. this exempts every tailnet device, which is acceptable for a single-user tailnet.

**`bantime-increment` over a longer fixed ban.** a fixed long ban punishes a typo, escalation does not.

## Risks / Trade-offs

- [lockout if key auth breaks] → deploy green and hoss first (KVM available), confirm a second session logs in by key before closing the first, and do foundry last with the DigitalOcean console open
- [no account has a console password, so a broken key login means no way in] → boot the DigitalOcean recovery ISO, `chroot`, and fix it; the dashboard's root-password reset needs the DO guest agent, which a `nixos-anywhere` install lacks, so don't rely on it; document this in `docs/digital_ocean.md`
- [exempting the whole tailnet from bans] → acceptable now; revisit if other people join the tailnet
