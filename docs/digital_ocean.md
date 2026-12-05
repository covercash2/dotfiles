# foundry (Digital Ocean VPS)

public ingress + DNS replica. see [topology.md](./topology.md) for its role
and [`modules/foundry.nix`](../modules/foundry.nix) for the config.

## deploying

```bash
just switch-foundry
```

see the `switch-foundry` recipe in [`justfile`](../justfile) — builds on
`hoss` (which [`modules/hoss-builder.nix`](../modules/hoss-builder.nix)
signs for), deploys to `foundry` over Tailscale.

works from any machine on the tailnet, not just from `hoss` —
`--build-host` pins the build step to `hoss` regardless of where the command
runs.

## first-time `ssh` trust

```bash
ssh-keyscan foundry >> ~/.ssh/known_hosts
```

verify the fingerprint against the droplet console before trusting it.

## initial install

`foundry` was provisioned with `nixos-anywhere` — disko-based, **destructive**
(wipes the disk):

```bash
just deploy-foundry
```

reinstall only. not for routine updates.

a fresh install has **no account passwords** and accepts public keys only, so
the droplet console can't log in. the install and every later login use the
keys pinned in `configuration.nix`. after a reinstall:

- `ssh` to the public IP with your key. the host key changed, so remove the old
  `known_hosts` entry first.
- re-join the tailnet (`sudo tailscale up --advertise-exit-node`) and approve
  the exit node in the Tailscale admin console. tailscale state is wiped, so
  Prometheus scraping and Loki shipping are cut until this is done.
- for console access, set a password once over `ssh` with `sudo passwd chrash`.
  it isn't kept in the repo and is lost on the next reinstall.

## locked out of `ssh`

`foundry` accepts public keys only, and no account has a password, so the
droplet console can't log in either. the keys come from
`https://github.com/covercash2.keys` (see `configuration.nix`), fetched at
build time against a pinned hash. if the keys on GitHub change, update the
hash or the build fails.

if key login stops working:

1. in the DigitalOcean dashboard, open the droplet's **Recovery** page and
   boot from the recovery ISO.
2. mount the root filesystem and enter it (layout:
   [`modules/foundry-disk.nix`](../modules/foundry-disk.nix)):

   ```bash
   mount /dev/disk/by-partlabel/disk-vda-root /mnt
   nixos-enter --root /mnt
   ```

   if `nixos-enter` isn't on the ISO, `chroot /mnt` works for the steps below.
3. get a way back in, then reboot from disk:
   - a key: append it to `/home/chrash/.ssh/authorized_keys` (sshd reads it in
     addition to the declared keys), or
   - a console password: `passwd chrash`.
4. log in and fix the cause in the repo, then redeploy. changes made inside the
   chroot are overwritten by the next switch.

DigitalOcean's "reset root password" needs the DO guest agent, which a
`nixos-anywhere` install doesn't include — don't rely on it.

before changing `sshd` or accounts, keep a second `ssh` session open and
check that a fresh key login works before closing it.

## home-manager only

for home-manager-only changes, run directly on `foundry` instead:

```bash
just home-foundry
```
