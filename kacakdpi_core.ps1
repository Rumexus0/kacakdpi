# KacakDPI Core Engine Module (v2.0)
# Ortak ayar (config.json), loglama, ozel ikon, gizli arka plan calistirma,
# ag degisikligi algilama, bildirimler, coklu uygulama ve servis yonetimi.

$script:KacakBase = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$script:KacakVersion = '2.0'
$script:KacakRepo = 'Rumexus0/kacakdpi'
$script:KacakConfigPath = Join-Path $script:KacakBase 'config.json'
$script:KacakLegacyIniPath = Join-Path $script:KacakBase 'ayar.ini'
$script:KacakLogDir = Join-Path $script:KacakBase 'logs'
$script:KacakLogPath = Join-Path $script:KacakLogDir 'kacakdpi.log'
$script:KacakAssetsDir = Join-Path $script:KacakBase 'assets'
$script:KacakIconPath = Join-Path $script:KacakAssetsDir 'kacakdpi.ico'
$script:KacakServiceName = 'KacakDPI'

# Bilinen profiller (beyaz liste - yonetici izniyle guvenli calistirma icin)
$script:KacakProfiles = [ordered]@{
    'roblox_dnsredir_alternative.cmd'         = @{ Name = 'Google DNS';     Args = '-5 --set-ttl 5 --dns-addr 8.8.8.8 --dns-port 53 --dnsv6-addr 2001:4860:4860::8888 --dnsv6-port 53'; ShortDns = '8.8.8.8' }
    'roblox_dnsredir_alternative2.cmd'        = @{ Name = 'Cloudflare DNS'; Args = '-5 --set-ttl 5 --dns-addr 1.1.1.1 --dns-port 53 --dnsv6-addr 2606:4700:4700::1111 --dnsv6-port 53'; ShortDns = '1.1.1.1' }
    'roblox_dnsredir_alternative_adguard.cmd' = @{ Name = 'AdGuard DNS';    Args = '-5 --set-ttl 5 --dns-addr 94.140.14.14 --dns-port 53 --dnsv6-addr 2a10:50c0::ad1:ff --dnsv6-port 53'; ShortDns = '94.140.14.14' }
    'roblox_dnsredir.cmd'                     = @{ Name = 'Quad9 DNS';      Args = '-5 --set-ttl 5 --dns-addr 9.9.9.9 --dns-port 9953 --dnsv6-addr 2620:fe::fe --dnsv6-port 9953'; ShortDns = '9.9.9.9' }
    'roblox_mod_a.cmd'                        = @{ Name = 'Mod A';          Args = ''; ShortDns = 'Mod A' }
    'roblox_mod_b.cmd'                        = @{ Name = 'Mod B';          Args = ''; ShortDns = 'Mod B' }
    'roblox_mod_c.cmd'                        = @{ Name = 'Mod C';          Args = ''; ShortDns = 'Mod C' }
    'roblox_mod_d.cmd'                        = @{ Name = 'Mod D';          Args = ''; ShortDns = 'Mod D' }
}

# Desteklenen hedef oyun/uygulamalar
$script:KacakTargets = [ordered]@{
    'roblox'  = @{
        Label     = 'Roblox'
        Processes = @('RobloxPlayerBeta', 'RobloxStudioBeta', 'Windows10Universal')
        Hosts     = @('thumbnails.roblox.com', 'assetdelivery.roblox.com', 't0.rbxcdn.com', 'css.rbxcdn.com', 'www.roblox.com')
    }
    'discord' = @{
        Label     = 'Discord'
        Processes = @('Discord', 'DiscordPTB', 'DiscordCanary')
        Hosts     = @('discord.com', 'gateway.discord.gg', 'cdn.discordapp.com')
    }
    'steam'   = @{
        Label     = 'Steam'
        Processes = @('steam', 'steamwebhelper')
        Hosts     = @('store.steampowered.com', 'steamcommunity.com', 'cdn.akamai.steamstatic.com')
    }
}

# ------------------------------------------------------------------ LOGLAMA

