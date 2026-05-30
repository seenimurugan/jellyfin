# jellyfin

Portable Jellyfin (media server) deployment for homelab k3s — Helm chart + envsubst-templated values.

## What it does

Deploys [Jellyfin](https://jellyfin.org) (self-hosted media server for movies, TV, music) onto a k3s cluster via the official `jellyfin/jellyfin` Helm chart. Storage is split:

- **Config / DB / metadata** — `local-path` PVC (fast VM ext4, small footprint)
- **Media (movies, TV, music)** — `local-path` PVC for SSD-resident files + HDD hostPath mount for tiered media

## Depends on

- **cluster-setup** — `homelab` namespace + Tailscale ingress controller: [`github.com/seenimurugan/homelab-cluster-setup`](https://github.com/seenimurugan/homelab-cluster-setup)

## Quick start

```bash
git clone https://github.com/seenimurugan/jellyfin
cd jellyfin

cp .env.example .env
$EDITOR .env   # set HOMELAB_HDD_PATH; other defaults are fine for first run

./deploy.sh
```

`deploy.sh` is idempotent — safe to re-run.

## Access

| | |
|---|---|
| **Tailnet URL** | https://jellyfin.stoat-perch.ts.net |
| **LAN (TV without Tailscale)** | http://\<mac-lan-ip\>:8096 |
| **Debug port-forward** | `kubectl -n homelab port-forward svc/jellyfin 8096:8096` |

## Tear down

```bash
./undeploy.sh   # removes Helm release; PVCs and HDD data are NOT deleted
```

## Docs

- [docs/README.md](docs/README.md) — access URLs, overview
- [docs/USAGE.md](docs/USAGE.md) — watch on phone/TV, add movies, Quick Connect
- [docs/MAINTENANCE.md](docs/MAINTENANCE.md) — restart, update, backup, troubleshooting
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — tech stack, storage layout, design decisions

Also rendered live at https://docs.stoat-perch.ts.net (sidebar → Homelab K8s Setup → Jellyfin).

---

## Portability notes

### PVC UUIDs are cluster-specific

k3s's `local-path` provisioner creates PVs with UUID-based backing paths:

```
/var/lib/rancher/k3s/storage/pvc-663f38f5-<uuid>/
```

**These UUIDs do not exist on a new cluster.** The Helm deploy references PVCs by name (`jellyfin-config-localpath-pvc`, `jellyfin-media-localpath-pvc`), which are created fresh on first install — so the deploy itself works fine. The UUID matters only if you want to:

- Run backup scripts that reference the host backing path directly
- Pre-populate config from a previous cluster's data

**On a fresh cluster, after first deploy:**

```bash
kubectl get pv | grep jellyfin-config
```

Copy the PATH column value and set it in `.env`:

```
JELLYFIN_CONFIG_PV_PATH=/var/lib/rancher/k3s/storage/pvc-<new-uuid>/
```

Then re-run `./deploy.sh` if any scripts depend on it.

### HDD path

The HDD hostPath mount uses `${HOMELAB_HDD_PATH}` from `.env`. Default is `/Volumes/Seeni's HDD`. On a different machine, update this to match your HDD mount point.

Jellyfin **starts fine without the HDD mounted** — media files that were tiered to HDD simply won't play until the HDD is reconnected. Files on the SSD-backed local-path PVC are always available.

### Image version

Leave `JELLYFIN_VERSION` blank in `.env` to track whatever the Helm chart ships. Set it to a specific tag (e.g. `10.10.7`) to pin a version.

### HDD mount type

The HDD hostPath uses `type: ""` (not `DirectoryOrCreate`). This is intentional — OrbStack has an fd limit bug with fresh HDD hostPath mounts using `DirectoryOrCreate`. See: [OrbStack HDD mount fd limit](https://docs.stoat-perch.ts.net).
