
# ==========================================
# NEXUS TWEAKS
# Classic WinUtil Inspired Interface
# Version 3.0
# ==========================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$script:checks = @()
$script:options = @()

$bg = [Drawing.Color]::FromArgb(30,33,36)
$light = [Drawing.Color]::FromArgb(245,245,245)
$dark = [Drawing.Color]::FromArgb(32,35,38)
$blue = [Drawing.Color]::FromArgb(45,125,235)
$white = [Drawing.Color]::White

$form = New-Object Windows.Forms.Form
$form.Text = "NEXUS TWEAKS"
$form.Size = New-Object Drawing.Size(1150,760)
$form.MinimumSize = New-Object Drawing.Size(950,620)
$form.StartPosition = "CenterScreen"
$form.BackColor = $bg
$form.Font = New-Object Drawing.Font("Segoe UI",9)

# TOP BAR
$top = New-Object Windows.Forms.Panel
$top.Dock = "Top"
$top.Height = 48
$top.BackColor = [Drawing.Color]::FromArgb(23,25,27)
$form.Controls.Add($top)

$logo = New-Object Windows.Forms.Label
$logo.Text = "NEXUS"
$logo.ForeColor = $blue
$logo.Font = New-Object Drawing.Font("Segoe UI",16,[Drawing.FontStyle]::Bold)
$logo.Location = New-Object Drawing.Point(15,8)
$logo.AutoSize = $true
$top.Controls.Add($logo)

# CONTENT
$content = New-Object Windows.Forms.Panel
$content.Dock = "Fill"
$content.Padding = New-Object Windows.Forms.Padding(10)
$content.BackColor = $bg
$form.Controls.Add($content)

# FOOTER
$footer = New-Object Windows.Forms.Panel
$footer.Dock = "Bottom"
$footer.Height = 75
$footer.BackColor = [Drawing.Color]::FromArgb(24,26,28)
$form.Controls.Add($footer)

$status = New-Object Windows.Forms.Label
$status.Text = "Ready | NEXUS TWEAKS v3.0"
$status.ForeColor = [Drawing.Color]::Silver
$status.Location = New-Object Drawing.Point(15,8)
$status.AutoSize = $true
$footer.Controls.Add($status)

$run = New-Object Windows.Forms.Button
$run.Text = "Run Selected Tweaks"
$run.Size = New-Object Drawing.Size(180,35)
$run.Location = New-Object Drawing.Point(15,32)
$run.BackColor = $blue
$run.ForeColor = $white
$run.FlatStyle = "Flat"
$run.FlatAppearance.BorderSize = 0
$footer.Controls.Add($run)

$undo = New-Object Windows.Forms.Button
$undo.Text = "Undo Selected"
$undo.Size = New-Object Drawing.Size(150,35)
$undo.Location = New-Object Drawing.Point(205,32)
$undo.BackColor = [Drawing.Color]::FromArgb(55,58,62)
$undo.ForeColor = $white
$undo.FlatStyle = "Flat"
$footer.Controls.Add($undo)

$run.Add_Click({
    [Windows.Forms.MessageBox]::Show(
        "This is the NEXUS interface preview. No system changes have been made.",
        "NEXUS TWEAKS"
    )
})

$undo.Add_Click({
    foreach ($c in $script:checks) { $c.Checked = $false }
    foreach ($c in $script:options) { $c.Checked = $false }
    $status.Text = "Selections cleared."
})

# NAVIGATION
$tabs = New-Object Windows.Forms.Panel
$tabs.Dock = "Top"
$tabs.Height = 42
$tabs.BackColor = [Drawing.Color]::FromArgb(42,45,48)
$content.Controls.Add($tabs)

$pages = @("Install","Tweaks","Config","Updates","About")
$tabButtons = @()
$x = 5

foreach ($name in $pages) {
    $b = New-Object Windows.Forms.Button
    $b.Text = $name
    $b.Location = New-Object Drawing.Point($x,5)
    $b.Size = New-Object Drawing.Size(105,32)
    $b.FlatStyle = "Flat"
    $b.FlatAppearance.BorderSize = 0
    $b.BackColor = [Drawing.Color]::FromArgb(55,59,63)
    $b.ForeColor = $white
    $tabs.Controls.Add($b)
    $tabButtons += $b
    $x += 110

    $b.Add_Click({
        $status.Text = "Selected section: $($this.Text)"
    })
}

# SPLIT AREA
$split = New-Object Windows.Forms.SplitContainer
$split.Dock = "Fill"
$split.Orientation = "Vertical"
$split.SplitterDistance = 540
$split.BackColor = $bg
$split.Panel1.BackColor = $light
$split.Panel2.BackColor = $dark
$content.Controls.Add($split)

# LEFT PANEL
$leftTitle = New-Object Windows.Forms.Label
$leftTitle.Text = "  SYSTEM TWEAKS"
$leftTitle.Location = New-Object Drawing.Point(8,8)
$leftTitle.ForeColor = [Drawing.Color]::Black
$leftTitle.Font = New-Object Drawing.Font("Segoe UI",12,[Drawing.FontStyle]::Bold)
$leftTitle.AutoSize = $true
$split.Panel1.Controls.Add($leftTitle)

$profiles = @("Standard","Minimal","Advanced","Clear")
$px = 8

