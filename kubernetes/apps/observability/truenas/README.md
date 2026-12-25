# TrueNAS monitoring

Prometheus scrapes two exporters that run as a custom app on the TrueNAS server.
Flux does not manage that app, so it has to be installed and updated by hand.

| Exporter          | Port | Provides                                      |
|-------------------|------|-----------------------------------------------|
| node-exporter     | 9100 | CPU, memory, network, filesystems, pool state |
| smartctl-exporter | 9633 | Disk SMART data                               |

## Install on TrueNAS

Go to **Apps → Discover Apps → ⋮ → Install via YAML**, name the app `exporters` and paste:

```yaml
services:
  node-exporter:
    image: quay.io/prometheus/node-exporter:v1.13.1
    command:
      - --path.rootfs=/host
      - --path.procfs=/host/proc
      - --path.sysfs=/host/sys
      - --collector.filesystem.mount-points-exclude=^/(dev|proc|sys|run|var/lib/docker|mnt/\.ix-apps)($$|/)
    network_mode: host
    pid: host
    restart: unless-stopped
    volumes:
      - /:/host:ro,rslave
  smartctl-exporter:
    image: quay.io/prometheuscommunity/smartctl-exporter:v0.15.0
    user: "0"
    privileged: true # raw disk access
    ports:
      - "9633:9633"
    restart: unless-stopped
```

The `$$` is Compose escaping for a single `$`.

The endpoints have no authentication. Restrict both ports to the cluster nodes if untrusted
devices can reach the NAS.

## Verify

```sh
curl -s http://<truenas-ip>:9100/metrics | grep zpool_state
curl -s http://<truenas-ip>:9633/metrics | grep -m5 smartctl_device
```

Both targets should then be **UP** in Prometheus under **Status → Target health**.

## Notes

- Install the app before deploying this folder, otherwise `TrueNASDown` fires.
- The NAS address comes from `LAN_TRUENAS_IP` in `cluster-settings`.
- The Grafana dashboard is `app/resources/truenas.json`. It is specific to this server: pool names,
  drive models and the `enp4s0` network interface are hardcoded.
- `ZfsPoolLowSpace` and `ZfsPoolMissing` match pools by name. Update the rules when pools change.
- `NodeMemoryHighUtilization` is silenced for the NAS in the Alertmanager config, because it counts
  the ZFS ARC as used memory. `TrueNASMemoryLow` replaces it.
- Replication, snapshot task and scrub events are not covered. Configure those in the TrueNAS
  alert settings.
