#Requires -Version 5.1
<#
.SYNOPSIS
    Cmder ayar dosyalarina yazma izni verir.

.DESCRIPTION
    Cmder "C:\Program Files" altina kuruldugunda vendor\conemu-maximus5\ConEmu.xml
    salt okunur olur. Bu durumda Ayarlar penceresinde "Ayarlari kaydet" sessizce
    basarisiz olur; dil secimi diske yazilmaz ve yeniden acilista geri doner.

    Bu betik yalnizca izinleri duzeltir; dil dosyasina dokunmaz.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File fix-permissions.ps1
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
$logPath = Join-Path $workDir 'permissions-log.txt'
New-Item -ItemType Directory -Force -Path $workDir | Out-Null
Write-CmderLog $logPath "Izin duzeltmesi basladi. Cmder kok: $root"

if (Grant-CmderWriteAccess -Root $root -LogPath $logPath) {
    Write-CmderLog $logPath 'TAMAM: Cmder ayarlarini kaydedebilir.'
    exit 0
}

Write-CmderLog $logPath 'HATA: izin verilemedi.'
exit 1
