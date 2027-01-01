#!/usr/bin/env bash
# Save both databases to backups/ and delete copies older than 7 days.
# Cron runs this every night. To restore, see the README.
set -euo pipefail
umask 077

cd "$(dirname "$0")/.."
mkdir -p backups

for app in onceonly evenodds; do
  file="backups/$app-$(date -u +%Y-%m-%d).dump"
  # Write to a temporary name first, so a half-finished dump never looks complete.
  docker compose exec -T postgres pg_dump -U postgres --format=custom "$app" > "$file.partial"
  mv "$file.partial" "$file"
  echo "Saved $file"
done

find backups -name '*.dump' -mtime +7 -delete
