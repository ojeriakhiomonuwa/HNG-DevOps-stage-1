#!/bin/sh
# deploy.sh — HNG DevOps Stage 1 Task
# Automates deployment of a Dockerized app to a remote Linux server

set -eu  # exit on error and undefined variables
LOGFILE="deploy_$(date +%Y%m%d_%H%M%S).log"

log() {
  ts=$(date '+%Y-%m-%d %H:%M:%S')
  echo "[$ts] $*" | tee -a "$LOGFILE"
}

err_exit() {
  log "ERROR: $*"
  exit 1
}

trap 'log "Script finished with status $?."' EXIT

# Step 1: Collect Parameters
echo "Enter your Git repository URL:"
read GIT_URL
echo "Enter your Personal Access Token (PAT):"
read PAT
echo "Enter branch name (default: main):"
read BRANCH
BRANCH=${BRANCH:-main}
echo "Enter remote server SSH username:"
read SSH_USER
echo "Enter remote server IP address:"
read SERVER_IP
echo "Enter SSH key path (absolute path):"
read SSH_KEY
echo "Enter application internal container port:"
read APP_PORT

# Step 2: Clone the repository
if [ -d repo ]; then
  log "Repository exists, pulling latest changes..."
  git -C repo fetch --all
  git -C repo reset --hard origin/$BRANCH
else
  log "Cloning repository..."
  git clone -b "$BRANCH" "https://${PAT}@${GIT_URL#https://}" repo || err_exit "Failed to clone repo"
fi
unset PAT  # remove PAT for security

# Step 3: Validate Dockerfile or docker-compose.yml
cd repo || err_exit "Could not enter repo directory"
if [ -f Dockerfile ] || [ -f docker-compose.yml ]; then
  log "Docker configuration found"
else
  err_exit "No Dockerfile or docker-compose.yml found"
fi
cd ..

# Step 4: Check SSH connection
log "Testing SSH connection..."
ssh -i "$SSH_KEY" -o BatchMode=yes -o ConnectTimeout=10 "$SSH_USER@$SERVER_IP" "echo Connected" || err_exit "SSH connection failed"

# Step 5: Transfer files to remote server
log "Transferring project files..."
rsync -az -e "ssh -i $SSH_KEY" repo/ "$SSH_USER@$SERVER_IP:/home/$SSH_USER/repo/"

# Step 6: Prepare remote environment & deploy
log "Setting up and deploying remotely..."
ssh -i "$SSH_KEY" "$SSH_USER@$SERVER_IP" "bash -s" <<EOF
set -eu
sudo apt-get update -y
sudo apt-get install -y docker.io docker-compose nginx

cd /home/$SSH_USER/repo
if [ -f docker-compose.yml ]; then
  sudo docker compose down || true
  sudo docker compose up -d --build
else
  sudo docker build -t myapp .
  sudo docker rm -f myapp || true
  sudo docker run -d --name myapp -p $APP_PORT:$APP_PORT myapp
fi

sudo bash -c 'cat > /etc/nginx/sites-available/myapp <<NGINX
server {
  listen 80;
  server_name _;
  location / {
    proxy_pass http://127.0.0.1:$APP_PORT;
    proxy_set_header Host \$host;
    proxy_set_header X-Real-IP \$remote_addr;
  }
}
NGINX'

sudo ln -sf /etc/nginx/sites-available/myapp /etc/nginx/sites-enabled/myapp
sudo nginx -t && sudo systemctl reload nginx
EOF

# Step 7: Validate Deployment
log "Validating deployment..."
if curl -s "http://$SERVER_IP" >/dev/null; then
  log "Deployment successful! Application is reachable."
else
  err_exit "Deployment failed or app not reachable."
fi
