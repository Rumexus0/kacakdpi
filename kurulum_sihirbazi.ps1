# KacakDPI - Soru-Cevap Kurulum Sihirbazi (v1.3)
# Ilk acilista veya menu uzerinden calisir. Kullaniciya adim adim sorular sorarak
# en uygun profili bulur, onbellegi temizler ve tercih edilen calisma modunu ayarlar.

param(
    [ValidateSet('TR', 'EN')]
    [string]$Lang = 'TR'
)

$ErrorActionPreference = 'SilentlyContinue'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

$Base = $PSScriptRoot
if (-not $Base) { $Base = (Get-Location).Path }
$IniFile = Join-Path $Base 'ayar.ini'

# ------------------------------------------------------------------ GORUNUM

$kutu = $false
try {
    $cp = [Console]::OutputEncoding.CodePage
    if (@(65001, 857, 850, 437) -contains $cp) { $kutu = $true }
} catch {}
if ($kutu) {
    $cH = [string][char]0x2500; $cV = [string][char]0x2502
    $cTL = [string][char]0x250C; $cTR = [string][char]0x2510
    $cBL = [string][char]0x2514; $cBR = [string][char]0x2518
} else {
    $cH = '-'; $cV = '|'; $cTL = '+'; $cTR = '+'; $cBL = '+'; $cBR = '+'
}
$W = 80

function Write-BoxLine([string]$t, [string]$renk, [string]$kenar) {
    if ($t.Length -gt ($W - 4)) { $t = $t.Substring(0, $W - 4) }
    Write-Host ($cV + ' ') -NoNewline -ForegroundColor $kenar
    Write-Host $t.PadRight($W - 4) -NoNewline -ForegroundColor $renk
    Write-Host (' ' + $cV) -ForegroundColor $kenar
}

function Write-Banner([string]$baslik, [string[]]$satirlar, [string]$kenar) {
    Write-Host ($cTL + ($cH * ($W - 2)) + $cTR) -ForegroundColor $kenar
    Write-BoxLine $baslik 'White' $kenar
    if ($satirlar) {
        Write-BoxLine '' 'Gray' $kenar
        foreach ($s in $satirlar) { Write-BoxLine $s 'Gray' $kenar }
    }
    Write-Host ($cBL + ($cH * ($W - 2)) + $cBR) -ForegroundColor $kenar
}

function Write-Step([string]$no, [string]$ad) {
    Write-Host ''
    Write-Host ($cH + $cH + ' ') -NoNewline -ForegroundColor DarkCyan
    Write-Host ('[' + $no + '] ' + $ad + ' ') -NoNewline -ForegroundColor Cyan
    $kalan = $W - 7 - $no.Length - $ad.Length
    if ($kalan -lt 2) { $kalan = 2 }
    Write-Host ($cH * $kalan) -ForegroundColor DarkCyan
}

function Read-Yn([bool]$defaultYes = $true) {
    try {
        while ($true) {
            $k = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
            if ($k.VirtualKeyCode -eq 13) { if ($defaultYes) { return 'E' } else { return 'H' } }
            $c = [string]$k.Character
            if ($c -match '^[EeYy]$') { return 'E' }
            if ($c -match '^[HhNn]$') { return 'H' }
        }
    } catch {
        $a = Read-Host ' (E/H)'
        if ($a -match '^\s*[EeYy]') { return 'E' }
        if ($a -match '^\s*[HhNn]') { return 'H' }
        if ($defaultYes) { return 'E' } else { return 'H' }
    }
}

function Ask-Yn([string]$soru, [bool]$defaultYes = $true) {
    $yesLbl = if ($Lang -eq 'EN') { 'Yes' } else { 'Evet' }
    $noLbl  = if ($Lang -eq 'EN') { 'No' }  else { 'Hayir' }
    $yKey   = if ($Lang -eq 'EN') { '[Y]' } else { '[E]' }
    $nKey   = if ($Lang -eq 'EN') { '[N]' } else { '[H]' }
    Write-Host ('   ' + $soru + '  ') -NoNewline
    Write-Host $yKey -NoNewline -ForegroundColor Green
    if ($defaultYes) { Write-Host (' ' + $yesLbl + ' (Enter)   ') -NoNewline } else { Write-Host (' ' + $yesLbl + '   ') -NoNewline }
    Write-Host $nKey -NoNewline -ForegroundColor Red
    if ($defaultYes) { Write-Host (' ' + $noLbl + ' : ') -NoNewline } else { Write-Host (' ' + $noLbl + ' (Enter) : ') -NoNewline }
    $s = Read-Yn $defaultYes
    if ($s -eq 'E') { Write-Host $yesLbl -ForegroundColor Green; return $true }
    Write-Host $noLbl -ForegroundColor Yellow
    return $false
}

