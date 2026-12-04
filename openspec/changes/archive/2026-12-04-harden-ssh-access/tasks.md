# Tasks

## 1. Key-only SSH

- [x] 1.1 set `PasswordAuthentication = false` and `KbdInteractiveAuthentication = false` in `modules/openssh.nix`, and verify `nix eval .#nixosConfigurations.{green,hoss,foundry}.config.services.openssh.settings` shows both false for all three
- [x] 1.2 deploy green, open a second SSH session by key, and verify `ssh -o PreferredAuthentications=none green true` reports only `publickey`; repeat for hoss
- [x] 1.3 with the DigitalOcean console open, deploy foundry and verify `ssh -o PreferredAuthentications=none nobody@45.55.44.173 true` reports only `publickey` and a key login still works

## 2. Remove plaintext passwords

- [x] 2.1 delete both `initialPassword` lines in `modules/foundry.nix` and verify `grep -rn initialPassword modules configuration.nix` prints nothing
- [x] 2.2 document the foundry recovery path (DigitalOcean password reset or recovery ISO) in `docs/digital_ocean.md` and verify the steps read correctly against the dashboard

## 3. fail2ban

- [x] 3.1 replace the hostname `ignoreIP` entries with `100.64.0.0/10` and `fd7a:115c:a1e0::/48`, enable `bantime-increment`, and verify `nix eval .#nixosConfigurations.foundry.config.services.fail2ban` shows the ranges and the increment setting
- [x] 3.2 after deploying, run `sudo fail2ban-client get sshd ignoreip` on each host and verify both tailnet ranges are listed
