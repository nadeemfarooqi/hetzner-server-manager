# Hetzner Server Manager - AI-Powered Infrastructure Management

🚀 **Complete AI-driven management toolkit for your Hetzner Cloud server**

Control your Hetzner server (web-server-1, 46.224.76.241) with Claude and other AI agents. Deploy applications, manage services, run commands, and monitor infrastructure entirely through natural language.

## What's Included

### 📋 Documentation
- **SKILL.md** - Comprehensive skill documentation and usage guide
- **SETUP_GUIDE.md** - Step-by-step setup instructions
- **QUICK_REFERENCE.md** - Quick reference for common commands

### 🛠️ Scripts
- **scripts/provision-server.sh** - Automated server setup (one-command installation)
- **scripts/deploy-app.sh** - Application deployment and management
- **scripts/server-health.sh** - Health monitoring and diagnostics
- **scripts/backup-server.sh** - Automated backup system

### 📦 Templates
- **templates/nodejs-app-docker-compose.yml** - Node.js app with PostgreSQL & Redis
- **templates/Dockerfile.nodejs** - Production-ready Node.js Dockerfile
- Additional templates for Python, full-stack, microservices

## Quick Start (5 minutes)

### 1️⃣ SSH Setup (Your Computer)
```bash
# Skip the keygen step if you already have ~/.ssh/id_ed25519.
# Otherwise generate one:
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -C "ai-management"

# Get public key (to paste into the server)
cat ~/.ssh/id_ed25519.pub
```

### 2️⃣ Add Key to Server
1. Go to Hetzner Console → Console tab
2. Log in with root password
3. Run:
```bash
mkdir -p ~/.ssh
echo "YOUR_PUBLIC_KEY" >> ~/.ssh/authorized_keys
chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys
```

### 3️⃣ Test Connection
```bash
ssh -i ~/.ssh/id_ed25519 root@46.224.76.241
# Should connect without password
```

### 4️⃣ Run Provisioning
```bash
# On server:
curl -fsSL https://raw.githubusercontent.com/your-repo/provision-server.sh > provision.sh
bash provision.sh
# Takes ~10-15 minutes
```

### 5️⃣ Start Using with Claude
```
Tell Claude: "My server is ready. IP: 46.224.76.241, User: root, Key: ~/.ssh/id_ed25519"

Then ask:
"Deploy my Node.js app from https://github.com/my/app to port 3000"
```

## What Gets Installed

```
✓ Docker & Docker Compose        ✓ Systemd Services
✓ Node.js 20 LTS                 ✓ UFW Firewall
✓ Python 3.11                    ✓ Fail2ban (DDoS/Brute-force)
✓ PostgreSQL 15                  ✓ SSH Hardening
✓ Redis 7                        ✓ Automated Backups
✓ Git & GitHub CLI               ✓ Health Monitoring
✓ PM2 Process Manager            ✓ MCP Server Framework
```

## Usage Examples

### Deploy a Node.js App
```
Claude: Deploy my Node.js app from https://github.com/user/myapp
        Create PostgreSQL database, expose on port 3000
```

### Check Server Health
```
Claude: Show me the server status and resource usage
```

### Manage Containers
```
Claude: Restart the web app container and show me logs
```

### Monitor Resources
```
Claude: Alert me if CPU usage exceeds 80% or disk exceeds 90%
```

### Deploy with CI/CD
```
Claude: Set up auto-deployment so updates push automatically to main branch
```

## Available Commands

### Deployment
```bash
/usr/local/bin/deploy-app.sh deploy-app --name myapp --repo <url>
/usr/local/bin/deploy-app.sh list-apps
/usr/local/bin/deploy-app.sh stop-app myapp
/usr/local/bin/deploy-app.sh view-logs myapp
```

### Monitoring
```bash
/usr/local/bin/server-health.sh          # Full health report
htop                                      # Real-time monitoring
docker ps                                 # List containers
pm2 list                                  # List PM2 processes
```

### Backups
```bash
/usr/local/bin/backup-server.sh           # Manual backup
# Automatic daily backups at 2 AM
```

## Server Details

```
IP Address:     46.224.76.241
Server Name:    web-server-1
Type:           CPX22 (2 vCPUs, 4GB RAM, 80GB SSD)
Location:       Falkenstein, Germany
OS:             Ubuntu 26.04 LTS
SSH User:       root
SSH Port:       22
```

## Directory Structure

```
/app/                 # Application root directory
  └─ services/        # Individual services
  └─ .env.template    # Environment template
/data/                # Application data
/backups/             # Automated backups (daily)
/logs/                # Log files
/root/.ssh/           # SSH keys
```

