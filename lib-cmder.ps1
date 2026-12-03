# Cmder Turkce dil paketi - ortak islevler
# Bu dosya diger betikler tarafindan dot-source edilir: . "$PSScriptRoot\lib-cmder.ps1"

$script:CmderLogName = 'install-log.txt'

function Test-CmderAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Request-CmderElevation {
    param(
        [Parameter(Mandatory)] [string] $ScriptPath,
        [string[]] $Arguments = @()
    )
    $quoted = @()
    foreach ($a in $Arguments) { $quoted += '"' + $a + '"' }
    $argLine = "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`" " + ($quoted -join ' ')
    $proc = Start-Process powershell -Verb RunAs -Wait -PassThru -ArgumentList $argLine
    return $proc.ExitCode
}

# Cmder kok klasorunu bulur. Sirasiyla: verilen ipucu, CMDER_ROOT, yaygin
# kurulum yerleri, betigin cmder icinden calistirilmis olmasi.
function Find-CmderRoot {
    param([string] $Hint)

    $candidates = @()
    if ($Hint) { $candidates += $Hint }
    if ($env:CMDER_ROOT) { $candidates += $env:CMDER_ROOT }
    $candidates += @(
        'C:\Program Files (x86)\cmder',
        'C:\Program Files\cmder',
        (Join-Path $env:USERPROFILE 'cmder'),
        'C:\cmder',
        'C:\tools\cmder',
        (Join-Path $env:LOCALAPPDATA 'cmder')
    )
    # Betik cmder\config\cmder-tr icinden calisiyorsa kok iki ust klasordur.
    if ($PSScriptRoot -match '\\cmder\\config\\') {
        $candidates += ($PSScriptRoot -replace '\\config\\.*$', '')
    }

    foreach ($c in $candidates) {
        if ([string]::IsNullOrWhiteSpace($c)) { continue }
        $full = [IO.Path]::GetFullPath($c).TrimEnd('\')
        if ((Test-Path (Join-Path $full 'vendor\conemu-maximus5\ConEmu\ConEmu.l10n')) -and
            (Test-Path (Join-Path $full 'Cmder.exe'))) {
            return $full
        }
    }
    return $null
}

function Get-CmderConfigDir {
    param([Parameter(Mandatory)] [string] $Root)
    if ($env:CMDER_USER_CONFIG) { return $env:CMDER_USER_CONFIG }
    return (Join-Path $Root 'config')
}

function Write-CmderLog {
    param(
        [Parameter(Mandatory)] [string] $LogPath,
        [Parameter(Mandatory)] [string] $Message
    )
    $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    Add-Content -Path $LogPath -Value $line -Encoding UTF8
    Write-Host $line
}

# ConEmu'nun dil dosyasi kurallarini dogrular:
#   en ilk alan, tr arada, id son alan.
function Test-CmderL10n {
    param(
        [Parameter(Mandatory)] [string] $Path,
        [string] $Lang = 'tr',
        [string] $LogPath
    )
    $data = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
    $ids = @($data.languages | ForEach-Object { $_.id })
    $errors = @()
    if ($ids -notcontains $Lang) { $errors += "dil listesinde '$Lang' yok" }

    foreach ($section in @('cmnhints', 'mnuhints', 'controls', 'strings')) {
        $entries = $data.$section
        if ($null -eq $entries) { $errors += "$section bolumu yok"; continue }
        foreach ($prop in $entries.PSObject.Properties) {
            $names = @($prop.Value.PSObject.Properties.Name)
            $where = "$section.$($prop.Name)"
            if ($names.Count -eq 0 -or $names[0] -ne 'en') { $errors += "$where : 'en' ilk alan degil" }
            if ($names.Count -eq 0 -or $names[-1] -ne 'id') { $errors += "$where : 'id' son alan degil" }
            if ($names -notcontains $Lang) { $errors += "$where : '$Lang' metni yok" }
        }
    }

    if ($LogPath -and $errors.Count -gt 0) {
        foreach ($e in $errors[0..([Math]::Min(10, $errors.Count) - 1)]) {
            Write-CmderLog $LogPath ("Dogrulama hatasi: " + $e)
        }
    }
    return $errors
}

function Grant-CmderWriteAccess {
    param(
        [Parameter(Mandatory)] [string] $Root,
        [string] $LogPath
    )
    # Cmder Program Files altindaysa ayar dosyasi salt okunur olur; o zaman
    # Ayarlar penceresinde "Ayarlari kaydet" sessizce basarisiz olur ve dil
    # secimi yeniden acilista geri doner.
    $account = "$env:USERDOMAIN\$env:USERNAME"
    $targets = @(
        (Get-CmderConfigDir $Root),
        (Join-Path $Root 'vendor\conemu-maximus5\ConEmu.xml'),
        (Join-Path $Root 'vendor\conemu-maximus5\ConEmu')
    )
    foreach ($t in $targets) {
        if (-not (Test-Path $t)) { continue }
        if ((Get-Item $t).PSIsContainer) {
            icacls $t /grant "${account}:(OI)(CI)M" /T /C | Out-Null
        } else {
            icacls $t /grant "${account}:M" /C | Out-Null
        }
        if ($LogPath) { Write-CmderLog $LogPath "Yazma izni verildi: $t" }
    }

    $probe = Join-Path $Root 'vendor\conemu-maximus5\ConEmu.xml.writeprobe'
    try {
        [IO.File]::WriteAllText($probe, 'x')
        Remove-Item $probe -Force
        if ($LogPath) { Write-CmderLog $LogPath 'Yazma izni dogrulandi.' }
        return $true
    } catch {
        if ($LogPath) { Write-CmderLog $LogPath "Yazma izni verilemedi: $($_.Exception.Message)" }
        return $false
    }
}

function Set-CmderLanguage {
    param(
        [Parameter(Mandatory)] [string] $Root,
        [Parameter(Mandatory)] [string] $Lang,
        [string] $LogPath
    )
    $files = @(
        (Join-Path $Root 'vendor\conemu-maximus5\ConEmu.xml'),
        (Join-Path (Get-CmderConfigDir $Root) 'user-ConEmu.xml')
    )
    foreach ($xml in $files) {
        if (-not (Test-Path $xml)) { continue }
        $text = Get-Content -Path $xml -Raw -Encoding UTF8
        if ($text -notmatch 'name="Language"') {
            if ($LogPath) { Write-CmderLog $LogPath "UYARI: Language anahtari yok: $xml" }
            continue
        }
        $new = [regex]::Replace($text, '(name="Language"\s+type="string"\s+data=")[^"]*(")', '${1}' + $Lang + '${2}')
        if ($new -ne $text) {
            [IO.File]::WriteAllText($xml, $new, (New-Object System.Text.UTF8Encoding($true)))
            if ($LogPath) { Write-CmderLog $LogPath "Arayuz dili '$Lang' yapildi: $xml" }
        } elseif ($text -match ('name="Language"[^>]*data="' + $Lang + '"')) {
            if ($LogPath) { Write-CmderLog $LogPath "Arayuz dili zaten '$Lang': $xml" }
        }
    }
}

function Set-CmderTurkishProfile {
    param(
        [Parameter(Mandatory)] [string] $Root,
        [string] $LogPath
    )
    $profileDir = Join-Path (Get-CmderConfigDir $Root) 'profile.d'
    New-Item -ItemType Directory -Force -Path $profileDir | Out-Null
    $file = Join-Path $profileDir 'turkce.cmd'
    @'
@echo off
rem Cmder Turkce destek: UTF-8 kod sayfasi ve tr_TR yerel ayari
chcp 65001 >nul
set "LANG=tr_TR.UTF-8"
set "LC_ALL=tr_TR.UTF-8"
'@ | Set-Content -Path $file -Encoding ASCII
    if ($LogPath) { Write-CmderLog $LogPath "UTF-8 profili yazildi: $file" }
}

function Assert-CmderClosed {
    $running = Get-Process ConEmu, ConEmu64, Cmder -ErrorAction SilentlyContinue
    if ($running) {
        throw 'Cmder/ConEmu calisiyor. Tum cmder pencerelerini kapatip yeniden deneyin.'
    }
}

function New-CmderBackup {
    param(
        [Parameter(Mandatory)] [string] $Root,
        [Parameter(Mandatory)] [string] $BackupDir,
        [string] $LogPath
    )
    New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
    $pairs = @(
        @((Join-Path $Root 'vendor\conemu-maximus5\ConEmu\ConEmu.l10n'), 'ConEmu.l10n.orig'),
        @((Join-Path $Root 'vendor\conemu-maximus5\ConEmu.xml'), 'ConEmu.xml.orig'),
        @((Join-Path (Get-CmderConfigDir $Root) 'user-ConEmu.xml'), 'user-ConEmu.xml.orig')
    )
    foreach ($pair in $pairs) {
        if (-not (Test-Path $pair[0])) { continue }
        $dest = Join-Path $BackupDir $pair[1]
        if (-not (Test-Path $dest)) {
            Copy-Item $pair[0] $dest -Force
            if ($LogPath) { Write-CmderLog $LogPath "Yedek alindi: $($pair[1])" }
        }
    }
}
