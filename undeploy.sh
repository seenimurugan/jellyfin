#!/usr/bin/env bash
# undeploy.sh — uninstall Jellyfin Helm release
# PVCs and HDD data are NOT deleted — media is safe.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Load .env for HOMELAB_NAMESPACE ──────────────────────────────────────────
ENV_FILE="$SCRIPT_DIR/.env"
if [[ -f "$ENV_FILE" ]]; then
  # shellcheck disable=SC1090
  set -a; source "$ENV_FILE"; set +a
fi
HOMELAB_NAMESPACE="${HOMELAB_NAMESPACE:-homelab}"

echo "Uninstalling Jellyfin Helm release from namespace '$HOMELAB_NAMESPACE'..."
echo "(PVCs, HDD data, and the namespace itself are NOT deleted.)"
echo ""

helm uninstall jellyfin -n "${HOMELAB_NAMESPACE}" --ignore-not-found 2>/dev/null || \
  helm uninstall jellyfin -n "${HOMELAB_NAMESPACE}" || true

echo ""
echo "Jellyfin torn down."
echo ""
echo "  Kept (data):"
echo "    - jellyfin-config-localpath-pvc  (config, DB, metadata)"
echo "    - jellyfin-media-localpath-pvc   (media index / local SSD)"
echo "    - HDD media at \${HOMELAB_HDD_PATH}/jellyfin-media (untouched)"
echo ""
echo "  To fully wipe config PVC data:"
echo "    kubectl -n ${HOMELAB_NAMESPACE} delete pvc jellyfin-config-localpath-pvc"
echo ""
echo "  To redeploy:  ./deploy.sh"
