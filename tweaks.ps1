# WinTweaker - gaming, speed and telemetry tweaks for Windows 10/11
# Every changed setting is saved first, so option 5 can undo it.

# Restart as administrator in Windows PowerShell 5.1 (needed for restore points)
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin -or $PSVersionTable.PSEdition -eq 'Core') {
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

$ErrorActionPreference = 'Stop'
$BackupDir  = Join-Path $env:LOCALAPPDATA 'WinTweaker'
$BackupFile = Join-Path $BackupDir 'backup.json'
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

$script:Backup = @{}
if (Test-Path $BackupFile) {
    try {
        $saved = Get-Content $BackupFile -Raw | ConvertFrom-Json
        foreach ($p in $saved.PSObject.Properties) { $script:Backup[$p.Name] = $p.Value }
    } catch {
        Write-Host "Backup file is damaged: $BackupFile" -ForegroundColor Red
        Write-Host "Nothing was changed. Keep a copy of that file before deleting it."
        Read-Host "Press Enter to exit"
        exit 1
    }
}

function Save-Backup {
    $script:Backup | ConvertTo-Json -Depth 4 | Set-Content $BackupFile -Encoding UTF8
}

function Invoke-Step([string]$Text, [scriptblock]$Action) {
    try {
        & $Action
        Write-Host "  [OK]   $Text" -ForegroundColor Green
    } catch {
        Write-Host "  [FAIL] $Text - $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Set-Reg([string]$Path, [string]$Name, $Value, [string]$Kind = 'DWord') {
    $id = "reg|$Path|$Name"
    if (-not $script:Backup.ContainsKey($id)) {
        $old = @{ Type = 'reg'; Path = $Path; Name = $Name; Existed = $false; Value = $null; Kind = $null }
        if (Test-Path $Path) {
            $key = Get-Item $Path
            if ($key.GetValueNames() -contains $Name) {
                $old.Existed = $true
                $old.Value = $key.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
                $old.Kind = $key.GetValueKind($Name).ToString()
            }
        }
        $script:Backup[$id] = $old
        Save-Backup
    }
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Kind -Force | Out-Null
}

function Disable-Svc([string]$Name) {
    $svc = Get-CimInstance Win32_Service -Filter "Name='$Name'"
    if (-not $svc) { return }   # not on this PC
    $id = "svc|$Name"
    if (-not $script:Backup.ContainsKey($id)) {
        $script:Backup[$id] = @{ Type = 'svc'; Name = $Name; StartMode = $svc.StartMode; Running = ($svc.State -eq 'Running') }
        Save-Backup
    }
    Set-Service -Name $Name -StartupType Disabled
    if ($svc.State -eq 'Running') { Stop-Service -Name $Name -Force }
}

function New-SafetyPoint {
    Write-Host "`nCreating restore point..." -ForegroundColor Cyan
    Invoke-Step "Restore point (Windows allows one per 24 hours)" {
        Enable-ComputerRestore -Drive "$env:SystemDrive\"
        Checkpoint-Computer -Description 'Before WinTweaker' -RestorePointType MODIFY_SETTINGS
    }
}

function Invoke-Gaming {
    Write-Host "`nGaming tweaks" -ForegroundColor Cyan
    Invoke-Step "Disable background game recording" {
        Set-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0
    }
    Invoke-Step "Enable Game Mode" {
        Set-Reg 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1
    }
    Invoke-Step "Enable GPU scheduling (only works on supported GPUs)" {
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2
    }
    Invoke-Step "Disable mouse acceleration" {
        foreach ($n in 'MouseSpeed', 'MouseThreshold1', 'MouseThreshold2') {
            Set-Reg 'HKCU:\Control Panel\Mouse' $n '0' 'String'
        }
    }
}

function Invoke-Speed {
    Write-Host "`nSpeed tweaks" -ForegroundColor Cyan
    Invoke-Step "High performance power plan (uses more battery)" {
        if (-not $script:Backup.ContainsKey('power')) {
            if ((powercfg /getactivescheme) -match '([0-9a-fA-F-]{36})') {
                $script:Backup['power'] = @{ Type = 'power'; Guid = $Matches[1] }
                Save-Backup
            } else { throw "Could not read the current power plan" }
        }
        $ErrorActionPreference = 'Continue'
        powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
        if ($LASTEXITCODE -ne 0) { throw "This PC does not offer that plan" }
    }
    Invoke-Step "Reduce visual effects" {
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0
        Set-Reg 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' '0' 'String'
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarAnimations' 0
    }
    Invoke-Step "Faster menus" {
        Set-Reg 'HKCU:\Control Panel\Desktop' 'MenuShowDelay' '100' 'String'
    }
    Invoke-Step "Remove startup app delay" {
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' 'StartupDelayInMSec' 0
    }
}

function Invoke-Telemetry {
    Write-Host "`nTelemetry tweaks" -ForegroundColor Cyan
    Invoke-Step "Lower diagnostic data (Home/Pro still send required data)" {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0
    }
    Invoke-Step "Disable telemetry services" {
        Disable-Svc 'DiagTrack'
        Disable-Svc 'dmwappushservice'
    }
    Invoke-Step "Disable advertising ID and tailored experiences" {
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
    }
    Invoke-Step "Disable activity history publishing" {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'PublishUserActivities' 0
    }
    Invoke-Step "Disable suggestions and silent app installs" {
        $cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
        Set-Reg $cdm 'SubscribedContent-338388Enabled' 0
        Set-Reg $cdm 'SilentInstalledAppsEnabled' 0
    }
    Invoke-Step "Disable feedback popups" {
        Set-Reg 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0
    }
}

function Undo-All {
    if ($script:Backup.Count -eq 0) { Write-Host "Nothing to undo."; return }
    Write-Host "`nUndoing changes" -ForegroundColor Cyan
    foreach ($id in @($script:Backup.Keys)) {
        $b = $script:Backup[$id]
        Invoke-Step "Restore $id" {
            if ($b.Type -eq 'reg') {
                if ($b.Existed) {
                    New-ItemProperty -Path $b.Path -Name $b.Name -Value $b.Value -PropertyType $b.Kind -Force | Out-Null
                } elseif ((Test-Path $b.Path) -and ((Get-Item $b.Path).GetValueNames() -contains $b.Name)) {
                    Remove-ItemProperty -Path $b.Path -Name $b.Name
                }
            } elseif ($b.Type -eq 'svc') {
                $mode = @{ Auto = 'Automatic'; Manual = 'Manual'; Disabled = 'Disabled' }[$b.StartMode]
                Set-Service -Name $b.Name -StartupType $mode
                if ($b.Running) { Start-Service -Name $b.Name }
            } else {
                $ErrorActionPreference = 'Continue'
                powercfg /setactive $b.Guid
                if ($LASTEXITCODE -ne 0) { throw "Could not restore the power plan" }
            }
            $script:Backup.Remove($id)   # failed items stay saved for another try
            Save-Backup
        }
    }
}

while ($true) {
    Write-Host "`n===== WinTweaker =====" -ForegroundColor Yellow
    Write-Host "1) Gaming tweaks"
    Write-Host "2) Speed tweaks"
    Write-Host "3) Telemetry tweaks"
    Write-Host "4) All of the above"
    Write-Host "5) Undo everything"
    Write-Host "0) Exit"
    $choice = Read-Host "Choose"
    if ($choice -eq '0') { break }
    if ($choice -in '1', '2', '3', '4') { New-SafetyPoint }
    switch ($choice) {
        '1' { Invoke-Gaming }
        '2' { Invoke-Speed }
        '3' { Invoke-Telemetry }
        '4' { Invoke-Gaming; Invoke-Speed; Invoke-Telemetry }
        '5' { Undo-All }
        default { Write-Host "Type a number from 0 to 5." }
    }
    if ($choice -in '1', '2', '3', '4', '5') { Write-Host "`nDone. Restart your PC to apply everything." -ForegroundColor Yellow }
}
