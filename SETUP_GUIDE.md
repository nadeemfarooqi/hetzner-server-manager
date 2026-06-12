# Hetzner Server Setup Guide

## Step-by-Step Setup

### Phase 1: Local SSH Configuration (Your Computer)

#### 1.1 Generate SSH Key (skip if you already have one)
```bash
# If ~/.ssh/id_ed25519 already exists, skip this step — that's your key.
# Otherwise generate a new Ed25519 key:
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -C "hetzner-ai-management"

# When prompted for passphrase, press Enter twice (no passphrase)
# Files created:
#   ~/.ssh/id_ed25519 (private key - KEEP THIS SAFE)
#   ~/.ssh/id_ed25519.pub (public key)
```

#### 1.2 Get Your Public Key
```bash
cat ~/.ssh/id_ed25519.pub
# Copy the entire output
```

#### 1.3 Add Permissions
```bash
chmod 600 ~/.ssh/id_ed25519
chmod 644 ~/.ssh/id_ed25519.pub
```

### Phase 2: Server SSH Access Setup

#### 2.1 Access Hetzner Console
1. Go to [Hetzner Cloud Console](https://console.hetzner.cloud)
2. Find your server: **web-server-1** (IP: 46.224.76.241)
3. Click on the server name
4. Click **"Console"** tab at the top

#### 2.2 Use Console to Add SSH Key
1. Click **"Open Console"** in the Console tab
2. Wait for console to load
3. Log in with:
   - Username: `root`
   - Password: (From Hetzner email - "Initial root password")

#### 2.3 Add Your Public Key
```bash
# In the console, run these commands:

# Create .ssh directory if needed
mkdir -p ~/.ssh

# Add your public key
echo "PASTE_YOUR_PUBLIC_KEY_HERE" >> ~/.ssh/authorized_keys

# Set proper permissions
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys

# Verify it worked
cat ~/.ssh/authorized_keys
```

#### 2.4 Test SSH Connection (From Your Computer)
```bash
ssh -i ~/.ssh/id_ed25519 root@46.224.76.241

# Should connect without asking for password
# Type 'exit' to disconnect
```

### Phase 3: Server Provisioning

#### 3.1 Download Provisioning Script
```bash
# On the server, download the provisioning script
curl -fsSL https://raw.githubusercontent.com/your-repo/hetzner-server-manager/main/scripts/provision-server.sh > provision.sh

# Or copy it manually from your local files
scp -i ~/.ssh/id_ed25519 /path/to/provision-server.sh root@46.224.76.241:/root/
```

#### 3.2 Run Provisioning
```bash
# SSH into server
ssh -i ~/.ssh/id_ed25519 root@46.224.76.241

# Run provisioning script
bash ~/provision.sh

# This takes 10-15 minutes
# You'll see status messages as each component installs
```

#### 3.3 Verify Installation
```bash
# After provisioning completes, verify:

# Check Docker
docker --version
docker-compose --version

# Check Node.js
node --version
npm --version

# Check Python
python3 --version

# Check PostgreSQL
psql --version

# Check Redis
redis-cli ping

# Check firewall
sudo ufw status

# Check services
systemctl status docker
systemctl status postgresql
systemctl status redis-server
```

### Phase 4: Application Deployment

#### 4.1 Deploy Using Claude

Once setup is complete, tell Claude:

```
My Hetzner server is ready. Here are the details:
- IP: 46.224.76.241
- SSH User: root
- SSH Key: ~/.ssh/id_ed25519

I want to deploy [describe your app here]
```

#### 4.2 Or Deploy Manually

```bash
# SSH to server
ssh -i ~/.ssh/id_ed25519 root@46.224.76.241

# Go to app directory
cd /app

# Clone your app (example)
git clone https://github.com/your/app.git my-app
cd my-app

# Using Docker Compose (recommended)
docker-compose up -d

# Or using the deployment script
/usr/local/bin/deploy-app.sh deploy-app --name my-app --repo https://github.com/your/app
```

### Phase 5: Enable AI Control (Optional)

To let Claude directly control your server:

```bash
# Tell Claude your server is ready and ask for:
# "Set up MCP server for remote control"

# Claude will then be able to:
# - Execute commands directly
# - Deploy apps without SSH interaction
# - Monitor system health
# - Manage containers
```

## Common Tasks

### View Server Health
```bash
/usr/local/bin/server-health.sh
```

### Backup Data
```bash
/usr/local/bin/backup-server.sh
```

### Check Docker Containers
```bash
docker ps
docker logs container_name
```

### Stop/Restart Services
```bash
docker restart container_name
pm2 restart app_name
systemctl restart postgresql
```

### Monitor Resources
```bash
# Real-time monitoring
htop

# Or detailed server health
/usr/local/bin/server-health.sh
```

### View Firewall Rules
```bash
sudo ufw status verbose
```

## Troubleshooting

### SSH Connection Refused
```bash
# Check SSH service is running
systemctl status ssh

# Check firewall allows SSH
sudo ufw status | grep 22

# Verify key is in authorized_keys
cat ~/.ssh/authorized_keys
```

### Can't Connect to Database
```bash
# Check PostgreSQL is running
docker ps | grep postgres

# Or via systemctl
systemctl status postgresql

# Test connection
psql -h 46.224.76.241 -U app_user -d app_db
```

### Out of Disk Space
```bash
# Check usage
df -h

# Clean Docker images
docker image prune -a

# Clean logs
docker logs $(docker ps -q) > /dev/null
```

### Port Already in Use
```bash
# Find what's using the port
sudo netstat -tlnp | grep :3000

# Kill the process
kill -9 <PID>

# Or change your app port in docker-compose.yml
```

## Security Checklist

- [ ] Generated SSH key with Ed25519
- [ ] Added SSH key to server's authorized_keys
- [ ] Firewall is enabled (ufw status)
- [ ] SSH password authentication disabled
- [ ] Docker and services are running
- [ ] Backups are configured (cron job set up)
- [ ] Fail2ban is enabled (intrusion prevention)
- [ ] Database has strong password
- [ ] Application secrets stored in .env (not in git)

## Next Steps

1. ✅ SSH access configured
2. ✅ Server provisioned with all tools
3. ⏭️ Deploy your first application
4. ⏭️ Set up continuous deployment (optional)
5. ⏭️ Configure monitoring and alerts (optional)
6. ⏭️ Set up backup schedule (recommended)

## Support

For help:
```bash
# View all available commands
/usr/local/bin/deploy-app.sh

# Check server health
/usr/local/bin/server-health.sh

# View logs
docker logs <container_name>
pm2 logs <app_name>
```

Or ask Claude:
```
I need help with [your issue]. My server IP is 46.224.76.241
```

---

**Setup complete!** Your Hetzner server is ready for AI-driven deployment and management.