function Write-KacakLog {
    param(
        [string]$Message,
        [ValidateSet('INFO', 'WARN', 'ERROR')][string]$Level = 'INFO'
    )
    try {
        if (-not (Test-Path -LiteralPath $script:KacakLogDir)) {
            New-Item -ItemType Directory -Path $script:KacakLogDir -Force | Out-Null
        }
        if (Test-Path -LiteralPath $script:KacakLogPath) {
            $fi = Get-Item -LiteralPath $script:KacakLogPath -ErrorAction SilentlyContinue
            if ($fi -and $fi.Length -gt 524288) {
                $bak = $script:KacakLogPath + '.bak'
                Move-Item -LiteralPath $script:KacakLogPath -Destination $bak -Force -ErrorAction SilentlyContinue
            }
        }
        $line = ('[{0}] [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message)
        Add-Content -LiteralPath $script:KacakLogPath -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue
    } catch {}
}

# ------------------------------------------------------------------ AYARLAR (config.json)

function Get-DefaultKacakConfig {
    return [ordered]@{
        version                    = $script:KacakVersion
        language                   = 'TR'
        profile                    = 'roblox_dnsredir_alternative2.cmd'
        profileName                = 'Cloudflare DNS'
        targets                    = @('roblox')
        notifications              = $true
        autoRefreshOnNetworkChange = $true
        minimizeToTray             = $true
        startMode                  = 'app'
        lastNetworkSig             = ''
        lastLatencyMs              = 0
        lastUpdated                = (Get-Date -Format 's')
    }
}

function Load-KacakConfig {
    $cfg = Get-DefaultKacakConfig
    if (Test-Path -LiteralPath $script:KacakConfigPath) {
        try {
            $raw = Get-Content -LiteralPath $script:KacakConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($k in @('language', 'profile', 'profileName', 'notifications', 'autoRefreshOnNetworkChange', 'minimizeToTray', 'startMode', 'lastNetworkSig', 'lastLatencyMs', 'lastUpdated')) {
                if ($null -ne $raw.$k) { $cfg[$k] = $raw.$k }
            }
            if ($raw.targets) {
                $cfg['targets'] = @($raw.targets | Where-Object { $script:KacakTargets.Contains($_) })
                if ($cfg['targets'].Count -eq 0) { $cfg['targets'] = @('roblox') }
            }
        } catch {
            Write-KacakLog ('config.json okunamadi: ' + $_.Exception.Message) 'WARN'
        }
    } elseif (Test-Path -LiteralPath $script:KacakLegacyIniPath) {
        # Eski ayar.ini dosyasindan otomatik gecis
        try {
            foreach ($line in (Get-Content -LiteralPath $script:KacakLegacyIniPath)) {
                if ($line -match '^\s*profile\s*=\s*(.+?)\s*$') {
                    $p = $Matches[1]
                    if ($script:KacakProfiles.Contains($p)) {
                        $cfg['profile'] = $p
                        $cfg['profileName'] = $script:KacakProfiles[$p].Name
                    }
                }
            }
            Save-KacakConfig $cfg | Out-Null
            Write-KacakLog 'ayar.ini icinden config.json dosyasina gecildi.' 'INFO'
        } catch {}
    }

    if (-not $script:KacakProfiles.Contains($cfg['profile'])) {
        $cfg['profile'] = 'roblox_dnsredir_alternative2.cmd'
        $cfg['profileName'] = 'Cloudflare DNS'
    }
    return $cfg
}

function Save-KacakConfig {
    param([hashtable]$Config)
    try {
        $Config['version'] = $script:KacakVersion
        $Config['lastUpdated'] = (Get-Date -Format 's')
        $json = $Config | ConvertTo-Json -Depth 4
        [IO.File]::WriteAllText($script:KacakConfigPath, $json, (New-Object Text.UTF8Encoding($false)))
        # Geriye donuk uyumluluk icin ayar.ini'yi de guncelle
        if ($Config['profile'] -and $script:KacakProfiles.Contains($Config['profile'])) {
            $name = $script:KacakProfiles[$Config['profile']].Name
            Set-Content -LiteralPath $script:KacakLegacyIniPath -Value @(('profile=' + $Config['profile']), ('name=' + $name)) -Encoding ASCII -Force -ErrorAction SilentlyContinue
        }
        return $true
    } catch {
        Write-KacakLog ('config.json yazilamadi: ' + $_.Exception.Message) 'ERROR'
        return $false
    }
}

# ------------------------------------------------------------------ OZEL IKON (assets\kacakdpi.ico)

function Ensure-KacakIcon {
    if (Test-Path -LiteralPath $script:KacakIconPath) { return $script:KacakIconPath }
    try {
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop
        if (-not (Test-Path -LiteralPath $script:KacakAssetsDir)) {
            New-Item -ItemType Directory -Path $script:KacakAssetsDir -Force | Out-Null
        }
        $size = 64
        $bmp = New-Object System.Drawing.Bitmap $size, $size
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $g.Clear([System.Drawing.Color]::Transparent)

        # Kalkan dis govde (koyu lacivert)
        $pts = @(
            [System.Drawing.PointF]::new(32, 4),
            [System.Drawing.PointF]::new(56, 14),
            [System.Drawing.PointF]::new(52, 40),
            [System.Drawing.PointF]::new(32, 60),
            [System.Drawing.PointF]::new(12, 40),
            [System.Drawing.PointF]::new(8, 14)
        )
        $brushBg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
            [System.Drawing.Point]::new(0, 0),
            [System.Drawing.Point]::new(64, 64),
            [System.Drawing.Color]::FromArgb(255, 16, 185, 129),
            [System.Drawing.Color]::FromArgb(255, 15, 23, 42)
        )
        $g.FillPolygon($brushBg, $pts)
        $penBorder = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 52, 211, 153)), 3
        $g.DrawPolygon($penBorder, $pts)

        # Ic "K" harfi
        $font = New-Object System.Drawing.Font 'Segoe UI', 24, ([System.Drawing.FontStyle]::Bold)
        $sf = New-Object System.Drawing.StringFormat
        $sf.Alignment = [System.Drawing.StringAlignment]::Center
        $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
        $rect = [System.Drawing.RectangleF]::new(0, 2, 64, 58)
        $g.DrawString('K', $font, [System.Drawing.Brushes]::White, $rect, $sf)

        $hIcon = $bmp.GetHicon()
        $icon = [System.Drawing.Icon]::FromHandle($hIcon)
        $fs = New-Object System.IO.FileStream $script:KacakIconPath, ([System.IO.FileMode]::Create)
        $icon.Save($fs)
        $fs.Close()
        $icon.Dispose()
        $font.Dispose()
        $penBorder.Dispose()
        $brushBg.Dispose()
        $g.Dispose()
        $bmp.Dispose()
        Write-KacakLog 'Ozel KacakDPI ikonu olusturuldu.' 'INFO'
        return $script:KacakIconPath
    } catch {
        Write-KacakLog ('Ikon olusturulamadi: ' + $_.Exception.Message) 'WARN'
        return $null
    }
}

