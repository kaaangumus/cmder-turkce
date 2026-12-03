#Requires -Version 5.1
<#
.SYNOPSIS
    Cmder arayuzunu Turkce yapar.

.DESCRIPTION
    vendor\conemu-maximus5\ConEmu\ConEmu.l10n dosyasina Turkce ("tr") dilini
    ekler, arayuz dilini tr yapar, UTF-8 profilini olusturur ve ayarlarin
    kaydedilebilmesi icin yazma izni verir.

    ConEmu'da hazir Turkce ceviri yok; bu paket 1278 arayuz metnini cevirir.

.PARAMETER CmderRoot
    Cmder'in kurulu oldugu klasor. Bos birakilirsa otomatik bulunur.

.PARAMETER SkipProfile
    UTF-8 / tr_TR profil dosyasini (config\profile.d\turkce.cmd) yazmaz.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File install-tr.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File install-tr.ps1 -CmderRoot "D:\tools\cmder"
#>
param(
    [string] $CmderRoot,
    [switch] $SkipProfile
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib-cmder.ps1')

$root = Find-CmderRoot $CmderRoot
if (-not $root) {
    Write-Host 'Cmder bulunamadi. -CmderRoot ile kurulum klasorunu belirtin.' -ForegroundColor Red
    exit 2
}

$argsForElevation = @('-CmderRoot', $root)
if ($SkipProfile) { $argsForElevation += '-SkipProfile' }

if (-not (Test-CmderAdmin)) {
    Write-Host 'Yonetici izni isteniyor...'
    $code = Request-CmderElevation -ScriptPath $PSCommandPath -Arguments $argsForElevation
    $logPath = Join-Path (Get-CmderConfigDir $root) 'cmder-tr\install-log.txt'
    if (Test-Path $logPath) {
        Write-Host "`n--- kurulum kaydi ---"
        Get-Content $logPath -Tail 20
    }
    exit $code
}

$configDir = Get-CmderConfigDir $root
$workDir = Join-Path $configDir 'cmder-tr'
$logPath = Join-Path $workDir 'install-log.txt'
New-Item -ItemType Directory -Force -Path $workDir | Out-Null

try {
    Write-CmderLog $logPath "Kurulum basladi. Cmder kok: $root"

    $sourceL10n = Join-Path $PSScriptRoot 'ConEmu.l10n'
    if (-not (Test-Path $sourceL10n)) {
        throw "Paket dosyasi eksik: $sourceL10n (depoyu eksiksiz indirdiginizden emin olun)"
    }
    Assert-CmderClosed

    $l10n = Join-Path $root 'vendor\conemu-maximus5\ConEmu\ConEmu.l10n'
    $vendorXml = Join-Path $root 'vendor\conemu-maximus5\ConEmu.xml'
    foreach ($p in @($l10n, $vendorXml)) {
        if (-not (Test-Path $p)) { throw "Beklenen dosya yok: $p" }
    }

    New-CmderBackup -Root $root -BackupDir (Join-Path $workDir 'backup') -LogPath $logPath

    Copy-Item $sourceL10n $l10n -Force
    Write-CmderLog $logPath "ConEmu.l10n kuruldu ($([math]::Round((Get-Item $l10n).Length / 1KB)) KB)."

    if (-not (Grant-CmderWriteAccess -Root $root -LogPath $logPath)) {
        throw 'Ayar dosyasi yazilabilir hale getirilemedi.'
    }

    Set-CmderLanguage -Root $root -Lang 'tr' -LogPath $logPath

    if (-not $SkipProfile) {
        Set-CmderTurkishProfile -Root $root -LogPath $logPath
    }

    $errors = Test-CmderL10n -Path $l10n -Lang 'tr' -LogPath $logPath
    if ($errors.Count -gt 0) {
        throw "Dil dosyasi gecersiz: $($errors[0]) ($($errors.Count) hata)"
    }
    Write-CmderLog $logPath 'Dogrulama tamam: dil dosyasi ConEmu bicimine uygun.'

    # Guncelleme sonrasi tekrar uygulama araclari
    Copy-Item $sourceL10n (Join-Path $workDir 'ConEmu.l10n') -Force
    Copy-Item (Join-Path $PSScriptRoot 'reapply.ps1') $workDir -Force
    Copy-Item (Join-Path $PSScriptRoot 'lib-cmder.ps1') $workDir -Force
    Write-CmderLog $logPath "Yeniden uygulama araclari kopyalandi: $workDir"

    Write-CmderLog $logPath 'TAMAM: Turkce arayuz kuruldu. Cmder penceresini yeniden baslatin.'
    exit 0
}
catch {
    Write-CmderLog $logPath ("HATA: " + $_.Exception.Message)
    exit 1
}
