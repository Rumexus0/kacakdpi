# KacakDPI - Otomatik Program Kaldirici (Uninstaller)
# Servisleri (KacakDPI / GoodbyeDPI / WinDivert), kisayollari ve istege bagli ayarlari temizler.

$ErrorActionPreference = 'SilentlyContinue'
$Base = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$core = Join-Path $Base 'kacakdpi_core.ps1'
if (Test-Path -LiteralPath $core) { . $core }

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Start-Process -FilePath 'powershell.exe' -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File "' + $PSCommandPath + '"') -Verb RunAs
    exit 0
}

Add-Type -AssemblyName System.Windows.Forms
$ans = [System.Windows.Forms.MessageBox]::Show(
    "KacakDPI arka plan motoru, Windows servisleri (KacakDPI / GoodbyeDPI / WinDivert) ve masaustu kisayolu kaldirilacak.`n`nDevam etmek istiyor musunuz?",
    'KacakDPI Kaldirici',
    'YesNo',
    'Question'
)
if ($ans -ne 'Yes') { exit 0 }

# Calisan surecleri durdur
Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

# Servisleri kaldir
if (Get-Command Remove-KacakServices -ErrorAction SilentlyContinue) {
    Remove-KacakServices
} else {
    foreach ($svc in @('KacakDPI', 'GoodbyeDPI', 'WinDivert', 'WinDivert14')) {
        sc.exe stop $svc | Out-Null
        sc.exe delete $svc | Out-Null
    }
}

# Masaustu kisayolunu sil
$desktop = [Environment]::GetFolderPath('Desktop')
$lnk = Join-Path $desktop 'KacakDPI.lnk'
if (Test-Path -LiteralPath $lnk) { Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue }

# Kullanici verileri / loglar
$delData = [System.Windows.Forms.MessageBox]::Show(
    "Ayar dosyalari (config.json, ayar.ini), loglar ve rapor dosyalari da silinsin mi?",
    'KacakDPI Kaldirici',
    'YesNo',
    'Question'
)
if ($delData -eq 'Yes') {
    foreach ($f in @('config.json', 'ayar.ini', 'rapor.txt')) {
        $p = Join-Path $Base $f
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
    }
    Get-ChildItem -LiteralPath $Base -Filter 'roblox_mod_*.cmd' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
    $logDir = Join-Path $Base 'logs'
    if (Test-Path -LiteralPath $logDir) { Remove-Item -LiteralPath $logDir -Recurse -Force -ErrorAction SilentlyContinue }
}

[System.Windows.Forms.MessageBox]::Show(
    "KacakDPI servisleri ve kisayollari basariyla kaldirildi.`nIsterseniz bu klasoru simdi guvenle silebilirsiniz.",
    'KacakDPI Kaldirici',
    'OK',
    'Information'
) | Out-Null
exit 0
