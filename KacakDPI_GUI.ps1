# KacakDPI v2.0 - Modern Kontrol Paneli & Sistem Tepsisi (Tray)
# Klasik siyah CMD penceresi yerine modern koyu temali arayuz ve gizli arka plan modu.

param(
    [switch]$StartMinimized
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
try {
    Add-Type -Namespace Win32 -Name Dpi -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetProcessDPIAware();' -ErrorAction SilentlyContinue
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

# Tekil calisma kilidi (aynı anda iki KacakDPI penceresi acilmasin)
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, 'Global\KacakDPI_GUI_SingleInstance', [ref]$createdNew)
if (-not $createdNew) {
    [System.Windows.Forms.MessageBox]::Show('KacakDPI zaten arka planda calisiyor. Sag alt kosedeki sistem tepsisi simgesine cift tiklayin.', 'KacakDPI', 'OK', 'Information') | Out-Null
    exit 0
}

$cfg = Load-KacakConfig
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
$cAccentDk = [System.Drawing.Color]::FromArgb(5, 150, 105)
$cDanger   = [System.Drawing.Color]::FromArgb(239, 68, 68)
$cWarn     = [System.Drawing.Color]::FromArgb(245, 158, 11)

$fontTitle = New-Object System.Drawing.Font 'Segoe UI', 16, ([System.Drawing.FontStyle]::Bold)
$fontSub   = New-Object System.Drawing.Font 'Segoe UI', 9.5
$fontSec   = New-Object System.Drawing.Font 'Segoe UI', 8.5, ([System.Drawing.FontStyle]::Bold)
$fontBtn   = New-Object System.Drawing.Font 'Segoe UI', 10, ([System.Drawing.FontStyle]::Bold)
$fontSm    = New-Object System.Drawing.Font 'Segoe UI', 9

$script:AllowExit = $false
$script:AutoMode = $false
$script:EngineStartedByAuto = $false
$script:StartTime = $null
$script:LastNetSig = Get-KacakNetworkSignature
if (-not $cfg['lastNetworkSig']) { $cfg['lastNetworkSig'] = $script:LastNetSig; Save-KacakConfig $cfg | Out-Null }

# ------------------------------------------------------------------ ANA FORM

$form = New-Object System.Windows.Forms.Form
$form.Text = 'KacakDPI v' + $script:KacakVersion
$form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::None
$form.Size = New-Object System.Drawing.Size(470, 560)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.BackColor = $cBg
$form.ForeColor = $cText
$form.Icon = $appIcon
$form.Font = $fontSub

# Header
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = 'KacakDPI'
$lblTitle.Font = $fontTitle
$lblTitle.ForeColor = $cText
$lblTitle.Location = New-Object System.Drawing.Point(20, 16)
$lblTitle.AutoSize = $true
$form.Controls.Add($lblTitle)

$lblVer = New-Object System.Windows.Forms.Label
$lblVer.Text = 'v' + $script:KacakVersion + '  |  Gizli Arka Plan Modu'
$lblVer.Font = $fontSm
$lblVer.ForeColor = $cMuted
$lblVer.Location = New-Object System.Drawing.Point(22, 44)
$lblVer.AutoSize = $true
$form.Controls.Add($lblVer)

$lblStatusPill = New-Object System.Windows.Forms.Label
$lblStatusPill.Text = 'KAPALI'
$lblStatusPill.Font = New-Object System.Drawing.Font 'Segoe UI', 9, ([System.Drawing.FontStyle]::Bold)
$lblStatusPill.TextAlign = 'MiddleCenter'
$lblStatusPill.BackColor = [System.Drawing.Color]::FromArgb(69, 26, 26)
$lblStatusPill.ForeColor = $cDanger
$lblStatusPill.Size = New-Object System.Drawing.Size(110, 30)
$lblStatusPill.Location = New-Object System.Drawing.Point(325, 22)
$form.Controls.Add($lblStatusPill)

# Kart 1: Ana Kontrol & Aktif Profil
$pnlMain = New-Object System.Windows.Forms.Panel
$pnlMain.BackColor = $cCard
$pnlMain.Location = New-Object System.Drawing.Point(20, 74)
$pnlMain.Size = New-Object System.Drawing.Size(415, 132)
$form.Controls.Add($pnlMain)

$lblProfileTitle = New-Object System.Windows.Forms.Label
$lblProfileTitle.Text = 'AKTİF PROFİL'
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
$cmbProfile.Size = New-Object System.Drawing.Size(215, 28)
$profileFiles = @()
foreach ($key in $script:KacakProfiles.Keys) {
    $isBase = -not ($key -like 'roblox_mod_*.cmd')
    $exists = Test-Path -LiteralPath (Join-Path $Base $key)
    if ($isBase -or $exists) {
        [void]$cmbProfile.Items.Add($script:KacakProfiles[$key].Name)
        $profileFiles += $key
    }
}
$selIdx = [array]::IndexOf($profileFiles, $cfg['profile'])
if ($selIdx -ge 0) { $cmbProfile.SelectedIndex = $selIdx } elseif ($cmbProfile.Items.Count -gt 0) { $cmbProfile.SelectedIndex = 0 }
$pnlMain.Controls.Add($cmbProfile)

$lblLatency = New-Object System.Windows.Forms.Label
$lblLatency.Text = if ($cfg['lastLatencyMs'] -gt 0) { 'Son gecikme: ' + $cfg['lastLatencyMs'] + ' ms' } else { 'Gecikme: ölçülmedi' }
$lblLatency.Font = $fontSm
$lblLatency.ForeColor = $cMuted
$lblLatency.Location = New-Object System.Drawing.Point(16, 68)
$lblLatency.AutoSize = $true
$pnlMain.Controls.Add($lblLatency)

$lblUptime = New-Object System.Windows.Forms.Label
$lblUptime.Text = 'Süre: 00:00'
$lblUptime.Font = $fontSm
$lblUptime.ForeColor = $cMuted
$lblUptime.Location = New-Object System.Drawing.Point(16, 90)
$lblUptime.AutoSize = $true
$pnlMain.Controls.Add($lblUptime)

$btnToggle = New-Object System.Windows.Forms.Button
$btnToggle.Text = 'BAŞLAT'
$btnToggle.Font = New-Object System.Drawing.Font 'Segoe UI', 11, ([System.Drawing.FontStyle]::Bold)
$btnToggle.FlatStyle = 'Flat'
$btnToggle.FlatAppearance.BorderSize = 0
$btnToggle.BackColor = $cAccent
$btnToggle.ForeColor = [System.Drawing.Color]::White
$btnToggle.Size = New-Object System.Drawing.Size(150, 56)
$btnToggle.Location = New-Object System.Drawing.Point(248, 28)
$btnToggle.Cursor = 'Hand'
$pnlMain.Controls.Add($btnToggle)

$btnAuto = New-Object System.Windows.Forms.Button
$btnAuto.Text = 'Otomatik: KAPALI'
$btnAuto.Font = $fontSm
$btnAuto.FlatStyle = 'Flat'
$btnAuto.FlatAppearance.BorderColor = $cBorder
$btnAuto.BackColor = $cCardAlt
$btnAuto.ForeColor = $cText
$btnAuto.Size = New-Object System.Drawing.Size(150, 30)
$btnAuto.Location = New-Object System.Drawing.Point(248, 91)
$btnAuto.Cursor = 'Hand'
$pnlMain.Controls.Add($btnAuto)

# Kart 2: Hedef Uygulamalar
$pnlTargets = New-Object System.Windows.Forms.Panel
$pnlTargets.BackColor = $cCard
$pnlTargets.Location = New-Object System.Drawing.Point(20, 220)
$pnlTargets.Size = New-Object System.Drawing.Size(415, 68)
$form.Controls.Add($pnlTargets)

$lblTargets = New-Object System.Windows.Forms.Label
$lblTargets.Text = 'OTOMATİK TAKİP EDİLECEK UYGULAMALAR'
$lblTargets.Font = $fontSec
$lblTargets.ForeColor = $cMuted
$lblTargets.Location = New-Object System.Drawing.Point(16, 10)
$lblTargets.AutoSize = $true
$pnlTargets.Controls.Add($lblTargets)

$chkRoblox = New-Object System.Windows.Forms.CheckBox
$chkRoblox.Text = 'Roblox'
$chkRoblox.ForeColor = $cText
$chkRoblox.Location = New-Object System.Drawing.Point(18, 34)
$chkRoblox.AutoSize = $true
$chkRoblox.Checked = ($cfg['targets'] -contains 'roblox')
$pnlTargets.Controls.Add($chkRoblox)

$chkDiscord = New-Object System.Windows.Forms.CheckBox
$chkDiscord.Text = 'Discord'
$chkDiscord.ForeColor = $cText
$chkDiscord.Location = New-Object System.Drawing.Point(145, 34)
$chkDiscord.AutoSize = $true
$chkDiscord.Checked = ($cfg['targets'] -contains 'discord')
$pnlTargets.Controls.Add($chkDiscord)

$chkSteam = New-Object System.Windows.Forms.CheckBox
$chkSteam.Text = 'Steam'
$chkSteam.ForeColor = $cText
$chkSteam.Location = New-Object System.Drawing.Point(275, 34)
$chkSteam.AutoSize = $true
$chkSteam.Checked = ($cfg['targets'] -contains 'steam')
$pnlTargets.Controls.Add($chkSteam)

# Kart 3: Hızlı Araçlar
$pnlTools = New-Object System.Windows.Forms.Panel
$pnlTools.BackColor = $cCard
$pnlTools.Location = New-Object System.Drawing.Point(20, 302)
$pnlTools.Size = New-Object System.Drawing.Size(415, 96)
$form.Controls.Add($pnlTools)

$lblTools = New-Object System.Windows.Forms.Label
$lblTools.Text = 'ARAÇLAR'
$lblTools.Font = $fontSec
$lblTools.ForeColor = $cMuted
$lblTools.Location = New-Object System.Drawing.Point(16, 10)
$lblTools.AutoSize = $true
$pnlTools.Controls.Add($lblTools)

function New-ToolButton([string]$text, [int]$x, [int]$y, [int]$w = 186) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.Font = $fontSm
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderColor = $cBorder
    $b.BackColor = $cCardAlt
    $b.ForeColor = $cText
    $b.Size = New-Object System.Drawing.Size($w, 30)
    $b.Location = New-Object System.Drawing.Point($x, $y)
    $b.Cursor = 'Hand'
    return $b
}