# ------------------------------------------------------------------ GIZLI GOODBYEDPI MOTORU

function Get-KacakArch {
    if ([Environment]::Is64BitOperatingSystem) { return 'x86_64' }
    return 'x86'
}

function Get-KacakExePath {
    return (Join-Path (Join-Path $script:KacakBase (Get-KacakArch)) 'goodbyedpi.exe')
}

function Get-KacakProfileArgs {
    param([string]$ProfileFile)
    if (-not $script:KacakProfiles.Contains($ProfileFile)) { return $null }
    $direct = $script:KacakProfiles[$ProfileFile].Args
    if ($direct) { return $direct }
    # Uretilen Mod A-D .cmd icinden argumanlari oku
    $cmdPath = Join-Path $script:KacakBase $ProfileFile
    if (Test-Path -LiteralPath $cmdPath) {
        $txt = Get-Content -LiteralPath $cmdPath -Raw -ErrorAction SilentlyContinue
        if ($txt -match 'goodbyedpi\.exe\s+([^\r\n]+)') {
            return $Matches[1].Trim()
        }
    }
    return $null
}

function Get-KacakEngineProcess {
    return @(Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue)
}

function Test-KacakEngineRunning {
    return ((Get-KacakEngineProcess).Count -gt 0)
}

function Stop-KacakEngine {
    try {
        Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        for ($i = 0; $i -lt 20; $i++) {
            if ((Get-KacakEngineProcess).Count -eq 0) { break }
            Start-Sleep -Milliseconds 150
        }
        Write-KacakLog 'KacakDPI motoru durduruldu.' 'INFO'
    } catch {}
}

