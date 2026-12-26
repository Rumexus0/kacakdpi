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

# KacakDPI profil katalogu (harici .cmd dosyasi gerektirmez)
# Turkiye ISP'lerinde hem IPv4 hem IPv6 DNS zehirlenmesini engellemek icin --dnsv6-addr korunur.
$script:KacakProfiles = [ordered]@{
    'yandex_quic' = @{ Name = 'Yandex 1253 (-9)';   Args = '-9 --set-ttl 5 --dns-addr 77.88.8.8 --dns-port 1253 --dnsv6-addr 2a02:6b8::feed:0ff --dnsv6-port 1253'; ShortDns = '77.88.8.8:1253'; Base = $true }
    'quad9_quic'  = @{ Name = 'Quad9 9953 (-9)';    Args = '-9 --set-ttl 5 --dns-addr 9.9.9.9 --dns-port 9953 --dnsv6-addr 2620:fe::fe --dnsv6-port 9953'; ShortDns = '9.9.9.9:9953'; Base = $true }
    'cf_quic'     = @{ Name = 'Cloudflare (-9)';    Args = '-9 --set-ttl 5 --dns-addr 1.1.1.1 --dns-port 53 --dnsv6-addr 2606:4700:4700::1111 --dnsv6-port 53'; ShortDns = '1.1.1.1 (-9)'; Base = $true }
    'google_quic' = @{ Name = 'Google DNS (-9)';    Args = '-9 --set-ttl 5 --dns-addr 8.8.8.8 --dns-port 53 --dnsv6-addr 2001:4860:4860::8888 --dnsv6-port 53'; ShortDns = '8.8.8.8 (-9)'; Base = $true }
    'yandex_1253' = @{ Name = 'Yandex 1253 (-5)';   Args = '-5 --set-ttl 5 --dns-addr 77.88.8.8 --dns-port 1253 --dnsv6-addr 2a02:6b8::feed:0ff --dnsv6-port 1253'; ShortDns = '77.88.8.8:1253'; Base = $true }
    'quad9'       = @{ Name = 'Quad9 9953 (-5)';    Args = '-5 --set-ttl 5 --dns-addr 9.9.9.9 --dns-port 9953 --dnsv6-addr 2620:fe::fe --dnsv6-port 9953'; ShortDns = '9.9.9.9:9953'; Base = $true }
    'google'      = @{ Name = 'Google DNS (-5)';    Args = '-5 --set-ttl 5 --dns-addr 8.8.8.8 --dns-port 53 --dnsv6-addr 2001:4860:4860::8888 --dnsv6-port 53'; ShortDns = '8.8.8.8'; Base = $true }
    'cloudflare'  = @{ Name = 'Cloudflare (-5)';    Args = '-5 --set-ttl 5 --dns-addr 1.1.1.1 --dns-port 53 --dnsv6-addr 2606:4700:4700::1111 --dnsv6-port 53'; ShortDns = '1.1.1.1'; Base = $true }
    'adguard'     = @{ Name = 'AdGuard DNS (-5)';   Args = '-5 --set-ttl 5 --dns-addr 94.140.14.14 --dns-port 53 --dnsv6-addr 2a10:50c0::ad1:ff --dnsv6-port 53'; ShortDns = '94.140.14.14'; Base = $true }
    'mod_a'       = @{ Name = 'Mod A (wrong-seq)';       Args = '-6 --set-ttl 5 --dns-addr 9.9.9.9 --dns-port 9953 --dnsv6-addr 2620:fe::fe --dnsv6-port 9953'; ShortDns = '9.9.9.9 + -6'; Base = $false }
    'mod_b'       = @{ Name = 'Mod B (wrong-chksum)';    Args = '-7 --set-ttl 5 --dns-addr 9.9.9.9 --dns-port 9953 --dnsv6-addr 2620:fe::fe --dnsv6-port 9953'; ShortDns = '9.9.9.9 + -7'; Base = $false }
    'mod_c'       = @{ Name = 'Mod C (seq+chksum+QUIC)'; Args = '-9 --set-ttl 5 --dns-addr 9.9.9.9 --dns-port 9953 --dnsv6-addr 2620:fe::fe --dnsv6-port 9953'; ShortDns = '9.9.9.9 + -9'; Base = $false }
    'mod_d'       = @{ Name = 'Mod D (parcalama)';       Args = '-4 --dns-addr 9.9.9.9 --dns-port 9953 --dnsv6-addr 2620:fe::fe --dnsv6-port 9953'; ShortDns = '9.9.9.9 + -4'; Base = $false }
}

