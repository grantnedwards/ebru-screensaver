# Ebru: an ink-marbling screensaver for Windows 10/11 (64-bit).
#
#   Install:    irm https://raw.githubusercontent.com/grantnedwards/ebru-screensaver/main/get-ebru.ps1 | iex
#   Uninstall:  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/grantnedwards/ebru-screensaver/main/get-ebru.ps1))) -Uninstall
#
# What it does: downloads Ebru.scr from this repo's GitHub release, checks its SHA-256 against the one
# pinned below, copies it into System32 (one admin prompt; Screen Saver Settings only lists
# screensavers there), makes it your screensaver and opens Screen Saver Settings to show it.
# Nothing else on the PC is changed. Run it as yourself, not from an admin window, so your own
# screensaver setting is the one that changes.
param(
    [switch]$Uninstall,
    [int]$Minutes = 0,      # the wait before it starts; 0 keeps yours (10 minutes if none is set)
    [switch]$NoSettings,    # don't open Screen Saver Settings at the end
    [string]$Source = '',   # testing: install this local Ebru.scr instead of downloading the release
    [string]$Dest = ''      # testing: copy here instead of System32, and change no settings
)

$EbruVersion = 'v6'
$EbruSha256 = '1D1401008D5623152AD7CBFA1FCC18539985FC984DBC55637A1BE9FF714B608B'
$EbruUrl = "https://github.com/grantnedwards/ebru-screensaver/releases/download/$EbruVersion/Ebru.scr"

function Invoke-EbruSetup {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'   # Windows PowerShell's progress bar slows downloads to a crawl
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'Ebru needs 64-bit Windows.' }
    $sys = if ([Environment]::Is64BitProcess) { "$env:WINDIR\System32" } else { "$env:WINDIR\Sysnative" }
    $target = if ($Dest) { $Dest } else { Join-Path $sys 'Ebru.scr' }
    $key = 'HKCU:\Control Panel\Desktop'
    $sysPs = Join-Path $sys 'WindowsPowerShell\v1.0\powershell.exe'

    Add-Type -Namespace EbruSetup -Name Native -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint b, System.IntPtr c, uint d);' -ErrorAction SilentlyContinue

    # Runs a few lines with admin rights when they need them: one UAC prompt, no window
    function Invoke-AsAdmin([string]$code, [string]$what) {
        $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes("`$ErrorActionPreference = 'Stop'; `$ProgressPreference = 'SilentlyContinue'`n" + $code))
        $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        if ($Dest -or $admin) {
            & $sysPs -NoProfile -NonInteractive -EncodedCommand $enc | Out-Null
            $rc = $LASTEXITCODE
        } else {
            Write-Host "Windows will ask for admin rights to $what."
            try { $p = Start-Process $sysPs -Verb RunAs -Wait -PassThru -WindowStyle Hidden -ArgumentList '-NoProfile', '-NonInteractive', '-EncodedCommand', $enc }
            catch { throw "The admin prompt was declined, so nothing was changed." }
            $rc = $p.ExitCode
        }
        if ($rc -eq 3) { throw "The file changed after it was checked; nothing was installed." }
        if ($rc -ne 0) { throw "Couldn't $what (is Screen Saver Settings open with Ebru's preview running? Close it and try again)." }
    }

    if ($Uninstall) {
        if (-not $Dest) {
            $cur = (Get-ItemProperty $key -ErrorAction SilentlyContinue).'SCRNSAVE.EXE'
            if ($cur -match 'Ebru\.scr$') {
                Remove-ItemProperty $key -Name 'SCRNSAVE.EXE'
                [void][EbruSetup.Native]::SystemParametersInfo(0x11, 0, [IntPtr]::Zero, 3)   # screensaver off
                Write-Host 'Your screensaver is set back to (None).'
            }
        }
        if (Test-Path -LiteralPath $target) {
            Invoke-AsAdmin "Remove-Item -LiteralPath '$target' -Force" 'remove Ebru.scr from System32'
        }
        Write-Host 'Ebru is uninstalled.'
        return
    }

    # 1. Get Ebru.scr and check it is exactly the released file
    $tmp = Join-Path ([IO.Path]::GetTempPath()) "Ebru-$EbruVersion.scr"
    if ($Source) {
        Copy-Item -LiteralPath $Source -Destination $tmp -Force
    } else {
        Write-Host "Downloading Ebru $EbruVersion..."
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $EbruUrl -OutFile $tmp -UseBasicParsing
    }
    $hash = (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash
    if ($hash -ne $EbruSha256) {
        Remove-Item -LiteralPath $tmp -Force
        throw "The download doesn't match Ebru $EbruVersion's SHA-256 (got $hash); nothing was installed."
    }

    # 2. Copy it into System32. The admin side checks the hash again before copying, and removes any old
    #    Ebru.scr first (if that's a link, this removes the link, not what it points at).
    Invoke-AsAdmin @"
if ((Get-FileHash -LiteralPath '$tmp' -Algorithm SHA256).Hash -ne '$EbruSha256') { exit 3 }
if (Test-Path -LiteralPath '$target') { Remove-Item -LiteralPath '$target' -Force }
Copy-Item -LiteralPath '$tmp' -Destination '$target'
"@ 'copy Ebru.scr into System32'
    Remove-Item -LiteralPath $tmp -Force
    if ($Dest) { Write-Host "Copied to $target (test mode: no settings changed)."; return }

    # 3. Make it this user's screensaver, the same way Screen Saver Settings does
    $policy = Get-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\Control Panel\Desktop' -ErrorAction SilentlyContinue
    if ($policy -and $policy.'SCRNSAVE.EXE') { Write-Warning "A policy on this PC sets the screensaver ($($policy.'SCRNSAVE.EXE')), so Windows may ignore this choice." }
    Set-ItemProperty $key -Name 'SCRNSAVE.EXE' -Value "$env:WINDIR\system32\Ebru.scr"
    $wait = [int](Get-ItemProperty $key -ErrorAction SilentlyContinue).ScreenSaveTimeOut
    $secs = if ($Minutes -gt 0) { $Minutes * 60 } elseif ($wait -gt 0) { $wait } else { 600 }
    [void][EbruSetup.Native]::SystemParametersInfo(0x0F, [uint32]$secs, [IntPtr]::Zero, 3)   # the wait
    [void][EbruSetup.Native]::SystemParametersInfo(0x11, 1, [IntPtr]::Zero, 3)               # screensaver on
    Write-Host ("Ebru $EbruVersion is your screensaver; it starts after {0} idle minutes." -f [math]::Round($secs / 60, 1))
    if (-not $NoSettings) { Start-Process control.exe -ArgumentList 'desk.cpl,,@screensaver' }
}

Invoke-EbruSetup
