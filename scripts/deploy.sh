#!/bin/bash
# Called by GitHub Actions through SSM Run Command:
#   /opt/app/deploy.sh <ecr_repo_url> <image_tag> <aws_region>
# Pulls the new image, swaps the container, checks health, and rolls back if it fails.
set -euo pipefail

REPO_URL="$1"
TAG="$2"
REGION="$3"
NAME="web"
STATE_FILE="/opt/app/current_tag"
REGISTRY="${REPO_URL%%/*}"

log() { echo "[deploy $(date -u +%H:%M:%S)] $*"; }

PREVIOUS_TAG="$(cat "$STATE_FILE" 2>/dev/null || true)"

log "Logging in to $REGISTRY"
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"

log "Pulling $REPO_URL:$TAG"
docker pull "$REPO_URL:$TAG"

run_container() {
  docker rm -f "$NAME" >/dev/null 2>&1 || true
  docker run -d --name "$NAME" --restart unless-stopped \
    -p 80:8080 --memory 256m \
    "$REPO_URL:$1"
}

healthy() {
  for _ in $(seq 1 15); do
    if curl -fsS http://localhost/healthz >/dev/null; then
      return 0
    fi
    sleep 2
  done
  return 1
}

run_container "$TAG"

if healthy; then
  echo "$TAG" > "$STATE_FILE"
  log "Deployed $TAG"
  docker image prune -af --filter "until=72h" >/dev/null || true
  exit 0
fi

log "Health check failed for $TAG"
docker logs --tail 50 "$NAME" || true

if [[ -n "$PREVIOUS_TAG" ]]; then
  log "Rolling back to $PREVIOUS_TAG"
  run_container "$PREVIOUS_TAG"
  if healthy; then
    log "Rollback OK, still serving $PREVIOUS_TAG"
  else
    log "Rollback also failed, needs a human"
  fi
fi
exit 1