$script:KacakLegacyMap = @{
    'roblox_dnsredir_alternative.cmd'         = 'google'
    'roblox_dnsredir_alternative2.cmd'        = 'cloudflare'
    'roblox_dnsredir_alternative_adguard.cmd' = 'adguard'
    'roblox_dnsredir.cmd'                     = 'quad9'
    'roblox_mod_a.cmd'                        = 'mod_a'
    'roblox_mod_b.cmd'                        = 'mod_b'
    'roblox_mod_c.cmd'                        = 'mod_c'
    'roblox_mod_d.cmd'                        = 'mod_d'
}

# Desteklenen hedef oyun/uygulamalar
$script:KacakTargets = [ordered]@{
    'roblox'  = @{
        Label     = 'Roblox'
        Processes = @('RobloxPlayerBeta', 'RobloxStudioBeta', 'Windows10Universal')
        Hosts     = @('www.roblox.com', 'apis.roblox.com', 'games.roblox.com', 'thumbnails.roblox.com', 'assetdelivery.roblox.com', 't0.rbxcdn.com', 'css.rbxcdn.com')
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
        profile                    = 'cloudflare'
        profileName                = 'Cloudflare DNS'
        targets                    = @('roblox')
        notifications              = $true
        autoRefreshOnNetworkChange = $true
        minimizeToTray             = $true
        startMode                  = 'gui'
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
    }

    if ($script:KacakLegacyMap.ContainsKey($cfg['profile'])) {
        $cfg['profile'] = $script:KacakLegacyMap[$cfg['profile']]
    }
    if (-not $script:KacakProfiles.Contains($cfg['profile'])) {
        $cfg['profile'] = 'cloudflare'
    }
    $cfg['profileName'] = $script:KacakProfiles[$cfg['profile']].Name
    return $cfg
}

function Save-KacakConfig {
    param([hashtable]$Config)
    try {
        if ($script:KacakLegacyMap.ContainsKey($Config['profile'])) {
            $Config['profile'] = $script:KacakLegacyMap[$Config['profile']]
        }
        $Config['version'] = $script:KacakVersion
        $Config['lastUpdated'] = (Get-Date -Format 's')
        if ($Config['profile'] -and $script:KacakProfiles.Contains($Config['profile'])) {
            $Config['profileName'] = $script:KacakProfiles[$Config['profile']].Name
        }
        $json = $Config | ConvertTo-Json -Depth 4
        [IO.File]::WriteAllText($script:KacakConfigPath, $json, (New-Object Text.UTF8Encoding($false)))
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
    if ($script:KacakLegacyMap.ContainsKey($ProfileFile)) {
        $ProfileFile = $script:KacakLegacyMap[$ProfileFile]
    }
    if (-not $script:KacakProfiles.Contains($ProfileFile)) { return $null }
    # Eger Akilli Secici dinamik bir mod+DNS kombinasyonu kaydettiyse onu kullan
    if ($ProfileFile -like 'mod_*' -and (Test-Path -LiteralPath $script:KacakConfigPath)) {
        try {
            $raw = Get-Content -LiteralPath $script:KacakConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($raw.profile -eq $ProfileFile -and $raw.customArgs) {
                return [string]$raw.customArgs
            }
        } catch {}
    }
    return $script:KacakProfiles[$ProfileFile].Args
}

function Start-KacakEngineRaw {
    param([string]$ArgsStr, [string]$Label = 'custom')
    $exe = Get-KacakExePath
    if (-not (Test-Path -LiteralPath $exe) -or -not $ArgsStr) { return $false }
    Stop-KacakEngine
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $exe
        $psi.Arguments = $ArgsStr
        $psi.WorkingDirectory = (Split-Path -Parent $exe)
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
        [System.Diagnostics.Process]::Start($psi) | Out-Null

        for ($i = 0; $i -lt 20; $i++) {
            if (Test-KacakEngineRunning) { break }
            Start-Sleep -Milliseconds 150
        }
        Start-Sleep -Milliseconds 1500
        $ok = Test-KacakEngineRunning
        if ($ok) { Write-KacakLog ("Motor gizli modda baslatildi: $Label ($ArgsStr)") 'INFO' }
        else { Write-KacakLog ("Motor baslatilamadi: $Label") 'ERROR' }
        return $ok
    } catch {
        Write-KacakLog ("Motor baslatma hatasi: $($_.Exception.Message)") 'ERROR'
        return $false
    }
}

