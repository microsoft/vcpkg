# Shared helpers for the create-vm host scripts. Dot-source; do not run directly.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

function Write-Step([string]$Message) { Write-Host "==> $Message" -ForegroundColor Cyan }

function Write-Note([string]$Message) { Write-Host "    $Message" }

function Assert-Elevated {
    $principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Run this script elevated (Run as administrator).'
    }
}

function Wait-VcpkgVmReady {
    # Waits until PowerShell Direct accepts the credential. With -After, also waits for a boot later than that guest time.
    # The guest rejects the credential until its first boot finishes, so a rejection stops the wait only with
    # -CheckPassword, for a VM that is past its first boot.
    param(
        [string]$Name,
        [pscredential]$Credential,
        [datetime]$After = [datetime]::MinValue,
        [int]$TimeoutMinutes = 30,
        [switch]$CheckPassword
    )
    $deadline = (Get-Date).AddMinutes($TimeoutMinutes)
    $lastError = 'none'
    Write-Note "Waiting for PowerShell Direct on VM '$Name'..."
    while ((Get-Date) -lt $deadline) {
        # Errors go to a variable, not the error stream: the transcript would show each expected retry as an error.
        $bootTime = Invoke-Command -VMName $Name -Credential $Credential -ErrorAction SilentlyContinue -ErrorVariable failure -ScriptBlock {
            (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
        }
        if ($bootTime -and $bootTime -gt $After) { return }
        if ($failure) {
            $lastError = $failure[0].Exception.Message
            if ($CheckPassword -and $lastError -match 'credential is invalid') { throw "VM '$Name' rejected the Administrator password." }
        }
        Start-Sleep -Seconds 15
    }
    throw "VM '$Name' did not become reachable over PowerShell Direct within $TimeoutMinutes minutes. Last error: $lastError"
}

function Restart-VcpkgVmGuest([string]$Name, [pscredential]$Credential) {
    Write-Step "Restarting VM '$Name'"
    # A delayed restart lets the PowerShell Direct call return before the guest goes down.
    $restartTime = Invoke-Command -VMName $Name -Credential $Credential -ScriptBlock {
        & shutdown.exe /r /t 5 /d p:4:1
        if ($LASTEXITCODE -ne 0) { throw "shutdown.exe failed with exit code $LASTEXITCODE." }
        Get-Date
    }
    Wait-VcpkgVmReady -Name $Name -Credential $Credential -After $restartTime
}

function Read-VcpkgVmSecret([string]$Prompt) {
    [Net.NetworkCredential]::new('', (Read-Host $Prompt -AsSecureString)).Password
}

function Get-VcpkgVmCredential([string]$Name, [switch]$New) {
    $password = Read-Host "Administrator password for VM '$Name'" -AsSecureString
    if ($password.Length -eq 0) { throw 'The password must not be empty.' }
    if ($New -and [Net.NetworkCredential]::new('', $password).Password -cne (Read-VcpkgVmSecret 'Repeat the password')) {
        throw 'The passwords do not match.'
    }
    New-Object pscredential 'Administrator', $password
}

function New-VcpkgVmRdpFile([string]$Name) {
    # Shares only the clipboard with the VM.
    $path = Join-Path ([Environment]::GetFolderPath('Desktop')) "$Name.rdp"
    @(
        "full address:s:$Name.mshome.net"
        "username:s:$Name\Administrator"
        'redirectclipboard:i:1'
        'redirectdrives:i:0'
        'drivestoredirect:s:'
        'redirectprinters:i:0'
        'redirectcomports:i:0'
        'redirectsmartcards:i:0'
        'redirectwebauthn:i:0'
        'redirectlocation:i:0'
        'redirectposdevices:i:0'
        'devicestoredirect:s:'
        'usbdevicestoredirect:s:'
        'camerastoredirect:s:'
        'audiocapturemode:i:0'
    ) | Set-Content -LiteralPath $path -Encoding Unicode
    Write-Note "Remote Desktop connection: $path"
}