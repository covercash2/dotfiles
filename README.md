# dotfiles

Flake-based [NixOS] + [home-manager] configuration for multiple hosts.
fully (mostly) declarative configuration
for my homelab and other personal devices.

## hosts

hosts and their module composition are defined in [`flake.nix`](./flake.nix).

## rebuilding

```bash
just switch     # NixOS (autodetects hostname)
just home       # macOS standalone home-manager
just --list     # all available recipes
```

hosts without a local repo copy (e.g. VPS) pull directly from GitHub:

```bash
sudo nixos-rebuild switch --flake github:covercash2/dotfiles#<host>
```

## docs

the documentation is in [`docs/`](./docs/README.md).
conventions for writing it are in [docs/styleguide.md](./docs/styleguide.md) and [AGENTS.md](./AGENTS.md).

[NixOS]: https://nixos.org
[home-manager]: https://github.com/nix-community/home-manager