function Read-Choice([string[]]$valid) {
    try {
        while ($true) {
            $k = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
            $c = ([string]$k.Character).ToUpper()
            if ($valid -contains $c) { Write-Host $c -ForegroundColor Green; return $c }
        }
    } catch {
        while ($true) {
            $a = (Read-Host ('   Secim (' + ($valid -join '/') + ')')).Trim().ToUpper()
            if ($valid -contains $a) { return $a }
        }
    }
}

function Get-AktifAv {
    $liste = @()
    try { $av = @(Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName AntiVirusProduct -ErrorAction Stop) } catch { return @() }
    foreach ($a in $av) {
        $durum = [int]$a.productState
        if (($durum -band 0x1000) -eq 0) { continue }
        $yol = [Environment]::ExpandEnvironmentVariables([string]$a.pathToSignedProductExe)
        if ($yol -match '^[A-Za-z]:\\' -and -not (Test-Path -LiteralPath $yol)) { continue }
        $liste += [string]$a.displayName
    }
    return $liste
}

function Save-Profil([string]$dosya, [string]$ad) {
    Set-Content -LiteralPath $IniFile -Value @(('profile=' + $dosya), ('name=' + $ad)) -Encoding ASCII -Force
}

function Read-SavedProfil {
    if (-not (Test-Path -LiteralPath $IniFile)) { return $null }
    $p = ''; $n = ''
    foreach ($s in (Get-Content -LiteralPath $IniFile)) {
        if ($s -match '^\s*profile\s*=\s*(.+?)\s*$') { $p = $Matches[1] }
        if ($s -match '^\s*name\s*=\s*(.+?)\s*$') { $n = $Matches[1] }
    }
    if ($p -and (Test-Path -LiteralPath (Join-Path $Base $p))) {
        return [pscustomobject]@{ Dosya = $p; Ad = $n }
    }
    return $null
}

# ------------------------------------------------------------------ ANA AKIS

Clear-Host
if ($Lang -eq 'EN') {
    Write-Banner 'KacakDPI  -  Interactive Setup Wizard (v1.3)' @(
        'Welcome! This wizard will configure KacakDPI step by step.',
        'Just answer the questions below to get started.'
    ) 'DarkCyan'
} else {
    Write-Banner 'KacakDPI  -  Soru-Cevap Kurulum Sihirbazi (v1.3)' @(
        'Hos geldiniz! Bu sihirbaz KacakDPI ayarlarini adim adim yapacak.',
        'Asagidaki sorulari yanitlayarak kurulumu kolayca tamamlayabilirsiniz.'
    ) 'DarkCyan'
}

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    Write-Host ''
    Write-Host '[HATA] Yonetici izni gerekli. DNSTEST.bat veya kurulum.bat dosyasini kullanin.' -ForegroundColor Red
    exit 1
}

# --- ADIM 1: Antivirus ve Sistem On Kontrolu ---
Write-Step '1/5' $(if ($Lang -eq 'EN') { 'System & Antivirus Check' } else { 'Sistem ve Antivirus Kontrolu' })
$avList = @(Get-AktifAv)
if ($avList.Count -gt 0) {
    Write-Host ('   Etkin antivirus: ' + ($avList -join ', ')) -ForegroundColor Yellow
} else {
    Write-Host '   Etkin antivirus bilgisi alinamadi (sorun yok).' -ForegroundColor DarkGray
}
$mp = @()
try { $mp = @(Get-MpThreatDetection | Where-Object { (($_.Resources -join ' ') -match 'goodbyedpi|windivert') }) } catch {}
if ($mp.Count -gt 0) {
    Write-Host '   [!] Windows Defender GoodbyeDPI/WinDivert dosyasini karantinaya almis olabilir.' -ForegroundColor Red
    Write-Host '       Windows Guvenligi > Koruma gecmisi bolumunden geri yukleyip bu klasoru dislamaya ekleyin.' -ForegroundColor Yellow
} else {
    Write-Host '   [ OK ] Defender karantinasinda GoodbyeDPI/WinDivert engeli gorunmedi.' -ForegroundColor Green
}

