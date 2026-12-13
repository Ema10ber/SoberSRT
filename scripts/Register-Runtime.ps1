param([Parameter(Mandatory=$true)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedSha256)
$ErrorActionPreference = 'Stop'
$out = Join-Path (Split-Path $PSScriptRoot) 'dist'
$hash = (Get-FileHash -LiteralPath (Join-Path $out 'vodka.exe') -Algorithm SHA256).Hash
if ($hash -ne $ExpectedSha256) { throw 'Runtime hash mismatch.' }
@{runner_sha256=$hash} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $out 'build-info.json') -Encoding UTF8
Write-Output 'Runtime verified and registered.'
