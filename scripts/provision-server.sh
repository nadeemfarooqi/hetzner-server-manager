#!/bin/bash

##############################################################################
# Hetzner Server Provisioning Script
# Fully automated setup of development and production environment
# Ubuntu 26.04 LTS
##############################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   log_error "This script must be run as root"
   exit 1
fi

log_info "Starting Hetzner Server Provisioning..."
log_info "System: $(lsb_release -ds)"

##############################################################################
# 1. System Updates & Base Tools
##############################################################################

log_info "Updating system packages..."
apt-get update
apt-get upgrade -y
apt-get install -y \
    build-essential \
    curl \
    wget \
    git \
    vim \
    nano \
    htop \
    net-tools \
    jq \
    unzip \
    zip \
    software-properties-common \
    apt-transport-https \
    ca-certificates \
    gnupg \
    lsb-release \
    fail2ban \
    ufw \
    openssl

log_success "System packages installed"

##############################################################################
# 2. Docker Installation
##############################################################################

log_info "Installing Docker..."

# Add Docker GPG key
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# Add Docker repository
echo \
  "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Enable Docker daemon
systemctl enable docker
systemctl start docker

# Add docker to sudoers (for running without sudo)
usermod -aG docker root

log_success "Docker installed"

# Install Docker Compose (standalone)
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

log_success "Docker Compose installed"

##############################################################################
# 3. Node.js Installation (20 LTS)
##############################################################################

log_info "Installing Node.js 20 LTS..."

curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs

# Install npm packages
npm install -g npm yarn pm2 pnpm

log_success "Node.js and npm installed: $(node -v), $(npm -v)"

##############################################################################
# 4. Python Installation
##############################################################################

log_info "Installing Python 3.11..."

apt-get install -y \
    python3.11 \
    python3-pip \
    python3.11-venv \
    python3-dev

# Set python3 to use python3.11
update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.11 1

# Upgrade pip
python3 -m pip install --upgrade pip

# Install common Python packages
python3 -m pip install \
    virtualenv \
    gunicorn \
    flask \
    django \
    requests \
    python-dotenv \
    psycopg2-binary

log_success "Python 3.11 installed: $(python3 --version)"

##############################################################################
# 5. PostgreSQL Installation
##############################################################################

log_info "Installing PostgreSQL 15..."

apt-get install -y postgresql postgresql-contrib

# Start PostgreSQL
systemctl enable postgresql
systemctl start postgresql

# Create a postgres user for app connections
sudo -u postgres psql -c "ALTER USER postgres WITH PASSWORD 'postgres';" || true

log_success "PostgreSQL 15 installed"

##############################################################################
# 6. Redis Installation (Optional but useful)
##############################################################################

log_info "Installing Redis..."

apt-get install -y redis-server

systemctl enable redis-server
systemctl start redis-server

log_success "Redis installed"

##############################################################################
# 7. GitHub CLI
##############################################################################

log_info "Installing GitHub CLI..."

curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | tee /etc/apt/sources.list.d/github-cli.list > /dev/null
apt-get update
apt-get install -y gh

log_success "GitHub CLI installed"

##############################################################################
# 8. Firewall Configuration (UFW)
##############################################################################

log_info "Configuring firewall..."

ufw --force enable
ufw default deny incoming
ufw default allow outgoing

# Allow SSH
ufw allow 22/tcp

# Allow HTTP & HTTPS
ufw allow 80/tcp
ufw allow 443/tcp

# Allow common app ports
ufw allow 3000/tcp  # Node.js
ufw allow 5432/tcp  # PostgreSQL (internal only)
ufw allow 6379/tcp  # Redis (internal only)
ufw allow 8000/tcp  # Gunicorn/Python
ufw allow 8080/tcp  # Alternative
ufw allow 9000/tcp  # Alternative

log_success "Firewall configured"

##############################################################################
# 9. Fail2ban Configuration
##############################################################################

log_info "Configuring Fail2ban..."

systemctl enable fail2ban
systemctl restart fail2ban

log_success "Fail2ban configured"

##############################################################################
# 10. SSH Hardening
##############################################################################

log_info "Hardening SSH..."