# ------------------------------------------------------------------ AKILLI SECICI & RAPOR (YERLESIK)

function Invoke-KacakSmartPicker {
    param(
        [string[]]$TargetKeys = @('roblox', 'discord', 'steam'),
        [scriptblock]$OnProgress = $null
    )
    $hosts = Get-KacakTargetHosts -TargetKeys $TargetKeys
    $wasRunning = Test-KacakEngineRunning
    $results = @()

    # 1. Asama: 4+ temel DNS profili tum hedef sitelere karsi test edilir (tam sonuc veren 2. turda dogrulanir)
    $baseProfiles = @($script:KacakProfiles.Keys | Where-Object { $script:KacakProfiles[$_].Base })
    foreach ($pk in $baseProfiles) {
        $pName = $script:KacakProfiles[$pk].Name
        $pArgs = $script:KacakProfiles[$pk].Args
        if ($OnProgress) { & $OnProgress ("Test ediliyor: $pName ($($hosts.Count) site)...") }
        if (-not (Start-KacakEngineRaw -ArgsStr $pArgs -Label $pk)) { continue }
        ipconfig /flushdns | Out-Null
        $r = Test-KacakQuickAccess -Hosts $hosts
        if ($r.Ok -eq $r.Total) {
            ipconfig /flushdns | Out-Null
            $r2 = Test-KacakQuickAccess -Hosts $hosts
            $okMin = [math]::Min($r.Ok, $r2.Ok)
            $avgMs = [int](($r.AvgMs + $r2.AvgMs) / 2)
            $r = [pscustomobject]@{ Ok = $okMin; Total = $r.Total; AvgMs = $avgMs }
        }
        Stop-KacakEngine
        $results += [pscustomobject]@{ Key = $pk; Name = $pName; Args = $pArgs; Ok = $r.Ok; Total = $r.Total; AvgMs = $r.AvgMs }
        if ($OnProgress) { & $OnProgress ("  $pName -> $($r.Ok)/$($r.Total) site, ort $($r.AvgMs) ms") }
    }

    # 2. Asama: Hicbir profil tum siteleri acamadiysa en iyi DNS profilini temel alip ek bypass modlarini dene
    $bestBase = $results | Sort-Object @{ Expression = 'Ok'; Descending = $true }, @{ Expression = 'AvgMs'; Descending = $false } | Select-Object -First 1
    $bestOk = if ($bestBase) { $bestBase.Ok } else { 0 }
    if ($bestBase -and $bestOk -lt $hosts.Count) {
        $mods = @(
            @{ Key = 'mod_a'; Label = 'Mod A (wrong-seq)';       Flag = '-6 --set-ttl 5' },
            @{ Key = 'mod_b'; Label = 'Mod B (wrong-chksum)';    Flag = '-7 --set-ttl 5' },
            @{ Key = 'mod_c'; Label = 'Mod C (seq+chksum+QUIC)'; Flag = '-9 --set-ttl 5' },
            @{ Key = 'mod_d'; Label = 'Mod D (parcalama)';       Flag = '-4' }
        )
        foreach ($m in $mods) {
            $modArgs = [regex]::Replace($bestBase.Args, '-(5|9)(\s+--set-ttl\s+\d+)?', $m.Flag)
            $fullName = "$($m.Label) + $($bestBase.Name)"
            if ($OnProgress) { & $OnProgress ("Ek mod deneniyor: $fullName...") }
            if (-not (Start-KacakEngineRaw -ArgsStr $modArgs -Label $m.Key)) { continue }
            ipconfig /flushdns | Out-Null
            $r = Test-KacakQuickAccess -Hosts $hosts
            Stop-KacakEngine
            $results += [pscustomobject]@{ Key = $m.Key; Name = $fullName; Args = $modArgs; Ok = $r.Ok; Total = $r.Total; AvgMs = $r.AvgMs }
            if ($OnProgress) { & $OnProgress ("  $fullName -> $($r.Ok)/$($r.Total) site, ort $($r.AvgMs) ms") }
            if ($r.Ok -eq $r.Total) { break }
        }
    }

    $winner = $results | Where-Object { $_.Ok -gt 0 } | Sort-Object @{ Expression = 'Ok'; Descending = $true }, @{ Expression = 'AvgMs'; Descending = $false } | Select-Object -First 1
    if ($winner) {
        $cfg = Load-KacakConfig
        $cfg['profile'] = $winner.Key
        $cfg['profileName'] = $winner.Name
        $cfg['lastLatencyMs'] = $winner.AvgMs
        if ($winner.Key -like 'mod_*') {
            $cfg['customArgs'] = $winner.Args
        } else {
            $cfg.Remove('customArgs') | Out-Null
        }
        Save-KacakConfig $cfg | Out-Null
        Write-KacakLog ("Akilli Secici secimi: $($winner.Name) ($($winner.Ok)/$($winner.Total), $($winner.AvgMs) ms)") 'INFO'
    } elseif ($wasRunning) {
        $cfg = Load-KacakConfig
        Start-KacakEngine -ProfileFile $cfg['profile'] | Out-Null
    }
    return [pscustomobject]@{ Winner = $winner; All = $results }
}

