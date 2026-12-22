# Turn any square PNG into a multi-size .ico, then rebuild the exe.
# Usage:
#   powershell -File .launcher\use-icon.ps1 -Png "C:\path\to\my-icon.png"
# Needs uv (or plain Python with Pillow) once, on the machine doing the build.

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Png
)

$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$ico = Join-Path $dir 'Launcher.ico'

if (-not (Test-Path -LiteralPath $Png)) { throw "PNG not found: $Png" }

$conv = Join-Path $dir 'png-to-ico.py'
$uv = Get-Command uv -ErrorAction SilentlyContinue

if ($uv) {
    & $uv.Source run --with pillow python $conv $Png $ico
} else {
    & python $conv $Png $ico
}
if (-not (Test-Path -LiteralPath $ico)) { throw 'Icon conversion failed.' }

Write-Host 'Rebuilding exe with the new icon...' -ForegroundColor Cyan
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dir 'build-exe.ps1') -Icon $ico
