# Teamz Observium

<img src="assets/teamz-observium-dog.png" width="160" height="160" alt="Teamz Observium terrier logo with a pulse line on its collar tag">

Run Observium Community Edition for network monitoring with Docker Compose. The stack builds Observium on Ubuntu 24.04 and uses MariaDB 11.8 for its database.

## Quick start

You’ll need Docker with Compose v2 and internet access to pull images and download Observium.

1. In `docker-compose.yml`, set `OBSERVIUM_BASE_URL` to the address you’ll use in your browser. For local use, set it to `http://localhost:8888`.
2. Before first startup, set your Observium admin and MariaDB passwords. Use the same database user password for `MYSQL_PASSWORD` on `db` and `OBSERVIUM_DB_PASS` on `app`. Keep real credentials out of Git.
3. From the repository root, validate the configuration and start the stack.

   ```sh
   docker compose config --quiet
   docker compose up -d --build
   docker compose ps
   ```

4. Once both services are healthy, open the configured URL and sign in with `OBSERVIUM_ADMIN_USER` and `OBSERVIUM_ADMIN_PASS`. The app initializes the schema and creates the admin user on first startup. Subsequent starts preserve the existing admin password.

## Data and logs

| Path | Contents |
| --- | --- |
| `data/` | MariaDB data |
| `rrd/` | Observium time-series data |
| `logs/` | Observium and Apache logs |

Run `docker compose logs app db` to inspect startup failures. Run `docker compose down` to stop the stack. The bind-mounted directories remain on disk.

The build fetches the latest Community Edition by default. To force a fresh download, run `docker compose build --no-cache app` followed by `docker compose up -d`. Back up persistent data before upgrading because Observium updates the database schema at startup.

See [Repository Guidelines](AGENTS.md) for contributor commands and verification steps.
