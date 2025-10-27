# Next Steps After Running Setup

## ✅ Current Status

Based on the check, here's what we found:
- **Username:** sarve
- **Public IP:** 202.149.199.10
- **Local IP:** 10.0.0.226
- **SSH Service:** Not installed yet (requires admin)

## 🔧 Step 1: Run Setup as Administrator

You have 3 options:

### Option A: Double-click the batch file
1. Double-click `RUN_SETUP.bat` in this folder
2. Click "Yes" when prompted for admin privileges
3. The setup script will run automatically

### Option B: Use PowerShell (Admin)
1. Right-click Start button
2. Select "Windows Terminal (Admin)" or "PowerShell (Admin)"
3. Run:
   ```powershell
   cd C:\sshscripts
   .\windows-setup.ps1
   ```

### Option C: Run configure script
If SSH is already installed but not configured:
```powershell
.\windows-configure-ssh.ps1
```

## 📋 Step 2: After Setup Completes

The setup script will:
1. Install OpenSSH Server
2. Start SSH service
3. Configure firewall
4. Create `.ssh` directory
5. Show your connection details

**Save these details:**
- Your Windows username: `sarve`
- Your public IP: `202.149.199.10`

## 🔑 Step 3: Generate SSH Key on EC2

On your EC2 instance, run:
```bash
ssh-keygen -t ed25519 -C "ec2-to-windows-tunnel"
# Press Enter twice (no passphrase)
cat ~/.ssh/id_ed25519.pub
```

**Copy the entire output** (starts with `ssh-ed25519`)

## 📝 Step 4: Add EC2 Key to Windows

On Windows, run:
```powershell
notepad $env:USERPROFILE\.ssh\authorized_keys
```

Paste the EC2 public key, save and close.

Then set permissions:
```powershell
icacls $env:USERPROFILE\.ssh\authorized_keys /inheritance:r
icacls $env:USERPROFILE\.ssh\authorized_keys /grant:r "$env:USERNAME:F"
```

## 🧪 Step 5: Test Connection from EC2

On EC2, test the connection:
```bash
ssh sarve@202.149.199.10
```

Should connect without password!

## 🚀 Step 6: Start Tunnel on EC2

On EC2, edit the tunnel script:
```bash
nano ~/tunnel.sh
```

Change:
- `WINDOWS_USER="sarve"`
- `WINDOWS_HOST="202.149.199.10"` (or your DDNS hostname)

Then start tunnel:
```bash
~/tunnel.sh
```

Test proxy:
```bash
curl --socks5 localhost:1080 https://httpbin.org/ip
```

Should show your home IP: `202.149.199.10`

## ✅ Step 7: Use in Python

```bash
pip install -r requirements.txt
python reel_downloader.py
```

## 📊 Check Status Anytime

On Windows:
```powershell
.\windows-check-status.ps1
```

On EC2:
```bash
ps aux | grep "ssh -fND"
curl --socks5 localhost:1080 https://httpbin.org/ip
```

---

**Need help?** Check `TROUBLESHOOTING.md` for common issues.

