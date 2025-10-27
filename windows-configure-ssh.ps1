# Configure SSH Server Settings
# Run as Administrator

Write-Host "=== Configuring SSH Server ===" -ForegroundColor Cyan
Write-Host ""

$sshdConfig = "C:\ProgramData\ssh\sshd_config"
$sshdConfigBackup = "$sshdConfig.backup"

# Backup original config
if (Test-Path $sshdConfig) {
    Copy-Item $sshdConfig $sshdConfigBackup -Force
    Write-Host "[OK] Backed up original config to: $sshdConfigBackup" -ForegroundColor Green
}

# Read current config
$config = Get-Content $sshdConfig -Raw

# Configure settings
$settings = @{
    'PubkeyAuthentication' = 'yes'
    'PasswordAuthentication' = 'no'
    'PermitRootLogin' = 'no'
    'ServerAliveInterval' = '60'
    'ServerAliveCountMax' = '3'
}

# Apply settings
foreach ($key in $settings.Keys) {
    $value = $settings[$key]
    $pattern = "^\s*#?\s*$key\s+.*"
    
    if ($config -match "(?m)$pattern") {
        # Replace existing setting
        $config = $config -replace "(?m)$pattern", "$key $value"
        Write-Host "[OK] Updated: $key = $value" -ForegroundColor Green
    } else {
        # Add new setting
        $config += "`n$key $value`n"
        Write-Host "[OK] Added: $key = $value" -ForegroundColor Green
    }
}

# Write updated config
Set-Content -Path $sshdConfig -Value $config -NoNewline

Write-Host ""
Write-Host "Restarting SSH service..." -ForegroundColor Yellow
Restart-Service sshd

Write-Host ""
Write-Host "=== Configuration Complete ===" -ForegroundColor Green
Write-Host "SSH server is now configured for key-only authentication" -ForegroundColor White

