#!/bin/bash
# SSH Tunnel Script - Auto-reconnecting
# Place this file in your EC2 home directory (~/tunnel.sh)

# Configuration - EDIT THESE VALUES
WINDOWS_USER="YourWindowsUsername"  # Change this!
WINDOWS_HOST="yourname.ddns.net"    # Or your Windows public IP

# Port for SOCKS5 proxy
PROXY_PORT=1080

# Log file
LOG_FILE="$HOME/tunnel.log"

# Function to log messages
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Function to check if tunnel is already running
is_tunnel_running() {
    if pgrep -f "ssh -fND $PROXY_PORT" > /dev/null || pgrep -f "autossh.*-ND $PROXY_PORT" > /dev/null; then
        return 0
    else
        return 1
    fi
}

# Function to kill existing tunnels
kill_existing_tunnel() {
    log "Killing existing tunnel processes..."
    pkill -f "ssh -fND $PROXY_PORT" 2>/dev/null
    pkill -f "autossh.*-ND $PROXY_PORT" 2>/dev/null
    sleep 2
}

# Function to test proxy connection
test_proxy() {
    if curl --socks5 localhost:$PROXY_PORT -s https://httpbin.org/ip > /dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# Main execution
log "=== SSH Tunnel Startup ==="

# Check if configuration is set
if [ "$WINDOWS_USER" = "YourWindowsUsername" ] || [ "$WINDOWS_HOST" = "yourname.ddns.net" ]; then
    log "ERROR: Please edit this script and set WINDOWS_USER and WINDOWS_HOST"
    exit 1
fi

# Check if autossh is installed
if ! command -v autossh &> /dev/null; then
    log "autossh not found. Installing..."
    
    # Detect OS and install
    if [ -f /etc/redhat-release ]; then
        # Amazon Linux / CentOS / RHEL
        sudo yum install -y autossh
    elif [ -f /etc/debian_version ]; then
        # Ubuntu / Debian
        sudo apt-get update && sudo apt-get install -y autossh
    else
        log "ERROR: Could not detect OS. Please install autossh manually."
        exit 1
    fi
fi

# Kill existing tunnel if running
if is_tunnel_running; then
    log "Existing tunnel found. Restarting..."
    kill_existing_tunnel
fi

# Start autossh tunnel
log "Starting SSH tunnel to $WINDOWS_USER@$WINDOWS_HOST..."

autossh -M 0 -fND $PROXY_PORT -C \
  -o ServerAliveInterval=60 \
  -o ServerAliveCountMax=3 \
  -o ExitOnForwardFailure=yes \
  -o StrictHostKeyChecking=no \
  -o LogLevel=ERROR \
  ${WINDOWS_USER}@${WINDOWS_HOST} >> "$LOG_FILE" 2>&1

# Wait a moment for tunnel to establish
sleep 3

# Test the tunnel
if is_tunnel_running; then
    log "Tunnel process started successfully"
    
    # Test proxy connection
    log "Testing proxy connection..."
    sleep 2
    
    if test_proxy; then
        IP=$(curl --socks5 localhost:$PROXY_PORT -s https://httpbin.org/ip | grep -o '"origin":"[^"]*"' | cut -d'"' -f4)
        log "✓ Tunnel is working! Proxy IP: $IP"
        log "SOCKS5 proxy available at: localhost:$PROXY_PORT"
    else
        log "⚠ Tunnel started but proxy test failed. Check logs: $LOG_FILE"
    fi
else
    log "✗ Failed to start tunnel. Check logs: $LOG_FILE"
    exit 1
fi

log "=== Tunnel Startup Complete ==="

