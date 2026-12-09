param(
    [switch]$NoBuild,
    [switch]$NoGen,
    [switch]$Test
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not $NoBuild) {
    & "$PSScriptRoot\build.ps1" -NoGen:$NoGen -Test:$Test
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

$HelixRuntime = if ($env:HELIX_RUNTIME) {
    $env:HELIX_RUNTIME
} else {
    Join-Path $env:APPDATA "helix\runtime"
}

$GrammarDir = Join-Path $HelixRuntime "grammars"
$QueryDir   = Join-Path $HelixRuntime "queries\tinoc"

New-Item -ItemType Directory -Force -Path $GrammarDir | Out-Null
Copy-Item -Force "out\tinoc.dll" (Join-Path $GrammarDir "tinoc.dll")
Write-Host "[install] grammar -> $(Join-Path $GrammarDir 'tinoc.dll')"

if (Test-Path "queries") {
    New-Item -ItemType Directory -Force -Path $QueryDir | Out-Null
    $SrcReal = (Resolve-Path "queries").Path
    $DstReal = (Resolve-Path $QueryDir).Path
    if ($SrcReal -ieq $DstReal) {
        Write-Host "[install] queries already linked ($QueryDir)"
    } else {
        Copy-Item -Force "queries\*.scm" $QueryDir
        Write-Host "[install] queries -> $QueryDir"
    }
}

if (Get-Command hx -ErrorAction SilentlyContinue) {
    hx --health tinoc
}
