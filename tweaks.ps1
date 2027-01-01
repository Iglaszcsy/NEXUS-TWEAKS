
# ============================================================
# NEXUS TWEAKS V5.0
# Windows 11 Tweaking Utility
# Safe, reversible HKCU tweaks
# ============================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$ErrorActionPreference = "Stop"

$AppName = "NEXUS TWEAKS"
$AppVersion = "5.0"
$DataDir = Join-Path $env:LOCALAPPDATA "NexusTweaks"
$BackupFile = Join-Path $DataDir "backup.json"

New-Item -ItemType Directory -Path $DataDir -Force | Out-Null

# ---------- COLORS ----------
$BG = [Drawing.Color]::FromArgb(238, 240, 244)
$DARK = [Drawing.Color]::FromArgb(25, 28, 35)
$PANEL = [Drawing.Color]::FromArgb(34, 38, 47)
$ACCENT = [Drawing.Color]::FromArgb(90, 110, 255)
$WHITE = [Drawing.Color]::White
$MUTED = [Drawing.Color]::FromArgb(155, 163, 178)

# ---------- TWEAK DEFINITIONS ----------
$tweaks = @(
    @{
        Name = "Show file extensions"
        Description = "Display .exe, .png, .txt and other file extensions."
        Key = "Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
        Value = "HideFileExt"
        Data = 0
        Type = "DWord"
    },
    @{
        Name = "Show hidden files"
        Description = "Show hidden files and folders in File Explorer."
        Key = "Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
        Value = "Hidden"
        Data = 1
        Type = "DWord"
    },
    @{
        Name = "Dark app mode"
        Description = "Use dark mode in supported Windows applications."
        Key = "Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
        Value = "AppsUseLightTheme"
        Data = 0
        Type = "DWord"
    },
    @{
        Name = "Dark Windows mode"
        Description = "Use the dark Windows interface."
        Key = "Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
        Value = "SystemUsesLightTheme"
        Data = 0
        Type = "DWord"
    },
    @{
        Name = "Left taskbar alignment"
        Description = "Move taskbar icons to the left."
        Key = "Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
        Value = "TaskbarAl"
        Data = 0
        Type = "DWord"
    },
    @{
        Name = "Hide taskbar widgets"
        Description = "Turn off the Widgets taskbar button."
        Key = "Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
        Value = "TaskbarDa"
        Data = 0
        Type = "DWord"
    },
    @{
        Name = "Disable search highlights"
        Description = "Turn off decorative search highlights."
        Key = "Software\Microsoft\Windows\CurrentVersion\SearchSettings"
        Value = "IsDynamicSearchBoxEnabled"
        Data = 0
        Type = "DWord"
    },
    @{
        Name = "Disable transparency"
        Description = "Turn off Windows transparency effects."
        Key = "Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
        Value = "EnableTransparency"
        Data = 0
        Type = "DWord"
    },
    @{
        Name = "Disable Game DVR capture"
        Description = "Disable background game recording for this user."
        Key = "System\GameConfigStore"
        Value = "GameDVR_Enabled"
        Data = 0
        Type = "DWord"
    }
)