function Start-KacakEngine {
    param([string]$ProfileFile)
    $exe = Get-KacakExePath
    if (-not (Test-Path -LiteralPath $exe)) {
        Write-KacakLog ('goodbyedpi.exe bulunamadi: ' + $exe) 'ERROR'
        return $false
    }
    $argsStr = Get-KacakProfileArgs -ProfileFile $ProfileFile
    if (-not $argsStr) {
        Write-KacakLog ('Profil argumanlari okunamadi: ' + $ProfileFile) 'ERROR'
        return $false
    }
    Stop-KacakEngine
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $exe
        $psi.Arguments = $argsStr
        $psi.WorkingDirectory = (Split-Path -Parent $exe)
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
        [System.Diagnostics.Process]::Start($psi) | Out-Null

        for ($i = 0; $i -lt 16; $i++) {
            if (Test-KacakEngineRunning) { break }
            Start-Sleep -Milliseconds 150
        }
        Start-Sleep -Milliseconds 800
        $ok = Test-KacakEngineRunning
        if ($ok) { Write-KacakLog ('Motor gizli modda baslatildi: ' + $ProfileFile + ' (' + $argsStr + ')') 'INFO' }
        else { Write-KacakLog ('Motor baslatilamadi: ' + $ProfileFile) 'ERROR' }
        return $ok
    } catch {
        Write-KacakLog ('Motor baslatma hatasi: ' + $_.Exception.Message) 'ERROR'
        return $false
    }
}

# ------------------------------------------------------------------ AG IMZASI VE HEDEFLER

function Get-KacakNetworkSignature {
    try {
        $gw = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1
        if ($gw) {
            $adapter = Get-NetAdapter -InterfaceIndex $gw.InterfaceIndex -ErrorAction SilentlyContinue
            $aName = if ($adapter) { $adapter.Name } else { 'IF' + $gw.InterfaceIndex }
            return ($aName + '|' + $gw.NextHop)
        }
    } catch {}
    return 'unknown'
}

function Get-KacakTargetHosts {
    param([string[]]$TargetKeys)
    $hosts = New-Object System.Collections.Generic.List[string]
    if (-not $TargetKeys -or $TargetKeys.Count -eq 0) { $TargetKeys = @('roblox') }
    foreach ($k in $TargetKeys) {
        if ($script:KacakTargets.Contains($k)) {
            foreach ($h in $script:KacakTargets[$k].Hosts) {
                if (-not $hosts.Contains($h)) { $hosts.Add($h) }
            }
        }
    }
    return $hosts.ToArray()
}

function Test-KacakTargetAppRunning {
    param([string[]]$TargetKeys)
    if (-not $TargetKeys -or $TargetKeys.Count -eq 0) { $TargetKeys = @('roblox') }
    $procs = New-Object System.Collections.Generic.List[string]
    foreach ($k in $TargetKeys) {
        if ($script:KacakTargets.Contains($k)) {
            foreach ($p in $script:KacakTargets[$k].Processes) {
                if (-not $procs.Contains($p)) { $procs.Add($p) }
            }
        }
    }
    if ($procs.Count -eq 0) { return $false }
    $running = @(Get-Process -Name $procs.ToArray() -ErrorAction SilentlyContinue)
    return ($running.Count -gt 0)
}

function Test-KacakQuickAccess {
    param([string[]]$Hosts)
    if (-not $Hosts -or $Hosts.Count -eq 0) { $Hosts = $script:KacakTargets['roblox'].Hosts }
    $ok = 0; $totalMs = 0
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
    foreach ($h in ($Hosts | Select-Object -First 3)) {
        try {
            $r = [System.Net.HttpWebRequest]::Create('https://' + $h + '/')
            $r.Method = 'HEAD'
            $r.AllowAutoRedirect = $false
            $r.Proxy = $null
            $r.Timeout = 3500
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            try { $resp = $r.GetResponse(); $resp.Close(); $ok++; $totalMs += [int]$sw.ElapsedMilliseconds } catch {
                $ex = $_.Exception
                if ($ex.InnerException) { $ex = $ex.InnerException }
                if ($ex.Response) { $ex.Response.Close(); $ok++; $totalMs += [int]$sw.ElapsedMilliseconds }
            }
        } catch {}
    }
    $avg = if ($ok -gt 0) { [int]($totalMs / $ok) } else { 0 }
    return [pscustomobject]@{ Ok = $ok; Total = ([math]::Min(3, $Hosts.Count)); AvgMs = $avg }
}