foreach ($p in $profiles) {
    $b = New-Object Windows.Forms.Button
    $b.Text = $p
    $b.Location = New-Object Drawing.Point($px,40)
    $b.Size = New-Object Drawing.Size(125,30)
    $b.FlatStyle = "Flat"
    $b.BackColor = [Drawing.Color]::FromArgb(225,230,235)
    $split.Panel1.Controls.Add($b)

    $b.Add_Click({
        if ($this.Text -eq "Clear") {
            foreach ($c in $script:checks) { $c.Checked = $false }
        } else {
            foreach ($c in $script:checks) { $c.Checked = $false }
            $limit = switch ($this.Text) {
                "Minimal" { 3 }
                "Standard" { 6 }
                "Advanced" { $script:checks.Count }
            }
            for ($i=0; $i -lt $limit; $i++) {
                $script:checks[$i].Checked = $true
            }
        }
        $status.Text = "Profile: $($this.Text)"
    })

    $px += 130
}

$listPanel = New-Object Windows.Forms.FlowLayoutPanel
$listPanel.Location = New-Object Drawing.Point(8,82)
$listPanel.Size = New-Object Drawing.Size(510,450)
$listPanel.Anchor = "Top,Bottom,Left,Right"
$listPanel.FlowDirection = "TopDown"
$listPanel.WrapContents = $false
$listPanel.AutoScroll = $true
$listPanel.BackColor = $light
$split.Panel1.Controls.Add($listPanel)

$categories = @{
    "ESSENTIAL TWEAKS" = @(
        "Create Restore Point",
        "Disable Activity History",
        "Disable Consumer Features",
        "Disable Delivery Optimization",
        "Enable File Extensions",
        "Show Hidden Files",
        "Disable Widgets",
        "Disable Telemetry"
    )
    "PERFORMANCE TWEAKS" = @(
        "Visual Effects - Best Performance",
        "Disable Background Apps",
        "Enable Game Mode",
        "Disable Startup Suggestions",
        "Clean Temporary Files",
        "Optimize Windows Search"
    )
    "ADVANCED TWEAKS" = @(
        "Disable Reserved Storage",
        "Disable Lock Screen Tips",
        "Disable Ads in Windows",
        "Restore Classic Context Menu"
    )
}

foreach ($category in $categories.Keys) {
    $label = New-Object Windows.Forms.Label
    $label.Text = $category
    $label.Width = 470
    $label.Height = 26
    $label.ForeColor = [Drawing.Color]::FromArgb(30,75,120)
    $label.Font = New-Object Drawing.Font("Segoe UI",9,[Drawing.FontStyle]::Bold)
    $listPanel.Controls.Add($label)

    foreach ($item in $categories[$category]) {
        $cb = New-Object Windows.Forms.CheckBox
        $cb.Text = $item
        $cb.Width = 470
        $cb.Height = 24
        $cb.ForeColor = [Drawing.Color]::FromArgb(35,35,35)
        $cb.Cursor = "Hand"
        $listPanel.Controls.Add($cb)
        $script:checks += $cb
    }
}

# RIGHT PANEL
$rightTitle = New-Object Windows.Forms.Label
$rightTitle.Text = "CUSTOMIZE PREFERENCES"
$rightTitle.Location = New-Object Drawing.Point(15,12)
$rightTitle.ForeColor = [Drawing.Color]::FromArgb(100,190,255)
$rightTitle.Font = New-Object Drawing.Font("Consolas",11,[Drawing.FontStyle]::Bold)
$rightTitle.AutoSize = $true
$split.Panel2.Controls.Add($rightTitle)

$rightList = New-Object Windows.Forms.FlowLayoutPanel
$rightList.Location = New-Object Drawing.Point(12,45)
$rightList.Size = New-Object Drawing.Size(500,460)
$rightList.Anchor = "Top,Bottom,Left,Right"
$rightList.FlowDirection = "TopDown"
$rightList.WrapContents = $false
$rightList.AutoScroll = $true
$rightList.BackColor = $dark
$split.Panel2.Controls.Add($rightList)

$preferences = @(
    "Dark Theme",
    "Enable Long Paths",
    "Show File Extensions",
    "Show Hidden Files",
    "Game Mode",
    "Disable Lock Screen Tips",
    "Enable Mouse Acceleration",
    "Show Seconds in Clock",
    "Disable Search Highlights",
    "Disable Taskbar Widgets",
    "Classic Context Menu",
    "Enable Compact View",
    "Disable Startup Apps Suggestions",
    "Show Full Folder Path"
)

foreach ($item in $preferences) {
    $cb = New-Object Windows.Forms.CheckBox
    $cb.Text = $item
    $cb.Width = 440
    $cb.Height = 28
    $cb.ForeColor = $white
    $cb.BackColor = $dark
    $cb.FlatStyle = "Flat"
    $cb.Cursor = "Hand"
    $rightList.Controls.Add($cb)
    $script:options += $cb
}

$note = New-Object Windows.Forms.Label
$note.Text = "NEXUS TWEAKS - Select options to customize your Windows experience."
$note.Location = New-Object Drawing.Point(15,530)
$note.Size = New-Object Drawing.Size(480,40)
$note.ForeColor = [Drawing.Color]::Silver
$note.Anchor = "Bottom,Left"
$split.Panel2.Controls.Add($note)

# Show window
$form.Add_Shown({
    $split.SplitterDistance = [int]($split.Width * 0.52)
})

[void]$form.ShowDialog()
