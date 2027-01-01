# Nexus Tweaks
$url = 'https://raw.githubusercontent.com/Iglaszcsy/Nexus-Tweaks/main/tweaks.ps1'

# Uprawnienia administratora
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrators')
if (-not $admin) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm $url | iex`""
    return
}

# Ostry tekst na ekranach ze skalowaniem
Add-Type -Name Dpi -Namespace Nexus -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetProcessDPIAware();'
[void][Nexus.Dpi]::SetProcessDPIAware()
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

function Reg($path, $name, $on, $off, $type = 'DWord') {
    @{ Path = $path; Name = $name; On = $on; Off = $off; Type = $type }
}
function T($cat, $name, $desc, $reg = @(), $do = $null, $undo = $null, $tag = '') {
    @{ Cat = $cat; Name = $name; Desc = $desc; Reg = $reg; Do = $do; Undo = $undo; Tag = $tag }
}

$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
$theme = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$menu = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'

$dx = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
function Set-Swap($v) {
    if (-not (Test-Path $dx)) { New-Item $dx -Force | Out-Null }
    $old = (Get-ItemProperty $dx -ErrorAction SilentlyContinue).DirectXUserGlobalSettings
    $rest = "$old" -replace 'SwapEffectUpgradeEnable=\d;', ''
    Set-ItemProperty $dx DirectXUserGlobalSettings "${rest}SwapEffectUpgradeEnable=$v;" -ErrorAction Stop
}

$tweaks = @(
    T 'Prywatność' 'Ogranicz telemetrię' 'Mniej danych diagnostycznych dla Microsoftu' @(
        Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0 $null) -tag 'P'
    T 'Prywatność' 'Wyłącz identyfikator reklamowy' 'Aplikacje nie profilują reklam' @(
        Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0 1) -tag 'P'
    T 'Prywatność' 'Usuń reklamy i sugestie' 'Bez podpowiedzi i cichych instalacji aplikacji' @(
        Reg $cdm 'SubscribedContent-338388Enabled' 0 1
        Reg $cdm 'SubscribedContent-338389Enabled' 0 1
        Reg $cdm 'SilentInstalledAppsEnabled' 0 1) -tag 'P'
    T 'Prywatność' 'Nie wysyłaj historii aktywności' 'Windows nie publikuje Twojej aktywności' @(
        Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'PublishUserActivities' 0 $null) -tag 'P'
    T 'Prywatność' 'Szukaj w Start bez internetu' 'Wyłącza wyniki z Bing w menu Start' @(
        Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1 $null) -tag 'P'

    T 'Gry i wydajność' 'Mniejsze opóźnienie w oknie' 'Windows 11, gry DX10/11 w oknie i bez ramek' -do { Set-Swap 1 } -undo { Set-Swap 0 } -tag 'G'
    T 'Gry i wydajność' 'Sprzętowe planowanie GPU' 'Efekt zależy od karty, potrzebne do Frame Generation. Restart' @(
        Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2 1) -tag 'G'
    T 'Gry i wydajność' 'Wyłącz integralność pamięci' 'Może dodać FPS, ale OSŁABIA ochronę. Niektóre anty-cheaty jej wymagają. Restart' @(
        Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled' 0 1)
    T 'Gry i wydajność' 'Włącz tryb gry' 'Windows daje grom pierwszeństwo' @(
        Reg 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1 $null) -tag 'G'
    T 'Gry i wydajność' 'Wyłącz nagrywanie w tle' 'Wyłącza Game DVR i przechwytywanie' @(
        Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0 1
        Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0 1) -tag 'G'
    T 'Gry i wydajność' 'Surowy ruch myszy' 'Bez akceleracji, działa po ponownym zalogowaniu' @(
        Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '0' '1' 'String'
        Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '0' '6' 'String'
        Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '0' '10' 'String') -tag 'G'
    T 'Gry i wydajność' 'Plan wysokiej wydajności' 'Większy pobór prądu, nie na baterię' -do {
        powercfg /setactive SCHEME_MIN; if ($LASTEXITCODE) { throw 'Ten komputer nie ma tego planu' }
    } -undo { powercfg /setactive SCHEME_BALANCED }
    T 'Gry i wydajność' 'Wyłącz hibernację' 'Zwalnia miejsce, wyłącza też szybki start' -do { powercfg /hibernate off } -undo { powercfg /hibernate on }

    T 'Wygląd i wygoda' 'Ciemny motyw' 'Dla systemu i aplikacji' @(
        Reg $theme 'AppsUseLightTheme' 0 1
        Reg $theme 'SystemUsesLightTheme' 0 1)
    T 'Wygląd i wygoda' 'Pokazuj rozszerzenia plików' 'Łatwiej zauważyć podejrzany plik .exe' @(
        Reg $adv 'HideFileExt' 0 1) -tag 'PG'
    T 'Wygląd i wygoda' 'Pokazuj ukryte pliki' 'Widoczne w Eksploratorze' @(Reg $adv 'Hidden' 1 2)
    T 'Wygląd i wygoda' 'Ikony paska po lewej' 'Windows 11' @(Reg $adv 'TaskbarAl' 0 1)
    T 'Wygląd i wygoda' 'Zakończ zadanie z paska' 'Opcja pod prawym przyciskiem (Windows 11)' @(
        Reg "$adv\TaskbarDeveloperSettings" 'TaskbarEndTask' 1 0) -tag 'PG'
    T 'Wygląd i wygoda' 'Klasyczne menu kontekstowe' 'Pełne menu od razu (Windows 11)' -do {
        New-Item "$menu\InprocServer32" -Force -Value '' | Out-Null
    } -undo { if (Test-Path $menu) { Remove-Item $menu -Recurse -Force } }
    T 'Wygląd i wygoda' 'Wyłącz widżety' 'Usuwa panel wiadomości i pogody' @(
        Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0 $null)
    T 'Wygląd i wygoda' 'Wyłącz klawisze trwałe' 'Bez okienka po 5 razach Shift' @(
        Reg 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' '510' 'String') -tag 'G'
)

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Nexus Tweaks" WindowState="Maximized" Width="1000" Height="700" MinWidth="820" MinHeight="500"
        WindowStartupLocation="CenterScreen" Background="#16202B" Foreground="#F2F5F8"
        FontFamily="Segoe UI" FontSize="14" UseLayoutRounding="True"
        TextOptions.TextFormattingMode="Display" TextOptions.TextRenderingMode="ClearType">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#F2F5F8"/>
      <Setter Property="Background" Value="#2B3D50"/>
      <Setter Property="Margin" Value="0,0,8,0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="4" Padding="18,8" BorderThickness="2" BorderBrush="Transparent">
              <ContentPresenter HorizontalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#65D6C4"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#FFFFFF"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <DockPanel Margin="20">
    <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="0,0,0,16">
      <Button x:Name="Recommended" Content="Polecane"/>
      <Button x:Name="Gaming" Content="Dla graczy"/>
      <Button x:Name="Clear" Content="Odznacz wszystko"/>
    </StackPanel>
    <TextBox x:Name="Log" DockPanel.Dock="Bottom" Height="110" IsReadOnly="True" TextWrapping="Wrap"
             VerticalScrollBarVisibility="Auto" Background="#0F1720" Foreground="#F2F5F8" BorderThickness="0" Padding="8"/>
    <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" Margin="0,12">
      <Button x:Name="Apply" Content="Zastosuj zaznaczone" Background="#1F7A6D"/>
      <Button x:Name="Revert" Content="Przywróć domyślne dla zaznaczonych"/>
    </StackPanel>
    <ScrollViewer VerticalScrollBarVisibility="Auto">
      <UniformGrid x:Name="Columns" Columns="3" VerticalAlignment="Top"/>
    </ScrollViewer>
  </DockPanel>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$log = $window.FindName('Log')

function Text($value, $size, $color) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $value; $t.FontSize = $size; $t.TextWrapping = 'Wrap'
    $t.Foreground = [Windows.Media.BrushConverter]::new().ConvertFromString($color)
    $t
}

foreach ($cat in 'Prywatność', 'Gry i wydajność', 'Wygląd i wygoda') {
    $col = New-Object Windows.Controls.StackPanel
    $col.Margin = '0,0,16,0'
    $head = Text $cat 18 '#65D6C4'; $head.Margin = '0,0,0,12'
    [void]$col.Children.Add($head)
    foreach ($t in $tweaks | Where-Object { $_.Cat -eq $cat }) {
        $box = New-Object Windows.Controls.CheckBox
        $box.Margin = '0,0,0,12'
        $box.Foreground = $window.Foreground
        $label = New-Object Windows.Controls.StackPanel
        $label.Margin = '4,-2,0,0'
        [void]$label.Children.Add((Text $t.Name 14 '#F2F5F8'))
        [void]$label.Children.Add((Text $t.Desc 12 '#B4C2CF'))
        $box.Content = $label
        $t.Box = $box
        [void]$col.Children.Add($box)
    }
    [void]$window.FindName('Columns').Children.Add($col)
}

function Write-Log($msg) {
    $log.AppendText("$msg`r`n"); $log.ScrollToEnd()
    $window.Dispatcher.Invoke([action]{}, 'Background')
}

# Punkt przywracania tylko za pierwszym razem
function Confirm-RestorePoint {
    $mark = 'HKLM:\SOFTWARE\NexusTweaks'
    if ((Get-ItemProperty $mark -ErrorAction SilentlyContinue).RestorePointDone -eq 1) { return $true }
    Write-Log 'Tworzę punkt przywracania (tylko za pierwszym razem), poczekaj...'
    $sr = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $old = (Get-ItemProperty $sr -ErrorAction SilentlyContinue).SystemRestorePointCreationFrequency
    try {
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop
        # Windows domyślnie pozwala na jeden punkt na 24 h
        Set-ItemProperty $sr SystemRestorePointCreationFrequency 0 -Type DWord
        Checkpoint-Computer -Description 'Nexus Tweaks' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        New-Item $mark -Force | Out-Null
        Set-ItemProperty $mark RestorePointDone 1 -Type DWord
        Write-Log 'Punkt przywracania gotowy.'
        return $true
    } catch {
        Write-Log "Nie udało się utworzyć punktu: $($_.Exception.Message)"
        return [Windows.MessageBox]::Show('Nie udało się utworzyć punktu przywracania. Kontynuować bez niego?', 'Nexus Tweaks', 'YesNo', 'Warning') -eq 'Yes'
    } finally {
        if ($null -eq $old) { Remove-ItemProperty $sr SystemRestorePointCreationFrequency -ErrorAction SilentlyContinue }
        else { Set-ItemProperty $sr SystemRestorePointCreationFrequency $old }
    }
}

function Invoke-Tweaks([bool]$apply) {
    $selected = @($tweaks | Where-Object { $_.Box.IsChecked })
    if (-not $selected) { Write-Log 'Najpierw coś zaznacz.'; return }
    if ($apply -and -not (Confirm-RestorePoint)) { Write-Log 'Przerwano, nic nie zmieniono.'; return }
    foreach ($t in $selected) {
        try {
            foreach ($r in $t.Reg) {
                $value = if ($apply) { $r.On } else { $r.Off }
                if ($null -eq $value) {
                    Remove-ItemProperty $r.Path $r.Name -ErrorAction SilentlyContinue
                } else {
                    if (-not (Test-Path $r.Path)) { New-Item $r.Path -Force -ErrorAction Stop | Out-Null }
                    Set-ItemProperty $r.Path $r.Name $value -Type $r.Type -ErrorAction Stop
                }
            }
            $action = if ($apply) { $t.Do } else { $t.Undo }
            if ($action) { & $action }
            Write-Log "OK: $($t.Name)"
        } catch { Write-Log "BŁĄD: $($t.Name): $($_.Exception.Message)" }
    }
    Write-Log 'Gotowe. Uruchom komputer ponownie, żeby wszystko zadziałało.'
}

function Select-Tag($tag) { foreach ($t in $tweaks) { $t.Box.IsChecked = $t.Tag.Contains($tag) } }

$window.FindName('Recommended').Add_Click({ Select-Tag 'P' })
$window.FindName('Gaming').Add_Click({ Select-Tag 'G' })
$window.FindName('Clear').Add_Click({ foreach ($t in $tweaks) { $t.Box.IsChecked = $false } })
$window.FindName('Apply').Add_Click({ Invoke-Tweaks $true })
$window.FindName('Revert').Add_Click({ Invoke-Tweaks $false })

[void]$window.ShowDialog()
