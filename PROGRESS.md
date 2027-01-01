# Progress: Day 1, shared setup

## Works
- `deploy.sh` replaces a version, and rolls back one that crashes or reports the wrong commit.
- A second deploy waits for the first one to finish.
- Merging to `main` in `onceonly` and `evenodds` deploys each app to the real server.
- Caddy sends each subdomain to its app over HTTPS, with real certificates.
- Each app's database user cannot open the other app's database.
- A backup was made, a table was deleted, and the restore brought it back.
- `setup-server.sh` prepared the real server (Ubuntu 26.04 on a `t4g.small` in Mumbai). Its first run paused inside `apt-get`. The fix for that is in the script, but it has not run on a new server yet.

## Next
1. Deploy a broken version on purpose and watch it roll back.
2. Send metrics and logs to Grafana Cloud.
3. Move from the temporary sslip.io address to our own domain.
