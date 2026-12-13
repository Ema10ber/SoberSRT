param([Parameter(Mandatory=$true)][string]$LogDirectory)
$ErrorActionPreference = 'Stop'
$stderr = Join-Path $LogDirectory 'stderr.log'
$windows = @()
$culture = [Globalization.CultureInfo]::InvariantCulture
if (Test-Path -LiteralPath $stderr) {
    foreach ($line in [IO.File]::ReadLines($stderr)) {
        if ($line -match 'times between presents over (\d+) frames: shortest ([\d.]+) ms, median ([\d.]+), 95th percentile ([\d.]+), 99th ([\d.]+), longest ([\d.]+)') {
            $windows += [pscustomobject]@{
                frames = [int]$Matches[1]
                median_ms = [double]::Parse($Matches[3], $culture)
                p95_ms = [double]::Parse($Matches[4], $culture)
                p99_ms = [double]::Parse($Matches[5], $culture)
                longest_ms = [double]::Parse($Matches[6], $culture)
            }
        }
    }
}
if ($windows.Count) { $windows | Export-Csv (Join-Path $LogDirectory 'frame-windows.csv') -NoTypeInformation }
$memoryPath = Join-Path $LogDirectory 'process-memory.csv'
$memory = if (Test-Path -LiteralPath $memoryPath) { @(Import-Csv $memoryPath) } else { @() }
$profilePath = Join-Path $LogDirectory 'profile.json'
$fg = if (Test-Path -LiteralPath $profilePath) { (Get-Content $profilePath -Raw | ConvertFrom-Json).frame_generation } else { 'unknown' }
$summary = [ordered]@{
    requested_frame_generation = $fg
    timing_windows = $windows.Count
    measured_frames = ($windows | Measure-Object -Property frames -Sum).Sum
    windows_p99_at_most_50ms = @($windows | Where-Object { $_.p99_ms -le 50 }).Count
    windows_p99_at_most_33_4ms = @($windows | Where-Object { $_.p99_ms -le 33.4 }).Count
    peak_working_set_mib = ($memory | ForEach-Object { [double]::Parse($_.working_set_mib, $culture) } | Measure-Object -Maximum).Maximum
    peak_private_bytes_mib = ($memory | ForEach-Object { [double]::Parse($_.private_bytes_mib, $culture) } | Measure-Object -Maximum).Maximum
    note = 'Percentiles apply to individual time windows. With frame generation enabled, displayed FPS can differ from rendered FPS. Menus and loading screens are included. Compare the same scene with a warm cache.'
}
$summary | ConvertTo-Json | Set-Content (Join-Path $LogDirectory 'summary.json') -Encoding UTF8
$summary | ConvertTo-Json
