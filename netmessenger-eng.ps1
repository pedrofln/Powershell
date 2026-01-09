# ------------------------------------------------------------
# NetMessenger - PowerShell Version (English)
# Author: Pedro Lima
# Version: 1.0 
# Release Date: 01/09/2026
# ------------------------------------------------------------

Clear-Host
$ErrorActionPreference = "SilentlyContinue"
$ThrottleLimit = 30 # Number of concurrent messages

# --- 1. User Input ---
Write-Host "--- NetMessenger Service v2.2 (Turbo) ---" -ForegroundColor Cyan
$strMessage = Read-Host "Type the message to be sent to network computer(s)"

if ([string]::IsNullOrWhiteSpace($strMessage)) {
    Write-Warning "Operation canceled by the user (empty message)."
    exit
}

Write-Host "`nChoose the target scope:"
Write-Host " -> Type * for all domain computers"
Write-Host " -> Type a path to a file (e.g., c:\list.txt)"
Write-Host " -> Or type a single computer name"
$strTarget = Read-Host "Scope"

if ([string]::IsNullOrWhiteSpace($strTarget)) {
    Write-Warning "Operation canceled by the user."
    exit
}

# Array to store target computers
$computerList = @()

# --- 2. Scope Logic ---

# Scenario A: Whole Domain (*)
if ($strTarget -eq "*") {
    try {
        Write-Host "Querying Active Directory..." -ForegroundColor Yellow
        $searcher = [adsisearcher]"(objectClass=computer)"
        # Filter out disabled computers
        $searcher.Filter = "(&(objectClass=computer)(!userAccountControl:1.2.840.113556.1.4.803:=2))"
        $searcher.PageSize = 1000
        $results = $searcher.FindAll()
        
        foreach ($result in $results) {
            $computerList += $result.Properties["name"][0]
        }
        
        if ($computerList.Count -eq 0) {
            Write-Warning "No computers found or AD permission error."
            exit
        }
    }
    catch {
        Write-Error "Error querying the domain. Please check your privileges."
        exit
    }
}
# Scenario B: Text File or Test-Path
elseif ($strTarget -match ":" -or (Test-Path $strTarget -PathType Leaf)) {
    if (Test-Path $strTarget) {
        $computerList = Get-Content $strTarget
    } else {
        Write-Error "File not found: $strTarget"
        exit
    }
}
# Scenario C: Single Computer
else {
    $computerList += $strTarget
} 
# <--- SYNTAX FIX: Closing brace ensured here

# --- 3. Parallel Execution Setup (Runspaces) ---

$total = $computerList.Count
Write-Host "`nPreparing to send to $total computers with $ThrottleLimit threads..." -ForegroundColor Cyan

# Define the script block to run in each separate thread
$ScriptBlock = {
    param($ComputerName, $Message)
    
    # Improvement v2.2: Pass arguments as an Array to avoid quoting issues
    $argsList = "*", "/server:$ComputerName", $Message
    
    # Run MSG.EXE via Start-Process (Hidden)
    $proc = Start-Process -FilePath "msg.exe" -ArgumentList $argsList -PassThru -Wait -WindowStyle Hidden
    
    # Return custom object with results
    return [PSCustomObject]@{
        Computer = $ComputerName
        Success  = ($proc.ExitCode -eq 0)
    }
}

# Create the Runspace Pool
$RunspacePool = [runspacefactory]::CreateRunspacePool(1, $ThrottleLimit)
$RunspacePool.Open()

$Jobs = @()

# --- 4. Dispatch Jobs ---
foreach ($comp in $computerList) {
    if (-not [string]::IsNullOrWhiteSpace($comp)) {
        $Job = [powershell]::Create().AddScript($ScriptBlock).AddArgument($comp).AddArgument($strMessage)
        $Job.RunspacePool = $RunspacePool
        
        $Jobs += [PSCustomObject]@{
            Computer = $comp
            Pipe     = $Job
            Result   = $Job.BeginInvoke()
        }
    }
}

# --- 5. Monitor and Collect Results ---
$sent = 0
$notSent = 0
$failedHosts = @()

# Loop while jobs are running
while (($Jobs | Where-Object { $_.Result.IsCompleted -eq $false }).Count -gt 0) {
    $completedCount = ($Jobs | Where-Object { $_.Result.IsCompleted -eq $true }).Count
    if ($total -gt 0) { $percent = ($completedCount / $total) * 100 } else { $percent = 0 }
    
    Write-Progress -Activity "Sending Messages (Parallel Mode)" -Status "Processing..." -PercentComplete $percent -CurrentOperation "$completedCount / $total completed"
    Start-Sleep -Milliseconds 200
}
Write-Progress -Activity "Sending Messages (Parallel Mode)" -Completed

# Process final results
foreach ($Job in $Jobs) {
    try {
        $Output = $Job.Pipe.EndInvoke($Job.Result)
        $Job.Pipe.Dispose()
        
        if ($Output.Success) {
            $sent++
        } else {
            $notSent++
            $failedHosts += $Output.Computer
        }
    } catch {
        $notSent++
        $failedHosts += $Job.Computer
    }
}

$RunspacePool.Close()
$RunspacePool.Dispose()

# --- 6. Final Report ---
Write-Host "`n--------------------------------------------------"
if ($notSent -gt 0) {
    Write-Host "Result: $sent messages successfully sent." -ForegroundColor Green
    Write-Host "Alert: $notSent computers failed (Offline or Access Denied)." -ForegroundColor Red
    
    if ($failedHosts.Count -lt 10) {
        Write-Host "Failed Hosts: $($failedHosts -join ', ')" -ForegroundColor DarkGray
    } else {
        Write-Host "(Check logs for full list of $notSent failures)" -ForegroundColor DarkGray
    }
} else {
    Write-Host "Total Success: $sent messages sent to all targets!" -ForegroundColor Green
}
Write-Host "--------------------------------------------------"