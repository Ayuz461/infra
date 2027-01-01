#!/usr/bin/env bash
# Send this server's metrics and logs to Grafana Cloud.
# The first run asks for the Grafana details and keeps them in monitoring/.env.
# To enter them again, delete that file and run this again.
set -euo pipefail
cd "$(dirname "$0")/../monitoring"

if [[ ! -f .env ]]; then
  read -rp "Metrics URL (ends in /api/prom/push): " metrics_url
  read -rp "Metrics user (a number): " metrics_user
  read -rp "Logs URL: " logs_url
  # Grafana's page may show only the host name. Alloy needs the full path.
  if [[ $logs_url != */loki/api/v1/push ]]; then
    logs_url=${logs_url%/}/loki/api/v1/push
  fi
  read -rp "Logs user (a number): " logs_user
  read -rsp "Token (stays hidden while you paste it): " token
  echo
  (
    umask 077 # only this user can read the file
    cat > .env <<ENV
GRAFANA_METRICS_URL=$metrics_url
GRAFANA_METRICS_USER=$metrics_user
GRAFANA_LOGS_URL=$logs_url
GRAFANA_LOGS_USER=$logs_user
GRAFANA_TOKEN=$token
ENV
  )
fi

docker compose up -d
echo "Alloy is running. Metrics should reach Grafana Cloud in about two minutes."