# --- ADIM 2: Roblox Onbellek Temizleme ---
Write-Step '2/5' $(if ($Lang -eq 'EN') { 'Roblox Cache Cleanup' } else { 'Roblox Onbellek Temizleme' })
Write-Host ($(if ($Lang -eq 'EN') { '   Clearing old Roblox cache fixes broken/blank icons and avatars.' } else { '   Eski bozuk onbellek temizlenirse menuler/avatarlar daha saglikli yuklenir.' })) -ForegroundColor DarkGray
if (Ask-Yn $(if ($Lang -eq 'EN') { 'Clear Roblox cache (%TEMP%\Roblox) now?' } else { 'Roblox onbellegi (%TEMP%\Roblox) simdi temizlensin mi?' }) $true) {
    $cacheDir = Join-Path $env:TEMP 'Roblox'
    if (Test-Path -LiteralPath $cacheDir) {
        try {
            Remove-Item -LiteralPath $cacheDir -Recurse -Force -ErrorAction Stop
            Write-Host '   [ OK ] Roblox onbellegi temizlendi.' -ForegroundColor Green
        } catch {
            Write-Host '   [ !! ] Temizlenemedi. Roblox acik olabilir, kapatip menuden (8) deneyebilirsiniz.' -ForegroundColor Yellow
        }
    } else {
        Write-Host '   [i] Temizlenecek Roblox onbellek klasoru bulunamadi.' -ForegroundColor DarkGray
    }
}

# --- ADIM 3: Profil Secimi (Otomatik vs Elle) ---
Write-Step '3/5' $(if ($Lang -eq 'EN') { 'DNS Profile Selection' } else { 'DNS Profil Secimi' })
Write-Host '   [1] Akilli Secici ile otomatik bul (Onerilen, 2-5 dk)' -ForegroundColor Green
Write-Host '   [2] Kendim elle sec (Google / Cloudflare / AdGuard / Quad9)' -ForegroundColor Gray
Write-Host ''
Write-Host '   Seciminiz (1/2): ' -NoNewline
$pSecim = Read-Choice @('1', '2')

$secilenProfil = $null
if ($pSecim -eq '1') {
    $akilli = Join-Path $Base 'akilli_secici.ps1'
    if (Test-Path -LiteralPath $akilli) {
        & powershell -NoProfile -ExecutionPolicy Bypass -File $akilli
        if ($LASTEXITCODE -eq 0) {
            $secilenProfil = Read-SavedProfil
        } else {
            Write-Host '   [ !! ] Akilli Secici bir profil secemedi. Elle secebilirsiniz.' -ForegroundColor Yellow
        }
    } else {
        Write-Host '   [HATA] akilli_secici.ps1 bulunamadi.' -ForegroundColor Red
    }
}

if (-not $secilenProfil) {
    Write-Host ''
    Write-Host '   Kullanmak istediginiz DNS profilini secin:' -ForegroundColor Cyan
    Write-Host '   [1] Google DNS     (8.8.8.8)'
    Write-Host '   [2] Cloudflare DNS (1.1.1.1)'
    Write-Host '   [3] AdGuard DNS    (94.140.14.14)'
    Write-Host '   [4] Quad9 DNS      (9.9.9.9)'
    Write-Host '   Seciminiz (1-4): ' -NoNewline
    $elle = Read-Choice @('1', '2', '3', '4')
    switch ($elle) {
        '1' { Save-Profil 'roblox_dnsredir_alternative.cmd' 'Google DNS' }
        '2' { Save-Profil 'roblox_dnsredir_alternative2.cmd' 'Cloudflare DNS' }
        '3' { Save-Profil 'roblox_dnsredir_alternative_adguard.cmd' 'AdGuard DNS' }
        '4' { Save-Profil 'roblox_dnsredir.cmd' 'Quad9 DNS' }
    }
    $secilenProfil = Read-SavedProfil
    if ($secilenProfil) {
        Write-Host ('   [ OK ] Kaydedildi: ' + $secilenProfil.Ad) -ForegroundColor Green
    }
}

# --- ADIM 4: Calisma Sekli ---
Write-Step '4/5' $(if ($Lang -eq 'EN') { 'Startup Mode' } else { 'Calisma Sekli' })
Write-Host '   KacakDPI nasil calissin?' -ForegroundColor Cyan
Write-Host '   [1] Modern Kontrol Paneli + Sistem Tepsisi (Onerilen - gizli arka plan)' -ForegroundColor Green
Write-Host '   [2] Sadece Roblox ile acilip kapansin (konsol modu)' -ForegroundColor Gray
Write-Host '   [3] Bilgisayar acilisinda KacakDPI Windows Servisi olarak calissin' -ForegroundColor Gray
Write-Host '   [4] Simdi baslatma, ana menuye gec' -ForegroundColor Gray
Write-Host ''
Write-Host '   Seciminiz (1-4): ' -NoNewline
$modSecim = Read-Choice @('1', '2', '3', '4')

