# Radio · Docker Infrastructure

Designed primarily for Linux and Docker Compose v2.

> This version has passed static checks. Validation on the original server is still pending. These instructions are for a fresh installation. If you’re migrating an existing stack and want to keep your data, read the [migration guide](https://github.com/kpt-serza/self-hosted-docker/blob/main/docs/MIGRATION.md) first.

## Quick Start

You’ll need Docker Engine, Docker Compose v2 with `up --wait` support, Python 3, Bash, and the required ports available. Running the tests also requires PHP CLI, jq, xmlstarlet, and PyYAML.

```bash
python3 scripts/init.py
# Review .env and keep it out of Git.
docker compose config --quiet
docker compose up -d --build --wait --wait-timeout 240 database webik reverse-proxy
bash scripts/smoke.sh
docker compose up -d gitea
```

Open Gitea in your browser, select SQLite3 during setup, and create an administrator account.

By default, the services listen on the host’s loopback interface.

| Service | Address | Profile |
| --- | --- | --- |
| Web app and Jellyfin proxy | <http://127.0.0.1:8080> | Base |
| Radio playback history | <http://127.0.0.1:8080/_radio/history.json> | Base + history logger |
| Gitea | <http://127.0.0.1:3000> | Base |
| Gitea SSH | `ssh://git@localhost:2222` | Base |
| Icecast | <http://127.0.0.1:8085/radio.mp3> | `radio` |
| SHOUTcast | <http://127.0.0.1:8002/stream> | `radio` |
| Portainer | <https://127.0.0.1:9443> | `management` |

## Radio

1. Copy your legally obtained `sc_serv` binary from the original server to `shoutcast/sc_serv` and run `chmod +x shoutcast/sc_serv`. The original binary targets Linux x86-64 and requires emulation on ARM. Obtain the binary separately and verify its source, version, and license. You can also set `SHOUTCAST_BINARY` in `.env` to the absolute path of an existing copy.
2. Put your music in `music/` or set `MUSIC_DIR` to an existing directory. The account identified by `SERVICE_UID:GID` needs read access. Keep music files out of Git.
3. Start the radio services.

   ```bash
   docker compose --profile radio up -d --build icecast shoutcast liquidsoap history
   ```

4. Check the Liquidsoap logs with `docker compose logs -f liquidsoap` and verify playback at both streaming URLs. The logger writes playback history to `runtime/history/history.json`.

Liquidsoap sends a 320 kbps stream to Icecast and a 128 kbps stream to SHOUTcast. This setup removes the original relay to avoid contention over the same stream and eliminate its dependency on an unverified external port. The SHOUTcast public directory is disabled by default. If you enable it, configure your own authhash outside Git.

The stack uses Liquidsoap 2.1.4 for script compatibility. Test a supported version before running the stack publicly. If you run into problems, check the script with the following command.

```bash
docker compose --profile radio run --rm --no-deps liquidsoap --check /app/script.liq
```

## Gitea CI and Portainer

After setting up Gitea, create a trusted private repository and generate a runner registration token in the Actions settings. Put the token in `runtime/runner_token`, which starts empty.

```bash
docker compose --profile ci up -d gitea-runner
```

Register the runner only with trusted private repositories. CI jobs use the `kolej-ci` network, and the `linux-ci` label provides Node.js for checkout. The workflows in `.gitea/workflows/ci.yml` and `.github/workflows/ci.yml` validate the infrastructure. The GitHub workflow also starts a test web stack.

If you need Portainer, start it with the following command and create the first administrator account immediately.

```bash
docker compose --profile management up -d portainer
```

Both the Gitea runner and Portainer have access to the Docker API. Restrict access to trusted users. [Security guide](https://github.com/kpt-serza/self-hosted-docker/blob/main/docs/SECURITY.md)

## Deployment and Backups

`web/app/` contains a starter application. Copy your own reviewed web application there, remove any embedded passwords, and configure the database connection using `web/db.example.php` as a reference. The PHP image includes mysqli and PDO MySQL. The application’s document root is read-only by default. Add a dedicated volume for uploads or other writable data.

```bash
bash scripts/test.sh    # Static checks and history logger unit tests
bash scripts/deploy.sh  # Build, check service and database health, and roll back on failure
bash scripts/status.sh  # Service status and smoke tests
bash scripts/backup.sh  # Consistent offline snapshot with brief downtime
```

The release script supports deployments built from an image. Legacy bind-mount deployments use a separate setup. To automate deployment after a change is approved, run `scripts/approved-release.sh` from a dedicated checkout on the host. This setup keeps the host’s Docker socket out of CI jobs. [Operations guide](https://github.com/kpt-serza/self-hosted-docker/blob/main/docs/OPERATIONS.md)

## Documentation

- [Architecture and operations](https://github.com/kpt-serza/self-hosted-docker/blob/main/docs/ARCHITECTURE.md)
- [Migration from the original server](https://github.com/kpt-serza/self-hosted-docker/blob/main/docs/MIGRATION.md)
- [Security, TLS, and secret rotation](https://github.com/kpt-serza/self-hosted-docker/blob/main/docs/SECURITY.md)
- [Testing, deployment, monitoring, and backups](https://github.com/kpt-serza/self-hosted-docker/blob/main/docs/OPERATIONS.md)
- [Changes from the original version](https://github.com/kpt-serza/self-hosted-docker/blob/main/CHANGELOG.md)
- [Local validation results](https://github.com/kpt-serza/self-hosted-docker/blob/main/docs/VALIDATION.md)

Docker Compose is sufficient for a stack of this size. The project keeps its source code, third-party component licenses, and operational data separate.

## Development Note

I built this project using a “vibe coding” approach, with substantial help from AI tools, to prototype quickly and fine-tune the stack for my own needs.
