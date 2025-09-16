#!/usr/bin/env bash
set -euo pipefail
set -x  # Trace each command

LOG_FILE="/var/log/user-data.log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "[INFO] Starting WireGuard EC2 instance configuration at $(date)"
trap 'error_handler $? $LINENO' ERR

error_handler() {
  local exit_code=$1
  local line_no=$2
  echo "[ERROR] Script failed with exit code $exit_code at line $line_no"
  exit $exit_code
}

log_step() {
  echo "[STEP] $1"
}

# Ensure script is run as root
if [[ "$(id -u)" -ne 0 ]]; then
  echo "[ERROR] This script must be run as root"
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

log_step "Updating OS packages"
apt-get update -y
apt-get upgrade -y

log_step "Installing core packages"
apt-get install -y \
  apt-transport-https \
  ca-certificates \
  curl \
  gnupg \
  lsb-release \
  jq \
  unzip \
  zip \
  wireguard \
  qrencode \
  wireguard-tools \
  python3-pip

log_step "Installing AWS CLI v2"
curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
unzip -o /tmp/awscliv2.zip -d /tmp
/tmp/aws/install --update
rm -rf /tmp/aws /tmp/awscliv2.zip
if command -v aws &>/dev/null; then
  echo "[INFO] AWS CLI version: $(aws --version)"
else
  echo "[ERROR] AWS CLI installation failed"
fi

# Enable IPv4 forwarding
echo "net.ipv4.ip_forward = 1" | sudo tee -a /etc/sysctl.conf

# Enable IPv6 forwarding
echo "net.ipv6.conf.all.forwarding = 1" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p

log_step "Installing CloudWatch Agent"
curl -s "https://s3.amazonaws.com/amazoncloudwatch-agent/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb" \
  -o /tmp/amazon-cloudwatch-agent.deb
dpkg -i /tmp/amazon-cloudwatch-agent.deb || apt-get install -f -y
rm -f /tmp/amazon-cloudwatch-agent.deb

# Ensure log directories exist
mkdir -p /var/log/wireguard
mkdir -p /etc/wireguard

log_step "Writing CloudWatch Agent config file"
cat << 'EOF' > /opt/amazon-cloudwatch-agent.json
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "root"
  },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/user-data.log",
            "log_group_name": "wireguard-user-data-logs",
            "log_stream_name": "{instance_id}",
            "retention_in_days": 7
          },
          {
            "file_path": "/var/log/wireguard/backup.log", 
            "log_group_name": "wireguard-backup-logs",
            "log_stream_name": "{instance_id}-container",
            "retention_in_days": 7
          }
        ]
      }
    }
  },
  "metrics": {
    "namespace": "WireGuard",
    "metrics_collected": {
      "cpu": {
        "resources": ["*"],
        "measurement": ["cpu_usage_idle","cpu_usage_user","cpu_usage_system"],
        "totalcpu": true
      },
      "mem": {
        "measurement": ["mem_used_percent"]
      },
      "disk": {
        "resources": ["/"],
        "measurement": ["disk_used_percent"]
      }
    }
  }
}
EOF

log_step "Starting CloudWatch Agent"
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config -m ec2 \
  -c file:/opt/amazon-cloudwatch-agent.json \
  -s

log_step "Preparing backup infrastructure"
mkdir -p /opt/wireguard/backups

cat << 'EOF' > /opt/wireguard/backup.sh
#!/usr/bin/env bash
set -euo pipefail

# —————————————————————————————————————————————
#        WireGuard Backup Script
# —————————————————————————————————————————————

# Log to both console and file
LOG_FILE="/var/log/wireguard/backup.log"
mkdir -p "$(dirname "$LOG_FILE")"
exec > >(tee -a "$LOG_FILE") 2>&1

TIMESTAMP="$(date '+%Y%m%d%H%M%S')"
BACKUP_DIR="/etc/wireguard/backup"
WG_CONF="/etc/wireguard/wg0.conf"
BACKUP_FILE="$${BACKUP_DIR}/$${TIMESTAMP}.wg0.conf"
ZIP_FILE="$BACKUP_FILE.zip"

# ** Replace with your actual S3 bucket **
S3_BUCKET="${s3_backup_bucket}"
S3_PATH="wiregaurd/$${TIMESTAMP}.wg0.conf.zip"

echo "[INFO] === Starting backup: $(date) ==="

# Ensure backup dir exists
mkdir -p "$BACKUP_DIR"

# If a backup already exists for this timestamp, remove it
if [[ -f "$BACKUP_FILE" ]]; then
  echo "[INFO] Found existing backup $BACKUP_FILE – deleting old files"
  rm -f "$BACKUP_FILE" "$ZIP_FILE"
fi

# Copy live config to stamped backup
echo "[STEP] Copying $WG_CONF → $BACKUP_FILE"
cp "$WG_CONF" "$BACKUP_FILE"

# Zip it up
echo "[STEP] Creating archive $ZIP_FILE"
zip -j "$ZIP_FILE" "$BACKUP_FILE"

# Push to S3
echo "[STEP] Uploading $ZIP_FILE → s3://$S3_BUCKET/$S3_PATH"
aws s3 cp "$ZIP_FILE" "s3://$S3_BUCKET/$S3_PATH"

echo "[INFO] Backup complete at $(date)"
EOF

# make it executable
chmod +x /opt/wireguard/backup.sh

log_step "Setting up cron job for backups"

cat > /etc/wireguard/wg0.conf <<- EOF
[Interface]
Address = ${wg_server_address}
PrivateKey = ${wg_server_private_key}
ListenPort = ${wg_server_port}
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE
## Clients Information
EOF

systemctl enable wg-quick@wg0
systemctl start wg-quick@wg0
# systemctl status wg-quick@wg0  --> Service status
# journalctl -xeu wg-quick@wg0 --> Logs
# wg show  --> Interface status
# ip addr show wg0 --> Interface status
# wg-quick up wg0  --> Bring up the interface
# wg-quick down wg0  --> Bring down the interface
# systemctl restart wg-quick@wg0  --> Restart the service
echo "[INFO] WireGuard EC2 instance configuration completed at $(date)"
