# Publish a new Ebru build. This uploads it as a GitHub release, then points get-ebru.ps1 at that
# release (version and SHA-256), so the one-line install picks it up. Needs git, and gh logged in.
#   .\release.ps1 v9      (takes ..\claude-lava-lamp\screensaver\dist\Ebru.scr unless -Scr is given)
param(
    [Parameter(Mandatory)][string]$Version,
    [string]$Scr = (Join-Path $PSScriptRoot '..\claude-lava-lamp\screensaver\dist\Ebru.scr')
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$dir = Join-Path ([IO.Path]::GetTempPath()) "ebru-release-$Version"
New-Item -ItemType Directory -Force $dir | Out-Null
$asset = Join-Path $dir 'Ebru.scr'
Copy-Item -LiteralPath (Resolve-Path $Scr).Path -Destination $asset -Force
$sha = (Get-FileHash -LiteralPath $asset -Algorithm SHA256).Hash

$f = Join-Path $PSScriptRoot 'get-ebru.ps1'
$text = [IO.File]::ReadAllText($f)
$text = $text -replace "(?m)^\`$EbruVersion = '[^']*'", "`$EbruVersion = '$Version'"
$text = $text -replace "(?m)^\`$EbruSha256 = '[^']*'", "`$EbruSha256 = '$sha'"
[IO.File]::WriteAllText($f, $text)
git add get-ebru.ps1
git commit -m "Ebru $Version"
if ($LASTEXITCODE -ne 0) { throw 'git commit failed' }

# The release goes up first and the script after it, so the script never names a release that isn't there
$notes = "SHA-256: ``$sha```n`nInstall: see the README. Colours are mixed with Mixbox 2.0, (c) 2022 Secret Weapons, under CC BY-NC 4.0 (non-commercial use only)."
gh release create $Version $asset --title "Ebru $Version" --notes $notes
if ($LASTEXITCODE -ne 0) { throw 'gh release create failed' }
git push
if ($LASTEXITCODE -ne 0) { throw 'git push failed' }
Write-Host "Released Ebru $Version ($sha)"
