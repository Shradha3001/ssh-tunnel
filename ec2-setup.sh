#!/bin/bash
# EC2 Initial Setup Script
# Run this once on your EC2 instance to set up SSH tunnel

set -e

echo "=== EC2 SSH Tunnel Setup ==="
echo ""

# Check if running on EC2
if [ ! -f /sys/hypervisor/uuid ] && [ ! -f /sys/devices/virtual/dmi/id/product_uuid ]; then
    echo "⚠ Warning: This doesn't appear to be an EC2 instance"
    read -p "Continue anyway? (y/n): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Install dependencies
echo "[1/4] Installing dependencies..."
if command -v yum &> /dev/null; then
    sudo yum update -y
    sudo yum install -y autossh curl
elif command -v apt-get &> /dev/null; then
    sudo apt-get update
    sudo apt-get install -y autossh curl
else
    echo "✗ Could not detect package manager"
    exit 1
fi

echo "✓ Dependencies installed"
echo ""

# Generate SSH key if it doesn't exist
echo "[2/4] Checking SSH keys..."
if [ ! -f ~/.ssh/id_ed25519 ]; then
    echo "Generating new SSH key pair..."
    ssh-keygen -t ed25519 -C "ec2-to-windows-tunnel" -f ~/.ssh/id_ed25519 -N ""
    echo "✓ SSH key generated"
else
    echo "✓ SSH key already exists"
fi

echo ""
echo "Your public key (copy this to Windows authorized_keys):"
echo "---"
cat ~/.ssh/id_ed25519.pub
echo "---"
echo ""

# Copy tunnel script
echo "[3/4] Setting up tunnel script..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -f "$SCRIPT_DIR/ec2-tunnel.sh" ]; then
    cp "$SCRIPT_DIR/ec2-tunnel.sh" ~/tunnel.sh
    chmod +x ~/tunnel.sh
    echo "✓ Tunnel script copied to ~/tunnel.sh"
    echo ""
    echo "⚠ IMPORTANT: Edit ~/tunnel.sh and set:"
    echo "  - WINDOWS_USER (your Windows username)"
    echo "  - WINDOWS_HOST (your Windows public IP or DDNS hostname)"
else
    echo "⚠ tunnel.sh not found in script directory"
fi

# Copy check script
if [ -f "$SCRIPT_DIR/ec2-check-tunnel.sh" ]; then
    cp "$SCRIPT_DIR/ec2-check-tunnel.sh" ~/check_tunnel.sh
    chmod +x ~/check_tunnel.sh
    echo "✓ Health check script copied to ~/check_tunnel.sh"
fi

echo ""

# Setup crontab
echo "[4/4] Setting up auto-start on reboot..."
if crontab -l 2>/dev/null | grep -q "tunnel.sh"; then
    echo "✓ Crontab entry already exists"
else
    (crontab -l 2>/dev/null; echo "@reboot $HOME/tunnel.sh >> $HOME/tunnel.log 2>&1") | crontab -
    echo "✓ Added tunnel.sh to crontab"
fi

# Add monitoring cron job (every 5 minutes)
if crontab -l 2>/dev/null | grep -q "check_tunnel.sh"; then
    echo "✓ Monitoring cron job already exists"
else
    (crontab -l 2>/dev/null; echo "*/5 * * * * $HOME/check_tunnel.sh >> $HOME/tunnel_monitor.log 2>&1") | crontab -
    echo "✓ Added monitoring cron job (runs every 5 minutes)"
fi

echo ""
echo "=== Setup Complete! ==="
echo ""
echo "NEXT STEPS:"
echo "1. Copy the public key above to Windows ~/.ssh/authorized_keys"
echo "2. Edit ~/tunnel.sh with your Windows details"
echo "3. Test connection: ssh YourWindowsUser@YourWindowsIP"
echo "4. Start tunnel: ~/tunnel.sh"
echo "5. Test proxy: curl --socks5 localhost:1080 https://httpbin.org/ip"
echo ""

