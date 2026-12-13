[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$GameExe,
    [ValidateSet('series-x', 'series-s')][string]$ConsoleProfile = 'series-x',
    [ValidateSet(20, 30, 40, 60)][int]$FrameCap = 30,
    [ValidateSet('off', '2x', '3x', '4x')][string]$FrameGeneration = 'off',
    [string]$DataDirectory,
    [string]$CacheDirectory,
    [ValidateSet('selective', 'full')][string]$PipelineMode = 'selective',
    [switch]$ShowFps,
    [switch]$Baseline,
    [switch]$ValidateOnly
)
$ErrorActionPreference = 'Stop'
if (-not $DataDirectory) { $DataDirectory = Join-Path $PSScriptRoot 'user-data' }
if (-not $CacheDirectory) { $CacheDirectory = Join-Path $PSScriptRoot 'cache' }
$runner = Join-Path $PSScriptRoot 'vodka.exe'
$required = @('vodka.exe', 'D3D12\D3D12Core.dll', 'dlss\nvngx_dlss.dll', 'SDL3.dll', 'build-info.json')
if ($FrameGeneration -ne 'off') { $required += @('streamline\sl.interposer.dll', 'streamline\sl.dlss_g.dll', 'streamline\nvngx_dlssg.dll') }
foreach ($file in $required) {
    if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $file) -PathType Leaf)) {
        throw "Missing file: $file. Finish setting up the runtime."
    }
}
$build = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'build-info.json') -Raw | ConvertFrom-Json
if ((Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash -ne $build.runner_sha256) {
    throw 'vodka.exe does not match the verified build. Verify the runtime again before launching.'
}
if (-not (Test-Path -LiteralPath $GameExe -PathType Leaf)) { throw "Game executable not found: $GameExe" }
$gamePath = (Resolve-Path -LiteralPath $GameExe).Path
$DataDirectory = [IO.Path]::GetFullPath($DataDirectory)
$CacheDirectory = [IO.Path]::GetFullPath($CacheDirectory)
if ($DataDirectory.TrimEnd('\') -eq $CacheDirectory.TrimEnd('\')) { throw 'Choose separate folders for saves and cache.' }
if ($gamePath.Contains('"')) { throw 'Invalid game path.' }
$profile = [ordered]@{
    output = '2560x1440'; upscaler = 'DLSS Quality'; frame_generation = $FrameGeneration
    console = $ConsoleProfile; frame_cap = $FrameCap; baseline = [bool]$Baseline
    runner_sha256 = $build.runner_sha256; game = $gamePath
    data_directory = $DataDirectory; cache_directory = $CacheDirectory
    pipeline_mode = $PipelineMode; show_fps = [bool]$ShowFps
}
if ($ValidateOnly) { $profile | ConvertTo-Json; return }

# These variables affect only this child process; restore the caller afterwards.
$values = @{
    LARP_RESOLUTION = '2560x1440'
    LARP_LAZY_PIPELINES = $(if ($PipelineMode -eq 'selective') { '1' } else { '0' })
    LARP_UPSCALER = 'dlss'
    LARP_UPSCALER_SCALE = '0.6666666666666666'
    LARP_FRAME_GENERATION = $FrameGeneration
    LARP_FRAME_GENERATOR = 'dlss'
    LARP_XESS_FG = '0'
    LARP_FRAME_RATE = [string]$FrameCap
    LARP_DLSS_PATH = (Join-Path $PSScriptRoot 'dlss')
    LARP_STREAMLINE_DIR = (Join-Path $PSScriptRoot 'streamline')
    LARP_RR = 'off'
    LARP_NO_MODS = '1'
    LARP_DATA_DIR = $DataDirectory
    LARP_CACHE_DIR = $CacheDirectory
    LARP_ADAPTIVE_INFLATE_CACHE = $(if ($Baseline) { '0' } else { '1' })
    LARP_RAM_AWARE_BLOB_QUEUE = $(if ($Baseline) { '0' } else { '1' })
    LARP_INFLATE_STATS = '1'
    LARP_LOG = 'info'
    LARP_HITCH_MS = '65'
}
$previous = @{}
$logRoot = Join-Path $PSScriptRoot ('logs\' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $logRoot -Force | Out-Null
$profile | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $logRoot 'profile.json') -Encoding UTF8
try {
    foreach ($key in $values.Keys) {
        $previous[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
        [Environment]::SetEnvironmentVariable($key, $values[$key], 'Process')
    }
    Write-Host "1440p / DLSS Quality / Frame Generation $FrameGeneration / $ConsoleProfile / cap $FrameCap FPS"
    Write-Host "Log: $logRoot"
    Write-Host 'The first launch compiles shaders and pipelines. Close the game normally to finish the report.'
    $gameProcess = Start-Process -FilePath $runner -WorkingDirectory $PSScriptRoot `
        -ArgumentList @('run', ('"' + $gamePath + '"'), '--execute', '--console', $ConsoleProfile) `
        -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $logRoot 'stdout.log') `
        -RedirectStandardError (Join-Path $logRoot 'stderr.log')
} finally {
    foreach ($key in $previous.Keys) { [Environment]::SetEnvironmentVariable($key, $previous[$key], 'Process') }
}
if ($ShowFps) {
    try {
        Start-Process -FilePath (Join-Path $PSScriptRoot 'FpsOverlay.exe') -ArgumentList ([string]$gameProcess.Id) | Out-Null
    } catch { Write-Warning "FPS counter unavailable: $_" }
}
$memoryLog = Join-Path $logRoot 'process-memory.csv'
while (-not $gameProcess.HasExited) {
    try {
        $gameProcess.Refresh()
        [pscustomobject]@{
            timestamp = [DateTimeOffset]::Now.ToString('o')
            working_set_mib = ([math]::Round($gameProcess.WorkingSet64 / 1MB, 1)).ToString([Globalization.CultureInfo]::InvariantCulture)
            private_bytes_mib = ([math]::Round($gameProcess.PrivateMemorySize64 / 1MB, 1)).ToString([Globalization.CultureInfo]::InvariantCulture)
        } | Export-Csv -LiteralPath $memoryLog -NoTypeInformation -Append
    } catch { if (-not $gameProcess.HasExited) { Write-Warning $_ } }
    Start-Sleep -Seconds 2
}
$gameProcess.WaitForExit()
& (Join-Path $PSScriptRoot 'Summarize-Run.ps1') -LogDirectory $logRoot
Write-Host "Game closed. Report: $logRoot"
if ($gameProcess.ExitCode -ne 0) { Write-Warning "Exit code: $($gameProcess.ExitCode). See stderr.log." }
