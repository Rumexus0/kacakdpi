# KacakDPI v2.0 - Modern Kontrol Paneli & Sistem Tepsisi (Tray)
# Klasik siyah CMD penceresi yerine modern koyu temali arayuz, etki edilen web siteleri paneli ve gizli arka plan modu.

param(
    [switch]$StartMinimized
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
try {
    Add-Type -Namespace Win32 -Name Dpi -MemberDefinition "[System.Runtime.InteropServices.DllImport(`"user32.dll`")] public static extern bool SetProcessDPIAware();" -ErrorAction SilentlyContinue
    [Win32.Dpi]::SetProcessDPIAware() | Out-Null
} catch {}
[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::SetCompatibleTextRenderingDefault($false)

$Base = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
. (Join-Path $Base 'kacakdpi_core.ps1')

# Yonetici kontrolu
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    $argList = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $PSCommandPath + '"'
    if ($StartMinimized) { $argList += ' -StartMinimized' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

# Tekil calisma kilidi
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Global\KacakDPI_GUI_SingleInstance", [ref]$createdNew)
if (-not $createdNew) {
    [System.Windows.Forms.MessageBox]::Show("KacakDPI zaten arka planda calisiyor. Sag alt kosedeki sistem tepsisi simgesine cift tiklayin.", "KacakDPI", 'OK', "Information") | Out-Null
    exit 0
}

$script:cfg = Load-KacakConfig
$iconPath = Ensure-KacakIcon
$appIcon = if ($iconPath -and (Test-Path -LiteralPath $iconPath)) { New-Object System.Drawing.Icon $iconPath } else { [System.Drawing.SystemIcons]::Shield }

# Tema renkleri (Slate Dark + Emerald)
$cBg       = [System.Drawing.Color]::FromArgb(15, 23, 42)
$cCard     = [System.Drawing.Color]::FromArgb(30, 41, 59)
$cCardAlt  = [System.Drawing.Color]::FromArgb(22, 32, 50)
$cBorder   = [System.Drawing.Color]::FromArgb(51, 65, 85)
$cText     = [System.Drawing.Color]::FromArgb(241, 245, 249)
$cMuted    = [System.Drawing.Color]::FromArgb(148, 163, 184)
$cAccent   = [System.Drawing.Color]::FromArgb(16, 185, 129)
$cDanger   = [System.Drawing.Color]::FromArgb(239, 68, 68)
$cWarn     = [System.Drawing.Color]::FromArgb(245, 158, 11)

$fontTitle = New-Object System.Drawing.Font "Segoe UI", 16, ([System.Drawing.FontStyle]::Bold)
$fontSub   = New-Object System.Drawing.Font "Segoe UI", 9.5
$fontSec   = New-Object System.Drawing.Font "Segoe UI", 8.5, ([System.Drawing.FontStyle]::Bold)
$fontSm    = New-Object System.Drawing.Font "Segoe UI", 9

$script:AllowExit = $false
$script:AutoMode = $false
$script:EngineStartedByAuto = $false
$script:StartTime = $null
$script:LastNetSig = Get-KacakNetworkSignature
if (-not $script:cfg['lastNetworkSig']) { $script:cfg['lastNetworkSig'] = $script:LastNetSig; Save-KacakConfig $script:cfg | Out-Null }

# ------------------------------------------------------------------ ANA FORM

$form = New-Object System.Windows.Forms.Form
$form.Text = "KacakDPI v" + $script:KacakVersion
$form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::None
$form.Size = New-Object System.Drawing.Size(490, 710)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.BackColor = $cBg
$form.ForeColor = $cText
$form.Icon = $appIcon
$form.Font = $fontSub

# Header
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = "KacakDPI"
$lblTitle.Font = $fontTitle
$lblTitle.ForeColor = $cText
$lblTitle.Location = New-Object System.Drawing.Point(20, 14)
$lblTitle.AutoSize = $true
$form.Controls.Add($lblTitle)

$lblVer = New-Object System.Windows.Forms.Label
$lblVer.Text = 'v' + $script:KacakVersion + "  |  Gizli Arka Plan & Y$([char]0x00F6)netim Paneli"
$lblVer.Font = $fontSm
$lblVer.ForeColor = $cMuted
$lblVer.Location = New-Object System.Drawing.Point(22, 44)
$lblVer.AutoSize = $true
$form.Controls.Add($lblVer)

$lblStatusPill = New-Object System.Windows.Forms.Label
$lblStatusPill.Text = "KAPALI"
$lblStatusPill.Font = New-Object System.Drawing.Font "Segoe UI", 9, ([System.Drawing.FontStyle]::Bold)
$lblStatusPill.TextAlign = 'MiddleCenter'
$lblStatusPill.BackColor = [System.Drawing.Color]::FromArgb(69, 26, 26)
$lblStatusPill.ForeColor = $cDanger
$lblStatusPill.Size = New-Object System.Drawing.Size(112, 30)
$lblStatusPill.Location = New-Object System.Drawing.Point(344, 20)
$form.Controls.Add($lblStatusPill)

# Kart 1: Ana Kontrol & Aktif Profil
$pnlMain = New-Object System.Windows.Forms.Panel
$pnlMain.BackColor = $cCard
$pnlMain.Location = New-Object System.Drawing.Point(20, 74)
$pnlMain.Size = New-Object System.Drawing.Size(436, 134)
$form.Controls.Add($pnlMain)

$lblProfileTitle = New-Object System.Windows.Forms.Label
$lblProfileTitle.Text = "AKT$([char]0x0130)F PROF$([char]0x0130)L"
$lblProfileTitle.Font = $fontSec
$lblProfileTitle.ForeColor = $cMuted
$lblProfileTitle.Location = New-Object System.Drawing.Point(16, 12)
$lblProfileTitle.AutoSize = $true
$pnlMain.Controls.Add($lblProfileTitle)

$cmbProfile = New-Object System.Windows.Forms.ComboBox
$cmbProfile.DropDownStyle = 'DropDownList'
$cmbProfile.BackColor = $cCardAlt
$cmbProfile.ForeColor = $cText
$cmbProfile.FlatStyle = 'Flat'
$cmbProfile.Font = $fontSub
$cmbProfile.Location = New-Object System.Drawing.Point(16, 32)
$cmbProfile.Size = New-Object System.Drawing.Size(230, 28)
$profileFiles = @()
foreach ($key in $script:KacakProfiles.Keys) {
    [void]$cmbProfile.Items.Add($script:KacakProfiles[$key].Name)
    $profileFiles += $key
}
$selIdx = [array]::IndexOf($profileFiles, $script:cfg['profile'])
if ($selIdx -ge 0) { $cmbProfile.SelectedIndex = $selIdx } elseif ($cmbProfile.Items.Count -gt 0) { $cmbProfile.SelectedIndex = 0 }
$pnlMain.Controls.Add($cmbProfile)

$lblDnsInfo = New-Object System.Windows.Forms.Label
$lblDnsInfo.Text = 'DNS: -  |  Servis: Yok'
$lblDnsInfo.Font = $fontSm
$lblDnsInfo.ForeColor = $cMuted
$lblDnsInfo.Location = New-Object System.Drawing.Point(16, 66)
$lblDnsInfo.Size = New-Object System.Drawing.Size(230, 20)
$pnlMain.Controls.Add($lblDnsInfo)

$lblLatency = New-Object System.Windows.Forms.Label
$lblLatency.Text = if ($script:cfg['lastLatencyMs'] -gt 0) { 'Son gecikme: ' + $script:cfg['lastLatencyMs'] + ' ms' } else { "Gecikme: $([char]0x00F6)l$([char]0x00E7)$([char]0x00FC)lmedi" }
$lblLatency.Font = $fontSm
$lblLatency.ForeColor = $cMuted
$lblLatency.Location = New-Object System.Drawing.Point(16, 86)
$lblLatency.Size = New-Object System.Drawing.Size(230, 20)
$pnlMain.Controls.Add($lblLatency)

$lblUptime = New-Object System.Windows.Forms.Label
$lblUptime.Text = "S$([char]0x00FC)re: 00:00"
$lblUptime.Font = $fontSm
$lblUptime.ForeColor = $cMuted
$lblUptime.Location = New-Object System.Drawing.Point(16, 106)
$lblUptime.Size = New-Object System.Drawing.Size(230, 20)
$pnlMain.Controls.Add($lblUptime)

$btnToggle = New-Object System.Windows.Forms.Button
$btnToggle.Text = "BA$([char]0x015E)LAT"
$btnToggle.Font = New-Object System.Drawing.Font "Segoe UI", 11, ([System.Drawing.FontStyle]::Bold)
$btnToggle.FlatStyle = 'Flat'
$btnToggle.FlatAppearance.BorderSize = 0
$btnToggle.BackColor = $cAccent
$btnToggle.ForeColor = [System.Drawing.Color]::White
$btnToggle.Size = New-Object System.Drawing.Size(158, 56)
$btnToggle.Location = New-Object System.Drawing.Point(262, 26)
$btnToggle.Cursor = 'Hand'
$pnlMain.Controls.Add($btnToggle)

$btnAuto = New-Object System.Windows.Forms.Button
$btnAuto.Text = "Otomatik: KAPALI"
$btnAuto.Font = $fontSm
$btnAuto.FlatStyle = 'Flat'
$btnAuto.FlatAppearance.BorderColor = $cBorder
$btnAuto.BackColor = $cCardAlt
$btnAuto.ForeColor = $cText
$btnAuto.Size = New-Object System.Drawing.Size(158, 30)
$btnAuto.Location = New-Object System.Drawing.Point(262, 90)
$btnAuto.Cursor = 'Hand'
$pnlMain.Controls.Add($btnAuto)

# Kart 2: Hedef Uygulamalar
$pnlTargets = New-Object System.Windows.Forms.Panel
$pnlTargets.BackColor = $cCard
$pnlTargets.Location = New-Object System.Drawing.Point(20, 220)
$pnlTargets.Size = New-Object System.Drawing.Size(436, 66)
$form.Controls.Add($pnlTargets)

$lblTargets = New-Object System.Windows.Forms.Label
$lblTargets.Text = "OTOMAT$([char]0x0130)K TAK$([char]0x0130)P ED$([char]0x0130)LECEK UYGULAMALAR"
$lblTargets.Font = $fontSec
$lblTargets.ForeColor = $cMuted
$lblTargets.Location = New-Object System.Drawing.Point(16, 10)
$lblTargets.AutoSize = $true
$pnlTargets.Controls.Add($lblTargets)

$chkRoblox = New-Object System.Windows.Forms.CheckBox
$chkRoblox.Text = 'Roblox'
$chkRoblox.ForeColor = $cText
$chkRoblox.Location = New-Object System.Drawing.Point(18, 32)
$chkRoblox.AutoSize = $true
$chkRoblox.Checked = ($script:cfg['targets'] -contains 'roblox')
$pnlTargets.Controls.Add($chkRoblox)

$chkDiscord = New-Object System.Windows.Forms.CheckBox
$chkDiscord.Text = 'Discord'
$chkDiscord.ForeColor = $cText
$chkDiscord.Location = New-Object System.Drawing.Point(155, 32)
$chkDiscord.AutoSize = $true
$chkDiscord.Checked = ($script:cfg['targets'] -contains 'discord')
$pnlTargets.Controls.Add($chkDiscord)

$chkSteam = New-Object System.Windows.Forms.CheckBox
$chkSteam.Text = 'Steam'
$chkSteam.ForeColor = $cText
$chkSteam.Location = New-Object System.Drawing.Point(295, 32)
$chkSteam.AutoSize = $true
$chkSteam.Checked = ($script:cfg['targets'] -contains 'steam')
$pnlTargets.Controls.Add($chkSteam)

# Kart 3: Etki Edilen Web Siteleri (CANLI LISTE)
$pnlSites = New-Object System.Windows.Forms.Panel
$pnlSites.BackColor = $cCard
$pnlSites.Location = New-Object System.Drawing.Point(20, 298)
$pnlSites.Size = New-Object System.Drawing.Size(436, 152)
$form.Controls.Add($pnlSites)

$lblSites = New-Object System.Windows.Forms.Label
$lblSites.Text = "ETK$([char]0x0130) ED$([char]0x0130)LEN WEB S$([char]0x0130)TELER$([char]0x0130)"
$lblSites.Font = $fontSec
$lblSites.ForeColor = $cMuted
$lblSites.Location = New-Object System.Drawing.Point(16, 10)
$lblSites.AutoSize = $true
$pnlSites.Controls.Add($lblSites)

function New-ToolButton([string]$text, [int]$x, [int]$y, [int]$w = 196, [int]$h = 30) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.Font = $fontSm
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderColor = $cBorder
    $b.BackColor = $cCardAlt
    $b.ForeColor = $cText
    $b.Size = New-Object System.Drawing.Size($w, $h)
    $b.Location = New-Object System.Drawing.Point($x, $y)
    $b.Cursor = 'Hand'
    return $b
}

$btnTestSites = New-ToolButton "T$([char]0x00FC)m$([char]0x00FC)n$([char]0x00FC) Test Et" 288 6 132 24
$pnlSites.Controls.Add($btnTestSites)

$lvSites = New-Object System.Windows.Forms.ListView
$lvSites.View = 'Details'
$lvSites.FullRowSelect = $true
$lvSites.GridLines = $false
$lvSites.HeaderStyle = 'Nonclickable'
$lvSites.BackColor = $cCardAlt
$lvSites.ForeColor = $cText
$lvSites.BorderStyle = 'FixedSingle'
$lvSites.Font = $fontSm
$lvSites.Location = New-Object System.Drawing.Point(16, 34)
$lvSites.Size = New-Object System.Drawing.Size(404, 106)
[void]$lvSites.Columns.Add("Web Sitesi / Alan Ad$([char]0x0131)", 216)
[void]$lvSites.Columns.Add('Durum', 100)
[void]$lvSites.Columns.Add("S$([char]0x00FC)re", 68)
$pnlSites.Controls.Add($lvSites)

# Kart 4: Araclar
$pnlTools = New-Object System.Windows.Forms.Panel
$pnlTools.BackColor = $cCard
$pnlTools.Location = New-Object System.Drawing.Point(20, 462)
$pnlTools.Size = New-Object System.Drawing.Size(436, 98)
$form.Controls.Add($pnlTools)

$lblTools = New-Object System.Windows.Forms.Label
$lblTools.Text = "ARA$([char]0x00C7)LAR"
$lblTools.Font = $fontSec
$lblTools.ForeColor = $cMuted
$lblTools.Location = New-Object System.Drawing.Point(16, 10)
$lblTools.AutoSize = $true
$pnlTools.Controls.Add($lblTools)

$btnSmart   = New-ToolButton "Ak$([char]0x0131)ll$([char]0x0131) Se$([char]0x00E7)ici (Test)" 16 30 196
$btnCache   = New-ToolButton "Roblox $([char]0x00D6)nbellek Temizle" 224 30 196
$btnReport  = New-ToolButton "Sorun Raporu Olu$([char]0x015F)tur" 16 62 196
$btnService = New-ToolButton "Servis Kur / Kald$([char]0x0131)r" 224 62 196
$pnlTools.Controls.AddRange(@($btnSmart, $btnCache, $btnReport, $btnService))

# Kart 5: Tercihler
$pnlPrefs = New-Object System.Windows.Forms.Panel
$pnlPrefs.BackColor = $cCard
$pnlPrefs.Location = New-Object System.Drawing.Point(20, 572)
$pnlPrefs.Size = New-Object System.Drawing.Size(436, 62)
$form.Controls.Add($pnlPrefs)

$chkNotif = New-Object System.Windows.Forms.CheckBox
$chkNotif.Text = 'Windows bildirimleri'
$chkNotif.ForeColor = $cText
$chkNotif.Location = New-Object System.Drawing.Point(16, 10)
$chkNotif.AutoSize = $true
$chkNotif.Checked = [bool]$script:cfg['notifications']
$pnlPrefs.Controls.Add($chkNotif)

$chkNetWatch = New-Object System.Windows.Forms.CheckBox
$chkNetWatch.Text = "A$([char]0x011F) de$([char]0x011F)i$([char]0x015F)ince uyar"
$chkNetWatch.ForeColor = $cText
$chkNetWatch.Location = New-Object System.Drawing.Point(224, 10)
$chkNetWatch.AutoSize = $true
$chkNetWatch.Checked = [bool]$script:cfg['autoRefreshOnNetworkChange']
$pnlPrefs.Controls.Add($chkNetWatch)

$chkTray = New-Object System.Windows.Forms.CheckBox
$chkTray.Text = "Kapat$([char]0x0131)nca sistem tepsisine k$([char]0x00FC)$([char]0x00E7)$([char]0x00FC)lt"
$chkTray.ForeColor = $cText
$chkTray.Location = New-Object System.Drawing.Point(16, 34)
$chkTray.AutoSize = $true
$chkTray.Checked = [bool]$script:cfg['minimizeToTray']
$pnlPrefs.Controls.Add($chkTray)

# Alt Bar
$lblFoot = New-Object System.Windows.Forms.Label
$lblFoot.Text = "A$([char]0x011F): " + $script:LastNetSig
$lblFoot.Font = $fontSm
$lblFoot.ForeColor = $cMuted
$lblFoot.Location = New-Object System.Drawing.Point(20, 646)
$lblFoot.Size = New-Object System.Drawing.Size(250, 22)
$form.Controls.Add($lblFoot)

$btnUpdate = New-ToolButton "G$([char]0x00FC)ncelle" 276 640 92 28
$btnUninstall = New-ToolButton "Kald$([char]0x0131)r" 374 640 82 28
$btnUninstall.ForeColor = $cDanger
$form.Controls.AddRange(@($btnUpdate, $btnUninstall))

# ------------------------------------------------------------------ SISTEM TEPSISI (TRAY)

$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Icon = $appIcon
$tray.Text = "KacakDPI - Kapal$([char]0x0131)"
$tray.Visible = $true

$trayMenu = New-Object System.Windows.Forms.ContextMenuStrip
$miShow   = $trayMenu.Items.Add("Paneli G$([char]0x00F6)ster")
$miToggle = $trayMenu.Items.Add("Ba$([char]0x015F)lat")
$miAuto   = $trayMenu.Items.Add("Oyunla Otomatik: Kapal$([char]0x0131)")
$null     = $trayMenu.Items.Add('-')
$miCache  = $trayMenu.Items.Add("Roblox $([char]0x00D6)nbellek Temizle")
$miReport = $trayMenu.Items.Add('Sorun Raporu')
$miUpdate = $trayMenu.Items.Add("G$([char]0x00FC)ncellemeleri Kontrol Et")
$null     = $trayMenu.Items.Add('-')
$miExit   = $trayMenu.Items.Add("Tamamen $([char]0x00C7)$([char]0x0131)k")
$tray.ContextMenuStrip = $trayMenu

function Notify-User([string]$title, [string]$msg, [string]$iconType = "Info") {
    if (-not $chkNotif.Checked) { return }
    try {
        $tray.BalloonTipTitle = $title
        $tray.BalloonTipText = $msg
        $tray.BalloonTipIcon = [System.Windows.Forms.ToolTipIcon]::$iconType
        $tray.ShowBalloonTip(3000)
    } catch {}
}

function Refresh-SitesList {
    $lvSites.BeginUpdate()
    $lvSites.Items.Clear()
    $hosts = Get-KacakTargetHosts -TargetKeys $script:cfg['targets']
    foreach ($h in $hosts) {
        $item = New-Object System.Windows.Forms.ListViewItem $h
        [void]$item.SubItems.Add('Bekliyor')
        [void]$item.SubItems.Add('-')
        $item.ForeColor = $cMuted
        [void]$lvSites.Items.Add($item)
    }
    $lvSites.EndUpdate()
}

function Save-CurrentPrefs {
    $targets = @()
    if ($chkRoblox.Checked) { $targets += 'roblox' }
    if ($chkDiscord.Checked) { $targets += 'discord' }
    if ($chkSteam.Checked) { $targets += 'steam' }
    if ($targets.Count -eq 0) { $targets = @('roblox'); $chkRoblox.Checked = $true }
    $script:cfg['targets'] = $targets
    $script:cfg['notifications'] = $chkNotif.Checked
    $script:cfg['autoRefreshOnNetworkChange'] = $chkNetWatch.Checked
    $script:cfg['minimizeToTray'] = $chkTray.Checked
    if ($cmbProfile.SelectedIndex -ge 0) {
        $pf = $profileFiles[$cmbProfile.SelectedIndex]
        $script:cfg['profile'] = $pf
        $script:cfg['profileName'] = $script:KacakProfiles[$pf].Name
    }
    Save-KacakConfig $script:cfg | Out-Null
}

function Update-UIState {
    $running = Test-KacakEngineRunning
    $pf = $script:cfg['profile']
    $dns = if ($script:KacakProfiles.Contains($pf)) { $script:KacakProfiles[$pf].ShortDns } else { '-' }
    $svcs = @(Get-KacakServices)
    $svcTxt = if ($svcs.Count -gt 0) { [string]$svcs[0].Status } else { 'Yok' }
    $lblDnsInfo.Text = 'DNS: ' + $dns + '  |  Servis: ' + $svcTxt

    if ($running) {
        $lblStatusPill.Text = "AKT$([char]0x0130)F"
        $lblStatusPill.BackColor = [System.Drawing.Color]::FromArgb(6, 78, 59)
        $lblStatusPill.ForeColor = $cAccent
        $btnToggle.Text = 'DURDUR'
        $btnToggle.BackColor = $cDanger
        $miToggle.Text = 'Durdur'
        $tray.Text = "KacakDPI - Aktif (" + $script:cfg['profileName'] + ')'
        if (-not $script:StartTime) { $script:StartTime = Get-Date }
    } else {
        $lblStatusPill.Text = "KAPALI"
        $lblStatusPill.BackColor = [System.Drawing.Color]::FromArgb(69, 26, 26)
        $lblStatusPill.ForeColor = $cDanger
        $btnToggle.Text = "BA$([char]0x015E)LAT"
        $btnToggle.BackColor = $cAccent
        $miToggle.Text = "Ba$([char]0x015F)lat"
        $tray.Text = "KacakDPI - Kapal$([char]0x0131)"
        $script:StartTime = $null
        $lblUptime.Text = "S$([char]0x00FC)re: 00:00"
    }

    if ($script:AutoMode) {
        $btnAuto.Text = "Otomatik: A$([char]0x00C7)IK"
        $btnAuto.ForeColor = $cAccent
        $miAuto.Text = "Oyunla Otomatik: A$([char]0x00E7)$([char]0x0131)k"
    } else {
        $btnAuto.Text = "Otomatik: KAPALI"
        $btnAuto.ForeColor = $cText
        $miAuto.Text = "Oyunla Otomatik: Kapal$([char]0x0131)"
    }
}

function Test-AllListedSites {
    $btnTestSites.Enabled = $false
    $btnTestSites.Text = 'Test ediliyor...'
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
    $okCount = 0; $totalMs = 0
    foreach ($item in $lvSites.Items) {
        $h = $item.Text
        $item.SubItems[1].Text = 'Test...'
        $item.ForeColor = $cWarn
        [System.Windows.Forms.Application]::DoEvents()
        $ok = $false; $ms = 0
        try {
            $r = [System.Net.HttpWebRequest]::Create('https://' + $h + '/')
            $r.Method = 'HEAD'
            $r.AllowAutoRedirect = $false
            $r.Proxy = $null
            $r.Timeout = 3500
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            try { $resp = $r.GetResponse(); $resp.Close(); $ok = $true; $ms = [int]$sw.ElapsedMilliseconds } catch {
                $ex = $_.Exception
                if ($ex.InnerException) { $ex = $ex.InnerException }
                if ($ex.Response) { $ex.Response.Close(); $ok = $true; $ms = [int]$sw.ElapsedMilliseconds }
            }
        } catch {}
        if ($ok) {
            $item.SubItems[1].Text = "Eri$([char]0x015F)ilebilir"
            $item.SubItems[2].Text = "$ms ms"
            $item.ForeColor = $cAccent
            $okCount++
            $totalMs += $ms
        } else {
            $item.SubItems[1].Text = 'Engelli'
            $item.SubItems[2].Text = '-'
            $item.ForeColor = $cDanger
        }
    }
    if ($okCount -gt 0) {
        $avg = [int]($totalMs / $okCount)
        $script:cfg['lastLatencyMs'] = $avg
        Save-KacakConfig $script:cfg | Out-Null
        $lblLatency.Text = "Eri$([char]0x015F)im: $okCount/$($lvSites.Items.Count)  |  Ort: $avg ms"
    } else {
        $lblLatency.Text = "Eri$([char]0x015F)im yok (0/$($lvSites.Items.Count))"
    }
    $btnTestSites.Text = "T$([char]0x00FC)m$([char]0x00FC)n$([char]0x00FC) Test Et"
    $btnTestSites.Enabled = $true
}

function Toggle-Engine {
    Save-CurrentPrefs
    if (Test-KacakEngineRunning) {
        Stop-KacakEngine
        $script:EngineStartedByAuto = $false
        Notify-User "KacakDPI" 'Arka plan motoru durduruldu.' "Info"
    } else {
        $pf = $script:cfg['profile']
        if (Start-KacakEngine -ProfileFile $pf) {
            Notify-User "KacakDPI Aktif" ('Profil: ' + $script:cfg['profileName'] + " (gizli modda $([char]0x00E7)al$([char]0x0131)$([char]0x015F)$([char]0x0131)yor)") "Info"
        } else {
            Notify-User "KacakDPI Hatas$([char]0x0131)" "Ba$([char]0x015F)lat$([char]0x0131)lamad$([char]0x0131). Antivir$([char]0x00FC)s engelliyor olabilir." 'Error'
            [System.Windows.Forms.MessageBox]::Show("KacakDPI ba$([char]0x015F)lat$([char]0x0131)lamad$([char]0x0131). Antivir$([char]0x00FC)s veya WinDivert engeli olabilir. Sorun Raporu olu$([char]0x015F)turabilirsiniz.", "KacakDPI", 'OK', 'Warning') | Out-Null
        }
    }
    Update-UIState
}

# ------------------------------------------------------------------ EVENTLER

$btnToggle.Add_Click({ Toggle-Engine })
$miToggle.Add_Click({ Toggle-Engine })

$btnAuto.Add_Click({
    Save-CurrentPrefs
    $script:AutoMode = -not $script:AutoMode
    if ($script:AutoMode) { Notify-User "KacakDPI" "Oyunla otomatik mod a$([char]0x00E7)$([char]0x0131)ld$([char]0x0131). Se$([char]0x00E7)ili uygulamalar izleniyor." "Info" }
    Update-UIState
})
$miAuto.Add_Click({
    Save-CurrentPrefs
    $script:AutoMode = -not $script:AutoMode
    Update-UIState
})

$cmbProfile.Add_SelectedIndexChanged({
    if ($cmbProfile.SelectedIndex -ge 0) {
        Save-CurrentPrefs
        if (Test-KacakEngineRunning) {
            if (Start-KacakEngine -ProfileFile $script:cfg['profile']) {
                Notify-User "KacakDPI" ("Profil de$([char]0x011F)i$([char]0x015F)tirildi: " + $script:cfg['profileName']) "Info"
            }
        }
        Update-UIState
    }
})

$chkRoblox.Add_CheckedChanged({ Save-CurrentPrefs; Refresh-SitesList })
$chkDiscord.Add_CheckedChanged({ Save-CurrentPrefs; Refresh-SitesList })
$chkSteam.Add_CheckedChanged({ Save-CurrentPrefs; Refresh-SitesList })
$chkNotif.Add_CheckedChanged({ Save-CurrentPrefs })
$chkNetWatch.Add_CheckedChanged({ Save-CurrentPrefs })
$chkTray.Add_CheckedChanged({ Save-CurrentPrefs })

$btnTestSites.Add_Click({ Test-AllListedSites })

$btnSmart.Add_Click({
    $btnSmart.Enabled = $false
    $btnSmart.Text = 'Test ediliyor...'
    $btnToggle.Enabled = $false
    try {
        $res = Invoke-KacakSmartPicker -TargetKeys $script:cfg['targets'] -OnProgress {
            param($msg)
            $lblLatency.Text = $msg
            [System.Windows.Forms.Application]::DoEvents()
        }
        if ($res.Winner) {
            $script:cfg = Load-KacakConfig
            $idx = [array]::IndexOf($profileFiles, $script:cfg['profile'])
            if ($idx -ge 0) { $cmbProfile.SelectedIndex = $idx }
            Notify-User "KacakDPI - Ak$([char]0x0131)ll$([char]0x0131) Se$([char]0x00E7)ici" ('En iyi profil: ' + $res.Winner.Name + ' (' + $res.Winner.AvgMs + ' ms)') "Info"
            $lblLatency.Text = 'En iyi: ' + $res.Winner.Name + ' (' + $res.Winner.AvgMs + ' ms)'
        } else {
            Notify-User "KacakDPI - Ak$([char]0x0131)ll$([char]0x0131) Se$([char]0x00E7)ici" "$([char]0x00C7)al$([char]0x0131)$([char]0x015F)an profil bulunamad$([char]0x0131)." 'Warning'
            $lblLatency.Text = "$([char]0x00C7)al$([char]0x0131)$([char]0x015F)an profil bulunamad$([char]0x0131)"
        }
    } finally {
        $btnSmart.Text = "Ak$([char]0x0131)ll$([char]0x0131) Se$([char]0x00E7)ici (Test)"
        $btnSmart.Enabled = $true
        $btnToggle.Enabled = $true
        Update-UIState
    }
})

$btnCache.Add_Click({
    $res = Clear-RobloxCache
    switch ($res) {
        'ok'    { Notify-User "KacakDPI" "Roblox $([char]0x00F6)nbelle$([char]0x011F)i temizlendi." "Info" }
        'empty' { [System.Windows.Forms.MessageBox]::Show("Temizlenecek Roblox $([char]0x00F6)nbelle$([char]0x011F)i bulunamad$([char]0x0131).", "KacakDPI", 'OK', "Information") | Out-Null }
        'fail'  { [System.Windows.Forms.MessageBox]::Show("Temizlenemedi. Roblox a$([char]0x00E7)$([char]0x0131)k olabilir.", "KacakDPI", 'OK', 'Warning') | Out-Null }
    }
})
$miCache.Add_Click({ $btnCache.PerformClick() })

$btnReport.Add_Click({
    $btnReport.Enabled = $false
    try {
        $rep = New-KacakDiagnosticReport -TargetKeys $script:cfg['targets']
        try { Set-Clipboard -Value $rep.Text -ErrorAction SilentlyContinue } catch {}
        Notify-User "KacakDPI" "Rapor rapor.txt olarak kaydedildi ve panoya kopyaland$([char]0x0131)." "Info"
        Start-Process notepad.exe $rep.Path
    } finally {
        $btnReport.Enabled = $true
    }
})
$miReport.Add_Click({ $btnReport.PerformClick() })

$btnService.Add_Click({
    $svcs = @(Get-KacakServices)
    if ($svcs.Count -gt 0) {
        $ans = [System.Windows.Forms.MessageBox]::Show("KacakDPI Windows servisi kurulu. Kald$([char]0x0131)r$([char]0x0131)ls$([char]0x0131)n m$([char]0x0131)?", "KacakDPI Servis", 'YesNo', 'Question')
        if ($ans -eq 'Yes') {
            Remove-KacakServices
            Notify-User "KacakDPI" "Windows servisi kald$([char]0x0131)r$([char]0x0131)ld$([char]0x0131)." "Info"
        }
    } else {
        $ans = [System.Windows.Forms.MessageBox]::Show(("Se$([char]0x00E7)ili profil (" + $script:cfg['profileName'] + ") Windows a$([char]0x00E7)$([char]0x0131)l$([char]0x0131)$([char]0x015F)$([char]0x0131)nda otomatik $([char]0x00E7)al$([char]0x0131)$([char]0x015F)s$([char]0x0131)n m$([char]0x0131)?"), "KacakDPI Servis", 'YesNo', 'Question')
        if ($ans -eq 'Yes') {
            if (Install-KacakService -ProfileFile $script:cfg['profile']) {
                Notify-User "KacakDPI" "Windows servisi kuruldu ve ba$([char]0x015F)lat$([char]0x0131)ld$([char]0x0131)." "Info"
            } else {
                [System.Windows.Forms.MessageBox]::Show("Servis kurulamad$([char]0x0131).", "KacakDPI", 'OK', 'Warning') | Out-Null
            }
        }
    }
    Update-UIState
})

$btnUpdate.Add_Click({
    $upd = Check-KacakUpdate
    if ($upd.State -eq 'NEW') {
        $ans = [System.Windows.Forms.MessageBox]::Show("Yeni s$([char]0x00FC)r$([char]0x00FC)m mevcut: v" + $upd.Latest + ". $([char]0x0130)ndirme sayfas$([char]0x0131) a$([char]0x00E7)$([char]0x0131)ls$([char]0x0131)n m$([char]0x0131)?", "KacakDPI G$([char]0x00FC)ncelleme", 'YesNo', "Information")
        if ($ans -eq 'Yes' -and $upd.Url) { Start-Process $upd.Url }
    } elseif ($upd.State -eq 'OK') {
        [System.Windows.Forms.MessageBox]::Show("KacakDPI g$([char]0x00FC)ncel (v" + $script:KacakVersion + ').', "KacakDPI G$([char]0x00FC)ncelleme", 'OK', "Information") | Out-Null
    } else {
        [System.Windows.Forms.MessageBox]::Show("G$([char]0x00FC)ncelleme kontrol$([char]0x00FC) yap$([char]0x0131)lamad$([char]0x0131). $([char]0x0130)nternet ba$([char]0x011F)lant$([char]0x0131)n$([char]0x0131)z$([char]0x0131) kontrol edin.", "KacakDPI", 'OK', 'Warning') | Out-Null
    }
})
$miUpdate.Add_Click({ $btnUpdate.PerformClick() })

$btnUninstall.Add_Click({
    $un = Join-Path $Base 'kaldir.ps1'
    if (Test-Path -LiteralPath $un) {
        $script:AllowExit = $true
        $tray.Visible = $false
        Start-Process -FilePath 'powershell.exe' -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File "' + $un + '"')
        $form.Close()
    }
})

$miShow.Add_Click({ $form.Show(); $form.WindowState = 'Normal'; $form.Activate() })
$tray.Add_DoubleClick({ $form.Show(); $form.WindowState = 'Normal'; $form.Activate() })
$miExit.Add_Click({
    $script:AllowExit = $true
    Stop-KacakEngine
    $tray.Visible = $false
    $form.Close()
})

$form.Add_FormClosing({
    param($s, $e)
    if (-not $script:AllowExit -and $chkTray.Checked) {
        $e.Cancel = $true
        $form.Hide()
        Notify-User "KacakDPI" "Arka planda sistem tepsisinde $([char]0x00E7)al$([char]0x0131)$([char]0x015F)maya devam ediyor." "Info"
    } else {
        $tray.Visible = $false
    }
})

# Canli izleme zamanlayicisi (2 saniyede bir)
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 2000
$script:NetCheckTick = 0
$timer.Add_Tick({
    $running = Test-KacakEngineRunning
    if ($running -and $script:StartTime) {
        $elapsed = (Get-Date) - $script:StartTime
        $lblUptime.Text = ("S$([char]0x00FC)re: {0:00}:{1:00}" -f [int][math]::Floor($elapsed.TotalMinutes), $elapsed.Seconds)
    }

    if ($script:AutoMode) {
        $appOpen = Test-KacakTargetAppRunning -TargetKeys $script:cfg['targets']
        if ($appOpen -and -not $running) {
            if (Start-KacakEngine -ProfileFile $script:cfg['profile']) {
                $script:EngineStartedByAuto = $true
                Notify-User "KacakDPI Otomatik" ("Uygulama alg$([char]0x0131)land$([char]0x0131), aktif: " + $script:cfg['profileName']) "Info"
            }
        } elseif (-not $appOpen -and $running -and $script:EngineStartedByAuto) {
            Stop-KacakEngine
            $script:EngineStartedByAuto = $false
            Notify-User "KacakDPI Otomatik" "Uygulama kapand$([char]0x0131), motor durduruldu." "Info"
        }
    }

    $script:NetCheckTick++
    if ($script:NetCheckTick -ge 5) {
        $script:NetCheckTick = 0
        $sig = Get-KacakNetworkSignature
        if ($sig -ne $script:LastNetSig) {
            $script:LastNetSig = $sig
            $lblFoot.Text = "A$([char]0x011F): " + $sig
            $script:cfg['lastNetworkSig'] = $sig
            Save-KacakConfig $script:cfg | Out-Null
            if ($chkNetWatch.Checked) {
                Notify-User "KacakDPI - A$([char]0x011F) De$([char]0x011F)i$([char]0x015F)ti" "Yeni a$([char]0x011F) alg$([char]0x0131)land$([char]0x0131). Gerekirse Ak$([char]0x0131)ll$([char]0x0131) Se$([char]0x00E7)ici ile profili yenileyin." 'Warning'
            }
        }
    }

    Update-UIState
})
$timer.Start()

Refresh-SitesList
Update-UIState
Write-KacakLog "KacakDPI GUI baslatildi." "INFO"

if ($StartMinimized) {
    $form.WindowState = 'Minimized'
    $form.ShowInTaskbar = $false
    $form.Add_Shown({ $form.Hide(); $form.ShowInTaskbar = $true })
}

[System.Windows.Forms.Application]::Run($form)
$timer.Stop()
$tray.Dispose()
$mutex.ReleaseMutex()
$mutex.Dispose()