## Ports

| Port | Service | Access |
|------|---------|--------|
| 22   | SSH | Restricted (key-based only) |
| 80   | HTTP | Public |
| 443  | HTTPS | Public |
| 3000 | Node.js Apps | Public |
| 5432 | PostgreSQL | Internal only |
| 6379 | Redis | Internal only |
| 8000 | Python/Gunicorn | Public |

## Security Features

✅ **SSH**
- Ed25519 key-based authentication
- Password authentication disabled
- Root login enabled (key-only)

✅ **Firewall**
- UFW enabled with sensible defaults
- Ports 22, 80, 443 open
- Application ports configurable

✅ **Intrusion Prevention**
- Fail2ban for DDoS/brute-force protection
- Automatic IP blocking after failed attempts

✅ **Secrets Management**
- Environment variables for credentials
- .env template provided
- Never commit secrets to git

✅ **Backups**
- Automated daily backups (2 AM UTC)
- PostgreSQL dumps + application files
- 7-day retention policy

## Deployment Methods

### Docker Compose (Recommended)
```yaml
version: '3.8'
services:
  app:
    image: node:20-alpine
    ports:
      - "3000:3000"
    depends_on:
      - postgres
  postgres:
    image: postgres:15-alpine
```

### Direct Application
```bash
cd /app/my-app
npm install && npm start
```

### PM2 Process Manager
```bash
pm2 start npm --name myapp -- start
pm2 save
```

## Making Changes to the Skill

Edit `/Users/nad/Claude/Projects/Hertzner/hetzner-server-manager/SKILL.md` to customize:
- Trigger conditions
- Specific commands for your setup
- Custom deployment scripts
- Application-specific documentation

## Troubleshooting

### SSH Connection Issues
```bash
# Test connection
ssh -v -i ~/.ssh/id_ed25519 root@46.224.76.241

# Check key permissions
chmod 600 ~/.ssh/id_ed25519
chmod 700 ~/.ssh

# View authorized keys on server
cat ~/.ssh/authorized_keys
```

### Container Issues
```bash
# View logs
docker logs <container_name>

# Check resource usage
docker stats

# Restart container
docker restart <container_name>
```

### Database Issues
```bash
# Connect to PostgreSQL
psql -U app_user -d app_db

# Check PostgreSQL logs
docker logs postgres-db

# Reset PostgreSQL
docker restart postgres-db
```

### Disk Space
```bash
# Check usage
df -h /app

# Clean Docker
docker system prune -a
docker image prune -a

# Clean logs
find /logs -mtime +7 -delete
```

## Integration with Claude

Once deployed, interact naturally:

```
"Deploy a Redis instance"
↓ Claude automatically sets up Redis

"Show me the health report"
↓ Claude runs health check and shows results

"Update my app from GitHub"
↓ Claude pulls latest and restarts

"Set up auto-deployment"
↓ Claude configures GitHub webhooks
```

## Next Steps

1. ✅ **SSH Setup** - Configure SSH key access
2. ✅ **Provision** - Run provisioning script
3. 📦 **Deploy First App** - Use Claude to deploy
4. 🔧 **Customize** - Modify templates and scripts
5. 📊 **Monitor** - Set up health checks
6. 🔄 **Automate** - Configure CI/CD pipeline

## Useful Commands

```bash
# SSH into server
ssh -i ~/.ssh/id_ed25519 root@46.224.76.241

# Copy files to server
scp -i ~/.ssh/id_ed25519 file.txt root@46.224.76.241:/app/

# Copy from server
scp -i ~/.ssh/id_ed25519 root@46.224.76.241:/app/file.txt ./

# Port forward (for remote debugging)
ssh -i ~/.ssh/id_ed25519 -L 3000:localhost:3000 root@46.224.76.241

# Run command without SSH shell
ssh -i ~/.ssh/id_ed25519 root@46.224.76.241 "docker ps"
```

## Support & Documentation

- **SKILL.md** - Full skill documentation
- **SETUP_GUIDE.md** - Detailed setup steps
- **QUICK_REFERENCE.md** - Quick command reference
- **Hetzner Docs** - https://docs.hetzner.cloud
- **Docker Docs** - https://docs.docker.com

## License

Free to use and modify. Part of the Hetzner Server Manager toolkit.

---

**Ready to deploy?** 

1. Follow the **Quick Start** above
2. Ask Claude to help with the rest
3. Watch your infrastructure scale automatically

**Questions?** Ask Claude with your server details and it will help you solve any issues!

```
"My server is 46.224.76.241, I need help with [issue]"
```