# --- ADIM 5: Masaustu Kisayolu ---
Write-Step '5/5' $(if ($Lang -eq 'EN') { 'Desktop Shortcut' } else { 'Masaustu Kisayolu' })
if (Ask-Yn $(if ($Lang -eq 'EN') { 'Create a KacakDPI shortcut on Desktop?' } else { 'Masaustune ozel ikonlu KacakDPI kisayolu olusturulsun mu?' }) $true) {
    try {
        $corePath = Join-Path $Base 'kacakdpi_core.ps1'
        $icoPath = $null
        if (Test-Path -LiteralPath $corePath) {
            . $corePath
            $icoPath = Ensure-KacakIcon
            $cfg = Load-KacakConfig
            if ($secilenProfil) {
                $cfg['profile'] = $secilenProfil.Dosya
                $cfg['profileName'] = $secilenProfil.Ad
            }
            Save-KacakConfig $cfg | Out-Null
        }
        $desktop = [Environment]::GetFolderPath('Desktop')
        $lnkPath = Join-Path $desktop 'KacakDPI.lnk'
        $wsh = New-Object -ComObject WScript.Shell
        $sc = $wsh.CreateShortcut($lnkPath)
        $vbsPath = Join-Path $Base 'KacakDPI.vbs'
        if (Test-Path -LiteralPath $vbsPath) {
            $sc.TargetPath = 'wscript.exe'
            $sc.Arguments = '"' + $vbsPath + '"'
        } else {
            $sc.TargetPath = Join-Path $Base 'DNSTEST.bat'
        }
        $sc.WorkingDirectory = $Base
        $sc.Description = 'KacakDPI - Modern DPI Bypass Araci'
        if ($icoPath -and (Test-Path -LiteralPath $icoPath)) { $sc.IconLocation = $icoPath }
        $sc.Save()
        Write-Host ('   [ OK ] Kisayol olusturuldu: ' + $lnkPath) -ForegroundColor Green
    } catch {
        Write-Host '   [ !! ] Kisayol olusturulamadi.' -ForegroundColor Yellow
    }
}

# --- OZET VE UYGULAMA ---
Write-Host ''
$profilAd = if ($secilenProfil) { $secilenProfil.Ad } else { 'yok' }
Write-Banner 'Kurulum Tamamlandi!' @(
    ('Secilen profil: ' + $profilAd),
    'Modern panel icin KacakDPI.bat, konsol menusu icin DNSTEST.bat kullanabilirsiniz.'
) 'Green'

if ($modSecim -eq '1') {
    $vbs = Join-Path $Base 'KacakDPI.vbs'
    if (Test-Path -LiteralPath $vbs) {
        Start-Process -FilePath 'wscript.exe' -ArgumentList ('"' + $vbs + '"')
    }
} elseif ($modSecim -eq '2') {
    $baslat = Join-Path $Base 'roblox_ile_baslat.ps1'
    if (Test-Path -LiteralPath $baslat) {
        & powershell -NoProfile -ExecutionPolicy Bypass -File $baslat
    }
} elseif ($modSecim -eq '3') {
    $svcFile = 'service_install_roblox_dnsredir_turkey.cmd'
    if ($secilenProfil) {
        switch ($secilenProfil.Dosya) {
            'roblox_dnsredir_alternative.cmd'  { $svcFile = 'service_install_roblox_dnsredir_turkey_alternative.cmd' }
            'roblox_dnsredir_alternative2.cmd' { $svcFile = 'service_install_roblox_dnsredir_turkey_alternative2.cmd' }
            'roblox_dnsredir.cmd'              { $svcFile = 'service_install_roblox_dnsredir_turkey.cmd' }
        }
    }
    $svcPath = Join-Path $Base $svcFile
    if (Test-Path -LiteralPath $svcPath) {
        Write-Host ('   Servis kurulumu baslatiliyor: ' + $svcFile) -ForegroundColor Cyan
        Start-Process -FilePath 'cmd.exe' -ArgumentList ('/c "' + $svcPath + '"') -Wait
    }
}

exit 0
