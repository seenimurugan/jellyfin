# Jellyfin — Deployment & Maintenance

**On this page:** [Deploy / redeploy](#deploy--redeploy) · [Storage](#storage) · [Common operations](#common-operations) · [Backup](#backup) · [Troubleshooting](#troubleshooting)

## Deploy / redeploy

Jellyfin runs via the official Helm chart (`jellyfin/jellyfin`). Values are in `~/homelab/jellyfin-values.yaml`.

### Apply latest values
```bash
helm upgrade jellyfin jellyfin/jellyfin --namespace homelab \
  -f ~/homelab/jellyfin-values.yaml
```

### Restart pod (no config change)
```bash
kubectl rollout restart deployment/jellyfin -n homelab
```

### Update to a newer Jellyfin image
```bash
helm repo update jellyfin
helm upgrade jellyfin jellyfin/jellyfin --namespace homelab \
  -f ~/homelab/jellyfin-values.yaml
```

(The chart auto-tracks new app versions. To pin a specific tag, set `image.tag: 10.x.y` in values.)

---

## Storage

| What | Volume | Backing |
|---|---|---|
| Config + DB + metadata | `jellyfin-config-localpath-pvc` | local-path (VM ext4) |
| Hot media files | `jellyfin-media-localpath-pvc` | local-path (VM SSD) |
| Tiered (large) media | `/hdd-root` (hostPath `/Volumes`, `HostToContainer`) | `/hdd-root/homelab-hdd/jellyfin-media/` on external HDD |

⚠️ Config is on local-path NOT the HDD — exFAT caused startup crashes. The HDD is **no longer required at startup** — the app mounts `/Volumes` (always present) via `mountPropagation: HostToContainer`. Tiered files reappear automatically after HDD replug with no pod restart needed.

---

## Common operations

### Logs
```bash
kubectl logs -n homelab deployment/jellyfin --tail=50
kubectl logs -n homelab deployment/jellyfin -f   # live tail
```

### Force a library scan
Web UI → Dashboard → Scheduled Tasks → **Scan Media Library** → ▶

Or via CLI:
```bash
kubectl exec -n homelab deployment/jellyfin -- curl -s -X POST http://localhost:8096/Library/Refresh
```

### Disk usage
```bash
du -sh "/Volumes/Seeni's HDD/jellyfin/"
```

---

## Backup

The config (database, settings, posters) is small. Manual backup:
```bash
BACKUP="/Volumes/Seeni's HDD/jellyfin-config-$(date +%Y%m%d).tar.gz"
kubectl exec -n homelab deployment/jellyfin -- tar czf - /config | dd of="$BACKUP"
ls -lh "$BACKUP"
```

Media files don't need backup — they're already on the HDD (and ideally on a second drive too, see [backup-immich.sh](../../configs/backup-immich.sh)).

---

## Troubleshooting

### Tiered (large) media files not playing after HDD replug

**Background — propagation-safe mount (as of 2026-06):**  
The pod no longer mounts `/Volumes/homelab-hdd` directly at `/media-hdd`. Instead it mounts the always-present parent `/Volumes` (hostPath, `type: Directory`) at `/hdd-root` with `mountPropagation: HostToContainer`. Tiered media is read via `/hdd-root/homelab-hdd/jellyfin-media/...`.

- **HDD unplug** — Jellyfin keeps serving SSD media; tiered assets return a fast "not found" instead of hanging. No restart required.
- **HDD replug** — tiered files reappear inside the running pod automatically. No restart required.
- The old `hdd-healer` CronJob that force-restarted the pod on stale mounts has been **deleted**.

If tiered files still don't appear after HDD replug, verify on the host first:
```bash
ls /Volumes/homelab-hdd/jellyfin-media/
```
Then check propagation into the pod:
```bash
kubectl exec -n homelab deployment/jellyfin -- ls /hdd-root/homelab-hdd/jellyfin-media/
```
If the host path works but the pod path is empty, ensure `mountPropagation: HostToContainer` is set in the Helm values (a `helm upgrade` may be needed if values drifted).

---

### "Too many open files in system" errors / pod won't start
OrbStack's exFAT passthrough wedges. Fix:
```bash
orbctl stop && orbctl start
```
~1 min downtime. See [learnings.md](../../learnings.md) for the deep dive.

### Movies not appearing after drop
1. Clean macOS metadata files:
   ```bash
   find "/Volumes/Seeni's HDD/jellyfin/media" -name "._*" -delete
   find "/Volumes/Seeni's HDD/jellyfin/media" -name ".DS_Store" -delete
   ```
2. Force scan: Dashboard → Scheduled Tasks → Scan Media Library
3. Check folder name has no weird chars (`[`, special punctuation)

### Localhost returns HTTP 000
Port-forward died:
```bash
~/homelab/refresh-localhost.sh
```

### Browser shows old/broken page after fix
Service worker cache. Hard refresh:
- Chrome/Brave: Cmd+Shift+R
- Safari iPhone: hold reload → "Request without service worker"

### Playback choppy on 4K
Jellyfin transcodes if device can't direct-play. Check the TV app shows "Direct Play". If it says "Transcoding", either upgrade the file's codec to one the TV supports natively (HEVC main10), or accept the CPU hit.

### Lost admin password
```bash
kubectl exec -n homelab deployment/jellyfin -- \
  sqlite3 /config/data/jellyfin.db "UPDATE Users SET password = NULL WHERE username = 'admin';"
kubectl rollout restart deployment/jellyfin -n homelab
```
Log in with admin and no password → set a new one immediately.
