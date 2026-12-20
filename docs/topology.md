# network topology

## machines

| Host | Role | Config |
|------|------|--------|
| `eve` | personal MacBook — primary workstation | [`flake.nix` → `homeConfigurations.eve`](../flake.nix) |
| `boxer` | work MacBook (Walmart) | [`flake.nix` → `homeConfigurations.boxer`](../flake.nix) |
| `green` | homelab server — 16 GB RAM, GTX 1060 | [`modules/green.nix`](../modules/green.nix) |
| `hoss` | workstation / build machine — 64 GB RAM, RTX 4090 | [`modules/hoss.nix`](../modules/hoss.nix) |
| `wall-e` | desktop | [`modules/wall-e.nix`](../modules/wall-e.nix) |
| `foundry` | VPS (Digital Ocean) — public ingress, DNS replica | [`modules/foundry.nix`](../modules/foundry.nix) |
| `rescue-disk` | bootable recovery ISO | [`rescue-disk.nix`](../rescue-disk.nix) |

`eve` and `boxer` are macOS with standalone home-manager — no NixOS.
all NixOS machines share [`configuration.nix`](../configuration.nix) as a base.

---

## physical network

```mermaid
graph TD
    internet([Internet])
    router[Router\n192.168.1.1]

    subgraph lan[LAN — 192.168.1.0/24]
        green[green\n192.168.1.187]
        hoss[hoss\n192.168.1.184]
        walle[wall-e\nDHCP]
    end

    subgraph remote[Remote]
        foundry[foundry\n45.55.44.173]
        eve[eve\nmacOS]
        boxer[boxer\nmacOS]
    end

    internet --> router
    router --> green & hoss & walle
    internet --> foundry

    foundry -. Tailscale .-> green
    eve -. Tailscale .-> green & hoss
    boxer -. Tailscale .-> green & hoss
```

`hoss` has Wake-on-LAN enabled on `enp5s0`. `green` has a JetKVM attached for
out-of-band console access. `hoss` has no out-of-band management.

---

## traffic ingress

```mermaid
graph LR
    browser([Browser / Client])

    subgraph foundry_node[foundry — public]
        fcaddy[Caddy]
    end

    subgraph green_node[green — LAN / Tailscale]
        gcaddy[Caddy]
        services[Services]
    end

    browser -->|foundry.covercash.dev\npublic DNS| fcaddy
    browser -->|"*.green.chrash.net\nlocal DNS → AdGuard"| gcaddy
    fcaddy -->|"green.faun-truck.ts.net\nTailscale"| gcaddy
    gcaddy --> services
```

`foundry` acts as a public-facing reverse proxy — it forwards to `green` over
Tailscale. internal clients reach `green` directly via AdGuard DNS.
see [`modules/foundry.nix`](../modules/foundry.nix) and [`modules/green.nix`](../modules/green.nix).

### exposure

every `green` vhost imports the `tailnet_only` snippet (`modules/green.nix`),
which answers `403` to anything outside Tailscale and `green` itself.

- **open to the LAN on green:** `22`, `53`, `80`, `443`, and the ports of the
  media and automation services in `networking.firewall.allowedTCPPorts`.
  the AdGuard UI (`3000`), the Matter websocket (`5580`) and the OTBR ports
  (`8080`, `8081`) are not; Home Assistant reaches them over localhost.
- **tailnet only:** Postgres (`5432`, bound to loopback and `green`'s tailnet
  address), `node_exporter` (`9100`), Loki and the other web UIs through Caddy.
- **loopback only:** Ollama on `hoss` (`11434`).

check the list with
`nix eval --json .#nixosConfigurations.green.config.networking.firewall.allowedTCPPorts`.

---

## green — services

all services are proxied by Caddy with TLS from the shared homelab CA.
routes are declared in [`modules/green.nix`](../modules/green.nix) under `services.green.routes`.

```mermaid
graph LR
    caddy[Caddy\nmodules/green.nix]

    caddy --> portal[green auth portal\nhome.green.chrash.net]
    caddy --> adguard[AdGuard Home\nadguard.green.chrash.net]
    caddy --> grafana[Grafana\ngrafana.green.chrash.net]
    caddy --> prometheus[Prometheus\nprometheus.green.chrash.net]
    caddy --> alertmanager[Alertmanager\nalertmanager.green.chrash.net]
    caddy --> ha[Home Assistant\nhomeassistant.green.chrash.net]
    caddy --> frigate[Frigate\nfrigate.green.chrash.net]
    caddy --> foundry_vtt[FoundryVTT\nfoundry.green.chrash.net]
    caddy --> zwave[Z-Wave JS UI\nzwave.green.chrash.net]
    caddy --> pgadmin[pgAdmin\ndb.green.chrash.net]
    caddy --> miniflux[Miniflux\nminiflux.green.chrash.net]
    caddy --> ntfy[ntfy\nntfy.green.chrash.net]
    caddy --> ultron[Ultron\nultron.green.chrash.net]
```

