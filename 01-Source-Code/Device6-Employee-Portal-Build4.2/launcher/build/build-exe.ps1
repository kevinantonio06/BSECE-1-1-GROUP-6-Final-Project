# Builds Launcher.exe from Launcher.cs with the icon embedded.
# Uses the .NET compiler already present on Windows. Nothing to install.

[CmdletBinding()]
param(
    [string]$Icon = '',
    [string]$OutFile = ''
)

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
if (-not $Icon)    { $Icon = Join-Path $scriptDir 'Launcher.ico' }
if (-not $OutFile) { $OutFile = Join-Path (Split-Path -Parent $scriptDir) 'Launcher.exe' }

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $csc)) {
    $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
}
if (-not (Test-Path -LiteralPath $csc)) {
    throw 'csc.exe not found. .NET Framework 4 is required.'
}

$src = Join-Path $scriptDir 'Launcher.cs'
$manifest = Join-Path $scriptDir 'app.manifest'
$args = @('/nologo', '/target:exe', '/platform:anycpu', '/optimize+',
          "/out:$OutFile", $src)
if (Test-Path -LiteralPath $Icon) {
    $args += "/win32icon:$Icon"
} else {
    Write-Warning "Icon not found at $Icon, building without one."
}
if (Test-Path -LiteralPath $manifest) {
    $args += "/win32manifest:$manifest"
}

Write-Host "Compiling..." -ForegroundColor Cyan
& $csc @args

if (Test-Path -LiteralPath $OutFile) {
    Write-Host "Built: $OutFile" -ForegroundColor Green
} else {
    throw 'Build failed.'
}
