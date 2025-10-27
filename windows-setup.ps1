# Windows 11 SSH Server Setup Script
# Run as Administrator: Right-click PowerShell -> Run as Administrator

Write-Host "=== Windows 11 SSH Tunnel Setup ===" -ForegroundColor Cyan
Write-Host ""

# Step 1: Install OpenSSH Server
Write-Host "[1/5] Installing OpenSSH Server..." -ForegroundColor Yellow
try {
    $result = Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0 -ErrorAction Stop
    if ($result.RestartNeeded) {
        Write-Host "  [OK] OpenSSH Server installed (restart required)" -ForegroundColor Green
    } else {
        Write-Host "  [OK] OpenSSH Server installed" -ForegroundColor Green
    }
} catch {
    Write-Host "  [WARN] OpenSSH Server may already be installed" -ForegroundColor Yellow
}

# Step 2: Start and Configure SSH Service
Write-Host "[2/5] Starting SSH Service..." -ForegroundColor Yellow
try {
    Start-Service sshd -ErrorAction Stop
    Set-Service -Name sshd -StartupType 'Automatic' -ErrorAction Stop
    Write-Host "  [OK] SSH Service started and set to auto-start" -ForegroundColor Green
} catch {
    Write-Host "  [FAIL] Failed to start SSH service: $_" -ForegroundColor Red
    exit 1
}

# Verify SSH service is running
$service = Get-Service sshd
if ($service.Status -eq 'Running') {
    Write-Host "  [OK] SSH Service is running" -ForegroundColor Green
} else {
    Write-Host "  [FAIL] SSH Service is not running" -ForegroundColor Red
    exit 1
}

# Step 3: Configure Windows Firewall
Write-Host "[3/5] Configuring Windows Firewall..." -ForegroundColor Yellow
try {
    $firewallRule = Get-NetFirewallRule -Name sshd -ErrorAction SilentlyContinue
    if (-not $firewallRule) {
        New-NetFirewallRule -Name sshd -DisplayName 'OpenSSH Server (sshd)' -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -ErrorAction Stop
        Write-Host "  [OK] Firewall rule created for port 22" -ForegroundColor Green
    } else {
        Write-Host "  [OK] Firewall rule already exists" -ForegroundColor Green
    }
} catch {
    Write-Host "  [FAIL] Failed to configure firewall: $_" -ForegroundColor Red
}

# Step 4: Get Windows Username and IP Info
Write-Host "[4/5] Gathering connection information..." -ForegroundColor Yellow
$username = $env:USERNAME
$computerName = $env:COMPUTERNAME
$fullUsername = "$computerName\$username"

Write-Host "  Your Windows Username: $username" -ForegroundColor Cyan
Write-Host "  Full Username: $fullUsername" -ForegroundColor Cyan

# Get local IP
$localIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -like "192.168.*" -or $_.IPAddress -like "10.*"} | Select-Object -First 1).IPAddress
if ($localIP) {
    Write-Host "  Local IP: $localIP" -ForegroundColor Cyan
} else {
    Write-Host "  [WARN] Could not determine local IP" -ForegroundColor Yellow
}

# Get public IP
try {
    $publicIP = Invoke-RestMethod -Uri "https://api.ipify.org?format=text" -TimeoutSec 5
    Write-Host "  Public IP: $publicIP" -ForegroundColor Cyan
} catch {
    Write-Host "  [WARN] Could not fetch public IP" -ForegroundColor Yellow
}

# Step 5: Setup SSH Directory and authorized_keys
Write-Host "[5/5] Setting up SSH directory..." -ForegroundColor Yellow
$sshDir = "$env:USERPROFILE\.ssh"
if (-not (Test-Path $sshDir)) {
    New-Item -ItemType Directory -Path $sshDir -Force | Out-Null
    Write-Host "  [OK] Created .ssh directory" -ForegroundColor Green
} else {
    Write-Host "  [OK] .ssh directory exists" -ForegroundColor Green
}

$authorizedKeys = "$sshDir\authorized_keys"
if (-not (Test-Path $authorizedKeys)) {
    New-Item -ItemType File -Path $authorizedKeys -Force | Out-Null
    Write-Host "  [OK] Created authorized_keys file" -ForegroundColor Green
} else {
    Write-Host "  [OK] authorized_keys file exists" -ForegroundColor Green
}

# Set proper permissions on authorized_keys
try {
    icacls $authorizedKeys /inheritance:r 2>&1 | Out-Null
    icacls $authorizedKeys /grant:r "${username}:F" 2>&1 | Out-Null
    Write-Host "  [OK] Set permissions on authorized_keys" -ForegroundColor Green
} catch {
    Write-Host "  [WARN] Warning: Could not set permissions: $_" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== Setup Complete! ===" -ForegroundColor Green
Write-Host ""
Write-Host "NEXT STEPS:" -ForegroundColor Cyan
Write-Host "1. Copy your EC2 public key to: $authorizedKeys" -ForegroundColor White
Write-Host "2. On EC2, run: ssh-keygen -t ed25519" -ForegroundColor White
Write-Host "3. Copy the public key from EC2: cat ~/.ssh/id_ed25519.pub" -ForegroundColor White
Write-Host "4. Paste it into the authorized_keys file above" -ForegroundColor White
Write-Host ""
Write-Host "Connection string for EC2:" -ForegroundColor Cyan
Write-Host "  Use: ssh USERNAME at YOUR_PUBLIC_IP" -ForegroundColor White
if ($publicIP) {
    Write-Host "  Your username: $username" -ForegroundColor Green
    Write-Host "  Your public IP: $publicIP" -ForegroundColor Green
}
Write-Host ""
Write-Host "To test connection from EC2:" -ForegroundColor Cyan
Write-Host "  ssh -fND 1080 USERNAME at YOUR_PUBLIC_IP" -ForegroundColor White
Write-Host ""

