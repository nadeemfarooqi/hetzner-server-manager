#!/usr/bin/env bash
# install-docker-traefik.sh
# Idempotent: installs Docker Engine + compose plugin and Traefik v3 reverse proxy.
# Designed to be piped to remote host:  ssh root@HOST 'bash -s' < install-docker-traefik.sh
#
# Optional env vars (set before piping for HTTPS + secured dashboard):
#   TRAEFIK_DOMAIN   e.g. example.com   -> dashboard at https://traefik.<domain>, ACME enabled
#   ACME_EMAIL       e.g. you@x.com     -> required if TRAEFIK_DOMAIN is set
#   DASHBOARD_USER   default: admin
#   DASHBOARD_PASS   default: random 24-char (printed at end)
#
# Without TRAEFIK_DOMAIN, Traefik runs HTTP-only and the dashboard is exposed
# (insecure) on port 8080 — intended for initial bring-up; harden before prod.

set -euo pipefail

log() { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Run as root."

TRAEFIK_DIR="/opt/traefik"
TRAEFIK_NET="traefik"
TRAEFIK_DOMAIN="${TRAEFIK_DOMAIN:-}"
ACME_EMAIL="${ACME_EMAIL:-}"
DASHBOARD_USER="${DASHBOARD_USER:-admin}"
DASHBOARD_PASS="${DASHBOARD_PASS:-}"

# ---------- 1. Docker Engine + compose plugin ----------
if ! command -v docker >/dev/null 2>&1; then
  log "Installing Docker Engine..."
  apt-get update -y
  apt-get install -y ca-certificates curl gnupg apache2-utils
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc 2>/dev/null \
    || curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  . /etc/os-release
  REPO_URL="https://download.docker.com/linux/${ID}"
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] ${REPO_URL} ${VERSION_CODENAME} stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -y
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  systemctl enable --now docker
else
  log "Docker already installed: $(docker --version)"
fi

apt-get install -y apache2-utils >/dev/null 2>&1 || true   # for htpasswd

# ---------- 2. Shared Traefik network ----------
if ! docker network inspect "$TRAEFIK_NET" >/dev/null 2>&1; then
  log "Creating Docker network: $TRAEFIK_NET"
  docker network create "$TRAEFIK_NET"
else
  log "Network $TRAEFIK_NET already exists"
fi

# ---------- 3. Generate dashboard auth ----------
mkdir -p "$TRAEFIK_DIR" "$TRAEFIK_DIR/letsencrypt" "$TRAEFIK_DIR/dynamic"
if [[ -z "$DASHBOARD_PASS" ]]; then
  # `head -c 24` closes the pipe early — `tr` then gets SIGPIPE (141) and,
  # under `set -euo pipefail`, that silently kills the script. `|| true`
  # tolerates the SIGPIPE since the 24 bytes have already been captured.
  DASHBOARD_PASS="$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 24 || true)"
fi
DASHBOARD_HASH="$(htpasswd -nbB "$DASHBOARD_USER" "$DASHBOARD_PASS" | sed -e 's/\$/\$\$/g')"
# Persist creds for reference (root-only)
umask 077
cat > "$TRAEFIK_DIR/.dashboard-credentials" <<EOF
user=$DASHBOARD_USER
pass=$DASHBOARD_PASS
EOF
umask 022

# ---------- 4. docker-compose.yml ----------
COMPOSE_FILE="$TRAEFIK_DIR/docker-compose.yml"

if [[ -n "$TRAEFIK_DOMAIN" ]]; then
  [[ -n "$ACME_EMAIL" ]] || die "ACME_EMAIL is required when TRAEFIK_DOMAIN is set."
  log "Deploying Traefik with HTTPS for *.${TRAEFIK_DOMAIN}"
  touch "$TRAEFIK_DIR/letsencrypt/acme.json"
  chmod 600 "$TRAEFIK_DIR/letsencrypt/acme.json"

  cat > "$COMPOSE_FILE" <<COMPOSE
