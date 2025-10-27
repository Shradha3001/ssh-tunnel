# Complete Setup Guide: SSH Tunnel for EC2 Traffic

This guide walks you through the complete implementation step-by-step.

## Overview

This solution creates an SSH tunnel from your EC2 instance to your Windows 11 PC, routing all traffic through your residential IP address. This prevents websites from detecting you're on a cloud server.

**Architecture:**
```
EC2 Instance → SSH Tunnel → Windows PC → Internet (Your Home IP)
                 ↓
            SOCKS5 Proxy (localhost:1080)
```

## Prerequisites

- Windows 11 PC with internet connection
- EC2 instance (Amazon Linux or Ubuntu)
- Administrator access on Windows
- Basic knowledge of SSH and PowerShell

---

## Part 1: Windows 11 Setup

### Step 1: Install and Configure SSH Server

1. **Open PowerShell as Administrator:**
   - Right-click Start button
   - Select "Windows Terminal (Admin)" or "PowerShell (Admin)"

2. **Run setup script:**
   ```powershell
   cd C:\sshscripts
   .\windows-setup.ps1
   ```

3. **Configure SSH for key-only authentication:**
   ```powershell
   .\windows-configure-ssh.ps1
   ```

4. **Verify setup:**
   ```powershell
   .\windows-check-status.ps1
   ```

### Step 2: Note Your Connection Details

After running `windows-setup.ps1`, note:
- **Windows Username:** (shown in output)
- **Public IP:** (shown in output, or get with `Invoke-RestMethod -Uri "https://api.ipify.org?format=text"`)

### Step 3: Setup Dynamic DNS (Optional but Recommended)

If your home IP changes:

1. Sign up at https://www.noip.com (free)
2. Create hostname: `yourname.ddns.net`
3. Download and install No-IP DUC client
4. Login and select your hostname
5. Enable "Start on Windows Startup"

**Use hostname instead of IP in EC2 configuration.**

---

## Part 2: EC2 Setup

### Step 1: Upload Scripts to EC2

Copy these files to your EC2 instance:
- `ec2-setup.sh`
- `ec2-tunnel.sh`
- `ec2-check-tunnel.sh`

You can use:
- SCP: `scp *.sh ec2-user@your-ec2:/home/ec2-user/`
- AWS Systems Manager Session Manager
- Manual copy/paste via nano/vim

### Step 2: Run Initial Setup

```bash
# Make scripts executable
chmod +x ec2-setup.sh ec2-tunnel.sh ec2-check-tunnel.sh

# Run setup
./ec2-setup.sh
```

This will:
- Install dependencies (autossh, curl)
- Generate SSH key pair
- Copy tunnel scripts to home directory
- Setup crontab for auto-start

### Step 3: Copy EC2 Public Key to Windows

**On EC2**, the setup script displays your public key. Copy it:

```bash
cat ~/.ssh/id_ed25519.pub
```

**On Windows**, add it to authorized_keys:

```powershell
notepad $env:USERPROFILE\.ssh\authorized_keys
```

Paste the public key (one line starting with `ssh-ed25519`), save and close.

**Set permissions:**
```powershell
icacls $env:USERPROFILE\.ssh\authorized_keys /inheritance:r
icacls $env:USERPROFILE\.ssh\authorized_keys /grant:r "$env:USERNAME:F"
```

### Step 4: Configure Tunnel Script

Edit the tunnel script with your Windows details:

```bash
nano ~/tunnel.sh
```

Change these lines:
```bash
WINDOWS_USER="YourWindowsUsername"  # e.g., "john"
WINDOWS_HOST="yourname.ddns.net"    # Or your public IP like "123.45.67.89"
```

Save: `Ctrl+X`, `Y`, `Enter`

### Step 5: Test Connection

```bash
# Test SSH connection (should work without password)
ssh YourWindowsUser@YourWindowsIP

# Exit when connected successfully
exit
```

---

## Part 3: Start the Tunnel

### Manual Start

```bash
~/tunnel.sh
```

Check status:
```bash
# Check if process is running
ps aux | grep "ssh -fND"

# Test proxy
curl --socks5 localhost:1080 https://httpbin.org/ip
```

**Expected output:** Your home IP, NOT your EC2 IP!

### Verify Auto-Start on Reboot

The setup script added a crontab entry. Verify:

```bash
crontab -l
```

