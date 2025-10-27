# Fix SSH Server Installation
# Run as Administrator

Write-Host "=== Fixing SSH Server Installation ===" -ForegroundColor Cyan
Write-Host ""

# Step 1: Check current status
Write-Host "[1/4] Checking OpenSSH Server status..." -ForegroundColor Yellow
$capability = Get-WindowsCapability -Online | Where-Object {$_.Name -like '*OpenSSH.Server*'}
Write-Host "  Status: $($capability.State)" -ForegroundColor Cyan

# Step 2: Install if not installed
if ($capability.State -ne 'Installed') {
    Write-Host "[2/4] Installing OpenSSH Server..." -ForegroundColor Yellow
    $result = Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
    if ($result.RestartNeeded) {
        Write-Host "  [OK] Installed (restart may be required)" -ForegroundColor Green
    } else {
        Write-Host "  [OK] Installed successfully" -ForegroundColor Green
    }
} else {
    Write-Host "[2/4] OpenSSH Server already installed" -ForegroundColor Green
}

# Step 3: Install SSH service if missing
Write-Host "[3/4] Installing SSH service..." -ForegroundColor Yellow
try {
    # Reinstall to ensure service is created
    $service = Get-Service sshd -ErrorAction SilentlyContinue
    if (-not $service) {
        Write-Host "  [WARN] Service not found, trying to install..." -ForegroundColor Yellow
        # Use DISM to ensure SSH server is properly installed
        dism /online /Add-Capability /CapabilityName:OpenSSH.Server~~~~0.0.1.0 | Out-Null
        Start-Sleep -Seconds 3
    }
    
    # Now try to start the service
    Start-Service sshd -ErrorAction Stop
    Set-Service -Name sshd -StartupType 'Automatic' -ErrorAction Stop
    Write-Host "  [OK] SSH service started and configured" -ForegroundColor Green
} catch {
    Write-Host "  [FAIL] Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Trying alternative installation method..." -ForegroundColor Yellow
    
    # Alternative: Use DISM
    Write-Host "  Running: dism /online /Add-Capability /CapabilityName:OpenSSH.Server~~~~0.0.1.0" -ForegroundColor Cyan
    dism /online /Add-Capability /CapabilityName:OpenSSH.Server~~~~0.0.1.0
    
    Start-Sleep -Seconds 5
    
    # Try starting again
    try {
        Start-Service sshd -ErrorAction Stop
        Set-Service -Name sshd -StartupType 'Automatic' -ErrorAction Stop
        Write-Host "  [OK] SSH service started successfully" -ForegroundColor Green
    } catch {
        Write-Host "  [FAIL] Still cannot start service" -ForegroundColor Red
        Write-Host "  You may need to restart your computer" -ForegroundColor Yellow
        exit 1
    }
}

# Step 4: Verify
Write-Host "[4/4] Verifying installation..." -ForegroundColor Yellow
$service = Get-Service sshd -ErrorAction SilentlyContinue
if ($service) {
    Write-Host "  [OK] Service Name: $($service.Name)" -ForegroundColor Green
    Write-Host "  [OK] Status: $($service.Status)" -ForegroundColor Green
    Write-Host "  [OK] Start Type: $($service.StartType)" -ForegroundColor Green
} else {
    Write-Host "  [FAIL] Service still not found" -ForegroundColor Red
    Write-Host "  Try restarting your computer and run this script again" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "=== SSH Server Installation Complete! ===" -ForegroundColor Green
Write-Host ""
Write-Host "Next: Run windows-configure-ssh.ps1 to configure key-only authentication" -ForegroundColor Cyan
Write-Host ""

