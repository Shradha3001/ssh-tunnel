# Quick Start Guide

## 5-Minute Setup

### Windows PC (Run as Administrator)

```powershell
# 1. Setup SSH server
.\windows-setup.ps1

# 2. Configure SSH (key-only auth)
.\windows-configure-ssh.ps1

# 3. Check status
.\windows-check-status.ps1
```

**Copy the public key shown by `windows-setup.ps1`**

### EC2 Instance

```bash
# 1. Upload and run setup
chmod +x ec2-setup.sh
./ec2-setup.sh

# 2. Copy EC2 public key from terminal output
# (Already shown by setup script)

# 3. Go back to Windows, paste key into authorized_keys:
# notepad $env:USERPROFILE\.ssh\authorized_keys

# 4. Edit tunnel script
nano ~/tunnel.sh
# Change WINDOWS_USER and WINDOWS_HOST

# 5. Test connection
ssh YourWindowsUser@YourWindowsIP
# Should connect without password

# 6. Start tunnel
~/tunnel.sh

# 7. Test proxy
curl --socks5 localhost:1080 https://httpbin.org/ip
# Should show your home IP!
```

### Python Usage

```bash
# Install dependencies
pip install -r requirements.txt

# Run downloader
python reel_downloader.py
```

## That's It! 🎉

Your EC2 traffic now routes through your Windows PC's residential IP.

