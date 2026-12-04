# Tasks

## 1. Verify the behavior the spec now describes

- [x] 1.1 from hoss, run `curl -s https://loki.green.chrash.net/ready` and verify it prints `ready` with no certificate error
- [x] 1.2 from hoss, run `curl -s -m 5 http://green.faun-truck.ts.net:3100/ready` and verify the connection is refused or times out
- [ ] 1.3 from a client outside the tailnet that can resolve and reach `loki.green.chrash.net`, run `curl -s -o /dev/null -w '%{http_code}' https://loki.green.chrash.net/ready` and verify it prints `403`
- [ ] 1.4 on hoss and foundry, run `journalctl -u vector --since "10 min ago"` and verify there are no TLS or connection errors, and that `{host="hoss"}` and `{host="foundry"}` return recent lines in Grafana Explore

## 2. Docs

- [x] 2.1 verify `docs/logging.md` and `docs/topology.md` describe the HTTPS endpoint (`grep -n 'loki.green.chrash.net\|https via Caddy' docs/logging.md docs/topology.md` shows both)
