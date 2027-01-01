#!/usr/bin/env bash
# Prepare a new Ubuntu server. Safe to run again.
#
# Usage: sudo setup-server.sh <domain> "<public key that GitHub Actions will use>"
set -euo pipefail

domain=${1:?give the domain, such as example.me}
deploy_key=${2:?give the public half of the deploy key, in quotes}

# The server has only 2 GB of memory. Swap is disk space used when memory runs out.
if [[ ! -f /swapfile ]]; then
  fallocate -l 2G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

# No keyboard input for apt-get. Otherwise it can pause forever when this script's
# output goes to a file.
export DEBIAN_FRONTEND=noninteractive
apt-get update < /dev/null
apt-get install -y docker.io docker-compose-v2 git curl cron < /dev/null

if ! id deploy &> /dev/null; then
  useradd --create-home --shell /bin/bash deploy
fi
usermod -aG docker deploy

if [[ ! -d /srv/infra ]]; then
  install -d -o deploy -g deploy /srv/infra
  sudo -u deploy git clone https://github.com/Ayuz461/infra.git /srv/infra
fi

# This key can run deploy.sh and nothing else, even if someone steals it from GitHub.
install -d -m 700 -o deploy -g deploy /home/deploy/.ssh
echo "restrict,command=\"/srv/infra/scripts/deploy.sh \$SSH_ORIGINAL_COMMAND\" $deploy_key" \
  > /home/deploy/.ssh/authorized_keys
chown deploy:deploy /home/deploy/.ssh/authorized_keys
chmod 600 /home/deploy/.ssh/authorized_keys

# Make the database passwords here, so nobody has to see or copy them.
if [[ ! -f /srv/infra/.env ]]; then
  (
    umask 077
    cat > /srv/infra/.env <<ENV
DOMAIN=$domain
POSTGRES_PASSWORD=$(openssl rand -hex 24)
ONCEONLY_DB_PASSWORD=$(openssl rand -hex 24)
EVENODDS_DB_PASSWORD=$(openssl rand -hex 24)
ENV
  )
  chown deploy:deploy /srv/infra/.env
fi

# 21:30 UTC is 3:00 AM in India.
echo '30 21 * * * deploy /srv/infra/scripts/backup.sh >> /srv/infra/backup.log 2>&1' \
  > /etc/cron.d/infra-backup

sudo -u deploy docker compose --project-directory /srv/infra up -d
echo "Ready. Caddy and Postgres are running."
