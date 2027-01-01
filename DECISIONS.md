# Decisions

## GitHub Actions deploys over SSH
- **Chose:** a key that can run only `deploy.sh`. If it leaks, the thief can deploy our own images and nothing else.
- **Rejected:** a normal SSH key, because anyone who stole it would control the server. Also AWS Systems Manager, which needs more AWS setup.
- **Limit:** port 22 must be open to the internet, because GitHub's addresses change. Password login must stay off.

## The health check compares commit IDs
- **Chose:** `/health` returns the commit it was built from, and the script waits for the new one.
- **Rejected:** checking only for a 200 reply. The old version could be the one replying.

## Server files for both apps live here
- **Chose:** the server needs only this repository. A deploy changes one thing, the image's commit ID.
- **Rejected:** copying each app's Compose file over on every deploy, because a rollback would have to restore that file too.

## Short downtime on each deploy
- **Chose:** stop the old container, then start the new one.
- **Rejected:** running both and switching over. It needs more memory and more steps than a demo needs.

## Backups stay on the server for now
- **Chose:** nightly dumps on the same disk. They protect against a bad query or a bad deploy.
- **Limit:** they do not protect against losing the server.

## Temporary sslip.io address
- **Chose:** `16-4-100-245.sslip.io` until we claim our own domain. sslip.io is a free service that turns an IP address inside a name into that address, so HTTPS works today.
- **Limit:** it depends on someone else's service and it is ugly. Moving means changing `DOMAIN` in the server's `.env` and the URL in each app's `ci.yml`.

## One deploy at a time
- **Chose:** `deploy.sh` holds a lock, so a second deploy waits for the first. On 2027-01-01 both apps deployed at once and the EvenOdds download failed. It worked when run again alone.
- **Likely cause, not proven:** OnceOnly's cleanup of old images ran while EvenOdds was still downloading.
- **Rejected:** retrying the download. It would hide the problem.

## Alloy sends metrics and logs to Grafana Cloud
- **Chose:** one Alloy container for both. It has its own Compose file, so a missing Grafana token can't stop Caddy or Postgres.
- **Rejected:** running Grafana, Prometheus and Loki ourselves. They would take memory the apps need.
- **Also rejected, for now:** memory and CPU per container. It needs a container with full control of the server.
- **Limits:** the free plan keeps 14 days. Alloy can use Docker's socket to find containers, which is close to full control of the server, so it must never be reachable from the internet. Caddy's request logs include visitors' IP addresses, and they go to Grafana Cloud too.
