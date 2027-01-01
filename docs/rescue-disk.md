# rescue disk

```bash
nix build .#nixosConfigurations.rescue-disk.config.system.build.isoImage
sudo dd if=./result/iso/rescue-disk.iso of=/dev/sdX bs=4M status=progress
```

default root password is `rescue`. see [`rescue-disk.nix`](../rescue-disk.nix).
