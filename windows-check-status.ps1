# Check Windows SSH Server Status
# Can be run as regular user

Write-Host "=== Windows SSH Server Status ===" -ForegroundColor Cyan
Write-Host ""

# Check SSH Service
Write-Host "SSH Service:" -ForegroundColor Yellow
$service = Get-Service sshd -ErrorAction SilentlyContinue
if ($service) {
    if ($service.Status -eq 'Running') {
        Write-Host "  [OK] Status: Running" -ForegroundColor Green
        Write-Host "  [OK] Startup Type: $($service.StartType)" -ForegroundColor Green
    } else {
        Write-Host "  [FAIL] Status: $($service.Status)" -ForegroundColor Red
    }
} else {
    Write-Host "  [FAIL] SSH Service not found" -ForegroundColor Red
}

# Check Firewall Rule
Write-Host ""
Write-Host "Firewall Rule:" -ForegroundColor Yellow
$firewallRule = Get-NetFirewallRule -Name sshd -ErrorAction SilentlyContinue
if ($firewallRule) {
    Write-Host "  [OK] Rule exists: $($firewallRule.DisplayName)" -ForegroundColor Green
    Write-Host "  [OK] Enabled: $($firewallRule.Enabled)" -ForegroundColor Green
} else {
    Write-Host "  [FAIL] Firewall rule not found" -ForegroundColor Red
}

# Check SSH Directory
Write-Host ""
Write-Host "SSH Configuration:" -ForegroundColor Yellow
$sshDir = "$env:USERPROFILE\.ssh"
$authorizedKeys = "$sshDir\authorized_keys"

if (Test-Path $sshDir) {
    Write-Host "  [OK] .ssh directory exists" -ForegroundColor Green
} else {
    Write-Host "  [FAIL] .ssh directory not found" -ForegroundColor Red
}

if (Test-Path $authorizedKeys) {
    $keyCount = (Get-Content $authorizedKeys | Where-Object {$_ -match '^ssh-'}).Count
    Write-Host "  [OK] authorized_keys exists ($keyCount keys)" -ForegroundColor Green
    
    # Check permissions
    $acl = Get-Acl $authorizedKeys
    Write-Host "  Permissions:" -ForegroundColor Cyan
    foreach ($access in $acl.Access) {
        Write-Host "    - $($access.IdentityReference): $($access.FileSystemRights)" -ForegroundColor White
    }
} else {
    Write-Host "  [WARN] authorized_keys not found" -ForegroundColor Yellow
}

# Check Network Info
Write-Host ""
Write-Host "Network Information:" -ForegroundColor Yellow
try {
    $publicIP = Invoke-RestMethod -Uri "https://api.ipify.org?format=text" -TimeoutSec 5
    Write-Host "  Public IP: $publicIP" -ForegroundColor Cyan
} catch {
    Write-Host "  [WARN] Could not fetch public IP" -ForegroundColor Yellow
}

$localIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -like "192.168.*" -or $_.IPAddress -like "10.*"} | Select-Object -First 1).IPAddress
if ($localIP) {
    Write-Host "  Local IP: $localIP" -ForegroundColor Cyan
}

Write-Host ""
Write-Host "Username: $env:USERNAME" -ForegroundColor Cyan
Write-Host ""

# Check Recent SSH Connections
Write-Host "Recent SSH Connections:" -ForegroundColor Yellow
try {
    $logonEvents = Get-EventLog -LogName Security -Newest 10 -ErrorAction SilentlyContinue | 
        Where-Object {$_.EventID -eq 4624 -and $_.Message -like "*SSH*"} | 
        Select-Object -First 5
    
    if ($logonEvents) {
        foreach ($event in $logonEvents) {
            $time = $event.TimeGenerated
            Write-Host "  [OK] $time - SSH connection detected" -ForegroundColor Green
        }
    } else {
        Write-Host "  [WARN] No recent SSH connections found" -ForegroundColor Yellow
    }
} catch {
    Write-Host "  [WARN] Could not check connection logs (requires admin)" -ForegroundColor Yellow
}

Write-Host ""

