#!/usr/bin/env bash
# Deploy one published image: deploy.sh <40-character commit sha>
set -euo pipefail
# Finish the deployment or rollback even if the SSH connection drops
trap '' PIPE HUP

sha="${1:-}"
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || { echo "Expected a full commit sha"; exit 2; }
cd /opt/vitaltrack

# Also protects against a manual deployment running at the same time as CI
exec 9>/var/lock/vitaltrack-deploy.lock
flock -w 60 9

# Fixed on purpose: the caller chooses the commit, never the image name
published_image="ghcr.io/bashlenix/vitaltrack:sha-$sha"
# The image name docker-compose.yml starts
app_tag="vitaltrack-web:latest"
# Moved only after a healthy deployment, so a rollback never picks a broken image
healthy_tag="vitaltrack-web:last-healthy"

dc() { docker compose -f docker-compose.yml -f compose.server.yml "$@"; }

docker pull -q "$published_image"
docker tag "$published_image" "$app_tag"
if ! dc up -d --no-build --wait --wait-timeout 180; then
  # Save the logs first: the rollback replaces the failed container
  dc logs --no-color --tail 50 web > last-failure.log 2>&1 || true
  if docker image inspect "$healthy_tag" > /dev/null 2>&1; then
    docker tag "$healthy_tag" "$app_tag"
    if dc up -d --no-build --wait --wait-timeout 120; then
      echo "New version is unhealthy, rolled back" || true
    else
      echo "New version is unhealthy and the rollback failed" || true
    fi
  fi
  cat last-failure.log || true
  exit 1
fi
docker tag "$app_tag" "$healthy_tag"
echo "Deployed $sha"