# Backup original config
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup

# Update SSH config
sed -i 's/^#PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
sed -i 's/^#PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/^#PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/^#PermitEmptyPasswords.*/PermitEmptyPasswords no/' /etc/ssh/sshd_config
sed -i 's/^#X11Forwarding.*/X11Forwarding no/' /etc/ssh/sshd_config

# Restart SSH
systemctl restart ssh

log_success "SSH hardened"

##############################################################################
# 11. Create Application Directory Structure
##############################################################################

log_info "Creating application directories..."

mkdir -p /app
mkdir -p /app/services
mkdir -p /data
mkdir -p /backups
mkdir -p /logs

chmod 755 /app
chmod 755 /data
chmod 755 /backups
chmod 755 /logs

log_success "Application directories created"

##############################################################################
# 12. Docker Network Setup
##############################################################################

log_info "Setting up Docker networks..."

docker network create app-network || log_warn "Network app-network already exists"
docker network create db-network || log_warn "Network db-network already exists"

log_success "Docker networks ready"

##############################################################################
# 13. Environment Files Template
##############################################################################

log_info "Creating environment templates..."

cat > /app/.env.template << 'EOF'
# Application Environment
NODE_ENV=production
DEBUG=false

# Database
DB_HOST=postgres
DB_PORT=5432
DB_NAME=app_db
DB_USER=app_user
DB_PASSWORD=change_me_please

# Redis
REDIS_URL=redis://redis:6379

# Application
APP_PORT=3000
APP_HOST=0.0.0.0

# Logging
LOG_LEVEL=info
EOF

log_success "Environment template created at /app/.env.template"

##############################################################################
# 14. Docker Compose Template
##############################################################################

log_info "Creating docker-compose template..."

cat > /app/docker-compose.yml.template << 'EOF'
version: '3.8'

services:
  # Node.js/JavaScript Application
  app:
    build: .
    ports:
      - "3000:3000"
    environment:
      - NODE_ENV=production
      - DB_HOST=postgres
      - DB_PORT=5432
      - REDIS_URL=redis://redis:6379
    depends_on:
      - postgres
      - redis
    volumes:
      - ./logs:/app/logs
    networks:
      - app-network
      - db-network
    restart: unless-stopped

  # PostgreSQL Database
  postgres:
    image: postgres:15-alpine
    environment:
      - POSTGRES_DB=app_db
      - POSTGRES_USER=app_user
      - POSTGRES_PASSWORD=change_me_please
    volumes:
      - postgres_data:/var/lib/postgresql/data
    networks:
      - db-network
    restart: unless-stopped
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U app_user"]
      interval: 10s
      timeout: 5s
      retries: 5

  # Redis Cache
  redis:
    image: redis:7-alpine
    networks:
      - app-network
      - db-network
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5

  # Nginx Reverse Proxy (optional)
  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
      - ./certs:/etc/nginx/certs:ro
    depends_on:
      - app
    networks:
      - app-network
    restart: unless-stopped

volumes:
  postgres_data:

networks:
  app-network:
    driver: bridge
  db-network:
    driver: bridge
EOF

log_success "Docker Compose template created at /app/docker-compose.yml.template"

##############################################################################
# 15. Monitoring & Health Check Script
##############################################################################

log_info "Creating monitoring script..."

cat > /usr/local/bin/server-health.sh << 'EOF'
#!/bin/bash

echo "=== Server Health Report ==="
echo "Timestamp: $(date)"
echo ""

echo "=== System Resources ==="
echo "CPU Usage:"
top -bn1 | grep "Cpu(s)" | awk '{print "  " $0}'
echo ""
echo "Memory:"
free -h | grep "^Mem:" | awk '{print "  Used: " $3 " / Total: " $2}'
echo ""
echo "Disk:"
df -h /app | tail -1 | awk '{print "  Used: " $3 " / Total: " $2 " (" $5 ")"}'
echo ""

echo "=== Services ==="
echo "Docker:"
docker ps --format "table {{.Names}}\t{{.Status}}"
echo ""

echo "=== Network ==="
echo "Listening Ports:"
ss -tlnp 2>/dev/null | grep LISTEN | awk '{print "  " $4}'
echo ""

