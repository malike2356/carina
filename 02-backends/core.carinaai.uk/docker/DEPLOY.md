# Carina + Scout Docker production (quick reference)

**Full step-by-step guide:** [`docs/DEPLOYMENT-GUIDE.md`](../../../../docs/DEPLOYMENT-GUIDE.md) at the repo root.

**Ops auth, user management, Scout accounts admin:** [`docs/OPS-USER-MANAGEMENT.md`](../../../../docs/OPS-USER-MANAGEMENT.md)

Application and data services run in Docker Compose. Shared public ingress
and certificate renewal are owned by the separate Verlox Edge deployment.
This application Compose project must not bind, recreate, or reload ports
80 or 443.

## Stack

| Service | Compose name | Public URL |
|---------|--------------|------------|
| Core API | carina-web | core.carinaai.uk |
| Skills Hub | carina-hub | hub.carinaai.uk |
| Ops panel | carina-ops | ops.carinaai.uk |
| Cloud UI | carina-cloud | app.carinaai.uk |
| Scout console | labyrinth-scout | console.labyrinthscout.com |

The shared Verlox Edge reaches app containers through the external `proxy`
Docker network:

```bash
docker network create proxy   # once per server
```

## Deploy from laptop

```bash
export VPS_HOST=YOUR_SERVER_IP
export VPS_USER=YOUR_SSH_USER
bash scripts/deploy-carina.sh
```

## Deploy on server

```bash
cd /home/YOU/apps/core.carinaai.uk
export CARINA_OPS_CONTEXT=/home/YOU/apps/ops.carinaai.uk
export CARINA_CLOUD_CONTEXT=/home/YOU/apps/app.carinaai.uk
export CARINA_OPS_DOCKERFILE=docker/Dockerfile
export CARINA_CLOUD_DOCKERFILE=docker/Dockerfile
export CARINA_SSL_DIR=/etc/carina/ssl
bash docker/scripts/deploy-prod.sh

cd /home/YOU/apps/console.labyrinthscout.com
export SCOUT_ENGINE_CONTEXT=/home/YOU/apps/scout-engine
docker compose -f docker-compose.prod.yml up -d --build
```

## Env files (on server, never commit)

| File | Purpose |
|------|---------|
| `core.carinaai.uk/.env.docker.runtime` | Core secrets; `sync-docker-env.py` rewrites DB/Redis hosts |
| `core.carinaai.uk/.env.ops.runtime` | Ops secrets; `sync-ops-env.py` |
| `core.carinaai.uk/.env.cloud.runtime` | Cloud secrets; `sync-cloud-env.py` |
| `console.labyrinthscout.com/.env` | Scout secrets |

## Health checks

```bash
curl -fsS https://carinaai.uk/
curl -fsS https://core.carinaai.uk/health
curl -fsS https://hub.carinaai.uk/api/health
curl -fsS https://app.carinaai.uk/
curl -fsS https://console.labyrinthscout.com/api/health
docker compose -f docker-compose.prod.yml ps
```

## carinaai.uk marketing site (`public_website/`)

**Public URL:** `https://carinaai.uk/` is served by `verlox-edge-nginx`.

| Path on VPS | Role |
|-------------|------|
| `/home/malike/apps/verlox-edge/www/marketing/` | Bind-mounted into `verlox-edge-nginx` as `/var/www/public_website` |
| `shared/marketing-sites/carinaai.uk/` | Git source; deploy with `bash scripts/deploy-marketing.sh carina` |

### Stale bind mount (403 Forbidden)

Docker bind mounts follow the **host directory inode**. If `public_website/` is deleted and recreated, or replaced without recreating nginx, the running container can see an **empty** mount. Symptoms:

- `curl https://carinaai.uk/` returns **403**
- `index.html` exists on the host under `public_website/`
- `docker exec … ls /var/www/public_website/` shows **empty**

**After replacing the deployed marketing directory, validate and reload the shared edge:**

```bash
docker exec verlox-edge-nginx nginx -t && docker exec verlox-edge-nginx nginx -s reload
```

`scripts/deploy-marketing.sh` validates and reloads Verlox Edge after syncing. If you rsync manually, run the commands above.

### Do not

- Do not deploy marketing only to `/www/wwwroot/carinaai.uk` and expect `carinaai.uk` to update (legacy path; Docker uses `public_website/`).
- Do not edit or recreate the marketing directory without verifying the active Verlox Edge mount.
- Prefer rsync into the existing `/home/malike/apps/verlox-edge/www/marketing/` directory.

See `public_website/README-DEPLOY.md` for a short copy agents can read in-tree.

See also `docker/docs/INFRASTRUCTURE.md` for Phase 1 ops (backups, PgBouncer, staging, security).

## Atomic deploy and rollback (Docker)

Tagged releases avoid half-built containers during deploy. State lives in `.deploy/` on the VPS.

```bash
cd /home/YOU/apps/core.carinaai.uk

# Full app stack (default from deploy-prod.sh step 3)
bash docker/scripts/deploy-atomic.sh

# One service
bash docker/scripts/deploy-atomic.sh carina-web

# Rollback to previous tagged image
bash docker/scripts/deploy-atomic.sh --rollback carina-web

# Skip atomic path (debug only)
CARINA_SKIP_ATOMIC_DEPLOY=1 bash docker/scripts/deploy-prod.sh
```

Compose files: `docker-compose.prod.yml` + `docker-compose.deploy.yml`

Release images: `carina-release/<service>:<YYYYMMDD-HHMMSS>` (last 3 kept per service)

Laptop full deploy: `bash scripts/deploy-carina.sh` from repo root.

Aiva hire static page (after Action 07): `bash scripts/deploy-aiva-static.sh`

## Move server

See [docs/DEPLOYMENT-GUIDE.md section 10](../../../../docs/DEPLOYMENT-GUIDE.md#10-move-to-a-new-server).

## Local dev with Docker (no SSL, ports exposed directly)

From `02-backends/core.carinaai.uk/`:

```bash
docker compose -f docker-compose.prod.yml -f docker-compose.local.yml up
```

Scout stack (separate directory):

```bash
cd 02-backends/console.labyrinthscout.com
docker compose -f docker-compose.prod.yml -f docker-compose.local.yml up
```

Services available at:

- http://localhost:3000 - Carina core API
- http://localhost:3001 - Skills hub
- http://localhost:4001 - Ops panel
- http://localhost:4100 - Cloud UI (Next.js)
- http://localhost:4444 - Scout console
- http://localhost:4455 - Scout engine

See also `docs/dev-setup.md` at the repo root for bare-metal dev ports.
