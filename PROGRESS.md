# Progress: Day 1, shared setup

## Works (tested on one machine, not on AWS)
- `deploy.sh` replaces a version, and rolls back one that crashes or reports the wrong commit.
- Caddy sends each subdomain to its app over HTTPS, using test certificates.
- Each app's database user cannot open the other app's database.
- A backup was made, a table was deleted, and the restore brought it back.

## Not tested yet
- `setup-server.sh` has never run on a real server.

## Next
1. Create the AWS account, budget alert, domain and server.
2. Add the deploy step to both apps.
3. Deploy a broken version on purpose and watch it roll back.
4. Send metrics and logs to Grafana Cloud.
