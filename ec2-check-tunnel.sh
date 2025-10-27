#!/bin/bash
# Tunnel Health Check Script
# Place this in your EC2 home directory (~/check_tunnel.sh)

PROXY_PORT=1080
TUNNEL_SCRIPT="$HOME/tunnel.sh"
LOG_FILE="$HOME/tunnel_monitor.log"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Check if tunnel process is running
is_tunnel_running() {
    if pgrep -f "ssh -fND $PROXY_PORT" > /dev/null || pgrep -f "autossh.*-ND $PROXY_PORT" > /dev/null; then
        return 0
    else
        return 1
    fi
}

# Test proxy connection
test_proxy() {
    if curl --socks5 localhost:$PROXY_PORT -s https://httpbin.org/ip > /dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# Main check
if is_tunnel_running && test_proxy; then
    IP=$(curl --socks5 localhost:$PROXY_PORT -s https://httpbin.org/ip | grep -o '"origin":"[^"]*"' | cut -d'"' -f4)
    log "OK - Tunnel running, Proxy IP: $IP"
    exit 0
else
    log "FAILED - Tunnel is down or not responding. Restarting..."
    
    # Kill any stale processes
    pkill -f "ssh -fND $PROXY_PORT" 2>/dev/null
    pkill -f "autossh.*-ND $PROXY_PORT" 2>/dev/null
    sleep 2
    
    # Restart tunnel
    if [ -f "$TUNNEL_SCRIPT" ]; then
        bash "$TUNNEL_SCRIPT"
    else
        log "ERROR: tunnel.sh not found at $TUNNEL_SCRIPT"
        exit 1
    fi
    
    # Wait and test again
    sleep 5
    if test_proxy; then
        IP=$(curl --socks5 localhost:$PROXY_PORT -s https://httpbin.org/ip | grep -o '"origin":"[^"]*"' | cut -d'"' -f4)
        log "RESTORED - Tunnel restarted successfully. Proxy IP: $IP"
    else
        log "ERROR - Failed to restore tunnel"
        exit 1
    fi
fi

