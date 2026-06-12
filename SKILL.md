---
name: hetzner-server-manager
description: |
  Manage and deploy applications on your Hetzner Cloud servers via SSH with full AI automation. Use this skill to: execute remote commands, deploy Docker containers, manage services, provision servers with required tools (Node.js, Python, Docker, PostgreSQL), set up MCP servers for remote AI control, view logs, check server health, and manage applications. ALWAYS use this skill when you need to interact with a Hetzner server, deploy code, install packages, manage containers, or automate server tasks. This skill enables complete infrastructure-as-code capabilities and integrates with CI/CD workflows for seamless application deployment.
compatibility: "SSH access, bash, OpenSSH client"
---

# Hetzner Server Manager

Complete AI-driven server management for Hetzner Cloud instances. Control your servers directly from Claude, execute commands, deploy applications, and manage infrastructure with full automation.

## Quick Start

### 1. Initial SSH Setup (One-time)

**Generate SSH keypair locally** (skip if `~/.ssh/id_ed25519` already exists — that's the key this skill expects):
```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -C "ai-server-management"
# Press Enter twice (no passphrase for AI automation)
# Files created:
#   ~/.ssh/id_ed25519 (private key - KEEP SECURE)
#   ~/.ssh/id_ed25519.pub (public key)
```

**Get your public key:**
```bash
cat ~/.ssh/id_ed25519.pub
```

**Copy the output and add it to server** (via Hetzner console):
1. Go to Hetzner Cloud console → Your server (web-server-1)
2. Click "Console" tab
3. Log in with root password (from Hetzner email)
4. Run:
```bash
mkdir -p ~/.ssh
echo "YOUR_PUBLIC_KEY_HERE" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
chmod 700 ~/.ssh
```

**Test SSH connection:**
```bash
ssh -i ~/.ssh/id_ed25519 root@46.224.76.241
# Should connect without password
exit
```

**Store credentials in Claude's context** (tell Claude):
```
My server details:
- IP: 46.224.76.241
- Username: root
- SSH Key Path: ~/.ssh/id_ed25519
- Server Name: web-server-1
```

### 2. Provision Server (Automated)

Ask Claude to:
```
Provision my Hetzner server with:
- Docker & Docker Compose
- Node.js 20 LTS
- Python 3.11
- Git
- PostgreSQL 15
- MCP server for remote AI control
- Basic firewall rules
```

Claude will execute the full provisioning script automatically.

### 3. Deploy Applications

Once provisioned, deploy apps with simple requests:
```
Deploy a Node.js app from repo: https://github.com/user/myapp
Use Node.js, expose port 3000, create PostgreSQL database
```

Or:
```
Deploy a Docker container: redis:7-alpine
Expose port 6379 internally for other services
```

## Available Commands

### Execute Remote Commands
```
Run on server: npm install && npm start
```
Claude will SSH in and execute the command, returning output.

### View Logs
```
Show me the last 50 lines of Docker logs for my app
```

### Check Health
```
Give me a server health report: CPU, memory, disk, running services
```

### Manage Services
```
Restart the web app service
Stop the PostgreSQL database
```

### Deploy Container
```
Deploy Docker image: node:20-alpine
Run command: npm start
Expose ports: 3000→3000, 5432→5432
```

### Manage Databases
```
Create PostgreSQL database named 'myapp_db'
Create database user 'appuser' with password
```

### View Configuration
```
Show me current Docker containers and their status
List all running services
Show firewall rules
```

## Architecture

Your Hetzner server setup includes:

```
46.224.76.241 (web-server-1, CPX22)
├── Docker Engine (containerization)
├── Docker Compose (multi-container orchestration)
├── Node.js 20 LTS (JavaScript runtime)
├── Python 3.11 (scripting/automation)
├── PostgreSQL 15 (primary database)
├── Redis 7 (caching, optional)
├── MCP Server (remote AI control)
├── Systemd services (process management)
├── UFW Firewall (network security)
└── SSH Access (secure remote control)
```

## Provisioning Details

The provisioning script sets up:

1. **System Updates**
   - Full package updates
   - Security patches
   - Timezone configuration

2. **Docker**
   - Docker Engine
   - Docker Compose v2
   - Container registry authentication support

3. **Runtime Environments**
   - Node.js 20 LTS (npm, yarn)
   - Python 3.11 (pip, venv)
   - Build tools (gcc, make, git)

4. **Databases**
   - PostgreSQL 15 with utilities
   - Redis 7 (optional/on-demand)

5. **Tools**
   - Git & GitHub CLI
   - htop (system monitoring)
   - curl, wget, jq (utilities)
   - nano, vim (editors)

6. **Security**
   - UFW firewall (pre-configured)
   - SSH hardening
   - Fail2ban (intrusion prevention)
   - Basic rate limiting

7. **Remote Control**
   - MCP server for Claude/AI agents
   - Process monitoring
   - Log aggregation ready

## Deployment Methods

### Method 1: Docker Compose (Recommended for complex apps)
```yaml
version: '3.8'
services:
  web:
    image: node:20-alpine
    command: npm start
    ports:
      - "3000:3000"
    environment:
      - NODE_ENV=production
      - DB_HOST=db
    depends_on:
      - db
  db:
    image: postgres:15
    environment:
      - POSTGRES_DB=myapp
      - POSTGRES_PASSWORD=secure_password
    volumes:
      - db_data:/var/lib/postgresql/data
volumes:
  db_data:
```

### Method 2: Single Container
```
docker run -d \
  -p 3000:3000 \
  -e NODE_ENV=production \
  --name myapp \
  node:20-alpine \
  npm start
```

### Method 3: Direct Application (Node/Python)
```bash
cd /app
git clone <repo>
npm install && npm start
# or
python3 -m pip install -r requirements.txt
python3 app.py
```

## Examples

### Deploy Node.js Web App
```
User: Deploy my Node.js app from https://github.com/user/blog-app
       Create PostgreSQL database, expose on port 3000

Claude action: 
1. SSH to server
2. Clone repo: git clone https://github.com/user/blog-app /app/blog
3. Create database: createdb blog_app
4. Install deps: cd /app/blog && npm install
5. Start with PM2 or systemd
6. Configure nginx reverse proxy
7. Return: App running at http://46.224.76.241:3000
```

### Monitor Server Health
```
User: Show me server status

Claude action:
1. SSH to server
2. Check: df -h (disk), free -h (memory), uptime, docker ps
3. Show: Running containers, system load, network stats
4. Return: Formatted health report with any warnings
```

### Manage Docker Services
```
User: Restart the web service

Claude action:
1. SSH to server
2. Run: docker restart web_container_name
3. Verify: docker ps and health check
4. Return: Service status confirmation
```

## MCP Server Setup

The MCP server enables:
- **Code execution** on the server from Claude
- **Real-time interaction** with running processes
- **File management** (read/write/delete)
- **Container control** (start/stop/logs)
- **Database queries** directly from Claude

When provisioned, you can ask Claude:
```
"Query the PostgreSQL database for all users"
"Read the app log file"
"Deploy a new version of the code"
"Check if port 3000 is responding"
```

## Security Best Practices

1. **SSH Keys**
   - Use Ed25519 keys (not RSA)
   - Store private key securely (~/.ssh/ with 600 permissions)
   - Never commit private keys to version control

2. **Firewall**
   - SSH (22) - open only for trusted IPs
   - HTTP (80) - open for public
   - HTTPS (443) - open for public
   - App ports - open only as needed
   - Databases - never expose to public

3. **Secrets Management**
   - Use environment variables for secrets
   - Store in `.env` files (not in git)
   - Use Docker secrets for production
   - Rotate credentials regularly

4. **Updates**
   - Keep system packages updated
   - Update container images regularly
   - Monitor security advisories
   - Use automatic security updates

## Troubleshooting

### SSH Connection Fails
```
Error: "Permission denied (publickey)"
Solution:
1. Verify private key path is correct
2. Check permissions: chmod 600 ~/.ssh/id_ed25519
3. Verify public key is in server's ~/.ssh/authorized_keys
4. Ask Claude: "Debug my SSH connection"
```

### Docker Port Already in Use
```
Error: "bind: address already in use"
Solution:
- Use different port: -p 3001:3000
- Or stop existing container: docker stop container_name
- Ask Claude: "Check what's using port 3000"
```

### Database Connection Error
```
Error: "could not connect to server: Connection refused"
Solution:
- Verify PostgreSQL is running: docker ps
- Check credentials and hostname
- Ask Claude: "Debug database connection"
```

### Disk Space Issues
```
Solution:
- Clean Docker images: docker image prune
- Check logs: docker logs container_name
- Ask Claude: "Free up disk space on server"
```

## Integration with Claude

Once set up, interact naturally:

```
Claude, I want to deploy a React app with a Node.js backend
The frontend is in /frontend and backend in /backend
Backend uses PostgreSQL, frontend needs to talk to backend on :3001
Both should run in Docker

→ Claude automatically:
  1. Creates Dockerfile for each
  2. Sets up docker-compose.yml
  3. Creates PostgreSQL database
  4. Deploys both containers
  5. Sets up reverse proxy
  6. Returns: Frontend at http://46.224.76.241, API at :3001
```

## What's Included

- **SKILL.md** - This comprehensive guide
- **provisioning-script.sh** - One-command full server setup
- **deployment-templates/** - Docker Compose templates for common apps
- **monitoring-script.sh** - Health check and monitoring
- **backup-script.sh** - Automated backup utilities
- **mcp-server-setup.sh** - Remote AI control integration

## Next Steps

1. **Tell Claude your server details:**
   ```
   My Hetzner server:
   - IP: 46.224.76.241
   - User: root
   - SSH Key: ~/.ssh/id_ed25519 (after setup)
   ```

2. **Ask Claude to provision:**
   ```
   Provision my server with full development stack
   ```

3. **Deploy your first app:**
   ```
   Deploy a simple Node.js "Hello World" app on port 3000
   ```

4. **Start automation:**
   ```
   Set up continuous deployment from GitHub
   Deploy updates automatically on push to main branch
   ```

## Advanced Usage

### CI/CD Pipeline
```
GitHub → Webhook → Server → Auto-deploy
Ask Claude: "Set up auto-deployment on git push"
```

### Multi-Environment
```
User: Create staging and production environments
Claude: Sets up two separate Docker networks, databases
```

### Monitoring & Alerts
```
User: Alert me if CPU > 80% or disk > 90%
Claude: Configures monitoring with email notifications
```

### Backup & Disaster Recovery
```
User: Set up daily backups to S3
Claude: Configures automated PostgreSQL + volume backups
```

---

**Ready to start?** Tell Claude:
1. Generate my SSH key
2. Set up the server
3. Deploy my first app

Everything else is automated from there.