$btnSmart  = New-ToolButton 'Akıllı Seçici (Test)' 16 30
$btnCache  = New-ToolButton 'Roblox Önbellek Temizle' 212 30
$btnReport = New-ToolButton 'Sorun Raporu Oluştur' 16 62
$btnPing   = New-ToolButton 'Hızlı Bağlantı Testi' 212 62
$pnlTools.Controls.AddRange(@($btnSmart, $btnCache, $btnReport, $btnPing))

# Kart 4: Tercihler
$pnlPrefs = New-Object System.Windows.Forms.Panel
$pnlPrefs.BackColor = $cCard
$pnlPrefs.Location = New-Object System.Drawing.Point(20, 410)
$pnlPrefs.Size = New-Object System.Drawing.Size(415, 68)
$form.Controls.Add($pnlPrefs)

$chkNotif = New-Object System.Windows.Forms.CheckBox
$chkNotif.Text = 'Windows bildirimleri'
$chkNotif.ForeColor = $cText
$chkNotif.Location = New-Object System.Drawing.Point(16, 12)
$chkNotif.AutoSize = $true
$chkNotif.Checked = [bool]$cfg['notifications']
$pnlPrefs.Controls.Add($chkNotif)

$chkNetWatch = New-Object System.Windows.Forms.CheckBox
$chkNetWatch.Text = 'Ağ değişince uyar'
$chkNetWatch.ForeColor = $cText
$chkNetWatch.Location = New-Object System.Drawing.Point(210, 12)
$chkNetWatch.AutoSize = $true
$chkNetWatch.Checked = [bool]$cfg['autoRefreshOnNetworkChange']
$pnlPrefs.Controls.Add($chkNetWatch)

