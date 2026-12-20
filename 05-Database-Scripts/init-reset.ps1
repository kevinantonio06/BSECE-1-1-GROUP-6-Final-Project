<#
.SYNOPSIS
  Inspect or reset the Device 1 JSON persistence file api-data\db.json.

.DESCRIPTION
  The system stores data in one JSON file, not in a SQL database.
  - Without -Reset the script prints a summary of the current db.json.
  - With -Reset the script backs up db.json, replaces it with an empty
    database skeleton, and tells you to restart the API container.

  Stop the API before resetting. The running API keeps the database in
  memory and would overwrite the file on its next save.

.PARAMETER Device1Folder
  Path to the Device 1 package folder that contains api\server.js.
  Example: C:\Device1\device1-erpnext-admin-build4

.PARAMETER Reset
  Back up and replace db.json with an empty database.

.PARAMETER Force
  Skip the confirmation prompt and the running container check.
#>
param(
  [Parameter(Mandatory = $true)]
  [string]$Device1Folder,
  [switch]$Reset,
  [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Write-Summary {
  param([string]$Path)
  $db = Get-Content -Path $Path -Raw | ConvertFrom-Json
  Write-Host "File: $Path"
  Write-Host ("Last order number : " + $db.seq)
  Write-Host ("Orders            : " + @($db.orders).Count)
  Write-Host ("Availability flags: " + @($db.availability.PSObject.Properties).Count)
  Write-Host ("Inventory levels  : " + @($db.inventory.PSObject.Properties).Count)
  Write-Host ("Employees         : " + @($db.employees).Count)
  Write-Host ("Restocks          : " + @($db.restocks).Count)
}

$folder = (Resolve-Path -LiteralPath $Device1Folder).Path
$apiFile = Join-Path $folder 'api\server.js'
if (-not (Test-Path -LiteralPath $apiFile)) {
  throw "Not a Device 1 package folder. Missing api\server.js under: $folder"
}

$dataDir = Join-Path $folder 'api-data'
$dbFile = Join-Path $dataDir 'db.json'

if (-not (Test-Path -LiteralPath $dataDir)) {
  New-Item -ItemType Directory -Path $dataDir | Out-Null
}

if (-not (Test-Path -LiteralPath $dbFile)) {
  Write-Host "db.json does not exist yet. The API creates it on first save and fills inventory from the seed files."
  if (-not $Reset) { exit 0 }
}

if (-not $Reset) {
  if (Test-Path -LiteralPath $dbFile) { Write-Summary -Path $dbFile }
  Write-Host ""
  Write-Host "Inspection only. Re-run with -Reset to back up and clear the database."
  exit 0
}

if (-not $Force) {
  $running = $false
  try {
    $names = & docker ps --format '{{.Names}}' 2>$null
    if ($names -match 'restaurant-api') { $running = $true }
  } catch { }

  if ($running) {
    Write-Host "WARNING: a container named restaurant-api is running."
    Write-Host "Stop it first with: docker compose down"
    Write-Host "The API keeps data in memory and will overwrite the reset file."
    exit 2
  }

  $answer = Read-Host "Type RESET to back up db.json and replace it with an empty database"
  if ($answer -ne 'RESET') {
    Write-Host "Cancelled. Nothing changed."
    exit 0
  }
}

New-Item -ItemType Directory -Path $dataDir -Force | Out-Null

if (Test-Path -LiteralPath $dbFile) {
  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  $backup = Join-Path $dataDir ("db.backup-" + $stamp + ".json")
  Copy-Item -LiteralPath $dbFile -Destination $backup
  Write-Host "Backup written: $backup"
}

$skeleton = '{"seq":0,"orders":[],"availability":{},"inventory":{},"employees":[],"empSeq":0,"restocks":[],"restockSeq":0}'
Set-Content -LiteralPath $dbFile -Value $skeleton -Encoding ASCII -NoNewline

Write-Host "Empty database written: $dbFile"
Write-Host "Start the API again with: docker compose up -d --build"
Write-Host "Start the API only after the reset, otherwise the old in-memory data is saved again."
