# infra

The shared server for [OnceOnly](https://github.com/Ayuz461/onceonly) and [EvenOdds](https://github.com/Ayuz461/evenodds).

```
internet -> Caddy (HTTPS) -> onceonly:8000
                          -> evenodds:8000
                             both -> Postgres (not reachable from the internet)
```

| File | What it does |
| --- | --- |
| `compose.yml` | Runs Caddy and Postgres |
| `Caddyfile` | Says which subdomain goes to which app |
| `apps/<name>/compose.yml` | Runs one app |
| `scripts/setup-server.sh` | Prepares a new server, once |
| `scripts/start-monitoring.sh` | Sends metrics and logs to Grafana Cloud. Asks for the Grafana details the first time |
| `scripts/deploy.sh` | Starts a new version, and goes back to the old one if it is not healthy |
| `scripts/backup.sh` | Saves both databases every night and keeps 7 days |

## Try the deploy script

You need Docker. This uses tiny fake apps and takes about 20 seconds.

```
tests/test-deploy.sh
```

## Change something here

Merging does not update the server by itself. After a merge, run this on the server:

```
sudo -u deploy git -C /srv/infra pull
sudo -u deploy docker compose --project-directory /srv/infra up -d
```

After a change to the `Caddyfile`, also run `sudo -u deploy docker compose --project-directory /srv/infra restart caddy`.

## Restore a backup

This replaces the live data, so stop the app first. Run it in `/srv/infra`:

```
docker compose exec -T postgres pg_restore -U postgres -d onceonly --clean --if-exists < backups/onceonly-2027-01-01.dump
```