$chkTray = New-Object System.Windows.Forms.CheckBox
$chkTray.Text = 'Kapatınca sistem tepsisine küçült'
$chkTray.ForeColor = $cText
$chkTray.Location = New-Object System.Drawing.Point(16, 38)
$chkTray.AutoSize = $true
$chkTray.Checked = [bool]$cfg['minimizeToTray']
$pnlPrefs.Controls.Add($chkTray)

# Alt Bar
$lblFoot = New-Object System.Windows.Forms.Label
$lblFoot.Text = 'Ağ: ' + $script:LastNetSig
$lblFoot.Font = $fontSm
$lblFoot.ForeColor = $cMuted
$lblFoot.Location = New-Object System.Drawing.Point(20, 492)
$lblFoot.Size = New-Object System.Drawing.Size(232, 22)
$form.Controls.Add($lblFoot)

$btnUpdate = New-ToolButton 'Güncelle' 258 486 92
$btnUninstall = New-ToolButton 'Kaldır' 356 486 79
$btnUninstall.ForeColor = $cDanger
$form.Controls.AddRange(@($btnUpdate, $btnUninstall))

# ------------------------------------------------------------------ SISTEM TEPSISI (TRAY)

$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Icon = $appIcon
$tray.Text = 'KacakDPI - Kapalı'
$tray.Visible = $true

