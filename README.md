# SSH Tunnel for EC2 Traffic Routing

This solution routes your EC2 instance traffic through your Windows 11 PC's residential IP address using an SSH tunnel with SOCKS5 proxy.

## 🚀 Quick Start

### On Windows 11 PC

1. **Run setup script (as Administrator):**
   ```powershell
   # Right-click PowerShell -> Run as Administrator
   .\windows-setup.ps1
   ```

2. **Configure SSH server (as Administrator):**
   ```powershell
   .\windows-configure-ssh.ps1
   ```

3. **Check status:**
   ```powershell
   .\windows-check-status.ps1
   ```

### On EC2 Instance

1. **Upload scripts to EC2:**
   ```bash
   # Copy these files to your EC2 instance:
   # - ec2-setup.sh
   # - ec2-tunnel.sh
   # - ec2-check-tunnel.sh
   ```

2. **Run initial setup:**
   ```bash
   chmod +x ec2-setup.sh
   ./ec2-setup.sh
   ```

3. **Configure tunnel:**
   ```bash
   nano ~/tunnel.sh
   # Edit WINDOWS_USER and WINDOWS_HOST
   ```

4. **Start tunnel:**
   ```bash
   ~/tunnel.sh
   ```

5. **Verify it's working:**
   ```bash
   curl --socks5 localhost:1080 https://httpbin.org/ip
   # Should show your home IP, not EC2 IP
   ```

## 📁 File Structure

```
sshscripts/
├── windows-setup.ps1          # Windows SSH server setup
├── windows-configure-ssh.ps1  # SSH server configuration
├── windows-check-status.ps1   # Check Windows SSH status
├── ec2-setup.sh               # EC2 initial setup
├── ec2-tunnel.sh              # SSH tunnel script (edit before use)
├── ec2-check-tunnel.sh        # Tunnel health monitoring
├── reel_downloader.py          # Python downloader with proxy
├── requirements.txt            # Python dependencies
└── README.md                  # This file
```

## 🔧 Configuration

### Windows Side

After running `windows-setup.ps1`, you need to:

1. **Get your EC2 public key:**
   ```bash
   # On EC2
   cat ~/.ssh/id_ed25519.pub
   ```

2. **Add to Windows authorized_keys:**
   ```powershell
   # On Windows
   notepad $env:USERPROFILE\.ssh\authorized_keys
   # Paste the public key from EC2
   ```

3. **Set permissions:**
   ```powershell
   icacls $env:USERPROFILE\.ssh\authorized_keys /inheritance:r
   icacls $env:USERPROFILE\.ssh\authorized_keys /grant:r "$env:USERNAME:F"
   ```

### EC2 Side

Edit `~/tunnel.sh`:
```bash
WINDOWS_USER="YourWindowsUsername"  # e.g., "john"
WINDOWS_HOST="yourname.ddns.net"    # Or your public IP
```

## 🔍 Monitoring

### Check Tunnel Status

```bash
# On EC2
ps aux | grep "ssh -fND"
curl --socks5 localhost:1080 https://httpbin.org/ip
```

### View Logs

```bash
# Tunnel logs
tail -f ~/tunnel.log

# Monitoring logs
tail -f ~/tunnel_monitor.log
```

### Check Windows Status

```powershell
# On Windows
.\windows-check-status.ps1
```

## 🐍 Python Usage

### Install Dependencies

```bash
pip install -r requirements.txt
```

### Use in Your Code

```python
from reel_downloader import get_proxied_session, verify_proxy_connection

# Create proxied session
session = get_proxied_session(use_proxy=True)

# Verify proxy
success, ip = verify_proxy_connection(session)
if success:
    print(f"Using IP: {ip}")

# Make requests through proxy
response = session.get("https://example.com")
```

### Run Bulk Downloader

```bash
python reel_downloader.py
# Enter CSV file path when prompted
```

CSV format (one URL per line):
```
https://www.instagram.com/reel/ABC123/
https://www.instagram.com/reel/XYZ789/
```

## 🔧 Troubleshooting

### Connection Refused

**Windows side:**
```powershell
# Check SSH service
Get-Service sshd

# Restart if needed
Restart-Service sshd

# Check firewall
Get-NetFirewallRule -Name sshd
```

**EC2 side:**
```bash
# Test connection
ssh YourWindowsUser@YourWindowsIP

# Check tunnel
ps aux | grep ssh
```

### Permission Denied

**Windows side:**
```powershell
# Fix authorized_keys permissions
icacls $env:USERPROFILE\.ssh\authorized_keys /inheritance:r
icacls $env:USERPROFILE\.ssh\authorized_keys /grant:r "$env:USERNAME:F"
```

### Proxy Not Working

```bash
# Restart tunnel
pkill -f "ssh -fND"
~/tunnel.sh

# Test proxy
curl --socks5 localhost:1080 https://httpbin.org/ip
```

### Tunnel Keeps Dropping

Edit `~/tunnel.sh` and increase keepalive:
```bash
-o ServerAliveInterval=30 \
-o ServerAliveCountMax=5 \
```

## 📋 Security Checklist

- ✅ SSH key-only authentication (no passwords)
- ✅ Windows firewall configured
- ✅ authorized_keys has correct permissions
- ✅ Regular monitoring enabled
- ✅ Logs checked regularly

## 🌐 Dynamic DNS Setup (Optional)

If your home IP changes:

1. Sign up at https://www.noip.com (free)
2. Create hostname (e.g., `yourname.ddns.net`)
3. Install No-IP DUC client on Windows
4. Use hostname instead of IP in `tunnel.sh`

## ⚡ Performance Tips

- Keep batch sizes small (5-10 videos at a time)
- Add delays between requests (5-15 seconds)
- Monitor bandwidth usage
- Upgrade home internet if needed

## 📝 Quick Reference

### Windows Commands
```powershell
# Start SSH service
Start-Service sshd

# Check status
Get-Service sshd

# View connections
Get-EventLog -LogName Security -Newest 10 | Where-Object {$_.EventID -eq 4624}
```

### EC2 Commands
```bash
# Start tunnel
~/tunnel.sh

# Check status
ps aux | grep "ssh -fND"

# Test proxy
curl --socks5 localhost:1080 https://httpbin.org/ip

# Restart tunnel
pkill -f "ssh -fND" && ~/tunnel.sh
```

## 📞 Support

Check logs first:
- Windows: `C:\ProgramData\ssh\logs\sshd.log`
- EC2: `~/tunnel.log` and `~/tunnel_monitor.log`

For issues, verify:
1. SSH service is running on Windows
2. Firewall allows port 22
3. authorized_keys has correct permissions
4. Tunnel script has correct credentials
5. Proxy is responding on port 1080

