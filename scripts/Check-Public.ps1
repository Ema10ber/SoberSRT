$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot)
try {
    $files = @(git ls-files --cached)
    if ($LASTEXITCODE -ne 0 -or !$files.Count) { throw 'Missing or empty Git index.' }
    foreach ($path in $files) {
        if ($path -notmatch '^(\.gitignore|\.gitattributes|README\.md|NOTICE\.md|LICENSE|docs/[\w-]+\.md|launcher/[\w-]+\.(cmd|xaml|ps1|cs)|overlay/[\w-]+\.cs|patches/(LICENSE|lowram\.patch)|scripts/[\w-]+\.ps1|\.github/workflows/[\w-]+\.yml)$') { throw "Unexpected file: $path" }
    }
    git grep --cached -Il -E -e '[A-Za-z]:[\\/](Users|GTA[0-9])|gh[pousr]_[A-Za-z0-9]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY-----' -- .
    if ($LASTEXITCODE -ne 1) { throw 'Check the listed files for personal paths or credentials.' }
    Write-Output "Git index checked: $($files.Count) files."
} finally { Pop-Location }
# git grep returns 1 for a clean scan. Report success to the Actions shell.
exit 0