# ---------- BACKUP HELPERS ----------
function Save-Backup {
    param($Items)

    $backup = @()

    foreach ($item in $Items) {
        $path = "HKCU:\$($item.Key)"
        $key = Get-Item -LiteralPath $path -ErrorAction SilentlyContinue

        $exists = $false
        $oldValue = $null
        $oldKind = "DWord"

        if ($null -ne $key) {
            if ($key.GetValueNames() -contains $item.Value) {
                $exists = $true
                $oldValue = $key.GetValue(
                    $item.Value,
                    $null,
                    [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames
                )
                $oldKind = $key.GetValueKind($item.Value).ToString()
            }
        }

        $backup += [PSCustomObject]@{
            Key = $item.Key
            Value = $item.Value
            Exists = $exists
            OldValue = $oldValue
            OldKind = $oldKind
        }
    }

    $backup | ConvertTo-Json -Depth 8 |
        Set-Content -LiteralPath $BackupFile -Encoding UTF8
}

function Apply-Tweaks {
    param($Items)

    if ($Items.Count -eq 0) {
        [Windows.Forms.MessageBox]::Show(
            "Select at least one tweak first.",
            $AppName
        ) | Out-Null
        return
    }

    try {
        Save-Backup -Items $Items

        foreach ($item in $Items) {
            $path = "HKCU:\$($item.Key)"
            New-Item -Path $path -Force | Out-Null

            Set-ItemProperty -LiteralPath $path `
                -Name $item.Value `
                -Value $item.Data `
                -Type DWord
        }

        [Windows.Forms.MessageBox]::Show(
            "Selected tweaks were applied.`n`nSome changes may require restarting Explorer or signing out.",
            $AppName,
            "OK",
            "Information"
        ) | Out-Null

    } catch {
        [Windows.Forms.MessageBox]::Show(
            "An error occurred:`n$($_.Exception.Message)",
            $AppName,
            "OK",
            "Error"
        ) | Out-Null
    }
}

function Undo-Tweaks {
    if (!(Test-Path -LiteralPath $BackupFile)) {
        [Windows.Forms.MessageBox]::Show(
            "No backup was found.",
            $AppName
        ) | Out-Null
        return
    }

    $answer = [Windows.Forms.MessageBox]::Show(
        "Restore the settings saved by the last NEXUS TWEAKS operation?",
        $AppName,
        "YesNo",
        "Question"
    )

    if ($answer -ne [Windows.Forms.DialogResult]::Yes) {
        return
    }

    try {
        $backup = Get-Content -LiteralPath $BackupFile -Raw |
            ConvertFrom-Json

        foreach ($item in $backup) {
            $path = "HKCU:\$($item.Key)"
            New-Item -Path $path -Force | Out-Null

            if ($item.Exists) {
                $kind = [Microsoft.Win32.RegistryValueKind]$item.OldKind
                New-ItemProperty -LiteralPath $path `
                    -Name $item.Value `
                    -Value $item.OldValue `
                    -PropertyType $kind `
                    -Force | Out-Null
            } else {
                Remove-ItemProperty -LiteralPath $path `
                    -Name $item.Value `
                    -ErrorAction SilentlyContinue
            }
        }

        [Windows.Forms.MessageBox]::Show(
            "Previous settings restored.",
            $AppName
        ) | Out-Null

    } catch {
        [Windows.Forms.MessageBox]::Show(
            "Restore failed:`n$($_.Exception.Message)",
            $AppName,
            "OK",
            "Error"
        ) | Out-Null
    }
}

# ---------- MAIN WINDOW ----------
$form = New-Object Windows.Forms.Form
$form.Text = "$AppName  |  $AppVersion"
$form.Size = New-Object Drawing.Size(1050, 700)
$form.MinimumSize = New-Object Drawing.Size(900, 600)
$form.StartPosition = "CenterScreen"
$form.BackColor = $BG
$form.Font = New-Object Drawing.Font("Segoe UI", 9)
$form.AutoScaleMode = [Windows.Forms.AutoScaleMode]::Dpi

# ---------- HEADER ----------
$header = New-Object Windows.Forms.Panel
$header.Dock = "Top"
$header.Height = 75
$header.BackColor = $DARK
$form.Controls.Add($header)

$logo = New-Object Windows.Forms.Label
$logo.Text = "NEXUS"
$logo.Font = New-Object Drawing.Font("Segoe UI", 22, [Drawing.FontStyle]::Bold)
$logo.ForeColor = $WHITE
$logo.Location = New-Object Drawing.Point(24, 8)
$logo.AutoSize = $true
$header.Controls.Add($logo)

$subLogo = New-Object Windows.Forms.Label
$subLogo.Text = "TWEAKS  /  WINDOWS OPTIMIZER"
$subLogo.Font = New-Object Drawing.Font("Segoe UI", 8, [Drawing.FontStyle]::Bold)
$subLogo.ForeColor = $MUTED
$subLogo.Location = New-Object Drawing.Point(28, 45)
$subLogo.AutoSize = $true
$header.Controls.Add($subLogo)

$versionLabel = New-Object Windows.Forms.Label
$versionLabel.Text = "VERSION $AppVersion"
$versionLabel.ForeColor = $MUTED
$versionLabel.AutoSize = $true
$versionLabel.Location = New-Object Drawing.Point(900, 29)
$header.Controls.Add($versionLabel)

# ---------- NAVIGATION ----------
$tabs = New-Object Windows.Forms.TabControl
$tabs.Dock = "Fill"
$tabs.Font = New-Object Drawing.Font("Segoe UI", 10, [Drawing.FontStyle]::Bold)
$form.Controls.Add($tabs)

$tweaksTab = New-Object Windows.Forms.TabPage
$tweaksTab.Text = "  TWEAKS  "
$tweaksTab.BackColor = $BG
$tabs.TabPages.Add($tweaksTab)

$configTab = New-Object Windows.Forms.TabPage
$configTab.Text = "  CONFIG  "
$configTab.BackColor = $BG
$tabs.TabPages.Add($configTab)

$aboutTab = New-Object Windows.Forms.TabPage
$aboutTab.Text = "  ABOUT  "
$aboutTab.BackColor = $BG
$tabs.TabPages.Add($aboutTab)

# ---------- TWEAKS LEFT PANEL ----------
$leftPanel = New-Object Windows.Forms.Panel
$leftPanel.Location = New-Object Drawing.Point(15, 15)
$leftPanel.Size = New-Object Drawing.Size(650, 510)
$leftPanel.Anchor = "Top,Bottom,Left,Right"
$leftPanel.BackColor = $WHITE
$leftPanel.BorderStyle = "FixedSingle"
$tweaksTab.Controls.Add($leftPanel)

$listTitle = New-Object Windows.Forms.Label
$listTitle.Text = "WINDOWS TWEAKS"
$listTitle.Font = New-Object Drawing.Font("Segoe UI", 14, [Drawing.FontStyle]::Bold)
$listTitle.ForeColor = $DARK
$listTitle.Location = New-Object Drawing.Point(20, 15)
$listTitle.AutoSize = $true
$leftPanel.Controls.Add($listTitle)

$listHint = New-Object Windows.Forms.Label
$listHint.Text = "Select the settings you want to apply."
$listHint.ForeColor = [Drawing.Color]::DimGray
$listHint.Location = New-Object Drawing.Point(22, 47)
$listHint.AutoSize = $true
$leftPanel.Controls.Add($listHint)

$list = New-Object Windows.Forms.CheckedListBox
$list.Location = New-Object Drawing.Point(20, 80)
$list.Size = New-Object Drawing.Size(605, 400)
$list.Anchor = "Top,Bottom,Left,Right"
$list.CheckOnClick = $true
$list.BorderStyle = "None"
$list.BackColor = $WHITE
$list.Font = New-Object Drawing.Font("Segoe UI", 10)
$list.IntegralHeight = $false
$list.ItemHeight = 38

foreach ($tweak in $tweaks) {
    [void]$list.Items.Add($tweak.Name)
}

$leftPanel.Controls.Add($list)

# ---------- RIGHT PANEL ----------
$rightPanel = New-Object Windows.Forms.Panel
$rightPanel.Location = New-Object Drawing.Point(680, 15)
$rightPanel.Size = New-Object Drawing.Size(300, 510)
$rightPanel.Anchor = "Top,Bottom,Right"
$rightPanel.BackColor = $DARK
$tweaksTab.Controls.Add($rightPanel)

$rightTitle = New-Object Windows.Forms.Label
$rightTitle.Text = "QUICK ACTIONS"
$rightTitle.ForeColor = $WHITE
$rightTitle.Font = New-Object Drawing.Font("Segoe UI", 14, [Drawing.FontStyle]::Bold)
$rightTitle.Location = New-Object Drawing.Point(20, 20)
$rightTitle.AutoSize = $true
$rightPanel.Controls.Add($rightTitle)

function New-ActionButton {
    param($Text, $Y, $Color)

    $button = New-Object Windows.Forms.Button
    $button.Text = $Text
    $button.Location = New-Object Drawing.Point(20, $Y)
    $button.Size = New-Object Drawing.Size(255, 42)
    $button.FlatStyle = "Flat"
    $button.FlatAppearance.BorderSize = 0
    $button.BackColor = $Color
    $button.ForeColor = $WHITE
    $button.Font = New-Object Drawing.Font("Segoe UI", 9, [Drawing.FontStyle]::Bold)
    $button.Cursor = [Windows.Forms.Cursors]::Hand
    $rightPanel.Controls.Add($button)
    return $button
}

$standardButton = New-ActionButton "STANDARD" 75 $ACCENT
$minimalButton = New-ActionButton "SELECT ALL" 127 $PANEL
$clearButton = New-ActionButton "CLEAR SELECTION" 179 $PANEL
$applyButton = New-ActionButton "APPLY SELECTED" 250 ([Drawing.Color]::FromArgb(45, 155, 105))
$undoButton = New-ActionButton "UNDO / RESTORE" 302 ([Drawing.Color]::FromArgb(180, 75, 75))

$note = New-Object Windows.Forms.Label
$note.Text = "NEXUS TWEAKS`n`nChanges are saved to your user registry.`n`nA backup is created before applying tweaks."
$note.ForeColor = $MUTED
$note.Location = New-Object Drawing.Point(20, 375)
$note.Size = New-Object Drawing.Size(255, 100)
$rightPanel.Controls.Add($note)

# ---------- BUTTON ACTIONS ----------
$standardButton.Add_Click({
    $list.SetItemChecked(0, $true)
    $list.SetItemChecked(1, $true)
    $list.SetItemChecked(2, $true)
    $list.SetItemChecked(3, $true)
    $list.SetItemChecked(4, $true)
})

$minimalButton.Add_Click({
    for ($i = 0; $i -lt $list.Items.Count; $i++) {
        $list.SetItemChecked($i, $true)
    }
})

$clearButton.Add_Click({
    for ($i = 0; $i -lt $list.Items.Count; $i++) {
        $list.SetItemChecked($i, $false)
    }
})

$applyButton.Add_Click({
    $selected = @()

    for ($i = 0; $i -lt $list.Items.Count; $i++) {
        if ($list.GetItemChecked($i)) {
            $selected += $tweaks[$i]
        }
    }

    Apply-Tweaks -Items $selected
})

$undoButton.Add_Click({
    Undo-Tweaks
})

# ---------- CONFIG TAB ----------
$configTitle = New-Object Windows.Forms.Label
$configTitle.Text = "CONFIGURATION"
$configTitle.Font = New-Object Drawing.Font("Segoe UI", 18, [Drawing.FontStyle]::Bold)
$configTitle.Location = New-Object Drawing.Point(25, 25)
$configTitle.AutoSize = $true
$configTab.Controls.Add($configTitle)

$configText = New-Object Windows.Forms.Label
$configText.Text = "NEXUS TWEAKS SETTINGS`n`nBackup location:`n$BackupFile`n`nAll included tweaks modify current-user settings (HKCU).`nNo Windows services are disabled.`nNo administrator privileges are intentionally requested."
$configText.Location = New-Object Drawing.Point(28, 85)
$configText.Size = New-Object Drawing.Size(700, 180)
$configText.Font = New-Object Drawing.Font("Segoe UI", 10)
$configTab.Controls.Add($configText)

# ---------- ABOUT TAB ----------
$aboutTitle = New-Object Windows.Forms.Label
$aboutTitle.Text = "NEXUS TWEAKS"
$aboutTitle.Font = New-Object Drawing.Font("Segoe UI", 24, [Drawing.FontStyle]::Bold)
$aboutTitle.Location = New-Object Drawing.Point(30, 30)
$aboutTitle.AutoSize = $true
$aboutTab.Controls.Add($aboutTitle)

$aboutText = New-Object Windows.Forms.Label
$aboutText.Text = "Version $AppVersion`n`nA lightweight Windows configuration utility.`n`nFeatures:`n- Reversible user-level tweaks`n- Automatic registry backup`n- Simple interface`n- No third-party modules`n`nNEXUS TWEAKS"
$aboutText.Location = New-Object Drawing.Point(35, 100)
$aboutText.Size = New-Object Drawing.Size(600, 250)
$aboutText.Font = New-Object Drawing.Font("Segoe UI", 11)
$aboutTab.Controls.Add($aboutText)

# ---------- START ----------
[void]$form.ShowDialog()