function New-KacakDiagnosticReport {
    param([string[]]$TargetKeys = @('roblox'))
    $cfg = Load-KacakConfig
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $av = @(Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName AntiVirusProduct -ErrorAction SilentlyContinue)
    $svcs = @(Get-KacakServices)
    $hosts = Get-KacakTargetHosts -TargetKeys $TargetKeys
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('=== KacakDPI Tani Raporu ===')
    $lines.Add('Tarih: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm'))
    $lines.Add('Surum: v' + $script:KacakVersion)
    $lines.Add('Profil: ' + $cfg['profileName'] + ' (' + $cfg['profile'] + ')')
    $lines.Add('Windows: ' + $(if ($os) { $os.Caption + ' ' + $os.Version + ' (' + $os.OSArchitecture + ')' } else { 'bilinmiyor' }))
    $lines.Add('PowerShell: ' + $PSVersionTable.PSVersion.ToString())
    $lines.Add('Motor: ' + $(if (Test-KacakEngineRunning) { 'CALISIYOR' } else { 'kapali' }))
    $lines.Add('Servis: ' + $(if ($svcs.Count -gt 0) { ($svcs | ForEach-Object { $_.Name + ':' + $_.Status }) -join ', ' } else { 'kurulu degil' }))
    $lines.Add('Antivirus: ' + $(if ($av.Count -gt 0) { ($av | ForEach-Object { $_.displayName }) -join ', ' } else { 'okunamadi' }))
    $lines.Add('--- Site Erisim Testi ---')
    $r = Test-KacakQuickAccess -Hosts $hosts
    $lines.Add("Ozet: $($r.Ok)/$($r.Total) erisilebilir, ort $($r.AvgMs) ms")
    $outPath = Join-Path $script:KacakBase 'rapor.txt'
    [IO.File]::WriteAllLines($outPath, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($true)))
    return [pscustomobject]@{ Path = $outPath; Text = ($lines.ToArray() -join "`r`n") }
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
    $argsStr = Get-KacakProfileArgs -ProfileFile $ProfileFile
    if (-not $argsStr) {
        Write-KacakLog ('Profil argumanlari okunamadi: ' + $ProfileFile) 'ERROR'
        return $false
    }
    return (Start-KacakEngineRaw -ArgsStr $argsStr -Label $ProfileFile)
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
    if (-not $Hosts -or $Hosts.Count -eq 0) {
        $Hosts = Get-KacakTargetHosts -TargetKeys @('roblox', 'discord', 'steam')
    }
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
    $dnsTimeoutMs = 4000
    $httpTimeoutMs = 5000

    # Tum siteleri AYNI ANDA DNS + HTTPS olarak test et
    $jobs = @()
    foreach ($h in $Hosts) {
        $da = $null
        try { $da = [System.Net.Dns]::BeginGetHostAddresses($h, $null, $null) } catch {}
        $jobs += [pscustomobject]@{
            Host = $h; DAsync = $da; DDone = $false; DOk = $false; DMs = 0
            Req = $null; HAsync = $null; HDone = $false; HMs = 0; Ok = $false
        }
    }

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $dnsTimeoutMs) {
        $allDone = $true
        foreach ($j in $jobs) {
            if ($j.DAsync -and -not $j.DDone) {
                if ($j.DAsync.IsCompleted) { $j.DDone = $true; $j.DMs = [int]$sw.ElapsedMilliseconds }
                else { $allDone = $false }
            }
        }
        if ($allDone) { break }
        Start-Sleep -Milliseconds 30
    }
    foreach ($j in $jobs) {
        if ($j.DDone) {
            try { if (([System.Net.Dns]::EndGetHostAddresses($j.DAsync)).Count -gt 0) { $j.DOk = $true } } catch {}
        }
    }

    foreach ($j in $jobs) {
        if (-not $j.DOk) { continue }
        try {
            $r = [System.Net.HttpWebRequest]::Create('https://' + $j.Host + '/')
            $r.Method = 'HEAD'
            $r.AllowAutoRedirect = $false
            $r.Proxy = $null
            $r.UserAgent = 'KacakDPI-Test'
            $j.Req = $r
            $j.HAsync = $r.BeginGetResponse($null, $null)
        } catch {}
    }

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $httpTimeoutMs) {
        $allDone = $true
        foreach ($j in $jobs) {
            if ($j.HAsync -and -not $j.HDone) {
                if ($j.HAsync.IsCompleted) { $j.HDone = $true; $j.HMs = [int]$sw.ElapsedMilliseconds }
                else { $allDone = $false }
            }
        }
        if ($allDone) { break }
        Start-Sleep -Milliseconds 30
    }

    $ok = 0; $totalMs = 0
    foreach ($j in $jobs) {
        if ($j.HAsync) {
            if ($j.HDone) {
                try {
                    $resp = $j.Req.EndGetResponse($j.HAsync)
                    $j.Ok = $true
                    $resp.Close()
                } catch {
                    $ex = $_.Exception
                    if ($ex.InnerException) { $ex = $ex.InnerException }
                    if ($ex.Response) { $j.Ok = $true; $ex.Response.Close() }
                }
            } else {
                try { $j.Req.Abort() } catch {}
            }
        }
        if ($j.Ok) { $ok++; $totalMs += ($j.DMs + $j.HMs) }
    }
    $avg = if ($ok -gt 0) { [int]($totalMs / $ok) } else { 0 }
    return [pscustomobject]@{ Ok = $ok; Total = $jobs.Count; AvgMs = $avg }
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
