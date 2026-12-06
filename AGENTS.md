# Repository Guidelines

## Project Structure

This repository packages Observium Community Edition with MariaDB for Docker Compose. The application source is downloaded during the image build. Keep container packaging and configuration changes in this repository.

- `docker-compose.yml` defines the `app` and `db` services, health checks, bind mounts, and port mapping.
- `build/Dockerfile` installs system dependencies and fetches Observium. `build/observium-init.sh` is the application entrypoint and handles database readiness and schema setup.
- `build/` also contains Apache, Supervisor, cron, and logrotate configuration. The `data/`, `logs/`, and `rrd/` directories are runtime bind mounts. Keep their contents out of commits.

## Build and Run

Run these commands from the repository root with Docker Compose v2 and a running Docker daemon.

- `docker compose config --quiet` validates the Compose configuration.
- `docker compose build app` builds the application image. To test a fresh download, use `docker compose build --no-cache app`.
- `docker compose up -d` starts the stack. Use `docker compose ps` to check health and `docker compose logs app db` to diagnose failures.
- Open `http://localhost:8888` to check the web interface. Use `docker compose down` to stop the stack.

## Style and Verification

Use two spaces for YAML indentation and match the surrounding indentation in Dockerfile and shell edits. Name new shell scripts with lowercase, hyphen-separated words. Quote shell variables and make failures visible in build and startup logs.

There is no checked-in test suite, coverage requirement, or lint configuration. Run `bash -n` on each changed Bash script. For build or startup changes, build the image, confirm both services become healthy, and check that the web interface loads. For initialization changes, verify first startup against disposable data and run `docker compose restart app` to check startup against the existing database.

## Commits and Pull Requests

When asked to commit, use only the repository owner's Git identity as both author and committer. Verify both effective identities with `git var GIT_AUTHOR_IDENT` and `git var GIT_COMMITTER_IDENT` before committing. If you cannot confirm that both identities belong to the owner, ask the owner before committing. Do not add AI or other co-author trailers.

Git history uses short subjects such as `init` and `fix`. Keep subjects short and name the specific change. In pull requests, describe the change and its impact, list the verification you ran, link any related issue, and call out changes to configuration, credentials, or persistent data.