# ------------------------------------------------------------------ SERVIS YONETIMI (KacakDPI)

function Get-KacakServices {
    return @(Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -in @($script:KacakServiceName, 'GoodbyeDPI') })
}

function Install-KacakService {
    param([string]$ProfileFile)
    $exe = Get-KacakExePath
    $argsStr = Get-KacakProfileArgs -ProfileFile $ProfileFile
    if (-not (Test-Path -LiteralPath $exe) -or -not $argsStr) { return $false }
    try {
        foreach ($svcName in @('GoodbyeDPI', $script:KacakServiceName)) {
            sc.exe stop $svcName | Out-Null
            sc.exe delete $svcName | Out-Null
        }
        $binPath = ('"{0}" {1}' -f $exe, $argsStr)
        sc.exe create $script:KacakServiceName binPath= $binPath start= "auto" | Out-Null
        sc.exe description $script:KacakServiceName "KacakDPI - Turkiye icin DNS ve DPI bypass hizmeti." | Out-Null
        sc.exe start $script:KacakServiceName | Out-Null
        Write-KacakLog ('Windows servisi kuruldu: ' + $script:KacakServiceName + ' (' + $ProfileFile + ')') 'INFO'
        return $true
    } catch {
        Write-KacakLog ('Servis kurulum hatasi: ' + $_.Exception.Message) 'ERROR'
        return $false
    }
}

function Remove-KacakServices {
    foreach ($svcName in @($script:KacakServiceName, 'GoodbyeDPI', 'WinDivert', 'WinDivert14')) {
        sc.exe stop $svcName | Out-Null
        sc.exe delete $svcName | Out-Null
    }
    Write-KacakLog 'Tum KacakDPI / GoodbyeDPI / WinDivert servisleri kaldirildi.' 'INFO'
}

# ------------------------------------------------------------------ ONBELLEK VE GUNCELLEME

function Clear-RobloxCache {
    $cacheDir = Join-Path $env:TEMP 'Roblox'
    if (-not (Test-Path -LiteralPath $cacheDir)) { return 'empty' }
    try {
        Remove-Item -LiteralPath $cacheDir -Recurse -Force -ErrorAction Stop
        Write-KacakLog 'Roblox onbellegi temizlendi.' 'INFO'
        return 'ok'
    } catch {
        Write-KacakLog ('Roblox onbellegi temizlenemedi: ' + $_.Exception.Message) 'WARN'
        return 'fail'
    }
}

function Check-KacakUpdate {
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
    $latest = $null
    try {
        $x = (Invoke-WebRequest -Uri ('https://github.com/' + $script:KacakRepo + '/releases.atom') -UseBasicParsing -TimeoutSec 10).RawContent
        if ($x -match '/releases/tag/v?([0-9][0-9.]*[0-9])') { $latest = $Matches[1] }
    } catch {}
    if (-not $latest) {
        try {
            $j = Invoke-RestMethod -Uri ('https://api.github.com/repos/' + $script:KacakRepo + '/releases/latest') -Headers @{ 'User-Agent' = 'kacakdpi' } -TimeoutSec 10
            if ($j.tag_name -match '([0-9][0-9.]*[0-9])') { $latest = $Matches[1] }
        } catch {}
    }
    if (-not $latest) { return [pscustomobject]@{ State = 'ERR'; Latest = ''; Url = '' } }
    $url = 'https://github.com/' + $script:KacakRepo + '/releases/latest'
    try {
        if ([version]$latest -gt [version]$script:KacakVersion) {
            return [pscustomobject]@{ State = 'NEW'; Latest = $latest; Url = $url }
        }
        return [pscustomobject]@{ State = 'OK'; Latest = $latest; Url = $url }
    } catch {
        return [pscustomobject]@{ State = 'OK'; Latest = $latest; Url = $url }
    }
}