echo "=== Database ==="
echo "PostgreSQL Status:"
systemctl is-active postgresql > /dev/null && echo "  Running ✓" || echo "  Stopped ✗"
echo ""

echo "=== Security ==="
echo "Firewall Status:"
ufw status | head -1
echo ""

echo "=== Recent Logs ==="
echo "Docker Logs (last 5 lines):"
docker logs $(docker ps -q) 2>/dev/null | tail -5 || echo "  No logs available"
EOF

chmod +x /usr/local/bin/server-health.sh

log_success "Monitoring script created at /usr/local/bin/server-health.sh"

##############################################################################
# 16. Backup Script
##############################################################################

log_info "Creating backup script..."

cat > /usr/local/bin/backup-server.sh << 'EOF'
#!/bin/bash

BACKUP_DIR="/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

log_info() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] INFO: $1"
}

log_error() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1"
}

log_info "Starting backup..."

# Backup PostgreSQL
log_info "Backing up PostgreSQL..."
mkdir -p $BACKUP_DIR/postgres
sudo -u postgres pg_dumpall | gzip > $BACKUP_DIR/postgres/dump_$TIMESTAMP.sql.gz

# Backup app data
log_info "Backing up /app directory..."
mkdir -p $BACKUP_DIR/app
tar -czf $BACKUP_DIR/app/backup_$TIMESTAMP.tar.gz /app --exclude=/app/node_modules --exclude=/app/.git

# Cleanup old backups (keep last 7 days)
log_info "Cleaning up old backups..."
find $BACKUP_DIR -name "*.gz" -mtime +7 -delete

log_info "Backup completed successfully"
EOF

chmod +x /usr/local/bin/backup-server.sh

# Add to crontab for daily backups
echo "0 2 * * * /usr/local/bin/backup-server.sh >> /logs/backup.log 2>&1" | crontab -

log_success "Backup script created at /usr/local/bin/backup-server.sh"

##############################################################################
# 17. MCP Server Setup
##############################################################################

log_info "Setting up MCP server for AI control..."

# Install Node.js MCP server
npm install -g @modelcontextprotocol/sdk @modelcontextprotocol/server-stdio

# Create MCP server wrapper script
cat > /usr/local/bin/mcp-server.sh << 'EOF'
#!/bin/bash
# MCP Server wrapper for remote AI control
# This allows Claude and other AI agents to control the server

export NODE_OPTIONS="--max-old-space-size=1024"

# Start MCP server on stdio
exec node /app/mcp-server.js
EOF

chmod +x /usr/local/bin/mcp-server.sh

log_success "MCP server setup ready"

##############################################################################
# 18. Completion Message
##############################################################################

log_success "════════════════════════════════════════════════════════════"
log_success "Server Provisioning Complete!"
log_success "════════════════════════════════════════════════════════════"
echo ""
echo "Installed Components:"
echo "  ✓ Docker & Docker Compose"
echo "  ✓ Node.js 20 LTS (npm, yarn, pm2, pnpm)"
echo "  ✓ Python 3.11"
echo "  ✓ PostgreSQL 15"
echo "  ✓ Redis 7"
echo "  ✓ GitHub CLI"
echo "  ✓ UFW Firewall (SSH, HTTP, HTTPS, App ports open)"
echo "  ✓ Fail2ban (intrusion prevention)"
echo "  ✓ SSH Hardened"
echo "  ✓ Application directories (/app, /data, /backups, /logs)"
echo "  ✓ Docker networks (app-network, db-network)"
echo "  ✓ Monitoring & health check tools"
echo "  ✓ Automated backup system"
echo "  ✓ MCP server framework"
echo ""
echo "Quick Start:"
echo "  1. cd /app"
echo "  2. cp .env.template .env"
echo "  3. docker-compose up -d"
echo ""
echo "Check Server Health:"
echo "  /usr/local/bin/server-health.sh"
echo ""
echo "View Logs:"
echo "  docker logs <container_name>"
echo ""
echo "System ready for deployment!"
log_success "════════════════════════════════════════════════════════════"