$trayMenu = New-Object System.Windows.Forms.ContextMenuStrip
$miShow   = $trayMenu.Items.Add('Paneli Göster')
$miToggle = $trayMenu.Items.Add('Başlat')
$miAuto   = $trayMenu.Items.Add('Oyunla Otomatik: Kapalı')
$null     = $trayMenu.Items.Add('-')
$miCache  = $trayMenu.Items.Add('Roblox Önbellek Temizle')
$miReport = $trayMenu.Items.Add('Sorun Raporu')
$miUpdate = $trayMenu.Items.Add('Güncellemeleri Kontrol Et')
$null     = $trayMenu.Items.Add('-')
$miExit   = $trayMenu.Items.Add('Tamamen Çık')
$tray.ContextMenuStrip = $trayMenu

function Notify-User([string]$title, [string]$msg, [string]$iconType = 'Info') {
    if (-not $chkNotif.Checked) { return }
    try {
        $tray.BalloonTipTitle = $title
        $tray.BalloonTipText = $msg
        $tray.BalloonTipIcon = [System.Windows.Forms.ToolTipIcon]::$iconType
        $tray.ShowBalloonTip(3000)
    } catch {}
}

function Save-CurrentPrefs {
    $targets = @()
    if ($chkRoblox.Checked) { $targets += 'roblox' }
    if ($chkDiscord.Checked) { $targets += 'discord' }
    if ($chkSteam.Checked) { $targets += 'steam' }
    if ($targets.Count -eq 0) { $targets = @('roblox'); $chkRoblox.Checked = $true }
    $cfg['targets'] = $targets
    $cfg['notifications'] = $chkNotif.Checked
    $cfg['autoRefreshOnNetworkChange'] = $chkNetWatch.Checked
    $cfg['minimizeToTray'] = $chkTray.Checked
    if ($cmbProfile.SelectedIndex -ge 0) {
        $pf = $profileFiles[$cmbProfile.SelectedIndex]
        $cfg['profile'] = $pf
        $cfg['profileName'] = $script:KacakProfiles[$pf].Name
    }
    Save-KacakConfig $cfg | Out-Null
}

function Update-UIState {
    $running = Test-KacakEngineRunning
    if ($running) {
        $lblStatusPill.Text = 'AKTİF'
        $lblStatusPill.BackColor = [System.Drawing.Color]::FromArgb(6, 78, 59)
        $lblStatusPill.ForeColor = $cAccent
        $btnToggle.Text = 'DURDUR'
        $btnToggle.BackColor = $cDanger
        $miToggle.Text = 'Durdur'
        $tray.Text = 'KacakDPI - Aktif (' + $cfg['profileName'] + ')'
        if (-not $script:StartTime) { $script:StartTime = Get-Date }
    } else {
        $lblStatusPill.Text = 'KAPALI'
        $lblStatusPill.BackColor = [System.Drawing.Color]::FromArgb(69, 26, 26)
        $lblStatusPill.ForeColor = $cDanger
        $btnToggle.Text = 'BAŞLAT'
        $btnToggle.BackColor = $cAccent
        $miToggle.Text = 'Başlat'
        $tray.Text = 'KacakDPI - Kapalı'
        $script:StartTime = $null
        $lblUptime.Text = 'Süre: 00:00'
    }

    if ($script:AutoMode) {
        $btnAuto.Text = 'Otomatik: AÇIK'
        $btnAuto.ForeColor = $cAccent
        $miAuto.Text = 'Oyunla Otomatik: Açık'
    } else {
        $btnAuto.Text = 'Otomatik: KAPALI'
        $btnAuto.ForeColor = $cText
        $miAuto.Text = 'Oyunla Otomatik: Kapalı'
    }
}

