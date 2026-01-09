# ------------------------------------------------------------
# Enable Remote MSG - PowerShell Version (English)
# Based on original VBScript by Pedro Lima
# Enables 'AllowRemoteRPC' for Terminal Services
# ------------------------------------------------------------

# 1. Administrator Privileges Check
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Warning "This script must be run as Administrator to modify the Registry."
    exit
}

# 2. Registry Variables Definition
$regPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server"
$regName = "AllowRemoteRPC"
$regValue = 1

try {
    # Check if path exists (extra safety)
    if (-not (Test-Path $regPath)) {
        New-Item -Path $regPath -Force | Out-Null
    }

    # 3. Apply the change (Equivalent to VBS RegWrite)
    Set-ItemProperty -Path $regPath -Name $regName -Value $regValue -Type DWord -ErrorAction Stop

    Write-Host "Success: The key '$regName' has been set to '$regValue'." -ForegroundColor Green
    Write-Host "The computer is now configured to receive messages via MSG command." -ForegroundColor Cyan

} catch {
    Write-Error "Failed to modify the registry. Error: $($_.Exception.Message)"
}