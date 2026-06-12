#!/bin/bash

##############################################################################
# Application Deployment Script
# Deploys Docker containers and manages services
##############################################################################

set -e

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

usage() {
    cat << EOF
Usage: $0 <command> [options]

Commands:
  deploy-app      Deploy a new application
  stop-app        Stop an application
  restart-app     Restart an application
  list-apps       List running applications
  view-logs       View application logs
  health-check    Check application health
  update-app      Pull and restart application

Examples:
  $0 deploy-app --name myapp --repo https://github.com/user/myapp
  $0 stop-app --name myapp
  $0 view-logs --name myapp --lines 50
EOF
    exit 1
}

##############################################################################
# Deploy Application
##############################################################################

deploy_app() {
    local name=""
    local repo=""
    local port="3000"
    local branch="main"

    while [[ $# -gt 0 ]]; do
        case $1 in
            --name) name="$2"; shift 2 ;;
            --repo) repo="$2"; shift 2 ;;
            --port) port="$2"; shift 2 ;;
            --branch) branch="$2"; shift 2 ;;
            *) log_error "Unknown option: $1"; exit 1 ;;
        esac
    done

    if [[ -z "$name" ]]; then
        log_error "Application name required (--name)"
        exit 1
    fi

    log_info "Deploying application: $name"

    # Create app directory
    mkdir -p /app/services/$name
    cd /app/services/$name

    # Clone repository if provided
    if [[ ! -z "$repo" ]]; then
        log_info "Cloning repository from $repo..."
        if [[ -d .git ]]; then
            git fetch origin
            git checkout $branch
            git pull
        else
            git clone -b $branch "$repo" .
        fi
    fi

    # Check for Docker setup
    if [[ -f "Dockerfile" ]]; then
        log_info "Found Dockerfile, building image..."
        docker build -t $name:latest .

        log_info "Starting container..."
        docker run -d \
            --name $name \
            --restart unless-stopped \
            -p $port:3000 \
            -e NODE_ENV=production \
            --network app-network \
            $name:latest

        log_success "Application deployed: http://localhost:$port"
    elif [[ -f "docker-compose.yml" ]]; then
        log_info "Found docker-compose.yml, deploying..."
        docker-compose up -d

        log_success "Application deployed with docker-compose"
    elif [[ -f "package.json" ]]; then
        log_info "Node.js project detected..."
        npm install
        npm run build || true

        log_info "Starting with PM2..."
        pm2 start npm --name $name -- start
        pm2 save

        log_success "Application deployed with PM2"
    elif [[ -f "requirements.txt" ]]; then
        log_info "Python project detected..."
        python3 -m venv venv
        source venv/bin/activate
        pip install -r requirements.txt

        log_info "Starting Python application..."
        pm2 start "python3 app.py" --name $name
        pm2 save

        log_success "Python application deployed"
    else
        log_error "No deployment configuration found (Dockerfile, docker-compose.yml, package.json, or requirements.txt)"
        exit 1
    fi
}

##############################################################################
# Stop Application
##############################################################################

stop_app() {
    local name="$1"

    if [[ -z "$name" ]]; then
        log_error "Application name required"
        exit 1
    fi

    log_info "Stopping application: $name..."

    # Try Docker
    if docker ps -a --format '{{.Names}}' | grep -q "^${name}$"; then
        docker stop $name
        log_success "Docker container stopped"
    fi

    # Try PM2
    if pm2 describe $name > /dev/null 2>&1; then
        pm2 stop $name
        log_success "PM2 process stopped"
    fi

    log_success "Application stopped: $name"
}

##############################################################################
# Restart Application
##############################################################################

restart_app() {
    local name="$1"

    if [[ -z "$name" ]]; then
        log_error "Application name required"
        exit 1
    fi

    log_info "Restarting application: $name..."

    # Try Docker
    if docker ps -a --format '{{.Names}}' | grep -q "^${name}$"; then
        docker restart $name
        log_success "Docker container restarted"
    fi

    # Try PM2
    if pm2 describe $name > /dev/null 2>&1; then
        pm2 restart $name
        log_success "PM2 process restarted"
    fi

    log_success "Application restarted: $name"
}

##############################################################################
# List Applications
##############################################################################

list_apps() {
    echo ""
    echo "=== Docker Containers ==="
    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" || echo "No containers running"

    echo ""
    echo "=== PM2 Processes ==="
    pm2 list || echo "No PM2 processes"

    echo ""
}

##############################################################################
# View Logs
##############################################################################

view_logs() {
    local name="$1"
    local lines="${2:-50}"

    if [[ -z "$name" ]]; then
        log_error "Application name required"
        exit 1
    fi

    # Try Docker
    if docker ps -a --format '{{.Names}}' | grep -q "^${name}$"; then
        log_info "Docker logs for $name (last $lines lines):"
        docker logs --tail $lines -f $name
        exit 0
    fi

    # Try PM2
    if pm2 describe $name > /dev/null 2>&1; then
        log_info "PM2 logs for $name (last $lines lines):"
        pm2 logs $name --lines $lines
        exit 0
    fi

    log_error "Application not found: $name"
    exit 1
}

##############################################################################
# Health Check
##############################################################################

health_check() {
    local name="$1"
    local port="$2"

    if [[ -z "$name" ]]; then
        log_error "Application name required"
        exit 1
    fi

    log_info "Checking health of application: $name"

    # Check if container/process is running
    if docker ps --format '{{.Names}}' | grep -q "^${name}$"; then
        log_success "Container is running"
    elif pm2 describe $name > /dev/null 2>&1; then
        status=$(pm2 describe $name | grep "status" | grep -oP 'online|stopped|errored' || echo "unknown")
        log_success "PM2 process status: $status"
    else
        log_error "Application not found"
        exit 1
    fi

    # Check port if provided
    if [[ ! -z "$port" ]]; then
        if netstat -tlnp 2>/dev/null | grep -q ":$port "; then
            log_success "Port $port is listening"
        else
            log_error "Port $port is not listening"
            exit 1
        fi
    fi

    log_success "Application is healthy"
}

##############################################################################
# Main
##############################################################################

if [[ $# -eq 0 ]]; then
    usage
fi

command="$1"
shift

case "$command" in
    deploy-app) deploy_app "$@" ;;
    stop-app) stop_app "$@" ;;
    restart-app) restart_app "$@" ;;
    list-apps) list_apps ;;
    view-logs) view_logs "$@" ;;
    health-check) health_check "$@" ;;
    *) log_error "Unknown command: $command"; usage ;;
esac