function Toggle-Engine {
    Save-CurrentPrefs
    if (Test-KacakEngineRunning) {
        Stop-KacakEngine
        $script:EngineStartedByAuto = $false
        Notify-User 'KacakDPI' 'Arka plan motoru durduruldu.' 'Info'
    } else {
        $pf = $cfg['profile']
        if (Start-KacakEngine -ProfileFile $pf) {
            Notify-User 'KacakDPI Aktif' ('Profil: ' + $cfg['profileName'] + ' (gizli modda çalışıyor)') 'Info'
        } else {
            Notify-User 'KacakDPI Hatası' 'Başlatılamadı. Antivirüs engelliyor olabilir.' 'Error'
            [System.Windows.Forms.MessageBox]::Show('KacakDPI başlatılamadı. Antivirüs veya WinDivert engeli olabilir. Sorun Raporu oluşturabilirsiniz.', 'KacakDPI', 'OK', 'Warning') | Out-Null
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
    if ($script:AutoMode) { Notify-User 'KacakDPI' 'Oyunla otomatik mod açıldı. Seçili uygulamalar izleniyor.' 'Info' }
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
            if (Start-KacakEngine -ProfileFile $cfg['profile']) {
                Notify-User 'KacakDPI' ('Profil değiştirildi: ' + $cfg['profileName']) 'Info'
            }
        }
        Update-UIState
    }
})

$chkRoblox.Add_CheckedChanged({ Save-CurrentPrefs })
$chkDiscord.Add_CheckedChanged({ Save-CurrentPrefs })
$chkSteam.Add_CheckedChanged({ Save-CurrentPrefs })
$chkNotif.Add_CheckedChanged({ Save-CurrentPrefs })
$chkNetWatch.Add_CheckedChanged({ Save-CurrentPrefs })
$chkTray.Add_CheckedChanged({ Save-CurrentPrefs })

$btnSmart.Add_Click({
    $scriptPath = Join-Path $Base 'akilli_secici.ps1'
    if (Test-Path -LiteralPath $scriptPath) {
        $form.Hide()
        try {
            $proc = Start-Process -FilePath 'powershell.exe' -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File "' + $scriptPath + '"') -PassThru
            $proc.WaitForExit()
            # akilli_secici.ps1 ayar.ini dosyasini gunceller; config.json ile esitle
            $iniPath = Join-Path $Base 'ayar.ini'
            if (Test-Path -LiteralPath $iniPath) {
                foreach ($line in (Get-Content -LiteralPath $iniPath)) {
                    if ($line -match '^\s*profile\s*=\s*(.+?)\s*$') {
                        $newPf = $Matches[1]
                        if ($script:KacakProfiles.Contains($newPf)) {
                            $script:cfg['profile'] = $newPf
                            $script:cfg['profileName'] = $script:KacakProfiles[$newPf].Name
                            Save-KacakConfig $script:cfg | Out-Null
                        }
                    }
                }
            }
            $idx = [array]::IndexOf($profileFiles, $script:cfg['profile'])
            if ($idx -ge 0) { $cmbProfile.SelectedIndex = $idx }
        } finally {
            $form.Show()
            $form.Activate()
            Update-UIState
        }
    }
})

$btnCache.Add_Click({
    $res = Clear-RobloxCache
    switch ($res) {
        'ok'    { Notify-User 'KacakDPI' 'Roblox önbelleği temizlendi.' 'Info' }
        'empty' { [System.Windows.Forms.MessageBox]::Show('Temizlenecek Roblox önbelleği bulunamadı.', 'KacakDPI', 'OK', 'Information') | Out-Null }
        'fail'  { [System.Windows.Forms.MessageBox]::Show('Temizlenemedi. Roblox açık olabilir.', 'KacakDPI', 'OK', 'Warning') | Out-Null }
    }
})
$miCache.Add_Click({ $btnCache.PerformClick() })

