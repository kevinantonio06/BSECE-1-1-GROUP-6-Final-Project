#requires -Version 5.1
<#
    CMPE Demo Launcher
    Brings up Tailscale, Docker, the web container, VS Code and the browser
    for one device. Never hardcodes install paths or folder depth, so the
    same file works on every member's PC.
#>

[CmdletBinding()]
param(
    [switch]$NoBrowser,
    [switch]$NoVSCode,
    [int]$Port = 0,          # 0 = read the port from docker-compose.yml
    [int]$DockerWaitSeconds = 90
)

$ErrorActionPreference = 'Continue'
$script:Failures = New-Object System.Collections.ArrayList
$script:Warnings = New-Object System.Collections.ArrayList
$script:LogLines = New-Object System.Collections.ArrayList
$script:StartedAt = Get-Date

# ---------------------------------------------------------------- output

function Add-Log {
    param([string]$Line)
    [void]$script:LogLines.Add($Line)
}

function Write-Step {
    param([string]$Text)
    Write-Host ''
    Write-Host "  $Text" -ForegroundColor White
    Add-Log ''
    Add-Log "== $Text"
}

function Write-Ok   { param([string]$m) Write-Host "    [ OK ]  $m" -ForegroundColor Green;      Add-Log "OK    $m" }
function Write-Info { param([string]$m) Write-Host "            $m" -ForegroundColor DarkGray; Add-Log "      $m" }

function Write-Warn2 {
    param([string]$m, [string]$Code = '')
    $tag = if ($Code) { "[WARN $Code]" } else { '[WARN]' }
    Write-Host ("    {0}  {1}" -f $tag, $m) -ForegroundColor Yellow
    [void]$script:Warnings.Add($(if ($Code) { "$Code  $m" } else { $m }))
    Add-Log "$tag $m"
}

function Write-Bad {
    param([string]$m, [string]$Code = '')
    $tag = if ($Code) { "[FAIL $Code]" } else { '[FAIL]' }
    Write-Host ("    {0}  {1}" -f $tag, $m) -ForegroundColor Red
    [void]$script:Failures.Add($(if ($Code) { "$Code  $m" } else { $m }))
    Add-Log "$tag $m"
}

function Write-Header {
    param([string]$DeviceName)
    Clear-Host
    Write-Host ''
    Write-Host '  ============================================================' -ForegroundColor DarkCyan
    Write-Host '    CMPE Demonstration Launcher (Build 4)' -ForegroundColor Cyan
    Write-Host "    Device: $DeviceName" -ForegroundColor DarkGray
    Write-Host '  ============================================================' -ForegroundColor DarkCyan
}

# ---------------------------------------------------------------- helpers

