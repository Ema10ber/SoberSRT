[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$out = Join-Path $root 'dist'
New-Item -ItemType Directory -Force -Path $out | Out-Null
foreach ($file in 'Launcher.ps1','Interface.xaml','Start-1440p.ps1','Summarize-Run.ps1','Start-SoberSRT.cmd') {
    Copy-Item -LiteralPath (Join-Path $root "launcher\$file") -Destination $out -Force
}
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$exe = Join-Path $out 'FpsOverlay.exe'
& $compiler /nologo /target:winexe /optimize+ /platform:x64 /r:System.Windows.Forms.dll /r:System.Drawing.dll "/out:$exe" (Join-Path $root 'overlay\FpsOverlay.cs')
if ($LASTEXITCODE -ne 0) { throw 'Overlay build failed' }
$test = Start-Process -FilePath $exe -ArgumentList '--test' -PassThru -Wait -WindowStyle Hidden
if ($test.ExitCode -ne 0) { throw 'FPS test failed' }
& (Join-Path $out 'Launcher.ps1') -CheckOnly
Write-Output "Launcher built in $out"
