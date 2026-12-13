# Native checks for a private wx_stage.py build. Nothing is installed. The fresh-world probe blocks saves and loads.
[CmdletBinding()]
param([Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Stage)
$ErrorActionPreference = 'Stop'
$target = Join-Path $PSScriptRoot "../dist/wx_qa/$Stage"
$target = (Resolve-Path -LiteralPath $target).Path
$client = Join-Path $target 'client'
$exe = Join-Path $client 'win32/BattleBrothers.exe'
$report = Get-Content -LiteralPath (Join-Path $target 'wx_verified.json') -Raw | ConvertFrom-Json
if ($report.runner -and $report.trial) {
    if (Get-Process -Name BattleBrothers -ErrorAction SilentlyContinue) { throw 'Existing game, leaving local runner alone' }
    $client = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../dist/wx_qa/wx_runner/client'))
    $exe = Join-Path $client 'win32/BattleBrothers.exe'
    if (!(Test-Path -LiteralPath (Join-Path $client '../wx_local.json'))) { throw 'Missing local manifest' }
    foreach ($rel in @('..','.','data','win32')) {
        if ((Get-Item -LiteralPath (Join-Path $client $rel)).LinkType) { throw 'Unexpected link in local runner' }
    }
    foreach ($name in @('mod_wuxia.zip','mod_wx_trial_probe.zip')) {
        $dest = Join-Path $client "data/$name"
        if ((Test-Path -LiteralPath $dest) -and (Get-Item -LiteralPath $dest).LinkType) { throw 'Unexpected linked archive' }
        $source = $target
        if ($name -eq 'mod_wuxia.zip' -and $report.candidate) {
            if ($report.candidate -notmatch '^[a-zA-Z0-9_-]{1,64}$') { throw 'Invalid release reference' }
            $source = Join-Path (Split-Path -Parent $target) $report.candidate
            if ((Get-Item -LiteralPath $source).LinkType -or (Get-Item -LiteralPath (Join-Path $source $name)).LinkType) {
                throw 'Unexpected link in release stage'
            }
        }
        Copy-Item -LiteralPath (Join-Path $source $name) -Destination $dest
    }
}
if ($report.local_client.'win32/BattleBrothers.exe' -ne (Get-FileHash -LiteralPath $exe).Hash) { throw 'Client copy not verified' }
if ($report.archive -ne (Get-FileHash -LiteralPath (Join-Path $client 'data/mod_wuxia.zip')).Hash) { throw 'Build not verified' }
$probe = Join-Path $client 'data/mod_wx_trial_probe.zip'
if ($report.trial -and $report.probe -ne (Get-FileHash -LiteralPath $probe).Hash) { throw 'Probe mismatch' }
$music = Join-Path $client 'data/mod_wx_journey_music.zip'
if ($report.journey) {
    if ($report.journey -ne (Get-FileHash -LiteralPath $music).Hash) { throw 'Music mismatch' }
} elseif (Test-Path -LiteralPath $music) { throw 'Unexpected optional music' }
if (!$report.trial -and (Test-Path -LiteralPath $probe)) { throw 'Unexpected probe' }
if (Get-Process -Name BattleBrothers -ErrorAction SilentlyContinue) { throw 'Another game is running. Leaving it alone.' }
if (!(Get-Process -Name Steam -ErrorAction SilentlyContinue)) { throw 'Steam must already be running to avoid a launch redirect' }
if (Test-Path -LiteralPath (Join-Path $client 'savegames')) { throw 'Use a fresh client copy' }
# Keep aggregate system headroom alongside this 32-bit client's memory usage.
if (!('WXMemoryStatus' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential)]
public struct WXMemoryStatus
{
    private UInt32 size, load;
    public UInt64 totalPhysical, availablePhysical, commitLimit, availableCommit;
    private UInt64 totalVirtual, availableVirtual, reserved;
    [DllImport("kernel32.dll")]
    private static extern bool GlobalMemoryStatusEx(ref WXMemoryStatus status);
    public static WXMemoryStatus Read()
    {
        WXMemoryStatus value = new WXMemoryStatus();
        value.size = (UInt32)Marshal.SizeOf(typeof(WXMemoryStatus));
        GlobalMemoryStatusEx(ref value);
        return value;
    }
}
'@
}
$folder = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Battle Brothers'
$log = Join-Path $folder 'log.html'
$work = New-Item -ItemType Directory -Path (Join-Path $target ('wx_menu_' + (Get-Date -Format 'yyyyMMdd_HHmmss')))
$profile = @('log.html','config.cfg','version.cfg')
$protected = [System.Collections.Generic.List[System.IO.FileStream]]::new()
$process = $null
$initial = @{}
$ok = $false
$oldID = $env:SteamAppId
$oldGame = $env:SteamGameId
try {
    foreach ($file in (Get-ChildItem -LiteralPath (Join-Path $folder 'savegames') -File)) {
        if (($file.Attributes -band [IO.FileAttributes]::Offline) -ne 0) { throw 'Offline save placeholder. Aborting without hydration.' }
        $protected.Add([IO.File]::Open($file.FullName, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read))
    }
    foreach ($name in $profile) {
        $p = Join-Path $folder $name
        $initial[$name] = (Get-Item -LiteralPath $p).LastWriteTimeUtc
        Copy-Item -LiteralPath $p -Destination (Join-Path $work.FullName ('before_' + $name))
    }
    Write-Host 'Read locks held on saves:' $protected.Count
    $env:SteamAppId = '365360'
    $env:SteamGameId = '365360'
    $audioMode = @{}
    if (!$report.case.gameMute) { $audioMode['ArgumentList'] = '-nosound' }
    $process = Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe) @audioMode -WindowStyle Hidden -PassThru
    $actual = $null
    for ($i=0; $i -lt 30 -and !$process.HasExited -and !$actual; $i++) {
        Start-Sleep -Milliseconds 100
        $actual = (Get-Process -Id $process.Id -ErrorAction SilentlyContinue).Path
    }
    if (!$process.HasExited -and $actual -ne $exe) { throw "Unexpected launch path '$actual'" }
    Write-Host 'Only monitoring copied client PID' $process.Id
    # Sample only the copied process. Windows working set, private bytes and
    # script timings measure different things. Keep enough detail to recheck.
    $memory = [Collections.Generic.List[object]]::new()
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $budget = if ($report.trial -eq 'world' -and $report.case.term) { 140 + 220 * [int]$report.case.term } elseif ($report.trial -eq 'world' -and $report.case.hold) { 610 } elseif ($report.trial -eq 'world' -and $report.case.delivery) { 315 } elseif ($report.trial -eq 'world' -and ($report.case.escape -or $report.case.calendar)) { 240 } elseif ($report.trial -eq 'world') { 165 } elseif ($report.case) { 60 + 960 * $report.case.runs } else { 60 }
    $deadline = [DateTime]::UtcNow.AddSeconds($budget)
    $body = ''
    $doneCount = 0
    $sinceFinished = $null
    do {
        Start-Sleep -Milliseconds 500
        if (!$process.HasExited) {
            $process.Refresh()
            if (!$process.HasExited) {
                $status = [WXMemoryStatus]::Read()
                $memory.Add([ordered]@{
                    availablePhysical = $status.availablePhysical
                    availableCommit = $status.availableCommit
                    commitLimit = $status.commitLimit
                    virtualBytes = $process.VirtualMemorySize64
                    peakVirtualBytes = $process.PeakVirtualMemorySize64
                    elapsedMS = $timer.ElapsedMilliseconds
                    privateBytes = $process.PrivateMemorySize64
                    workingSet = $process.WorkingSet64
                    peakWorkingSet = $process.PeakWorkingSet64
                    cpuMS = [long]$process.TotalProcessorTime.TotalMilliseconds
                    handles = $process.HandleCount
                    # Last observed scenario marker. Odd is a live battle,
                    # even is the interval between finish and the next spawn.
                    scenarioMarkers = $doneCount
                })
            }
        }
        if ((Get-Item -LiteralPath $log).LastWriteTimeUtc -ne $initial['log.html']) {
            try {
                $stream = [IO.File]::Open($log, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
                try {
                    $reader = [IO.StreamReader]::new($stream)
                    try { $body = $reader.ReadToEnd() } finally { $reader.Dispose() }
                } finally { $stream.Dispose() }
            } catch [IO.IOException] { continue }
            if ($report.case) {
                $recent = [regex]::Matches($body,'\[WX-CHECK\] \w+ \d+ (finished=|spawn size=)').Count
                if ($recent -ne $doneCount) { $doneCount = $recent; $sinceFinished = [DateTime]::UtcNow }
                if ($recent -gt 0 -and ($recent % 2) -eq 0 -and ([DateTime]::UtcNow - $sinceFinished).TotalSeconds -gt 45) {
                    Write-Warning 'No acknowledgement after tactical state finished'
                    break
                }
            }
            $ready = (!$report.trial -and $body -match 'MainMenuScreen.{0,25}successfully registered') -or ($report.trial -and $body -match '\[WX-PROBE\] (PASS|FAIL)')
            if ($body -match 'row (error|critical)' -or $ready -and
              (!$report.selftest -or $body -match '\[WX-SELFTEST\] =+ Result: \d+ PASSED, \d+ FAILED')) {
                Start-Sleep -Seconds 2
                break
            }
        }
    } while (!$process.HasExited -and [DateTime]::UtcNow -lt $deadline)
    if ($process.HasExited) {
        Write-Host 'Client exited' $process.ExitCode
        if ($process.ExitCode -eq 53) { throw 'Steam redirected launch. Do not credit the installed game.' }
    }
} finally {
    $env:SteamAppId = $oldID
    $env:SteamGameId = $oldGame
    try {
        if ($null -ne $process -and !$process.HasExited) {
            [void]$process.CloseMainWindow()
            if (!$process.WaitForExit(4000)) { $process.Kill(); [void]$process.WaitForExit(5000) }
        }
        if ($null -ne $process -and !(Get-Process -Name BattleBrothers -ErrorAction SilentlyContinue)) {
            foreach ($name in $profile) {
                $p = Join-Path $folder $name
                if ((Get-Item -LiteralPath $p).LastWriteTimeUtc -ne $initial[$name]) {
                    Copy-Item -LiteralPath $p -Destination (Join-Path $work.FullName $name)
                    Copy-Item -LiteralPath (Join-Path $work.FullName ('before_' + $name)) -Destination $p
                    [IO.File]::SetLastWriteTimeUtc($p, $initial[$name])
                    if ((Get-FileHash -LiteralPath $p).Hash -ne (Get-FileHash -LiteralPath (Join-Path $work.FullName ('before_' + $name))).Hash) { throw 'Restore mismatch' }
                }
            }
        }
        if ($null -ne $process -and $process.HasExited) {
            $now = @(Get-ChildItem -LiteralPath (Join-Path $folder 'savegames') -File)
            if ($now.Count -ne $protected.Count) { throw 'Save directory changed while running' }
            foreach ($name in $profile) {
                $old = Join-Path $work.FullName ('before_' + $name)
                if ((Get-FileHash -LiteralPath $old).Hash -ne (Get-FileHash -LiteralPath (Join-Path $folder $name)).Hash) {
                    throw 'Profile was not restored'
                }
            }
        }
    } finally {
        foreach ($guard in $protected) { $guard.Dispose() }
    }
}
Write-Host 'Output:' $work.FullName
$testLog = Join-Path $work.FullName 'log.html'
if (!(Test-Path -LiteralPath $testLog)) { throw 'No fresh game log from staged process' }
$text = [IO.File]::ReadAllText($testLog)
$lines = [regex]::Matches($text,'<div class="row (.*?)"><div class="entry-container">.*?<div class="text">(.*?)</div>')
$lines | Where-Object { $_.Groups[1].Value -match 'error|critical' -or $_.Groups[2].Value -match 'MainMenuScreen|\[WX-SELFTEST\] =+ Result:|mod_wuxia. Loaded|FAILED' } | Select-Object -First 15 | ForEach-Object { ($_.Groups[2].Value -replace '<.*?>','') }
$marker = [regex]::Escape($report.version)
$ok = $text -match "MainMenuScreen.{0,25}successfully registered" -and $text -match $marker -and $text -match '\[mod_wuxia\] Loaded' -and $text -notmatch 'row (error|critical)' -and (!$report.selftest -or $text -match '\[WX-SELFTEST\] =+ Result: \d+ PASSED, 0 FAILED')
if ($report.trial -eq 'control') {
    $ok = $text -match "MainMenuScreen.{0,25}successfully registered" -and $text -notmatch '\[mod_wuxia\] Loaded|row (error|critical)'
}
if ($report.trial) {
    $lines | Where-Object { $_.Groups[2].Value -match '\[WX-(TRIAL|PROBE)\]' } | ForEach-Object { $_.Groups[2].Value }
    $pass = if ($report.case) { '[WX-PROBE] PASS ' + $report.trial } else { '[WX-PROBE] PASS boss_' + $report.trial }
    $ok = $ok -and $text.Contains($pass) -and !$text.Contains('[WX-PROBE] FAIL')
}
# The engine can log warnings even after the probe reports success.
# Reject missing art here as well as in the independent report verifier.
if ($text -match 'Failed to load (procedural content|texture from file)|Unknown Brush requested') {
    Write-Warning 'Missing tactical sprite, texture or procedural image'
    $ok = $false
}
if ($report.journey) {
    $ok = $ok -and $text -match '\[wx_journey_music\] maps=[1-9]\d* combat=[1-9]\d* linked=[1-9]\d* '
}
if ($report.case.gameMute) {
    $ok = $ok -and $text.Contains('[WX-CHECK] world 1 audio=game_master_zero')
}
$measurements = Join-Path $work.FullName 'wx_process.json'
ConvertTo-Json -InputObject $memory.ToArray() | Set-Content -LiteralPath $measurements -Encoding utf8
if (!$ok) { throw 'Staged game check did not pass' }
[ordered]@{
    stage = $Stage
    archive = $report.archive
    probe = $report.probe
    journey = $report.journey
    protected = $protected.Count
    audio = if ($report.case.gameMute) { 'muted-game-master' } else { 'nosound' }
    log = (Get-FileHash -LiteralPath $testLog).Hash.ToLowerInvariant()
    processLog = (Get-FileHash -LiteralPath $measurements).Hash.ToLowerInvariant()
    profileRestored = $true
} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $work.FullName 'wx_result.json') -Encoding utf8
Write-Host 'Staged game check passed.'
