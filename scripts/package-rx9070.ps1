# Packs a built runtime for XKG Launcher 2: dist\VIctory-RX9070-<tag>-win64.zip + dist\SHA256SUMS.txt.
# Used by .github/workflows/release-rx9070.yml, and locally to make the same zip without a release:
#   cargo build --locked --profile diag -p victory --features diagnostics
#   powershell -NoProfile -File scripts\package-rx9070.ps1 -Tag rx9070-v2
# The zip holds only what this repository builds and its own text files: no game files.
param([Parameter(Mandatory)][string]$Tag)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $root 'target\diag\victory.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw "Build first: $exe is missing." }

$stage = Join-Path $root 'dist\stage'
if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
New-Item -ItemType Directory -Path (Join-Path $stage 'target\diag') -Force | Out-Null
Copy-Item -LiteralPath $exe -Destination (Join-Path $stage 'target\diag\victory.exe')
foreach ($f in 'skip-pipelines.txt', 'LICENSE', 'README.md') { Copy-Item -LiteralPath (Join-Path $root $f) -Destination $stage }

# switches.txt: the VICTORY_* switches the source reads (the launcher's SwitchScanner, same rule),
# CONSOLE_SERIES_S when the app has the Series S option, and SCAN_V2 (scanned by the current rule).
$found = New-Object System.Collections.Generic.SortedSet[string]
foreach ($dir in 'crates', 'apps') {
    foreach ($f in Get-ChildItem -LiteralPath (Join-Path $root $dir) -Recurse -Filter *.rs -File) {
        $text = [System.IO.File]::ReadAllText($f.FullName)
        foreach ($m in [regex]::Matches($text, '"(VICTORY_[A-Z0-9_]+)"')) { [void]$found.Add($m.Groups[1].Value) }
        if ($dir -eq 'apps' -and $text.Contains('SeriesS')) { [void]$found.Add('CONSOLE_SERIES_S') }
    }
}
[void]$found.Add('SCAN_V2')
[System.IO.File]::WriteAllLines((Join-Path $stage 'switches.txt'), [string[]]$found)

$zipName = "VIctory-RX9070-$Tag-win64.zip"
$zip = Join-Path $root "dist\$zipName"
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip
$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
[System.IO.File]::WriteAllText((Join-Path $root 'dist\SHA256SUMS.txt'), "$hash  $zipName`n")
Remove-Item -LiteralPath $stage -Recurse -Force
"$zipName  $hash  ($($found.Count) switches)"