services:
  traefik:
    image: traefik:v3.1
    container_name: traefik
    restart: unless-stopped
    command:
      - "--api.dashboard=true"
      - "--providers.docker=true"
      - "--providers.docker.exposedByDefault=false"
      - "--providers.docker.network=${TRAEFIK_NET}"
      - "--entrypoints.web.address=:80"
      - "--entrypoints.web.http.redirections.entryPoint.to=websecure"
      - "--entrypoints.web.http.redirections.entryPoint.scheme=https"
      - "--entrypoints.websecure.address=:443"
      - "--certificatesresolvers.le.acme.email=${ACME_EMAIL}"
      - "--certificatesresolvers.le.acme.storage=/letsencrypt/acme.json"
      - "--certificatesresolvers.le.acme.httpchallenge=true"
      - "--certificatesresolvers.le.acme.httpchallenge.entrypoint=web"
      - "--log.level=INFO"
      - "--accesslog=true"
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - ./letsencrypt:/letsencrypt
    networks:
      - ${TRAEFIK_NET}
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.dashboard.rule=Host(\`traefik.${TRAEFIK_DOMAIN}\`)"
      - "traefik.http.routers.dashboard.entrypoints=websecure"
      - "traefik.http.routers.dashboard.tls.certresolver=le"
      - "traefik.http.routers.dashboard.service=api@internal"
      - "traefik.http.routers.dashboard.middlewares=dashboard-auth"
      - "traefik.http.middlewares.dashboard-auth.basicauth.users=${DASHBOARD_HASH}"

networks:
  ${TRAEFIK_NET}:
    external: true
COMPOSE

else
  log "Deploying Traefik HTTP-only (no domain provided)"
  cat > "$COMPOSE_FILE" <<COMPOSE
services:
  traefik:
    image: traefik:v3.1
    container_name: traefik
    restart: unless-stopped
    command:
      - "--api.insecure=true"
      - "--providers.docker=true"
      - "--providers.docker.exposedByDefault=false"
      - "--providers.docker.network=${TRAEFIK_NET}"
      - "--entrypoints.web.address=:80"
      - "--log.level=INFO"
      - "--accesslog=true"
    ports:
      - "80:80"
      - "8080:8080"   # insecure dashboard - secure before prod
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
    networks:
      - ${TRAEFIK_NET}

networks:
  ${TRAEFIK_NET}:
    external: true
COMPOSE
fi

# ---------- 5. Open firewall (UFW if present) ----------
if command -v ufw >/dev/null 2>&1; then
  log "Opening firewall ports"
  ufw allow 80/tcp  >/dev/null 2>&1 || true
  ufw allow 443/tcp >/dev/null 2>&1 || true
  [[ -z "$TRAEFIK_DOMAIN" ]] && ufw allow 8080/tcp >/dev/null 2>&1 || true
fi

# ---------- 6. Bring it up ----------
log "Starting Traefik..."
cd "$TRAEFIK_DIR"
docker compose up -d
sleep 2
docker compose ps

# ---------- 7. Summary ----------
PUBLIC_IP="$(curl -fsS https://api.ipify.org || hostname -I | awk '{print $1}')"
echo
echo "============================================================"
echo "  Traefik is running."
echo "  Host network: ${TRAEFIK_NET} (attach other containers to it)"
if [[ -n "$TRAEFIK_DOMAIN" ]]; then
  echo "  Dashboard:    https://traefik.${TRAEFIK_DOMAIN}"
  echo "  SSL:          Let's Encrypt (auto)"
else
  echo "  Dashboard:    http://${PUBLIC_IP}:8080  (INSECURE - lock down later)"
  echo "  SSL:          disabled (no domain provided)"
fi
echo "  Dashboard user: ${DASHBOARD_USER}"
echo "  Dashboard pass: ${DASHBOARD_PASS}"
echo "  Credentials saved: ${TRAEFIK_DIR}/.dashboard-credentials"
echo
echo "  To expose an app, attach it to the '${TRAEFIK_NET}' network and add labels:"
echo "    traefik.enable=true"
echo "    traefik.http.routers.<name>.rule=Host(\`app.example.com\`)"
echo "    traefik.http.routers.<name>.entrypoints=websecure"
echo "    traefik.http.routers.<name>.tls.certresolver=le"
echo "============================================================"
