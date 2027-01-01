#!/usr/bin/env bash
# Start a new version of one app. If it is not healthy, go back to the old one.
#
# Usage: deploy.sh <app> <commit ID>
set -euo pipefail

app=${1:-}
new=${2:-}

# GitHub sends these two values over SSH, so check them before using them.
if [[ $app != onceonly && $app != evenodds ]]; then
  echo "Unknown app: $app" >&2
  exit 2
fi
if [[ ! $new =~ ^[0-9a-f]{40}$ ]]; then
  echo "Not a full commit ID: $new" >&2
  exit 2
fi

cd "$(dirname "$0")/../apps/$app"

wait_seconds=${WAIT_SECONDS:-30} # the tests use a shorter wait

# Start one version and wait for it to report its own commit ID.
# Checking the ID proves that the version we asked for is the one answering.
start() {
  export TAG=$1
  docker compose up -d || return 1
  for ((i = 0; i < wait_seconds; i++)); do
    address=$(docker compose port "$app" 8000 2>/dev/null || true)
    answer=$(curl -fs --max-time 2 "http://$address/health" || true)
    if [[ $answer == *"\"commit\":\"$1\""* ]]; then
      return 0
    fi
    sleep 1
  done
  return 1
}

# One deploy at a time on this server. When two overlapped, one download failed.
# The lock is released when this script ends.
exec 9> ../deploy.lock
if ! flock -w 300 9; then
  echo "Another deploy is still running after 5 minutes." >&2
  exit 1
fi

# current-tag holds the last version that was healthy.
previous=""
if [[ -f current-tag ]]; then
  previous=$(cat current-tag)
fi

# Download first. If this fails, the running version has not been touched.
TAG=$new docker compose pull

if start "$new"; then
  echo "$new" > current-tag
  echo "Deployed $app $new"
  docker image prune -af --filter until=168h > /dev/null
  exit 0
fi

echo "$app $new is not healthy. Its last log lines:" >&2
docker compose logs --tail 30 >&2

if [[ -z $previous ]]; then
  echo "There is no earlier version to go back to." >&2
elif start "$previous"; then
  echo "Went back to $app $previous" >&2
else
  echo "Going back to $previous failed too. $app is DOWN." >&2
fi
exit 1
