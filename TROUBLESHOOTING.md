# Troubleshooting Guide

## Common Issues and Solutions

### ❌ Connection Refused from EC2

**Symptoms:** `ssh: connect to host XXX.XXX.XXX.XXX port 22: Connection refused`

**Solutions:**

1. **Check SSH service on Windows:**
   ```powershell
   Get-Service sshd
   # If not running:
   Start-Service sshd
   ```

2. **Check Windows Firewall:**
   ```powershell
   Get-NetFirewallRule -Name sshd
   # If missing, run windows-setup.ps1 again
   ```

3. **Check if port 22 is accessible:**
   ```powershell
   Test-NetConnection -ComputerName YOUR_PUBLIC_IP -Port 22
   ```

4. **Check router port forwarding (if behind NAT):**
   - Ensure port 22 is forwarded to your Windows PC
   - Check Windows local IP: `ipconfig`

5. **Restart SSH service:**
   ```powershell
   Restart-Service sshd
   ```

---

### ❌ Permission Denied (publickey)

**Symptoms:** `Permission denied (publickey)` when connecting from EC2

**Solutions:**

1. **Verify authorized_keys exists:**
   ```powershell
   Test-Path $env:USERPROFILE\.ssh\authorized_keys
   ```

2. **Check permissions:**
   ```powershell
   icacls $env:USERPROFILE\.ssh\authorized_keys
   ```
   Should show ONLY your username with Full Control.

3. **Fix permissions:**
   ```powershell
   icacls $env:USERPROFILE\.ssh\authorized_keys /inheritance:r
   icacls $env:USERPROFILE\.ssh\authorized_keys /grant:r "$env:USERNAME:F"
   ```

4. **Verify public key is correct:**
   ```powershell
   # On Windows, check:
   Get-Content $env:USERPROFILE\.ssh\authorized_keys
   
   # On EC2, verify it matches:
   cat ~/.ssh/id_ed25519.pub
   ```

5. **Check SSH config:**
   ```powershell
   # On Windows (Admin):
   Get-Content C:\ProgramData\ssh\sshd_config | Select-String "PubkeyAuthentication"
   # Should show: PubkeyAuthentication yes
   ```

---

### ❌ Proxy Not Working in Python

**Symptoms:** `ProxyError` or connection fails when using proxy

**Solutions:**

1. **Verify tunnel is running on EC2:**
   ```bash
   ps aux | grep "ssh -fND"
   # Should show running process
   ```

2. **Test proxy manually:**
   ```bash
   curl --socks5 localhost:1080 https://httpbin.org/ip
   # Should return your home IP
   ```

3. **Check if port 1080 is correct:**
   ```bash
   netstat -tlnp | grep 1080
   # Should show LISTEN on 127.0.0.1:1080
   ```

4. **Verify Python dependencies:**
   ```bash
   pip list | grep -i socks
   # Should show PySocks
   
   # If missing:
   pip install requests[socks]
   ```

5. **Restart tunnel:**
   ```bash
   pkill -f "ssh -fND"
   ~/tunnel.sh
   ```

---

### ❌ Tunnel Keeps Dropping

**Symptoms:** Tunnel works for a while then stops responding

**Solutions:**

1. **Increase keepalive intervals:**
   Edit `~/tunnel.sh`:
   ```bash
   -o ServerAliveInterval=30 \
   -o ServerAliveCountMax=5 \
   ```

2. **Check router settings:**
   - Disable "Port Forwarding Timeout"
   - Set to "Always Allow" SSH connections
   - Check if router has idle timeout

3. **Use autossh (already included):**
   ```bash
   # tunnel.sh already uses autossh
   # Make sure it's installed:
   which autossh
   ```

4. **Check connection logs:**
   ```bash
   tail -f ~/tunnel.log
   ```

5. **Monitor tunnel health:**
   ```bash
   # Check monitoring is running:
   crontab -l | grep check_tunnel
   
   # View monitoring logs:
   tail -f ~/tunnel_monitor.log
   ```

---

### ❌ Slow Downloads

**Symptoms:** Downloads are very slow through tunnel

**Solutions:**

1. **Check home upload speed:**
   - Test on speedtest.net or fast.com
   - Tunnel speed is limited by upload, not download

