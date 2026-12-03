#Requires -Version 5.1
<#
.SYNOPSIS
    Cmder Turkce dil paketini yeniden uygular (cmder guncellemesinden sonra).

.DESCRIPTION
    Cmder'i yeni surume yukselttiginde vendor\conemu-maximus5 altindaki
    ConEmu.l10n ve ConEmu.xml dosyalari orijinaliyle degisir: Turkce ceviri
    kaybolur, ayar dosyasi yine salt okunur olur. Bu betik dil dosyasini geri
    koyar, dili tr yapar ve yazma iznini yeniden verir.

    Clink'in kendi guncellemesi ("clink update") bu dosyalara dokunmaz;
    bu betige gerek yoktur.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File reapply.ps1
#>
param(
    [string] $CmderRoot
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib-cmder.ps1')

$root = Find-CmderRoot $CmderRoot
if (-not $root) {
    Write-Host 'Cmder bulunamadi. -CmderRoot ile kurulum klasorunu belirtin.' -ForegroundColor Red
    exit 2
}

if (-not (Test-CmderAdmin)) {
    if ($CmderRoot) {
        $code = Request-CmderElevation -ScriptPath $PSCommandPath -Arguments @('-CmderRoot', $root)
    } else {
        $code = Request-CmderElevation -ScriptPath $PSCommandPath
    }
    exit $code
}

$workDir = Join-Path (Get-CmderConfigDir $root) 'cmder-tr'
$logPath = Join-Path $workDir 'reapply-log.txt'
New-Item -ItemType Directory -Force -Path $workDir | Out-Null

try {
    Write-CmderLog $logPath "Yeniden uygulama basladi. Cmder kok: $root"

    $l10n = Join-Path $root 'vendor\conemu-maximus5\ConEmu\ConEmu.l10n'
    $vendorXml = Join-Path $root 'vendor\conemu-maximus5\ConEmu.xml'
    if (-not (Test-Path $l10n)) { throw "Dil dosyasi yok: $l10n" }
    if (-not (Test-Path $vendorXml)) { throw "Ayar dosyasi yok: $vendorXml" }

    Assert-CmderClosed

    # Paket dosyasi once bu klasorde, sonra depo klasorunde aranir.
    $source = @(
        (Join-Path $PSScriptRoot 'ConEmu.l10n'),
        (Join-Path $workDir 'ConEmu.l10n')
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $source) { throw 'ConEmu.l10n paket dosyasi bulunamadi.' }

    # Guncelleme izinleri sifirlamis olabilir; kopyalamadan once izin ver.
    Grant-CmderWriteAccess -Root $root -LogPath $logPath | Out-Null
    Copy-Item $source $l10n -Force
    Write-CmderLog $logPath 'ConEmu.l10n yeniden uygulandi.'

    Grant-CmderWriteAccess -Root $root -LogPath $logPath | Out-Null
    Set-CmderLanguage -Root $root -Lang 'tr' -LogPath $logPath
    Set-CmderTurkishProfile -Root $root -LogPath $logPath

    $errors = Test-CmderL10n -Path $l10n -Lang 'tr' -LogPath $logPath
    if ($errors.Count -gt 0) {
        throw "Dil dosyasi gecersiz: $($errors[0]) ($($errors.Count) hata)"
    }
    Write-CmderLog $logPath 'Dogrulama tamam. Cmder penceresini yeniden baslatin.'
    exit 0
}
catch {
    Write-CmderLog $logPath ("HATA: " + $_.Exception.Message)
    exit 1
}
