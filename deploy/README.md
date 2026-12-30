# Demo server

The `deploy` job in `.github/workflows/ci.yml` runs after `publish` on `main`.
It connects to the server over SSH and sends the commit sha. The server then
pulls `ghcr.io/bashlenix/vitaltrack:sha-<commit>` and restarts the app.

- `deploy.sh`: installed as `/opt/vitaltrack/deploy.sh`. The deploy key can only
  run this script. If the new version is unhealthy, it goes back to the old one.
- `compose.server.yml`: serves the site on port 80.

The server's `.env` is created once on the server and is not in this repository.
Changes to these files, `docker-compose.yml` or `db/init.sql` are not deployed
automatically; copy them to `/opt/vitaltrack` by hand. `init.sql` only runs on an
empty database, so a schema change also needs a manual migration. The server needs
Docker Compose 2.24 or later (for `!override`).

Required secret: `DEPLOY_SSH_KEY` (private key of the deploy user), stored in the
GitHub environment `demo`. Limit that environment to the `main` branch, so a pull
request cannot use the key.
