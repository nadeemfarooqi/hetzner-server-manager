# Quick Reference Card

## Server Details
- **IP Address:** 46.224.76.241
- **Server Name:** web-server-1
- **Type:** CPX22 (2 vCPUs, 4GB RAM, 80GB SSD)
- **Location:** Falkenstein, Germany
- **OS:** Ubuntu 26.04 LTS
- **SSH User:** root
- **SSH Key:** ~/.ssh/hetzner_server

## SSH Connection
```bash
ssh -i ~/.ssh/hetzner_server root@46.224.76.241
```

## Installed Tools
- Docker & Docker Compose
- Node.js 20 LTS + npm, yarn, pm2, pnpm
- Python 3.11 + pip, virtualenv
- PostgreSQL 15
- Redis 7
- Git & GitHub CLI
- UFW Firewall
- Fail2ban

## Essential Commands

### System & Monitoring
```bash
/usr/local/bin/server-health.sh      # Full health report
htop                                  # Real-time monitoring
df -h                                 # Disk usage
free -h                               # Memory usage
```

### Docker
```bash
docker ps                             # List running containers
docker logs <container>               # View logs
docker exec -it <container> bash      # Enter container
docker-compose up -d                  # Start services
docker-compose down                   # Stop services
```

### Applications
```bash
/usr/local/bin/deploy-app.sh deploy-app --name myapp --repo <url>
/usr/local/bin/deploy-app.sh list-apps
/usr/local/bin/deploy-app.sh stop-app myapp
/usr/local/bin/deploy-app.sh restart-app myapp
/usr/local/bin/deploy-app.sh view-logs myapp
```

### PM2 (Process Management)
```bash
pm2 list                              # Show all processes
pm2 start app.js --name myapp         # Start app
pm2 restart myapp                     # Restart app
pm2 logs myapp                        # View logs
pm2 delete myapp                      # Stop app
```

### PostgreSQL
```bash
sudo -u postgres psql                 # Connect to PostgreSQL
createdb mydb                         # Create database
createuser myuser                     # Create user
psql -d mydb -U myuser                # Connect to DB
\dt                                   # List tables
\du                                   # List users
```

### Services Management
```bash
systemctl start docker                # Start Docker
systemctl restart postgresql          # Restart PostgreSQL
systemctl restart redis-server        # Restart Redis
systemctl status ssh                  # Check SSH status
ufw status                            # Check firewall
```

### Backups
```bash
/usr/local/bin/backup-server.sh       # Manual backup
# Automatic: Daily at 2 AM via cron
ls -la /backups/                      # View backups
```

## Directory Structure
```
/app/                    # Application root
/app/services/           # Individual services
/app/.env.template       # Environment template
/app/docker-compose.yml  # Services definition
/data/                   # Data storage
/backups/                # Backup storage
/logs/                   # Log files
```

## Ports & Networking
```
22    - SSH (restricted)
80    - HTTP
443   - HTTPS
3000  - Node.js apps
5432  - PostgreSQL
6379  - Redis
8000  - Gunicorn/Python apps
8080  - Alternative web port
9000  - Alternative app port
```

## Environment Variables (in .env)
```
NODE_ENV=production
DB_HOST=postgres
DB_PORT=5432
DB_NAME=app_db
DB_USER=app_user
DB_PASSWORD=change_me
REDIS_URL=redis://redis:6379
```

## Deployment with Claude

### Basic Deploy
```
Deploy my Node.js app from https://github.com/user/myapp
```

### With Database
```
Deploy app from https://github.com/user/myapp
Create PostgreSQL database, expose on port 3000
```

### Docker Container
```
Deploy Docker container: redis:7-alpine
Expose port 6379 internally
```

### Full Stack
```
Deploy React frontend and Node.js backend
Both in Docker, PostgreSQL for data
Frontend at port 80, API at port 3000
```

## Troubleshooting One-Liners

```bash
# SSH issues
ssh-keyscan 46.224.76.241 >> ~/.ssh/known_hosts

# Port in use
lsof -i :3000

# Docker issues
docker system prune -a

# Disk space
du -sh /app/* | sort -h

# Memory issues
docker run --memory 512m ...

# Container logs
docker logs --tail 100 -f <container>

# Database connection
psql postgresql://user:pass@localhost/dbname

# Restart everything
systemctl restart docker postgresql redis-server
```

## Common Deployment Paths

### Node.js with PostgreSQL
```
1. Clone repo → /app/my-app
2. npm install && npm build
3. Set DB_* in .env
4. docker-compose up -d
```

### Python/Django
```
1. Clone repo → /app/django-app
2. python3 -m venv venv
3. pip install -r requirements.txt
4. python manage.py migrate
5. gunicorn myapp.wsgi
```

### Full Stack (React + Node)
```
1. Frontend: Docker with nginx
2. API: Node.js in Docker
3. Database: PostgreSQL in Docker
4. All via docker-compose.yml
```

### Microservices
```
1. Create separate containers for each service
2. Connect via Docker networks
3. Use docker-compose for orchestration
```

## Daily Operations

### Morning Check
```bash
/usr/local/bin/server-health.sh
docker ps
pm2 list
```

### Update Applications
```bash
cd /app/my-app
git pull
npm install
npm run build
docker-compose up -d --build
```

### View Logs
```bash
docker logs -f my-app
pm2 logs my-app
tail -f /logs/*.log
```

### Backup
```bash
/usr/local/bin/backup-server.sh
ls -lah /backups/
```

## Security Reminders
- ✓ SSH key-only authentication enabled
- ✓ Password auth disabled
- ✓ Firewall active (UFW)
- ✓ Fail2ban running
- ✓ Daily backups scheduled
- ✓ Never commit .env or secrets to git
- ✓ Keep images updated: docker pull <image>
- ✓ Monitor logs for errors

## Useful Links
- Hetzner Console: https://console.hetzner.cloud
- Docker Docs: https://docs.docker.com
- PostgreSQL Docs: https://www.postgresql.org/docs
- Docker Hub: https://hub.docker.com

---

**Pro Tip:** Save this file locally and reference it regularly!
```bash
curl https://your-repo/QUICK_REFERENCE.md > ~/hetzner-reference.md
```