Should show:
```
@reboot /home/ec2-user/tunnel.sh >> /home/ec2-user/tunnel.log 2>&1
*/5 * * * * /home/ec2-user/check_tunnel.sh >> /home/ec2-user/tunnel_monitor.log 2>&1
```

---

## Part 4: Use Python Scripts

### Install Dependencies

```bash
pip install -r requirements.txt
```

### Test Proxy Connection

```python
from reel_downloader import get_proxied_session, verify_proxy_connection

session = get_proxied_session(use_proxy=True)
success, ip = verify_proxy_connection(session)

if success:
    print(f"✓ Proxy working! Using IP: {ip}")
else:
    print("✗ Proxy not working")
```

### Run Bulk Downloader

```bash
python reel_downloader.py
```

When prompted, enter CSV file path (e.g., `test_urls.csv`).

---

## Part 5: Monitoring and Maintenance

### Check Tunnel Status

**On EC2:**
```bash
# Check if running
ps aux | grep "ssh -fND"

# Test proxy
curl --socks5 localhost:1080 https://httpbin.org/ip

# View logs
tail -f ~/tunnel.log
tail -f ~/tunnel_monitor.log
```

**On Windows:**
```powershell
# Check SSH service
Get-Service sshd

# View recent connections
Get-EventLog -LogName Security -Newest 10 | Where-Object {$_.EventID -eq 4624}
```

### Restart Tunnel

```bash
# Kill existing tunnel
pkill -f "ssh -fND"

# Start new tunnel
~/tunnel.sh
```

### Automatic Monitoring

The health check script runs every 5 minutes via crontab. It will:
- Check if tunnel is running
- Test proxy connection
- Restart tunnel if needed
- Log all activity

View monitoring logs:
```bash
tail -f ~/tunnel_monitor.log
```

---

## Part 6: Production Checklist

### Windows PC

- [ ] SSH service set to auto-start
- [ ] Sleep mode disabled
- [ ] Firewall rule configured
- [ ] authorized_keys has correct permissions
- [ ] Dynamic DNS client running (if using)
- [ ] Windows updates scheduled

### EC2 Instance

- [ ] Tunnel script configured with correct credentials
- [ ] Crontab entries added for auto-start
- [ ] Monitoring script running
- [ ] Tunnel starts successfully
- [ ] Proxy returns home IP (verified)

### Testing

- [ ] Can SSH from EC2 to Windows (no password)
- [ ] Tunnel starts and stays running
- [ ] Proxy returns correct IP
- [ ] Python script uses proxy successfully
- [ ] Downloads work without 403 errors

---

## Troubleshooting

See `TROUBLESHOOTING.md` for detailed solutions to common issues.

**Quick checks:**
1. SSH service running on Windows?
2. Firewall allows port 22?
3. authorized_keys permissions correct?
4. Tunnel script has correct credentials?
5. Proxy responding on port 1080?

---

## Security Notes

1. **Key-only authentication:** Password auth is disabled
2. **Firewall:** Only port 22 is open (can restrict to your EC2 IP)
3. **Permissions:** authorized_keys has strict permissions
4. **Logs:** Monitor for unauthorized access attempts
5. **Updates:** Keep Windows and SSH server updated

---

## Performance Tips

1. **Batch size:** Process 5-10 videos at a time
2. **Delays:** Wait 5-15 seconds between requests
3. **Monitor bandwidth:** Check Windows upload speed
4. **Compression:** Enabled by default (-C flag), disable if slow
5. **Upgrade internet:** Residential upload speeds are often limiting factor

---

## Quick Reference

### Windows Commands
```powershell
# Setup
.\windows-setup.ps1
.\windows-configure-ssh.ps1

# Status
.\windows-check-status.ps1
Get-Service sshd

# Restart
Restart-Service sshd
```

### EC2 Commands
```bash
# Setup
./ec2-setup.sh

# Tunnel
~/tunnel.sh                    # Start
pkill -f "ssh -fND"            # Stop
ps aux | grep "ssh -fND"       # Check

# Test
curl --socks5 localhost:1080 https://httpbin.org/ip

# Logs
tail -f ~/tunnel.log
tail -f ~/tunnel_monitor.log
```

---

## Next Steps

1. Test with small batch (2-3 videos)
2. Monitor logs for issues
3. Gradually increase batch size
4. Optimize delays based on results
5. Set up alerts if needed

---

## Support

- Check logs first: `~/tunnel.log` and `~/tunnel_monitor.log`
- Review troubleshooting guide
- Verify each component individually
- Re-run setup if needed

Good luck! 🚀