2. **Check Windows PC isn't throttling:**
   ```powershell
   # Check bandwidth usage in Task Manager
   # Ctrl+Shift+Esc -> Performance -> Ethernet/Wi-Fi
   ```

3. **Reduce batch size:**
   - Process fewer videos at a time (5-10 max)
   - Increase delays between requests

4. **Upgrade home internet:**
   - Residential upload speeds are often much lower than download
   - Consider upgrading plan if needed

5. **Disable compression (try it):**
   Edit `~/tunnel.sh`, remove `-C` flag:
   ```bash
   autossh -M 0 -fND $PROXY_PORT \
     # Remove: -C \
   ```

---

### ❌ "Connection timed out" Errors

**Symptoms:** Timeouts when connecting to websites through proxy

**Solutions:**

1. **Check Windows PC is not sleeping:**
   ```powershell
   # Disable sleep:
   # Settings -> System -> Power -> Screen and sleep
   # Set "Put my device to sleep" to Never
   ```

2. **Check tunnel is still active:**
   ```bash
   ps aux | grep ssh
   ```

3. **Increase timeout in Python:**
   ```python
   session.get(url, timeout=60)  # Increase from default 30
   ```

4. **Check DNS resolution:**
   ```bash
   curl --socks5 localhost:1080 https://google.com
   ```

---

### ❌ Can't Find Public IP

**Symptoms:** Don't know your Windows PC's public IP

**Solutions:**

1. **Use PowerShell:**
   ```powershell
   Invoke-RestMethod -Uri "https://api.ipify.org?format=text"
   ```

2. **Use website:**
   - Visit https://whatismyipaddress.com
   - Or https://ifconfig.me

3. **Use Dynamic DNS:**
   - If IP changes frequently, use No-IP (free)
   - See Part 2 of main guide

---

### ❌ Tunnel Script Not Found

**Symptoms:** `~/tunnel.sh: No such file or directory`

**Solutions:**

1. **Check file exists:**
   ```bash
   ls -la ~/tunnel.sh
   ```

2. **Re-run setup:**
   ```bash
   ./ec2-setup.sh
   ```

3. **Create manually:**
   ```bash
   nano ~/tunnel.sh
   # Copy content from ec2-tunnel.sh file
   chmod +x ~/tunnel.sh
   ```

---

### ❌ Crontab Not Working

**Symptoms:** Tunnel doesn't start on reboot

**Solutions:**

1. **Check crontab entry:**
   ```bash
   crontab -l
   # Should show: @reboot ~/tunnel.sh
   ```

2. **Verify script is executable:**
   ```bash
   ls -la ~/tunnel.sh
   # Should show: -rwxr-xr-x
   ```

3. **Test script manually:**
   ```bash
   ~/tunnel.sh
   ```

4. **Check cron logs:**
   ```bash
   # On Amazon Linux:
   sudo tail -f /var/log/cron
   
   # On Ubuntu:
   grep CRON /var/log/syslog
   ```

5. **Use full path in crontab:**
   ```bash
   crontab -e
   # Change to:
   @reboot /home/ec2-user/tunnel.sh >> /home/ec2-user/tunnel.log 2>&1
   ```

---

## Still Having Issues?

1. **Check all logs:**
   - Windows: `C:\ProgramData\ssh\logs\sshd.log`
   - EC2: `~/tunnel.log` and `~/tunnel_monitor.log`

2. **Verify each step:**
   - SSH service running on Windows?
   - Firewall allows port 22?
   - authorized_keys has correct permissions?
   - Tunnel script has correct credentials?
   - Proxy responding on port 1080?

3. **Test components individually:**
   ```bash
   # Test 1: Can connect to Windows?
   ssh YourWindowsUser@YourWindowsIP
   
   # Test 2: Can create tunnel?
   ssh -fND 1080 YourWindowsUser@YourWindowsIP
   
   # Test 3: Can use proxy?
   curl --socks5 localhost:1080 https://httpbin.org/ip
   ```

4. **Re-run setup:**
   ```powershell
   # Windows:
   .\windows-setup.ps1
   ```
   ```bash
   # EC2:
   ./ec2-setup.sh
   ```

