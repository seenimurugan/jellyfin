# Jellyfin — media server

[Jellyfin](https://jellyfin.org) is a self-hosted media server for movies, TV shows, and music. Streams to phones, TVs, and browsers. Off-the-shelf app via Helm chart — no custom code.

Source: `/Users/nila/Developer/apps/jellyfin/`

**On this page:** [Access](#access) · [Initial credentials](#initial-credentials) · [What it does](#what-it-does) · [Stack & framework](#stack--framework) · [Storage](#storage) · [See also](#see-also) · [File reference](#file-reference)

---

## Access

| Where | URL |
|---|---|
| **iPhone / family on Tailscale** | https://jellyfin.stoat-perch.ts.net |
| **TV on home WiFi (no Tailscale)** | http://192.168.68.57:8096 *(only when the port-forward is running)* |
| **This Mac (browser, localhost)** | http://localhost:8096 *(same condition)* |
| **Cluster DNS** (other pods / Mac shell) | http://jellyfin.homelab.svc.cluster.local:8096 |
| **Ad-hoc debug port-forward** | `kubectl -n homelab port-forward svc/jellyfin 8096:8096` |

---

## Initial credentials

Jellyfin is set up on first visit via the web wizard — create an admin account with any username and password. There is no pre-seeded default. See [USAGE → Initial setup](USAGE.md#initial-setup) for the walkthrough.

---

## What it does

- Stream movies and TV shows to any screen (phone/TV/browser) — no transcoding required for modern clients.
- Tamil Movies library fed by the [moviesda scraper](../moviesda/README.md).
- English movies library managed by the [arr stack](../arrstack/arr-stack.md) (Radarr + qBittorrent).
- Large-file tiering: files >3 GB are moved to the external HDD by the Storage Console CronJob and served via a propagation-safe `/hdd-root` mount (self-healing on HDD unplug/replug — no pod restart needed).

---

## Stack & framework

| Layer | Tech |
|---|---|
| App | Jellyfin (.NET) — official Docker image `docker.io/jellyfin/jellyfin` |
| Deploy | Helm chart `jellyfin/jellyfin` |
| Storage (config) | PVC on `local-path` (VM ext4) |
| Storage (media SSD) | `jellyfin-media-localpath-pvc` (local-path ext4) |
| Storage (media HDD) | hostPath `/Volumes` at `/hdd-root` (`HostToContainer`) — tiered files at `/hdd-root/homelab-hdd/jellyfin-media/` |
| Ingress | Tailscale Ingress (HTTPS) + LAN via launchd port-forward |

---

## Storage

| PVC / Volume | Purpose |
|---|---|
| `jellyfin-config-localpath-pvc` (local-path) | Jellyfin config, metadata, database |
| `jellyfin-media-localpath-pvc` (local-path) | Hot media files (SSD) |
| `hostPath /Volumes/Seeni's HDD/jellyfin-media` | Tiered (large) media files on the external HDD |

---

## See also

- [Usage guide](USAGE.md) — watch on phone/TV, add movies, Quick Connect, casting
- [Maintenance](MAINTENANCE.md) — restart, update, backup, troubleshooting
- [Architecture](ARCHITECTURE.md) — tech stack, storage layout, config files

## File reference

| File | Purpose |
|---|---|
| `/Users/nila/Developer/apps/jellyfin/values/jellyfin-values.yaml` | Helm values (storage, volumes, resources) |
