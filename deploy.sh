#!/usr/bin/env bash
# deploy.sh — idempotent deploy for Jellyfin (media server) via Helm
# Usage: ./deploy.sh
# Safe to re-run; helm upgrade --install is idempotent.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── 1. Load .env ─────────────────────────────────────────────────────────────
ENV_FILE="$SCRIPT_DIR/.env"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: .env not found."
  echo "       Copy .env.example to .env and fill in real values, then re-run."
  echo "         cp .env.example .env && \$EDITOR .env"
  exit 1
fi
# shellcheck disable=SC1090
set -a; source "$ENV_FILE"; set +a

# ── 2. Prereq checks ─────────────────────────────────────────────────────────
for cmd in kubectl helm envsubst; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "ERROR: '$cmd' not found in PATH."
    [[ "$cmd" == "envsubst" ]] && echo "       Install via: brew install gettext"
    [[ "$cmd" == "helm" ]]     && echo "       Install via: brew install helm"
    exit 1
  fi
done
if ! kubectl cluster-info &>/dev/null; then
  echo "ERROR: Cannot reach the Kubernetes cluster. Is OrbStack running?"
  exit 1
fi

# ── 3. Helm repo ─────────────────────────────────────────────────────────────
echo "Adding / updating jellyfin Helm repo..."
helm repo add jellyfin https://jellyfin.github.io/jellyfin-helm 2>/dev/null || true
helm repo update jellyfin

# ── 4. Ensure namespace ──────────────────────────────────────────────────────
HOMELAB_NAMESPACE="${HOMELAB_NAMESPACE:-homelab}"
if ! kubectl get namespace "$HOMELAB_NAMESPACE" &>/dev/null; then
  echo "Namespace '$HOMELAB_NAMESPACE' not found — creating it."
  kubectl create namespace "$HOMELAB_NAMESPACE"
else
  echo "Namespace '$HOMELAB_NAMESPACE' already exists."
fi

# ── 5. Render values via envsubst ────────────────────────────────────────────
RENDERED_VALUES="/tmp/jellyfin-values.yaml"
echo "Rendering values/jellyfin-values.yaml → $RENDERED_VALUES ..."
envsubst < "$SCRIPT_DIR/values/jellyfin-values.yaml" > "$RENDERED_VALUES"

# Optionally inject image tag if pinned
HELM_IMAGE_ARGS=()
if [[ -n "${JELLYFIN_VERSION:-}" ]]; then
  HELM_IMAGE_ARGS=(--set "image.tag=${JELLYFIN_VERSION}")
  echo "Pinning Jellyfin image tag: ${JELLYFIN_VERSION}"
fi

# ── 6. Helm upgrade --install ─────────────────────────────────────────────────
echo "Deploying Jellyfin via Helm..."
helm upgrade --install jellyfin jellyfin/jellyfin \
  -n "${HOMELAB_NAMESPACE}" \
  -f "$RENDERED_VALUES" \
  "${HELM_IMAGE_ARGS[@]+"${HELM_IMAGE_ARGS[@]}"}" \
  --wait

# ── 7. Done ───────────────────────────────────────────────────────────────────
echo ""
echo "Jellyfin deployed successfully."
echo ""
echo "  Access (on Tailnet):    https://jellyfin.stoat-perch.ts.net"
echo "  LAN (TV without Tailscale): http://<mac-lan-ip>:8096"
echo ""
echo "  If this is a FRESH cluster — note the local-path PVC UUID:"
echo "    kubectl get pv | grep jellyfin-config"
echo "  Then fill in JELLYFIN_CONFIG_PV_PATH in .env (used by backup scripts)."
echo ""
echo "  Debug port-forward:  kubectl -n ${HOMELAB_NAMESPACE} port-forward svc/jellyfin 8096:8096"
