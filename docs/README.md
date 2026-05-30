# Jellyfin — media server

[Jellyfin](https://jellyfin.org) is a self-hosted media server for movies, TV shows, music.

## Access

| Where | URL |
|---|---|
| **iPhone / family on Tailscale** | https://jellyfin.stoat-perch.ts.net |
| **TV on home WiFi (no Tailscale)** | http://192.168.68.57:8096 |
| **This Mac (browser)** | http://localhost:8096 |
| **This Mac (cluster DNS — most reliable)** | http://jellyfin.homelab.svc.cluster.local:8096 |

## Detailed docs

- [📋 USAGE](USAGE.md) — watch on phone/TV, add movies, Quick Connect, casting
- [🛠 MAINTENANCE](MAINTENANCE.md) — restart, update, backup, troubleshooting
- [🏛 ARCHITECTURE](ARCHITECTURE.md) — tech stack, storage layout, config files
