#Requires -Version 5.1
<#
.SYNOPSIS
    Cmder Turkce dil paketini kaldirir.

.DESCRIPTION
    Kurulum sirasinda alinan yedekleri geri yukler, UTF-8 profil dosyasini
    siler ve arayuz dilini en: English yapar.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File uninstall-tr.ps1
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

$configDir = Get-CmderConfigDir $root
$workDir = Join-Path $configDir 'cmder-tr'
$backup = Join-Path $workDir 'backup'
$logPath = Join-Path $workDir 'uninstall-log.txt'
New-Item -ItemType Directory -Force -Path $workDir | Out-Null

try {
    Write-CmderLog $logPath "Kaldirma basladi. Cmder kok: $root"
    Assert-CmderClosed

    $pairs = @(
        @((Join-Path $backup 'ConEmu.l10n.orig'), (Join-Path $root 'vendor\conemu-maximus5\ConEmu\ConEmu.l10n')),
        @((Join-Path $backup 'ConEmu.xml.orig'), (Join-Path $root 'vendor\conemu-maximus5\ConEmu.xml')),
        @((Join-Path $backup 'user-ConEmu.xml.orig'), (Join-Path $configDir 'user-ConEmu.xml'))
    )
    foreach ($pair in $pairs) {
        if (-not (Test-Path $pair[0])) {
            Write-CmderLog $logPath "Yedek yok, atlandi: $($pair[0])"
            continue
        }
        Grant-CmderWriteAccess -Root $root -LogPath $logPath | Out-Null
        Copy-Item $pair[0] $pair[1] -Force
        Write-CmderLog $logPath "Geri yuklendi: $($pair[1])"
    }

    $profileFile = Join-Path $configDir 'profile.d\turkce.cmd'
    if (Test-Path $profileFile) {
        Remove-Item $profileFile -Force
        Write-CmderLog $logPath 'UTF-8 profili silindi.'
    }

    Set-CmderLanguage -Root $root -Lang 'en' -LogPath $logPath

    Write-CmderLog $logPath 'TAMAM: Turkce dil paketi kaldirildi. Cmder penceresini yeniden baslatin.'
    exit 0
}
catch {
    Write-CmderLog $logPath ("HATA: " + $_.Exception.Message)
    exit 1
}