---

## monitoring

defined in [`modules/green.nix`](../modules/green.nix).

```mermaid
graph TD
    prom[Prometheus]
    grafana[Grafana]
    am[Alertmanager]
    ntfy[ntfy]

    prom -->|scrape localhost:9090| prom
    prom -->|scrape localhost:9100| green_ne[node_exporter @ green]
    prom -->|scrape hoss:9100| hoss_ne[node_exporter @ hoss]
    prom -->|scrape foundry:9100| foundry_ne[node_exporter @ foundry]
    prom -->|scrape localhost:8123| ha[Home Assistant]

    prom --> am --> ntfy
    prom --> grafana

    loki[Loki]
    vector_green[Vector @ green]
    vector_hoss[Vector @ hoss]
    vector_foundry[Vector @ foundry]

    vector_green -->|journal, localhost:3100| loki
    vector_hoss -->|journal, https via Caddy| loki
    vector_foundry -->|journal, https via Caddy| loki
    loki --> grafana
```

node_exporter runs as the native NixOS module on each machine, on the
tailnet only. see [`modules/node-exporter.nix`](../modules/node-exporter.nix).

logs are shipped by Vector ([`modules/log-shipper.nix`](../modules/log-shipper.nix)) to Loki on green.
see [logging.md](./logging.md) for querying and retention.

---

## iot / home automation

defined in [`modules/green.nix`](../modules/green.nix), [`modules/zigbee_receiver.nix`](../modules/zigbee_receiver.nix), [`modules/z-wave_receiver.nix`](../modules/z-wave_receiver.nix), [`modules/thread.nix`](../modules/thread.nix).

```mermaid
graph TD
    zigbee[Zigbee USB adapter]
    zwave[Z-Wave USB adapter]
    threadradio[SLZB-MR1U 2nd radio]
    z2m[zigbee2mqtt]
    zwavejs[Z-Wave JS UI]
    otbr[otbr]
    matterserver[matter-server]
    mqtt[MQTT broker :1883]
    ha[Home Assistant]
    frigate[Frigate NVR]
    cameras[IP cameras]

    zigbee --> z2m --> mqtt
    zwave --> zwavejs --> mqtt
    threadradio --> otbr --> matterserver
    cameras --> frigate --> mqtt
    mqtt --> ha
    matterserver --> ha
    frigate --> ha
```

Matter/Thread onboarding — see [docs/matter-thread.md](./matter-thread.md).
Zigbee network and rebuild — see [docs/zigbee.md](./zigbee.md).
Home Assistant's config and custom integrations — see [docs/homeassistant.md](./homeassistant.md).

Home Assistant runs unprivileged, with only `NET_RAW` added for DHCP discovery
([`modules/homeassistant.nix`](../modules/homeassistant.nix)). its radios live in
the other containers, which is why it needs no devices. `otbr` keeps its own
capability list in [`modules/thread.nix`](../modules/thread.nix). a new
permission error in the Home Assistant log after a change is the signal to add
one capability, not to restore `privileged`.

---

## DNS and TLS

- **primary DNS**: AdGuard Home on `green` — [`modules/adguard.nix`](../modules/adguard.nix)
- **DNS replica**: AdGuard on `foundry`, synced from `green` — [`modules/adguardhome-sync.nix`](../modules/adguardhome-sync.nix), [`modules/adguard-replica.nix`](../modules/adguard-replica.nix)
- **internal CA**: `certs/ca.pem` distributed to all machines via `security.pki.certificates` — [`modules/shared-ca.nix`](../modules/shared-ca.nix)
- **cert issuance**: `mkcert-shared` auto-issues certs per-machine — [`modules/certificates.nix`](../modules/certificates.nix)

---

## nix build infrastructure

`hoss` is a trusted remote builder — other machines can offload heavy builds to it.
setup: [`modules/hoss-builder.nix`](../modules/hoss-builder.nix).
public signing key registered in [`configuration.nix`](../configuration.nix) under `extra-trusted-public-keys`.