function Find-Tool {
    <#  Returns a path or $null. Tries PATH, then known paths. #>
    param(
        [string]$Name,
        [string[]]$Candidates = @()
    )
    if ($Name) {
        $cmd = Get-Command $Name -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    foreach ($c in $Candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }
    return $null
}

function Test-Url {
    param([string]$Url, [int]$TimeoutSeconds = 5)
    try {
        $r = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec $TimeoutSeconds -ErrorAction Stop
        return $r.StatusCode
    } catch {
        return $null
    }
}

function Wait-ForUrl {
    param([string]$Url, [int]$Seconds = 20, [string]$Label = 'service')
    for ($i = 1; $i -le $Seconds; $i++) {
        $code = Test-Url $Url 2
        if ($code -eq 200) { return $true }
        Start-Sleep -Seconds 1
    }
    return $false
}

function Get-PageTitle {
    <#  Title of a page, or $null when nothing answers. #>
    param([string]$Url, [int]$TimeoutSeconds = 6)
    try {
        $r = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec $TimeoutSeconds -ErrorAction Stop
        if ($r.Content -isnot [string]) { return '' }
        $m = [regex]::Match($r.Content, '(?is)<title[^>]*>(.*?)</title>')
        if ($m.Success) { return $m.Groups[1].Value.Trim() }
        return ''
    } catch {
        return $null
    }
}

function Get-TitleKey {
    <#  Normalised title, so encoding of punctuation does not cause a false mismatch. #>
    param([string]$Text)
    if (-not $Text) { return '' }
    $k = ($Text -replace '[^A-Za-z0-9]', '').ToLowerInvariant()
    if ($k.Length -gt 40) { $k = $k.Substring(0, 40) }
    return $k
}

function Get-LocalTitle {
    param([string]$WebDir)
    if (-not $WebDir) { return '' }
    $idx = Join-Path $WebDir 'index.html'
    if (-not (Test-Path -LiteralPath $idx)) { return '' }
    $raw = Get-Content -LiteralPath $idx -Raw -Encoding UTF8
    $m = [regex]::Match($raw, '(?is)<title[^>]*>(.*?)</title>')
    if ($m.Success) { return $m.Groups[1].Value.Trim() }
    return ''
}

function Get-PortOwners {
    <#  Container names publishing a host port. Empty when none, or no engine. #>
    param([string]$DockerCli, [int]$P)
    if (-not $DockerCli) { return @() }
    $res = & $DockerCli ps --filter "publish=$P" --format '{{.Names}}' 2>&1
    return @($res | Where-Object { $_ -and "$_" -notmatch 'error|Error|Cannot' } | ForEach-Object { "$_".Trim() })
}

function Start-PythonServer {
    <#  Serve a folder with Python. Returns $true when the process launched. #>
    param([string]$WebDir, [int]$P)

    # A real interpreter only. The Windows Store stub opens the Store and serves nothing.
    $py = $null
    $cmd = Get-Command python -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source -notmatch '\\WindowsApps\\') { $py = $cmd.Source }
    if (-not $py) {
        foreach ($root in @("$env:ProgramFiles\Python313\python.exe",
                            "$env:ProgramFiles\Python312\python.exe",
                            "$env:ProgramFiles\Python311\python.exe",
                            "$env:ProgramFiles\Python310\python.exe",
                            "$env:LOCALAPPDATA\Programs\Python\Python313\python.exe",
                            "$env:LOCALAPPDATA\Programs\Python\Python312\python.exe")) {
            if (Test-Path -LiteralPath $root) { $py = $root; break }
        }
    }
    if (-not $py) {
        $scan = Get-ChildItem -Path @("$env:ProgramFiles", "$env:LOCALAPPDATA\Programs\Python") -Filter 'python.exe' -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($scan) { $py = $scan.FullName }
    }
    $pyArgs = @()
    if (-not $py) {
        $pyLauncher = Get-Command py -ErrorAction SilentlyContinue
        if ($pyLauncher) { $py = $pyLauncher.Source; $pyArgs = @('-3') }
    }
    if (-not $py) { return $false }

    # -WorkingDirectory avoids quoting the path. Start-Process splits arguments at
    # spaces, which breaks http.server on any folder like "CMPE Demonstration".
    Start-Process -FilePath $py `
                  -ArgumentList ($pyArgs + @('-m', 'http.server', "$P")) `
                  -WorkingDirectory $WebDir `
                  -WindowStyle Hidden
    Write-Info "$py -m http.server $P   (cwd: $WebDir)"
    return $true
}

function Get-ProjectRoot {
    <#  Find the folder holding docker-compose.yml, searching from the script
        location downwards a few levels and one level upwards. #>
    param([string]$StartDir, [int]$MaxDepth = 4)

    $names = @('docker-compose.yml', 'docker-compose.yaml', 'compose.yml', 'compose.yaml')

    foreach ($n in $names) {
        $direct = Join-Path $StartDir $n
        if (Test-Path -LiteralPath $direct) { return $StartDir }
    }

    $hits = @()
    for ($d = 1; $d -le $MaxDepth; $d++) {
        $pattern = (1..$d | ForEach-Object { '*' }) -join [IO.Path]::DirectorySeparatorChar
        foreach ($n in $names) {
            $found = Get-ChildItem -LiteralPath $StartDir -Filter $n -File -Recurse -Depth $d -ErrorAction SilentlyContinue
            if ($found) { $hits += $found }
        }
        if ($hits.Count -gt 0) { break }
    }

    # look upwards too, so the launcher can live in its own subfolder or at the
    # top of an unzipped tree
    if ($hits.Count -eq 0) {
        $base = $StartDir
        for ($up = 1; $up -le 3; $up++) {
            $base = Split-Path -Parent $base
            if (-not $base) { break }
            foreach ($n in $names) {
                $found = Get-ChildItem -LiteralPath $base -Filter $n -File -Recurse -Depth $MaxDepth -ErrorAction SilentlyContinue
                if ($found) { $hits += $found }
            }
            if ($hits.Count -gt 0) { break }
        }
    }

    $hits = $hits | Where-Object { (Split-Path -Leaf (Split-Path -Parent $_.FullName)) -notmatch '^node_modules$' }

    if ($hits.Count -eq 0) { return $null }
    if ($hits.Count -eq 1) { return (Split-Path -Parent $hits[0].FullName) }

    # several candidates: prefer one inside a device*-* folder, else the shallowest
    $preferred = $hits | Where-Object { $_.FullName -match 'device\d+[-_]' } | Select-Object -First 1
    if ($preferred) { return (Split-Path -Parent $preferred.FullName) }
    return (Split-Path -Parent ($hits | Sort-Object { $_.FullName.Length } | Select-Object -First 1).FullName)
}

function Resolve-ComposeDir {
    <#  Folder holding a compose file, at $Dir or just below it. #>
    param([string]$Dir, [int]$MaxDepth = 3)
    if (-not $Dir -or -not (Test-Path -LiteralPath $Dir)) { return $null }
    $names = @('docker-compose.yml', 'docker-compose.yaml', 'compose.yml', 'compose.yaml')
    foreach ($n in $names) {
        if (Test-Path -LiteralPath (Join-Path $Dir $n)) { return $Dir }
    }
    foreach ($n in $names) {
        $hit = Get-ChildItem -LiteralPath $Dir -Filter $n -File -Recurse -Depth $MaxDepth -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { return (Split-Path -Parent $hit.FullName) }
    }
    return $null
}

function Get-TargetHint {
    <#  Optional target.txt next to the launcher, naming the device folder.
        Lets the launcher live outside the folder that gets replaced by a patch. #>
    param([string]$ScriptDir)
    foreach ($n in @('target.txt', 'device.txt')) {
        $p = Join-Path $ScriptDir $n
        if (Test-Path -LiteralPath $p) {
            $line = Get-Content -LiteralPath $p -TotalCount 1 -ErrorAction SilentlyContinue
            if ($line) { return $line.Trim() }
        }
    }
    return $null
}

function Get-ComposeInfo {
    <#  Read the published host port and the served host folder out of the
        compose file. This is what survives a patched docker-compose.yml: the
        launcher follows the file instead of assuming 3000 and a folder named web. #>
    param([string]$Root)
    $info = @{ Port = $null; ServeDir = $null }
    if (-not $Root) { return $info }

    foreach ($n in @('docker-compose.yml', 'docker-compose.yaml', 'compose.yml', 'compose.yaml')) {
        $p = Join-Path $Root $n
        if (-not (Test-Path -LiteralPath $p)) { continue }
        $raw = Get-Content -LiteralPath $p -Raw -ErrorAction SilentlyContinue
        if (-not $raw) { break }

        # A compose file can hold several services (Kong + web on device 2,
        # API + web on device 1). Prefer the nginx service, which is the page
        # the launcher serves and opens.
        $scope = $raw
        $blocks = [regex]::Matches($raw, '(?ms)^  ([A-Za-z0-9_.-]+):\s*\r?\n(.*?)(?=^  \S|\z)')
        foreach ($b in $blocks) {
            if ($b.Groups[2].Value -match '(?m)^\s+image:\s*\S*nginx') { $scope = $b.Groups[2].Value; break }
        }

        # ports:  - "3000:80"   or   - 3000:80
        $m = [regex]::Match($scope, '(?m)^\s*-\s*["]?(\d+)\s*:\s*\d+')
        if ($m.Success) { $info.Port = [int]$m.Groups[1].Value }

        # volumes: - ./web:/usr/share/nginx/html:ro   ->  the host side is ./web
        foreach ($line in ($scope -split "`n")) {
            $vm = [regex]::Match($line, '^\s*-\s*["]?(\.{1,2}[\\/][^:"\s]*)')
            if ($vm.Success) {
                $cand = Join-Path $Root $vm.Groups[1].Value.Trim()
                try { $cand = [IO.Path]::GetFullPath($cand) } catch { }
                if (Test-Path -LiteralPath $cand -PathType Container) { $info.ServeDir = $cand; break }
            }
        }
        break
    }
    return $info
}

