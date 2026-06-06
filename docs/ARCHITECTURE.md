# Jellyfin — Architecture & Tech Stack

**On this page:** [Deployment diagram](#deployment-diagram) · [What is it](#what-is-it) · [Tech stack](#tech-stack) · [Source code](#source-code) · [Local config files](#local-config-files) · [Data layout](#data-layout) · [Design decisions](#design-decisions) · [What you'd change to upgrade Jellyfin major-version](#what-youd-change-to-upgrade-jellyfin-major-version) · [Reference](#reference)

## Deployment diagram

```mermaid
graph TD
    A[Browser / TV / Mobile on Tailnet] -->|HTTPS| B[Tailscale Ingress\njellyfin.stoat-perch.ts.net]
    B --> C[jellyfin Service\nport 8096]
    C --> D[Jellyfin Pod\n.NET]
    D --> E[jellyfin-config-pvc\nlocal-path ext4\nconfig + metadata]
    D --> F[jellyfin-media-localpath-pvc\nSSD media files]
    D --> G[/hdd-root hostPath /Volumes\nmountPropagation HostToContainer\ntiered files via /hdd-root/homelab-hdd/jellyfin-media]
    H[moviesda scraper] -->|writes Tamil movies| F
    I[Radarr / qBittorrent] -->|writes English movies| F
```

## What is it

A self-hosted media server (Plex/Emby alternative). Streams movies, TV, music to phones, TVs, browsers. Open source.

## Tech stack

| Layer | Tech |
|---|---|
| App | Jellyfin (.NET) — official Docker image `docker.io/jellyfin/jellyfin` |
| Container | Helm chart `jellyfin/jellyfin` |
| Storage (config) | PVC on `local-path` StorageClass (VM ext4) |
| Storage (media SSD) | `jellyfin-media-localpath-pvc` (local-path ext4) |
| Storage (media HDD) | hostPath `/Volumes` mounted at `/hdd-root` with `mountPropagation: HostToContainer`; tiered files at `/hdd-root/homelab-hdd/jellyfin-media/` |
| Ingress | Tailscale Ingress (HTTPS) + LAN via launchd port-forward |
| Cluster | k3s in OrbStack |

## Source code

Jellyfin is **off-the-shelf** — no custom code. We just provide config and storage.

| | |
|---|---|
| Upstream code | https://github.com/jellyfin/jellyfin |
| Helm chart | https://github.com/jellyfin/jellyfin-helm |
| Docker image | https://hub.docker.com/r/jellyfin/jellyfin |

## Local config files

| File | Purpose |
|---|---|
| `~/homelab/jellyfin-values.yaml` | Helm values (resource limits, probes, mounts) |
| `~/homelab/storage.yaml` | media PV/PVC pointing at HDD |
| `docs/configs/jellyfin-values.yaml` | Snapshot for reference |

## Data layout

On the host (HDD):
```
/Volumes/homelab-hdd/jellyfin-media/
├── movies/
│   └── <Name (Year)>/<file.mkv>
├── tvshows/
│   └── <Show>/Season 01/<S01E01.mkv>
└── music/
```

Inside the pod:
```
/media/movies, /media/tvshows, /media/music    ← from jellyfin-media-localpath-pvc (SSD, hot files)
/hdd-root/homelab-hdd/jellyfin-media/          ← tiered (large) files via propagation-safe HDD mount
/config                                          ← from config PVC (local-path)
/cache                                           ← emptyDir, regenerated on restart
```

Tiered symlinks in the SSD media tree point into `/hdd-root/homelab-hdd/jellyfin-media/`. Reverse-symlink scripts that update these paths live in `storage-console/scripts/`.

## Design decisions

- **Config on local-path, not HDD** — exFAT-on-USB caused "Too many open files in system" errors during library scans. Moved config (small) to VM ext4. Media (large, read-mostly) stays on HDD.
- **Propagation-safe HDD mount** — the pod mounts `/Volumes` (not the HDD path directly) at `/hdd-root` with `mountPropagation: HostToContainer`. HDD unplug causes a fast "not found" for tiered media rather than a hang; replug restores tiered files without a pod restart. The old `hdd-healer` CronJob is gone. See [MAINTENANCE.md → Tiered media not playing](MAINTENANCE.md#tiered-large-media-files-not-playing-after-hdd-replug).
- **No photos mount** — we previously mounted Immich's photo library into Jellyfin at `/photos`, but Jellyfin's library scan on a live-growing folder triggered the same exFAT errors. Photos are now Immich-only.
- **LAN port-forward exposed (0.0.0.0)** — the TV doesn't have Tailscale, so it uses the Mac's LAN IP. Same launchd job that exposes Immich/docs.

## What you'd change to upgrade Jellyfin major-version

Mostly hands-off — Helm's `image.tag` pins a version. Bump the values file, `helm upgrade`. Jellyfin handles its own DB migration. See [MAINTENANCE.md](MAINTENANCE.md).

## Reference

- Jellyfin docs: https://jellyfin.org/docs/
- Helm chart values: `helm show values jellyfin/jellyfin`
- API docs: https://api.jellyfin.org/
