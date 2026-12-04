# Proposal

## Why

foundry is on the public internet. its sshd offers `publickey,password,keyboard-interactive`, its config sets `initialPassword = "foundry"` for root and `chrash`, and wheel has passwordless `sudo`, so one guessed password is root. green and hoss share the same sshd settings. all three already have key-based login from the pinned GitHub keys, so passwords add risk and no capability.

## What Changes

- disable SSH password and keyboard-interactive authentication on every host
- remove the plaintext `initialPassword` lines from `modules/foundry.nix`
- make fail2ban exempt the tailnet by address range instead of by hostname, and lengthen bans for repeat offenders

## Capabilities

### New Capabilities
- `ssh-access`: how hosts authenticate SSH logins and throttle failed ones

### Modified Capabilities

## Impact

- `modules/openssh.nix`, `modules/foundry.nix`, `configuration.nix` (fail2ban)
- risk of lockout if key login is broken; recovery is the DigitalOcean console for foundry and the KVM for green and hoss