function Complete-Launcher {
    <#  Write the log, print the summary, pause if interactive, and exit with
        a code: 0 ready, 1 ready with warnings, 2 not ready. #>
    $elapsed = [int]((Get-Date) - $script:StartedAt).TotalSeconds

    $logPath = Join-Path $scriptDir 'launcher-log.txt'
    try {
        $diag = New-Object System.Collections.ArrayList
        [void]$diag.Add('CMPE Demo Launcher log (Build 4)')
        [void]$diag.Add("generated : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
        [void]$diag.Add("device    : $deviceName")
        [void]$diag.Add("computer  : $env:COMPUTERNAME   user: $env:USERNAME")
        [void]$diag.Add("os        : $([Environment]::OSVersion.VersionString)")
        [void]$diag.Add("powershell: $($PSVersionTable.PSVersion)")
        [void]$diag.Add("script dir: $scriptDir")
        [void]$diag.Add("target.txt: $(if ($hint) { $hint } else { '(none)' })")
        [void]$diag.Add("project   : $(if ($projectRoot) { $projectRoot } else { '(not found)' })")
        [void]$diag.Add("serve dir : $(if ($webDir) { $webDir } else { '(none)' })")
        [void]$diag.Add("port      : $Port")
        [void]$diag.Add("tailscale : $(if ($tsExe) { $tsExe } else { '(not found)' })")
        [void]$diag.Add("docker cli: $(if ($dockerCli) { $dockerCli } else { '(not found)' })")
        [void]$diag.Add('')
        [void]$diag.Add('--- docker ---')
        if ($dockerCli) {
            [void]$diag.Add((& $dockerCli version --format 'client {{.Client.Version}} / server {{.Server.Version}}' 2>&1 | Out-String).Trim())
            [void]$diag.Add((& $dockerCli ps -a --format '{{.Names}} | {{.Image}} | {{.Status}} | {{.Ports}}' 2>&1 | Out-String).Trim())
        } else {
            [void]$diag.Add('(no docker cli)')
        }
        [void]$diag.Add('')
        [void]$diag.Add('--- steps ---')
        foreach ($l in $script:LogLines) { [void]$diag.Add($l) }
        [void]$diag.Add('')
        $verdict = if ($script:Failures.Count -gt 0) { 'NOT READY' } elseif ($script:Warnings.Count -gt 0) { 'READY WITH WARNINGS' } else { 'READY' }
        [void]$diag.Add('--- result ---')
        [void]$diag.Add("$verdict  (${elapsed}s)")
        foreach ($w in $script:Warnings) { [void]$diag.Add("WARN  $w") }
        foreach ($f in $script:Failures) { [void]$diag.Add("FAIL  $f") }
        Set-Content -LiteralPath $logPath -Value $diag -Encoding UTF8
    } catch {
        $logPath = Join-Path $env:TEMP 'launcher-log.txt'
        try { Set-Content -LiteralPath $logPath -Value $diag -Encoding UTF8 } catch { }
    }

    Write-Host ''
    Write-Host '  ============================================================' -ForegroundColor DarkCyan
    if ($script:Failures.Count -eq 0 -and $script:Warnings.Count -eq 0) {
        Write-Host '    READY' -ForegroundColor Green
    } elseif ($script:Failures.Count -eq 0) {
        Write-Host '    READY WITH WARNINGS' -ForegroundColor Yellow
    } else {
        Write-Host '    NOT READY' -ForegroundColor Red
    }
    if ($script:Warnings.Count) {
        Write-Host ''
        foreach ($w in $script:Warnings) { Write-Host "    ! $w" -ForegroundColor Yellow }
    }
    if ($script:Failures.Count) {
        Write-Host ''
        foreach ($f in $script:Failures) { Write-Host "    x $f" -ForegroundColor Red }
    }
    Write-Host ''
    Write-Host "    log: $logPath" -ForegroundColor DarkGray
    if ($script:Failures.Count) {
        Write-Host '    Send that launcher-log.txt to Kevin.' -ForegroundColor Yellow
    }
    Write-Host ''
    Write-Host "    finished in ${elapsed}s" -ForegroundColor DarkGray
    Write-Host '  ============================================================' -ForegroundColor DarkCyan
    Write-Host ''

    if (-not $env:LAUNCHER_NO_PAUSE) {
        Write-Host '  Press Enter to close, or K to keep this window open.' -ForegroundColor DarkGray
        $k = Read-Host
    }

    if ($script:Failures.Count -gt 0) { exit 2 }
    if ($script:Warnings.Count -gt 0) { exit 1 }
    exit 0
}

# ---------------------------------------------------------------- main

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
if (-not $scriptDir) { $scriptDir = (Get-Location).Path }

$projectRoot = $null
$hintUsed   = $false
$hintError  = $null
$hint = Get-TargetHint -ScriptDir $scriptDir
if ($hint) {
    $cands = @()
    if ([IO.Path]::IsPathRooted($hint)) {
        $cands += $hint
    } else {
        # usual case: the device folder sits beside the launcher
        $cands += (Join-Path (Split-Path -Parent $scriptDir) $hint)
        $cands += (Join-Path $scriptDir $hint)
        # launcher parked somewhere else, e.g. Downloads: look beside common folders
        $cands += (Join-Path ([Environment]::GetFolderPath('UserProfile')) "Downloads\$hint")
        $cands += (Join-Path ([Environment]::GetFolderPath('Desktop')) $hint)
        $cands += (Join-Path ([Environment]::GetFolderPath('MyDocuments')) $hint)
    }

    foreach ($c in $cands) {
        $resolved = Resolve-ComposeDir -Dir $c
        if ($resolved) { $projectRoot = $resolved; $hintUsed = $true; break }
    }

    # Not beside the launcher: search for a folder with exactly that name, anywhere
    # the launcher can reach quickly. Never silently settle for a different device.
    if (-not $projectRoot) {
        $leaf = Split-Path -Leaf $hint
        $profileDir = [Environment]::GetFolderPath('UserProfile')
        $roots = @(
            (Join-Path $profileDir 'Downloads'),
            ([Environment]::GetFolderPath('Desktop')),
            ([Environment]::GetFolderPath('MyDocuments')),
            (Split-Path -Parent $scriptDir)
        )
        foreach ($r in $roots) {
            if (-not $r -or -not (Test-Path -LiteralPath $r)) { continue }
            $dir = Get-ChildItem -LiteralPath $r -Directory -Filter $leaf -Recurse -Depth 4 -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($dir) {
                $resolved = Resolve-ComposeDir -Dir $dir.FullName
                if ($resolved) { $projectRoot = $resolved; $hintUsed = $true; break }
            }
        }
    }

    if (-not $projectRoot) {
        $hintError = "target.txt names '$hint' but no folder with that name and a docker-compose.yml was found."
    }
} else {
    $projectRoot = Get-ProjectRoot -StartDir $scriptDir
}

$deviceName  = if ($projectRoot) { Split-Path -Leaf $projectRoot } else { if ($hint) { $hint } else { 'unknown' } }

# Refuse to run against the wrong device. With a target.txt present, a mismatch
# means we found somebody else's folder, which is worse than stopping.
if ($projectRoot -and $hint -and (Split-Path -Leaf $projectRoot) -ne (Split-Path -Leaf $hint)) {
    $hintError = "target.txt names '$(Split-Path -Leaf $hint)' but resolved '$projectRoot'."
    $projectRoot = $null
}

# Follow the compose file for the port and the served folder, so a patched
# device folder keeps working without editing the launcher.
$compose = if ($projectRoot) { Get-ComposeInfo -Root $projectRoot } else { @{ Port = $null; ServeDir = $null } }
if ($Port -le 0) { $Port = if ($compose.Port) { $compose.Port } else { 3000 } }

$webDir = $compose.ServeDir
if (-not $webDir -or -not (Test-Path -LiteralPath $webDir)) {
    if ($projectRoot) {
        $cand = Join-Path $projectRoot 'web'
        $webDir = if (Test-Path -LiteralPath $cand) { $cand } else { $projectRoot }
    }
}

Write-Header -DeviceName $deviceName

# ---- step 1: project
Write-Step '1/8  Locating the project'
if (-not $projectRoot) {
    Write-Bad 'Project folder not found.' 'E1-01'
    if ($hintError) { Write-Info $hintError }
    Write-Info 'Fix: put launcher.ps1 next to launcher.exe, and target.txt must name your device folder.'
    Write-Info 'Searched: beside the launcher, Downloads, Desktop, Documents, and 4 levels down.'
    Complete-Launcher
} else {
    Write-Ok "Project folder: $projectRoot"
    if ($hintUsed) { Write-Info "from target.txt: '$hint'" }
    elseif ($hint) { Write-Info "target.txt present but not needed: '$hint'" }
    else {
        Write-Info 'no target.txt, this was found by searching'
        Write-Info 'add target.txt naming your device folder so the right one is always used'
    }
    if ($webDir) { Write-Ok "serving folder: $(Split-Path -Leaf $webDir)" }
    else { Write-Warn2 'could not find the served folder' 'E1-02' }
    if ($compose.Port) { Write-Info "port $Port read from docker-compose.yml" }
    else { Write-Info "port $Port (no published port found in the compose file)" }
}

# ---- step 2: tailscale
Write-Step '2/8  Tailscale'
$tsExe = Find-Tool -Name 'tailscale' -Candidates @(
    'C:\Program Files\Tailscale\tailscale.exe',
    'C:\Program Files (x86)\Tailscale\tailscale.exe',
    (Join-Path $env:LOCALAPPDATA 'Tailscale\tailscale.exe')
)
$tailscaleUp = $false
if (-not $tsExe) {
    Write-Warn2 'Tailscale not found. Local pages still work, server API will not.' 'E2-01'
} else {
    $tsGui = Find-Tool -Name 'tailscale-ipn' -Candidates @(
        'C:\Program Files\Tailscale\tailscale-ipn.exe',
        'C:\Program Files (x86)\Tailscale\tailscale-ipn.exe'
    )

    $status = & $tsExe status 2>&1 | Out-String

    if ($status -match 'Logged out') {
        Write-Info 'Logged out, opening Tailscale so you can sign in...'
        if ($tsGui) { Start-Process -FilePath $tsGui -ErrorAction SilentlyContinue }
        Write-Warn2 'Tailscale is logged out. Sign in using the window that opened, then rerun.' 'E2-02'
    }
    else {
        $connected = $status -match '(?m)^\s*100\.'
        if ($connected) {
            $peer = ($status -split "`n" | Where-Object { $_ -match '(?m)^\s*100\.' } | Select-Object -First 1).Trim()
            Write-Ok "Tailscale connected: $($peer.Split()[0])"
            $tailscaleUp = $true
        }
        else {
            Write-Info 'Not connected, launching Tailscale...'
            if ($tsGui) { Start-Process -FilePath $tsGui -ErrorAction SilentlyContinue }
            else { Write-Info 'Tailscale app not found, waiting anyway...' }

            for ($i = 1; $i -le 45; $i++) {
                Start-Sleep -Seconds 1
                $status = & $tsExe status 2>&1 | Out-String
                if ($status -match '(?m)^\s*100\.') {
                    $peer = ($status -split "`n" | Where-Object { $_ -match '(?m)^\s*100\.' } | Select-Object -First 1).Trim()
                    Write-Ok "Tailscale connected after ${i}s: $($peer.Split()[0])"
                    $tailscaleUp = $true
                    break
                }
                if ($i % 10 -eq 0) { Write-Info "still waiting... ${i}s" }
            }
            if (-not $tailscaleUp) { Write-Warn2 'Tailscale did not connect. Click its tray icon and sign in.' 'E2-03' }
        }
    }
}

# ---- step 3: docker
Write-Step '3/8  Docker engine'
$dockerCli = Find-Tool -Name 'docker' -Candidates @(
    (Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\resources\bin\docker.exe'),
    'C:\Program Files\Docker\Docker\resources\bin\docker.exe',
    'C:\ProgramData\DockerDesktop\version-bin\docker.exe'
)
$dockerUp = $false

if (-not $dockerCli) {
    Write-Warn2 'Docker CLI not found. Will serve the page with Python instead.' 'E3-01'
} else {
    Write-Info "docker: $dockerCli"
    $info = & $dockerCli info --format '{{.ServerVersion}}' 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0 -and $info -notmatch 'error|Cannot connect|failed') {
        Write-Ok "Docker engine running ($($info.Trim()))"
        $dockerUp = $true
    } else {
        Write-Info 'Engine is down, starting Docker Desktop...'
        $dockerGui = Find-Tool -Name '' -Candidates @(
            (Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\Docker Desktop.exe'),
            'C:\Program Files\Docker\Docker\Docker Desktop.exe'
        )
        if (-not $dockerGui) {
            $proc = Get-Process -Name 'Docker Desktop' -ErrorAction SilentlyContinue
            if ($proc) { Write-Info 'Docker Desktop process is running, waiting for the engine...' }
            else { Write-Warn2 'Docker Desktop not found on this PC.' 'E3-02' }
        } else {
            Start-Process -FilePath $dockerGui -ErrorAction SilentlyContinue
            Write-Info "Launched: $dockerGui"
        }
        $deadline = (Get-Date).AddSeconds($DockerWaitSeconds)
        $i = 0
        while ((Get-Date) -lt $deadline) {
            Start-Sleep -Seconds 3
            $i += 3
            $info = & $dockerCli info --format '{{.ServerVersion}}' 2>&1 | Out-String
            if ($LASTEXITCODE -eq 0 -and $info -notmatch 'error|Cannot connect|failed') {
                Write-Ok "Docker engine ready after ${i}s ($($info.Trim()))"
                $dockerUp = $true
                break
            }
            Write-Info "waiting... ${i}s"
        }
        if (-not $dockerUp) {
            Write-Warn2 "Docker engine did not start within $DockerWaitSeconds s. Falling back to Python." 'E3-03'
            Write-Info 'Jenell hit this too. Usual cause: WSL2 needs an update or virtualization is off.'
        }
    }
}

# ---- step 4: serve
Write-Step '4/8  Serving the interface'
$served = $false
$skipDocker = $false
# $webDir and $Port were resolved in step 1 from the compose file.

# Build a fingerprint of the page we expect, so we never trust a stranger on the port.
$localTitle = Get-LocalTitle -WebDir $webDir
$ourKey     = Get-TitleKey $localTitle
if ($ourKey) { Write-Info "expecting page: '$localTitle'" }

$occupant = Get-PageTitle "http://localhost:$Port/"
if ($null -ne $occupant) {
    $isOurs = $ourKey -and ((Get-TitleKey $occupant) -eq $ourKey)
    if ($isOurs) {
        Write-Ok "Already serving our page on port $Port, reusing it"
        $served = $true
    } else {
        Write-Warn2 "Port $Port is serving a different page: '$occupant'" 'E4-01'
        $owners = Get-PortOwners -DockerCli $dockerCli -Port $Port
        $projectLeaf = if ($projectRoot) { Split-Path -Leaf $projectRoot } else { '' }
        $mine = @($owners | Where-Object { $projectLeaf -and ($_ -like "$projectLeaf*") })
        if ($mine.Count -gt 0) {
            Write-Info "our stale container holds the port: $($mine -join ', ') -> removing it"
            Push-Location -LiteralPath $projectRoot
            try { & $dockerCli compose down 2>&1 | Out-Null } finally { Pop-Location }
            Start-Sleep -Seconds 2
        } else {
            if ($owners.Count -gt 0) { Write-Info "held by container: $($owners -join ', ')" }
            else { Write-Info 'not held by Docker, something else owns it' }
            Write-Info "moving to port $($Port + 1) instead of disturbing it"
            $Port = $Port + 1
            # Compose pins its port in the yml, so Docker cannot follow us here.
            $skipDocker = $true
        }
    }
}

if (-not $served -and $dockerUp -and $projectRoot -and -not $skipDocker) {
    Push-Location -LiteralPath $projectRoot
    Write-Info 'docker compose up -d'
    $out = & $dockerCli compose up -d --build 2>&1 | Out-String
    $rc  = $LASTEXITCODE
    if ($rc -ne 0 -and $out -match 'port is already allocated|address already in use|Bind for') {
        Write-Warn2 "Port $Port is already allocated, recreating our container" 'E4-02'
        & $dockerCli compose down 2>&1 | Out-Null
        $out = & $dockerCli compose up -d --build --force-recreate 2>&1 | Out-String
        $rc  = $LASTEXITCODE
    } elseif ($rc -ne 0) {
        Write-Warn2 'compose up failed, retrying once with --force-recreate' 'E4-03'
        $out = & $dockerCli compose up -d --build --force-recreate 2>&1 | Out-String
        $rc  = $LASTEXITCODE
    }
    Pop-Location
    if ($rc -eq 0) {
        Write-Ok 'Container started'
        $served = $true
    } else {
        Write-Warn2 'compose failed, falling back to Python' 'E4-04'
        Write-Info (($out.Trim() -split "`n" | Select-Object -First 3) -join ' | ')
    }
}

if (-not $served -and $webDir) {
    if (Start-PythonServer -WebDir $webDir -P $Port) {
        Write-Ok 'Python server started as fallback'
        $served = $true
    } else {
        Write-Bad 'No Docker engine and no Python. Cannot serve the page.' 'E4-05'
    }
}

# ---- step 5: verify local page
Write-Step "5/8  Checking http://localhost:$Port"
if (Wait-ForUrl -Url "http://localhost:$Port/" -Seconds 20) {
    Write-Ok 'Interface is answering'
} else {
    Write-Bad "Nothing answering on port $Port after 20 s" 'E5-01'
}

# ---- step 6: verify the API in config.js
Write-Step '6/8  Checking the main server (device 1)'
$apiBase = $null
$cfg = $null
foreach ($dir in @($webDir, $projectRoot)) {
    if (-not $dir) { continue }
    $try = Join-Path $dir 'config.js'
    if (Test-Path -LiteralPath $try) { $cfg = $try; break }
}
if ($cfg) {
    $raw = Get-Content -LiteralPath $cfg -Raw -Encoding UTF8
    $m = [regex]::Match($raw, "API_BASE\s*=\s*['""](https?://[^'""\s]+)['""]")
    if ($m.Success) { $apiBase = $m.Groups[1].Value }
}
if (-not $apiBase -and $cfg) {
    $rawCfg = Get-Content -LiteralPath $cfg -Raw -Encoding UTF8
    if ($rawCfg -match 'window\.NODES') {
        # Device 1 admin reaches its API through its own nginx /api/ proxy.
        $apiBase = "http://localhost:$Port"
    } elseif ($rawCfg -match 'location\.hostname') {
        # Device 2 kiosk talks to Kong on the same laptop, port 8000.
        $apiBase = 'http://localhost:8000'
    } elseif ($rawCfg -match 'KONG_IP\s*=\s*[^0-9]+([0-9.]+)') {
        # Devices 3 to 6 build API_BASE from KONG_IP and use Kong port 8000.
        $apiBase = 'http://' + $Matches[1] + ':8000'
    }
}
if (-not $apiBase) {
    Write-Warn2 'Could not read API_BASE from config.js' 'E6-01'
} else {
    Write-Info "API_BASE = $apiBase"
    $health = $apiBase.TrimEnd('/') + '/api/v1/health'
    $code = Test-Url $health 4
    if ($code -eq 200) {
        Write-Ok "Server reachable: $health"
    } else {
        $hostIp = ([Uri]$apiBase).Host
        $ping = Test-Connection -ComputerName $hostIp -Count 1 -Quiet -ErrorAction SilentlyContinue
        if ($ping) {
            Write-Warn2 "Server host answers ping but the API does not. Device 1 app may be down." 'E6-02'
        } else {
            Write-Warn2 "Cannot reach $hostIp. Device 1 is offline, or Tailscale is not connected." 'E6-03'
        }
        Write-Info 'The kiosk page will load and show no menu until this is fixed.'
    }
}

# ---- step 7: vs code
Write-Step '7/8  VS Code'
if ($NoVSCode) {
    Write-Info 'skipped'
} else {
    $code = Find-Tool -Name 'code' -Candidates @(
        (Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\Code.exe'),
        'C:\Program Files\Microsoft VS Code\Code.exe'
    )
    if ($code -and $projectRoot) {
        Start-Process -FilePath $code -ArgumentList @('-n', $projectRoot) -ErrorAction SilentlyContinue
        Write-Ok "Opened $projectRoot"
    } else {
        Write-Warn2 'VS Code not found' 'E7-01'
    }
}

# ---- step 8: browser
Write-Step '8/8  Browser'
if ($NoBrowser) {
    Write-Info 'skipped'
} else {
    Start-Process "http://localhost:$Port/"
    Write-Ok "Opened http://localhost:$Port/"
}

# ---- summary
Complete-Launcher
