#!/usr/bin/env bash
# Run ON Oracle ARM: cat /opt/oracle-tools/scripts/post-provision.sh | ssh ubuntu@IP bash
set -euo pipefail
echo "=== Oracle ARM post-provision hardening ==="

apt-get update -qq
apt-get upgrade -y -qq
apt-get install -y -qq ufw fail2ban jq curl rsync unattended-upgrades

# firewall baseline
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

# SSH hardening
sed -i.bak 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i.bak 's/^#\?PermitRootLogin.*/PermitRootLogin prohibit-password/' /etc/ssh/sshd_config
systemctl restart sshd

# swap (12GB RAM no swap default)
fallocate -l 4G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab

# timezone + hostname
timedatectl set-timezone Asia/Jakarta
hostnamectl set-hostname oracle-arm-1

# unattended security upgrade
echo ' unattended-upgrades unattended-upgrades/enable_auto_updates boolean true' | debconf-set-selections
dpkg-reconfigure -f noninteractive unattended-upgrades

cat <<'INFO'

=== HARDENING DONE ===
NEXT manual steps:
  curl -fsSL https://tailscale.com/install.sh | sh
  sudo tailscale up --ssh
  sudo tailscale status   # catat 100.x.x.x
INFO
