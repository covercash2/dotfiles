# home-manager

user config lives in [`home/`](../home/). host-specific values (e.g. git email)
are passed via `specialArgs.hostname` — see [`flake.nix`](../flake.nix).
`just home` applies it on macOS, see the [README](../README.md#rebuilding).