$btnReport.Add_Click({
    $rp = Join-Path $Base 'sorun_raporu.ps1'
    if (Test-Path -LiteralPath $rp) {
        Start-Process -FilePath 'powershell.exe' -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File "' + $rp + '"')
    }
})
$miReport.Add_Click({ $btnReport.PerformClick() })

$btnPing.Add_Click({
    $lblLatency.Text = 'Ölçülüyor...'
    $form.Refresh()
    $hosts = Get-KacakTargetHosts -TargetKeys $cfg['targets']
    $res = Test-KacakQuickAccess -Hosts $hosts
    if ($res.Ok -gt 0) {
        $lblLatency.Text = 'Erişim: ' + $res.Ok + '/' + $res.Total + '  |  Ort: ' + $res.AvgMs + ' ms'
        $cfg['lastLatencyMs'] = $res.AvgMs
        Save-KacakConfig $cfg | Out-Null
    } else {
        $lblLatency.Text = 'Erişim yok (0/' + $res.Total + ')'
    }
})

$btnUpdate.Add_Click({
    $upd = Check-KacakUpdate
    if ($upd.State -eq 'NEW') {
        $ans = [System.Windows.Forms.MessageBox]::Show('Yeni sürüm mevcut: v' + $upd.Latest + '. İndirme sayfası açılsın mı?', 'KacakDPI Güncelleme', 'YesNo', 'Information')
        if ($ans -eq 'Yes' -and $upd.Url) { Start-Process $upd.Url }
    } elseif ($upd.State -eq 'OK') {
        [System.Windows.Forms.MessageBox]::Show('KacakDPI güncel (v' + $script:KacakVersion + ').', 'KacakDPI Güncelleme', 'OK', 'Information') | Out-Null
    } else {
        [System.Windows.Forms.MessageBox]::Show('Güncelleme kontrolü yapılamadı. İnternet bağlantınızı kontrol edin.', 'KacakDPI', 'OK', 'Warning') | Out-Null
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
        Notify-User 'KacakDPI' 'Arka planda sistem tepsisinde çalışmaya devam ediyor.' 'Info'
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
        $lblUptime.Text = ('Süre: {0:00}:{1:00}' -f [int][math]::Floor($elapsed.TotalMinutes), $elapsed.Seconds)
    }

    if ($script:AutoMode) {
        $appOpen = Test-KacakTargetAppRunning -TargetKeys $cfg['targets']
        if ($appOpen -and -not $running) {
            if (Start-KacakEngine -ProfileFile $cfg['profile']) {
                $script:EngineStartedByAuto = $true
                Notify-User 'KacakDPI Otomatik' ('Uygulama algılandı, aktif: ' + $cfg['profileName']) 'Info'
            }
        } elseif (-not $appOpen -and $running -and $script:EngineStartedByAuto) {
            Stop-KacakEngine
            $script:EngineStartedByAuto = $false
            Notify-User 'KacakDPI Otomatik' 'Uygulama kapandı, motor durduruldu.' 'Info'
        }
    }

    # Her 10 saniyede bir ag degisikligi kontrolu
    $script:NetCheckTick++
    if ($script:NetCheckTick -ge 5) {
        $script:NetCheckTick = 0
        $sig = Get-KacakNetworkSignature
        if ($sig -ne $script:LastNetSig) {
            $script:LastNetSig = $sig
            $lblFoot.Text = 'Ağ: ' + $sig
            $cfg['lastNetworkSig'] = $sig
            Save-KacakConfig $cfg | Out-Null
            if ($chkNetWatch.Checked) {
                Notify-User 'KacakDPI - Ağ Değişti' 'Yeni ağ algılandı. Gerekirse Akıllı Seçici ile profili yenileyin.' 'Warning'
            }
        }
    }

    Update-UIState
})
$timer.Start()

Update-UIState
Write-KacakLog 'KacakDPI GUI baslatildi.' 'INFO'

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
