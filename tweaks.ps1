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

$ex = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
$pol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows'
$desk = 'HKCU:\Control Panel\Desktop'
$acc = 'HKCU:\Control Panel\Accessibility'
$tweaks = @()
function Add-T($name, $desc, $reg = @(), $tag = '', $do = $null, $undo = $null) {
    $script:tweaks += T $script:cat $name $desc $reg -do $do -undo $undo -tag $tag
}

$cat = 'Prywatność'
Add-T 'Ogranicz telemetrię' 'Mniej danych diagnostycznych' @(Reg "$pol\DataCollection" AllowTelemetry 0 $null) P
Add-T 'Wyłącz usługę śledzenia' 'Usługa DiagTrack' -tag P -do { Stop-Service DiagTrack -Force; Set-Service DiagTrack -StartupType Disabled } -undo { Set-Service DiagTrack -StartupType Automatic; Start-Service DiagTrack }
Add-T 'Wyłącz ID reklamowe' 'Bez profilowania reklam' @(Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' Enabled 0 1) P
Add-T 'Usuń reklamy i sugestie' 'Bez cichych instalacji' @((Reg $cdm SubscribedContent-338388Enabled 0 1), (Reg $cdm SubscribedContent-338389Enabled 0 1), (Reg $cdm SilentInstalledAppsEnabled 0 1)) P
Add-T 'Bez historii aktywności' 'Nic nie jest publikowane' @(Reg "$pol\System" PublishUserActivities 0 $null) P
Add-T 'Start bez Bing' 'Szukanie bez wyników z sieci' @(Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' DisableSearchBoxSuggestions 1 $null) P
Add-T 'Bez dopasowanych porad' 'Na podstawie diagnostyki' @(Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' TailoredExperiencesWithDiagnosticDataEnabled 0 1) P
Add-T 'Bez próśb o opinię' 'Okienka z ankietami' @(Reg 'HKCU:\Software\Microsoft\Siuf\Rules' NumberOfSIUFInPeriod 0 $null) P
Add-T 'Nie śledź uruchamianych' 'Programy w menu Start' @(Reg $adv Start_TrackProgs 0 1) P
Add-T 'Ukryj listę języków' 'Strony jej nie dostaną' @(Reg 'HKCU:\Control Panel\International\User Profile' HttpAcceptLanguageOptOut 1 0) P
Add-T 'Bez mowy online' 'Rozpoznawanie w chmurze' @(Reg 'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy' HasAccepted 0 $null) P
Add-T 'Nie zbieraj pisania' 'Tekst i pismo odręczne' @((Reg 'HKCU:\Software\Microsoft\InputPersonalization' RestrictImplicitTextCollection 1 0), (Reg 'HKCU:\Software\Microsoft\InputPersonalization' RestrictImplicitInkCollection 1 0)) P
Add-T 'Wyłącz lokalizację' 'Mapy i pogoda jej nie użyją' @(Reg "$pol\LocationAndSensors" DisableLocation 1 $null)
Add-T 'Wyłącz Recall' 'Bez zrzutów ekranu dla AI' @(Reg "$pol\WindowsAI" DisableAIDataAnalysis 1 $null) P

$cat = 'Gry i wydajność'
Add-T 'Tryb gry' 'Priorytet dla gier' @(Reg 'HKCU:\Software\Microsoft\GameBar' AutoGameModeEnabled 1 $null) G
Add-T 'Mniejsze opóźnienie w oknie' 'Win 11, gry DX10/11' -tag G -do { Set-Swap 1 } -undo { Set-Swap 0 }
Add-T 'Sprzętowe planowanie GPU' 'Efekt zależy od karty' @(Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' HwSchMode 2 1) G
Add-T 'Bez integralności pamięci' 'OSŁABIA ochronę systemu' @(Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' Enabled 0 1)
Add-T 'Bez nagrywania w tle' 'Game DVR' @((Reg 'HKCU:\System\GameConfigStore' GameDVR_Enabled 0 1), (Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' AppCaptureEnabled 0 1)) G
Add-T 'Surowy ruch myszy' 'Bez akceleracji' @((Reg 'HKCU:\Control Panel\Mouse' MouseSpeed '0' '1' String), (Reg 'HKCU:\Control Panel\Mouse' MouseThreshold1 '0' '6' String), (Reg 'HKCU:\Control Panel\Mouse' MouseThreshold2 '0' '10' String)) G
Add-T 'Wysoka wydajność' 'Większy pobór prądu' -do { powercfg /setactive SCHEME_MIN; if ($LASTEXITCODE) { throw 'Brak tego planu' } } -undo { powercfg /setactive SCHEME_BALANCED }
Add-T 'Bez aplikacji w tle' 'Sklepowe, mogą zniknąć powiadomienia' @(Reg "$pol\AppPrivacy" LetAppsRunInBackground 2 $null)
Add-T 'Edge nie działa w tle' 'Bez przyspieszania startu' @((Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' StartupBoostEnabled 0 $null), (Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' BackgroundModeEnabled 0 $null)) G
Add-T 'Bez wysyłania aktualizacji' 'Nie udostępnia ich innym PC' @(Reg "$pol\DeliveryOptimization" DODownloadMode 0 $null) G
Add-T 'Bez przezroczystości' 'Lżejszy interfejs' @(Reg $theme EnableTransparency 0 1)
Add-T 'Bez animacji okien' 'Szybsze w odczuciu' @((Reg "$desk\WindowMetrics" MinAnimate '0' '1' String), (Reg $adv TaskbarAnimations 0 1))
Add-T 'Menu bez opóźnienia' 'Rozwijają się od razu' @(Reg $desk MenuShowDelay '0' '400' String)

$cat = 'System i porządki'
Add-T 'Wyłącz hibernację' 'Wyłącza też szybki start' -do { powercfg /hibernate off } -undo { powercfg /hibernate on }
Add-T 'Wyczyść pliki tymczasowe' 'Nie da się cofnąć' -do { Get-ChildItem $env:TEMP -Force | Where-Object LastWriteTime -lt (Get-Date).AddDays(-1) | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
Add-T 'Wyczyść pamięć DNS' 'Pomaga, gdy strony nie wchodzą' -do { Clear-DnsClientCache }
Add-T 'Czujnik pamięci' 'Sam sprząta dysk' @(Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy' '01' 1 0)
Add-T 'Długie ścieżki' 'Ponad 260 znaków' @(Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' LongPathsEnabled 1 0)
Add-T 'Szczegóły logowania' 'Widać, co robi system' @(Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' verbosestatus 1 $null)
Add-T 'Szczegóły na BSoD' 'Parametry błędu' @(Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl' DisplayParameters 1 0)
Add-T 'Num Lock na starcie' 'Na ekranie logowania' @(Reg 'Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard' InitialKeyboardIndicators '2' '0' String)
Add-T 'Bez restartu w trakcie pracy' 'Po aktualizacji, gdy jesteś zalogowany' @(Reg "$pol\WindowsUpdate\AU" NoAutoRebootWithLoggedOnUsers 1 $null) PG
Add-T 'Sterowniki nie z Update' 'Instalujesz je sam' @(Reg "$pol\WindowsUpdate" ExcludeWUDriversInQualityUpdate 1 $null)
Add-T 'Wyłącz pomoc zdalną' 'Asysta zdalna' @(Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' fAllowToGetHelp 0 1) P
Add-T 'Wyłącz autoodtwarzanie' 'Pendrive i płyty' @(Reg "$ex\AutoplayHandlers" DisableAutoplay 1 0) P

$cat = 'Eksplorator'
Add-T 'Rozszerzenia plików' 'Łatwiej wykryć fałszywy plik' @(Reg $adv HideFileExt 0 1) PG
Add-T 'Ukryte pliki' 'Pokazuj je' @(Reg $adv Hidden 1 2)
Add-T 'Otwieraj Ten komputer' 'Zamiast strony głównej' @(Reg $adv LaunchTo 1 2)
Add-T 'Bez ostatnich plików' 'Na stronie głównej' @(Reg $ex ShowRecent 0 1) P
Add-T 'Bez częstych folderów' 'W szybkim dostępie' @(Reg $ex ShowFrequent 0 1) P
Add-T 'Klasyczne menu' 'Prawy przycisk w Win 11' -do { New-Item "$menu\InprocServer32" -Force -Value '' | Out-Null } -undo { if (Test-Path $menu) { Remove-Item $menu -Recurse -Force } }
Add-T 'Widok kompaktowy' 'Mniejsze odstępy' @(Reg $adv UseCompactMode 1 0)
Add-T 'Pełna ścieżka w tytule' 'Okna folderów' @(Reg "$ex\CabinetState" FullPath 1 0)
Add-T 'Pola wyboru przy plikach' 'Łatwe zaznaczanie' @(Reg $adv AutoCheckSelect 1 0)
Add-T 'Foldery w osobnym procesie' 'Stabilniej, więcej RAM' @(Reg $adv SeparateProcess 1 0)
Add-T 'Rozwijaj do folderu' 'Drzewo po lewej' @(Reg $adv NavPaneExpandToCurrentFolder 1 0)
Add-T 'Ostra tapeta JPEG' 'Po ponownym ustawieniu tapety' @(Reg $desk JPEGImportQuality 100 $null)

$cat = 'Pasek i wygląd'
Add-T 'Ciemny motyw' 'System i aplikacje' @((Reg $theme AppsUseLightTheme 0 1), (Reg $theme SystemUsesLightTheme 0 1))
Add-T 'Ikony po lewej' 'Pasek Windows 11' @(Reg $adv TaskbarAl 0 1)
Add-T 'Zakończ zadanie z paska' 'Prawy przycisk' @(Reg "$adv\TaskbarDeveloperSettings" TaskbarEndTask 1 0) PG
Add-T 'Ukryj wyszukiwarkę' 'Z paska zadań' @(Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' SearchboxTaskbarMode 0 1)
Add-T 'Ukryj widok zadań' 'Przycisk na pasku' @(Reg $adv ShowTaskViewButton 0 1)
Add-T 'Sekundy na zegarze' 'Pasek zadań' @(Reg $adv ShowSecondsInSystemClock 1 0)
Add-T 'Wyłącz widżety' 'Wiadomości i pogoda' @(Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' AllowNewsAndInterests 0 $null) G
Add-T 'Start bez polecanych porad' 'Mniej reklam w Start' @(Reg $adv Start_IrisRecommendations 0 1) P
Add-T 'Bez okienka przyciągania' 'Przy przycisku maksymalizuj' @(Reg $adv EnableSnapAssistFlyout 0 1)
Add-T 'Bez porad na blokadzie' 'Ekran blokady' @(Reg $cdm RotatingLockScreenOverlayEnabled 0 1) P
Add-T 'Bez rozmycia logowania' 'Ostre tło' @(Reg "$pol\System" DisableAcrylicBackgroundOnLogon 1 $null)
Add-T 'Bez klawiszy trwałych' '5 razy Shift' @(Reg "$acc\StickyKeys" Flags '506' '510' String) G
Add-T 'Bez klawiszy filtru' 'Długi Shift' @(Reg "$acc\Keyboard Response" Flags '122' '126' String) G
Add-T 'Bez klawiszy przełączających' 'Długi Num Lock' @(Reg "$acc\ToggleKeys" Flags '58' '62' String) G

$cat = 'Zaawansowane'
function Add-A($name, $short, $info, $reg = @(), $do = $null, $undo = $null) {
    Add-T $name $short $reg '' $do $undo
    $script:tweaks[-1].Info = $info
}
$sm = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'
Add-A 'Bez dławienia procesów' 'Pełna moc w tle' "Windows nie spowalnia programów w tle dla oszczędzania energii.`nUwaga: na laptopie skraca czas na baterii." @(Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' PowerThrottlingOff 1 $null)
Add-A 'Plan Ultimate Performance' 'Ukryty plan zasilania' "Mniej oszczędzania energii przez procesor i urządzenia.`nUwaga: więcej ciepła i prądu, zysk w grach zwykle mały." -do { $out = powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61; if ("$out" -notmatch '[0-9a-f-]{36}') { throw 'Brak tego planu' }; powercfg /setactive $Matches[0] } -undo { powercfg /setactive SCHEME_BALANCED }
Add-A 'USB bez usypiania' 'Dla myszy i słuchawek' "Pomaga, gdy urządzenia USB rozłączają się lub budzą z opóźnieniem.`nDziała na zasilaniu z sieci, w obecnym planie." -do { powercfg /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0; powercfg /setactive SCHEME_CURRENT } -undo { powercfg /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 1; powercfg /setactive SCHEME_CURRENT }
Add-A 'PCIe bez oszczędzania' 'Karta i dyski' "Wyłącza usypianie łącza PCI Express. Może pomóc przy przycięciach.`nUwaga: większy pobór prądu." -do { powercfg /setacvalueindex SCHEME_CURRENT SUB_PCIEXPRESS ASPM 0; powercfg /setactive SCHEME_CURRENT } -undo { powercfg /setacvalueindex SCHEME_CURRENT SUB_PCIEXPRESS ASPM 1; powercfg /setactive SCHEME_CURRENT }
Add-A 'Wyłącz szybki start' 'Pełne wyłączanie PC' "Każde włączenie ładuje system od zera. Pomaga przy problemach ze sterownikami.`nUwaga: start może potrwać dłużej." @(Reg "$sm\Power" HiberbootEnabled 0 1)
Add-A 'Zwolnij rezerwę dysku' 'Kilka GB miejsca' "Wyłącza miejsce zarezerwowane na aktualizacje.`nUwaga: przy pełnym dysku aktualizacje mogą się nie udać." -do { Set-WindowsReservedStorageState -State Disabled -ErrorAction Stop | Out-Null } -undo { Set-WindowsReservedStorageState -State Enabled -ErrorAction Stop | Out-Null }
Add-A 'Bez daty dostępu NTFS' 'Mniej zapisów na dysk' "System nie zapisuje, kiedy plik był ostatnio otwarty.`nUwaga: niektóre programy do kopii mogą tego używać." -do { fsutil behavior set disablelastaccess 1 | Out-Null } -undo { fsutil behavior set disablelastaccess 2 | Out-Null }
Add-A 'Wyłącz LLMNR' 'Bezpieczniej w sieci' "Wyłącza stary sposób szukania nazw, który da się podszyć w publicznej sieci.`nUwaga: rzadko potrzebny do znajdowania domowych urządzeń." @(Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient' EnableMulticast 0 $null)
Add-A 'Najpierw IPv4' 'IPv6 zostaje włączone' "Windows wybiera IPv4, gdy ma oba. Pomaga przy kłopotliwym IPv6.`nNie obniża sam z siebie pingu." @(Reg 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters' DisabledComponents 32 $null)
Add-A 'Blokuj WPBT' 'Programy z BIOS-u' "Producent płyty nie uruchomi swojego programu przy starcie Windows.`nUwaga: może przestać działać oprogramowanie producenta." @(Reg $sm DisableWpbtExecution 1 $null)
Add-A 'Blokada bez kamery' 'Ekran blokady' "Nie da się włączyć kamery bez zalogowania." @(Reg "$pol\Personalization" NoLockScreenCamera 1 $null)
Add-A 'Historia schowka' 'Skrót Win + V' "Windows pamięta ostatnio skopiowane rzeczy.`nUwaga: mogą to być też hasła." @(Reg 'HKCU:\Software\Microsoft\Clipboard' EnableClipboardHistory 1 0)
Add-A 'Bez potrząsania oknem' 'Aero Shake' "Potrząśnięcie oknem nie minimalizuje pozostałych." @(Reg $adv DisallowShaking 1 0)
Add-A 'God Mode na pulpicie' 'Wszystkie ustawienia' "Tworzy folder ze skrótami do setek ustawień Windows." -do { New-Item "$([Environment]::GetFolderPath('Desktop'))\GodMode.{ED7BA470-8E54-465E-825C-99712043E01C}" -ItemType Directory -Force | Out-Null } -undo { Remove-Item -LiteralPath "$([Environment]::GetFolderPath('Desktop'))\GodMode.{ED7BA470-8E54-465E-825C-99712043E01C}" -ErrorAction SilentlyContinue }

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Nexus Tweaks" WindowStyle="None" ResizeMode="NoResize" WindowState="Maximized"
        Background="#0E141B" Foreground="#F2F5F8" FontFamily="Segoe UI" FontSize="14"
        UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal" TextOptions.TextRenderingMode="ClearType">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#F2F5F8"/>
      <Setter Property="Background" Value="#243445"/>
      <Setter Property="Margin" Value="0,0,8,0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="6" Padding="18,8" BorderThickness="2" BorderBrush="Transparent">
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
    <Style TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Border x:Name="row" Background="Transparent" CornerRadius="6" Padding="4,3">
              <StackPanel Orientation="Horizontal">
                <Border x:Name="track" Width="34" Height="18" CornerRadius="9" Background="#3A4A5C" VerticalAlignment="Top" Margin="0,2,6,0">
                  <Ellipse x:Name="knob" Width="12" Height="12" Fill="#FFFFFF" HorizontalAlignment="Left" Margin="3,0"/>
                </Border>
                <ContentPresenter/>
              </StackPanel>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="track" Property="Background" Value="#1F9E8B"/>
                <Setter TargetName="knob" Property="HorizontalAlignment" Value="Right"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="row" Property="Background" Value="#223142"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="row" Property="Background" Value="#2B3D50"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <DockPanel Margin="18">
    <Border DockPanel.Dock="Left" Width="170" Background="#17212C" CornerRadius="8" Padding="10" Margin="0,0,14,0">
      <StackPanel x:Name="Nav"/>
    </Border>
    <DockPanel DockPanel.Dock="Top" Margin="0,0,0,14">
      <Button x:Name="Close" DockPanel.Dock="Right" Content="Zamknij (Esc)" Background="#8A2F3B" Margin="0"/>
      <TextBlock Text="NEXUS TWEAKS" FontSize="24" FontWeight="Bold" Foreground="#65D6C4" Margin="0,0,28,0" VerticalAlignment="Center"/>
      <StackPanel x:Name="ProfileBar" Orientation="Horizontal">
        <Button x:Name="Recommended" Content="Prywatność"/>
        <Button x:Name="Gaming" Content="Dla graczy"/>
        <Button x:Name="Clear" Content="Odznacz wszystko"/>
      </StackPanel>
    </DockPanel>
    <DockPanel DockPanel.Dock="Bottom" Height="80" Margin="0,12,0,0">
      <Button x:Name="Apply" Content="Zastosuj zaznaczone" Background="#1F7A6D" VerticalAlignment="Center"/>
      <Button x:Name="Revert" Content="Przywróć domyślne" VerticalAlignment="Center"/>
      <TextBox x:Name="Log" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"
               Background="#17212C" Foreground="#F2F5F8" BorderThickness="0" Padding="8"/>
    </DockPanel>
    <Border x:Name="Banner" DockPanel.Dock="Bottom" Visibility="Collapsed" Background="#F2B84B" CornerRadius="8" Padding="16,10" Margin="0,12,0,0">
      <DockPanel>
        <Button x:Name="Restart" DockPanel.Dock="Right" Content="Uruchom ponownie teraz" Background="#17212C" Margin="0"/>
        <TextBlock Text="Uruchom komputer ponownie, żeby zobaczyć wszystkie zmiany" Foreground="#17212C" FontSize="20" FontWeight="Bold" VerticalAlignment="Center" TextWrapping="Wrap"/>
      </DockPanel>
    </Border>
    <Grid>
    <Viewbox x:Name="PageTweaks" StretchDirection="DownOnly" VerticalAlignment="Top">
      <UniformGrid x:Name="Columns" Columns="6" Width="1740"/>
    </Viewbox>
      <ScrollViewer x:Name="PageStart" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
        <StackPanel x:Name="ListStart"/>
      </ScrollViewer>
      <ScrollViewer x:Name="PageFix" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
        <WrapPanel x:Name="ListFix"/>
      </ScrollViewer>
      <ScrollViewer x:Name="PageApps" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
        <WrapPanel x:Name="ListApps"/>
      </ScrollViewer>
      <ScrollViewer x:Name="PageTools" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
        <WrapPanel x:Name="ListTools"/>
      </ScrollViewer>
    </Grid>
  </DockPanel>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$log = $window.FindName('Log')
$brush = [Windows.Media.BrushConverter]::new()

function Text($value, $size, $color) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $value; $t.FontSize = $size; $t.TextWrapping = 'Wrap'
    $t.Foreground = $brush.ConvertFromString($color)
    $t
}

foreach ($group in 'Prywatność', 'Gry i wydajność', 'System i porządki', 'Eksplorator', 'Pasek i wygląd', 'Zaawansowane') {
    $card = New-Object Windows.Controls.Border
    $card.Background = $brush.ConvertFromString('#17212C')
    $card.CornerRadius = 8; $card.Padding = '12'; $card.Margin = '4'
    $col = New-Object Windows.Controls.StackPanel
    $card.Child = $col
    $head = Text $group 18 '#65D6C4'; $head.Margin = '0,0,0,10'
    [void]$col.Children.Add($head)
    foreach ($t in $tweaks | Where-Object { $_.Cat -eq $group }) {
        $box = New-Object Windows.Controls.CheckBox
        $box.Margin = '0,0,0,2'
        $label = New-Object Windows.Controls.StackPanel
        $label.Margin = '4,-2,0,0'; $label.Width = 210
        [void]$label.Children.Add((Text $t.Name 14 '#F2F5F8'))
        [void]$label.Children.Add((Text $t.Desc 11.5 '#B4C2CF'))
        $box.Content = $label
        $box.ToolTip = if ($t.Info) { $t.Info } else { $t.Desc }
        $t.Box = $box
        [void]$col.Children.Add($box)
    }
    [void]$window.FindName('Columns').Children.Add($card)
}
$window.FindName('Restart').Add_Click({
    if ([Windows.MessageBox]::Show('Zapisz otwarte pliki. Uruchomić ponownie teraz?', 'Nexus Tweaks', 'YesNo', 'Question') -eq 'Yes') { Restart-Computer }
})
$window.FindName('Close').Add_Click({ $window.Close() })
$window.Add_KeyDown({ if ($_.Key -eq 'Escape') { $window.Close() } })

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
    Write-Log 'Gotowe.'
    $window.FindName('Banner').Visibility = 'Visible'
}

function Select-Tag($tag) { foreach ($t in $tweaks) { $t.Box.IsChecked = $t.Tag.Contains($tag) } }

$window.FindName('Recommended').Add_Click({ Select-Tag 'P' })
$window.FindName('Gaming').Add_Click({ Select-Tag 'G' })
$window.FindName('Clear').Add_Click({ foreach ($t in $tweaks) { $t.Box.IsChecked = $false } })
$window.FindName('Apply').Add_Click({ Invoke-Tweaks $true })
$window.FindName('Revert').Add_Click({ Invoke-Tweaks $false })

function Show-Page($id) {
    foreach ($p in 'Tweaks', 'Start', 'Fix', 'Apps', 'Tools') {
        $window.FindName("Page$p").Visibility = if ($p -eq $id) { 'Visible' } else { 'Collapsed' }
    }
    foreach ($n in 'ProfileBar', 'Apply', 'Revert') {
        $window.FindName($n).Visibility = if ($id -eq 'Tweaks') { 'Visible' } else { 'Collapsed' }
    }
    foreach ($btn in $window.FindName('Nav').Children) {
        $btn.Background = $brush.ConvertFromString($(if ($btn.Tag -eq $id) { '#1F7A6D' } else { '#243445' }))
    }
    if ($id -eq 'Start') { Update-Startup }
}

function New-Button($text, $tag, $parent, $click) {
    $btn = New-Object Windows.Controls.Button
    $btn.Content = $text; $btn.Tag = $tag; $btn.Margin = '4'
    $btn.Add_Click($click)
    [void]$window.FindName($parent).Children.Add($btn)
    $btn
}

function Confirm-Action($msg) { [Windows.MessageBox]::Show($msg, 'Nexus Tweaks', 'YesNo', 'Warning') -eq 'Yes' }

foreach ($page in @(@('Tweaks', 'Tweaki'), @('Start', 'Autostart'), @('Fix', 'Naprawy'), @('Apps', 'Aplikacje'), @('Tools', 'Narzędzia'))) {
    $btn = New-Button $page[1] $page[0] 'Nav' { Show-Page $this.Tag }
    $btn.Margin = '0,0,0,8'
}

# Autostart: wyłączanie tak jak w Menedżerze zadań, nic nie jest usuwane
function Update-Startup {
    $list = $window.FindName('ListStart')
    $list.Children.Clear()
    $cv = 'Software\Microsoft\Windows\CurrentVersion'
    $items = @()
    foreach ($src in @(@('HKCU:', "$cv\Run", 'Run'), @('HKLM:', "$cv\Run", 'Run'), @('HKLM:', "Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run", 'Run32'))) {
        $key = Get-Item "$($src[0])\$($src[1])" -ErrorAction SilentlyContinue
        foreach ($name in $key.Property) {
            $items += @{ Name = $name; Cmd = $key.GetValue($name); Approved = "$($src[0])\$cv\Explorer\StartupApproved\$($src[2])" }
        }
    }
    foreach ($src in @(@('HKCU:', [Environment]::GetFolderPath('Startup')), @('HKLM:', [Environment]::GetFolderPath('CommonStartup')))) {
        foreach ($file in Get-ChildItem $src[1] -File -ErrorAction SilentlyContinue | Where-Object Name -ne 'desktop.ini') {
            $items += @{ Name = $file.Name; Cmd = $file.FullName; Approved = "$($src[0])\$cv\Explorer\StartupApproved\StartupFolder" }
        }
    }
    foreach ($item in $items) {
        $state = (Get-ItemProperty $item.Approved -ErrorAction SilentlyContinue).($item.Name)
        $box = New-Object Windows.Controls.CheckBox
        $box.IsChecked = (-not $state) -or ($state[0] % 2 -eq 0)
        $box.Tag = $item
        $label = New-Object Windows.Controls.StackPanel
        [void]$label.Children.Add((Text $item.Name 15 '#F2F5F8'))
        [void]$label.Children.Add((Text $item.Cmd 12 '#B4C2CF'))
        $box.Content = $label
        $box.Add_Click({
            try {
                $i = $this.Tag
                $bytes = [byte[]](@($(if ($this.IsChecked) { 2 } else { 3 })) + @(0) * 11)
                if (-not (Test-Path $i.Approved)) { New-Item $i.Approved -Force -ErrorAction Stop | Out-Null }
                Set-ItemProperty $i.Approved $i.Name $bytes -Type Binary -ErrorAction Stop
                Write-Log "Autostart: $($i.Name) $(if ($this.IsChecked) { 'włączony' } else { 'wyłączony' })"
            } catch { Write-Log "BŁĄD: $($_.Exception.Message)" }
        })
        [void]$list.Children.Add($box)
    }
    if (-not $items) { [void]$list.Children.Add((Text 'Brak programów w autostarcie.' 15 '#B4C2CF')) }
}

$fixes = @(
    @{ Name = 'Napraw Bluetooth'; Do = { Restart-Service bthserv -Force; pnputil /scan-devices | Out-Null } }
    @{ Name = 'Napraw dźwięk'; Do = { Restart-Service AudioEndpointBuilder -Force; Start-Service Audiosrv } }
    @{ Name = 'Zresetuj sieć'; Ask = 'Reset sieci może usunąć ręczne ustawienia IP i VPN. Potem potrzebny restart. Kontynuować?'; Do = { netsh winsock reset | Out-Null; netsh int ip reset | Out-Null; ipconfig /flushdns | Out-Null } }
    @{ Name = 'Odblokuj drukarkę'; Ask = 'Usunąć wszystkie dokumenty z kolejki drukowania?'; Do = { Stop-Service Spooler -Force; Remove-Item "$env:SystemRoot\System32\spool\PRINTERS\*" -Force; Start-Service Spooler } }
    @{ Name = 'Napraw Windows Update'; Ask = 'Wyczyścić pobrane aktualizacje i historię aktualizacji?'; Do = { Stop-Service wuauserv, bits -Force; Rename-Item "$env:SystemRoot\SoftwareDistribution" "SoftwareDistribution.$(Get-Date -Format yyyyMMddHHmmss)"; Start-Service bits, wuauserv } }
    @{ Name = 'Napraw pliki systemowe'; Do = { Start-Process cmd.exe '/k DISM /Online /Cleanup-Image /RestoreHealth & sfc /scannow' } }
    @{ Name = 'Zrestartuj Eksplorator'; Do = { Stop-Process -Name explorer -Force } }
    @{ Name = 'Zresetuj Microsoft Store'; Do = { Start-Process wsreset.exe } }
    @{ Name = 'Zsynchronizuj zegar'; Do = { Start-Service w32time; w32tm /resync | Out-Null; if ($LASTEXITCODE) { throw 'Synchronizacja nieudana' } } }
    @{ Name = 'Zrestartuj Wi-Fi'; Do = { $wifi = Get-NetAdapter -Physical | Where-Object PhysicalMediaType -match '802.11'; if (-not $wifi) { throw 'Nie znaleziono karty Wi-Fi' }; $wifi | Restart-NetAdapter -Confirm:$false } }
    @{ Name = 'Odnów adres IP'; Ask = 'Internet rozłączy się na chwilę. Kontynuować?'; Do = { ipconfig /release | Out-Null; ipconfig /renew | Out-Null; ipconfig /flushdns | Out-Null } }
    @{ Name = 'Raport Wi-Fi'; Do = { netsh wlan show wlanreport | Out-Null; if ($LASTEXITCODE) { throw 'Nie udało się utworzyć raportu' }; Start-Process "$env:ProgramData\Microsoft\Windows\WlanReport\wlan-report-latest.html" } }
)
foreach ($fix in $fixes) {
    $btn = New-Button $fix.Name $fix 'ListFix' {
        $f = $this.Tag
        if ($f.Ask -and -not (Confirm-Action $f.Ask)) { return }
        Write-Log "$($f.Name)..."
        try { $ErrorActionPreference = 'Stop'; & $f.Do; Write-Log 'Wykonano.' }
        catch { Write-Log "BŁĄD: $($_.Exception.Message)" }
    }
    $btn.Width = 280; $btn.Height = 70
}

$apps = @{
    'Clipchamp' = 'Clipchamp.Clipchamp'; 'Wiadomości' = 'Microsoft.BingNews'; 'Pogoda' = 'Microsoft.BingWeather'
    'Solitaire' = 'Microsoft.MicrosoftSolitaireCollection'; 'Uzyskaj pomoc' = 'Microsoft.GetHelp'; 'Porady' = 'Microsoft.Getstarted'
    'Centrum opinii' = 'Microsoft.WindowsFeedbackHub'; 'Mapy' = 'Microsoft.WindowsMaps'; 'Filmy i TV' = 'Microsoft.ZuneVideo'
    'Kontakty' = 'Microsoft.People'; 'To Do' = 'Microsoft.Todos'; 'Office (skrót)' = 'Microsoft.MicrosoftOfficeHub'
    'Power Automate' = 'Microsoft.PowerAutomateDesktop'
}
foreach ($name in $apps.Keys | Sort-Object) {
    if (-not (Get-AppxPackage $apps[$name])) { continue }
    $btn = New-Button "Usuń: $name" $apps[$name] 'ListApps' {
        if (-not (Confirm-Action "$($this.Content)? Przywrócisz ją tylko ze sklepu Microsoft Store.")) { return }
        try { Get-AppxPackage $this.Tag | Remove-AppxPackage -ErrorAction Stop; $this.IsEnabled = $false; $this.Opacity = 0.4; Write-Log "OK: $($this.Content)" }
        catch { Write-Log "BŁĄD: $($_.Exception.Message)" }
    }
    $btn.Width = 280; $btn.Height = 60
}

$tools = @{
    'Panel sterowania' = 'control.exe'; 'Połączenia sieciowe' = 'ncpa.cpl'; 'Dźwięk' = 'mmsys.cpl'; 'Opcje zasilania' = 'powercfg.cpl'
    'Właściwości systemu' = 'sysdm.cpl'; 'Menedżer urządzeń' = 'devmgmt.msc'; 'Usługi' = 'services.msc'; 'Oczyszczanie dysku' = 'cleanmgr.exe'
    'Bluetooth' = 'ms-settings:bluetooth'; 'Programy i funkcje' = 'appwiz.cpl'
}
foreach ($name in $tools.Keys | Sort-Object) {
    $btn = New-Button $name $tools[$name] 'ListTools' { Start-Process $this.Tag }
    $btn.Width = 280; $btn.Height = 60
}

Show-Page 'Tweaks'
[void]$window.ShowDialog()
