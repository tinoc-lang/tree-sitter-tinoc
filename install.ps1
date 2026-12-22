param(
    [switch]$NoBuild,
    [switch]$NoGen,
    [switch]$NoConfig,
    [switch]$Test
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not $NoBuild) {
    & "$PSScriptRoot\build.ps1" -NoGen:$NoGen -Test:$Test
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

$HelixConfigDir = Join-Path $env:APPDATA "helix"
$HelixRuntime = if ($env:HELIX_RUNTIME) {
    $env:HELIX_RUNTIME
} else {
    Join-Path $HelixConfigDir "runtime"
}

$GrammarDir = Join-Path $HelixRuntime "grammars"
New-Item -ItemType Directory -Force -Path $GrammarDir | Out-Null

function Install-Queries($SrcDir, $DstDir) {
    if (Test-Path $SrcDir) {
        New-Item -ItemType Directory -Force -Path $DstDir | Out-Null
        $SrcReal = (Resolve-Path $SrcDir).Path
        $DstReal = (Resolve-Path $DstDir).Path
        if ($SrcReal -ieq $DstReal) {
            Write-Host "[install] queries already linked ($DstDir)"
        } else {
            Copy-Item -Force (Join-Path $SrcDir "*.scm") $DstDir
            Write-Host "[install] queries -> $DstDir"
        }
    }
}

Copy-Item -Force "out\tinoc.dll" (Join-Path $GrammarDir "tinoc.dll")
Write-Host "[install] grammar -> $(Join-Path $GrammarDir 'tinoc.dll')"
Install-Queries "queries" (Join-Path $HelixRuntime "queries\tinoc")

if (Test-Path "out\tncc.dll") {
    Copy-Item -Force "out\tncc.dll" (Join-Path $GrammarDir "tncc.dll")
    Write-Host "[install] grammar -> $(Join-Path $GrammarDir 'tncc.dll')"
    Install-Queries "tncc\queries" (Join-Path $HelixRuntime "queries\tncc")
}

if (-not $NoConfig) {
    $LangToml = Join-Path $HelixConfigDir "languages.toml"
    New-Item -ItemType Directory -Force -Path $HelixConfigDir | Out-Null
    $RootEsc = $PSScriptRoot.Replace("\", "/")
    $TnccEsc = (Join-Path $PSScriptRoot "tncc").Replace("\", "/")
    $Content = if (Test-Path $LangToml) { Get-Content -Raw -Path $LangToml } else { "" }
    $Original = $Content

    $TinocBlock = @"
# >>> tinoc >>>
[language-server.tinoc-lsp]
command = "tinoc"
args = ["lsp"]

[[language]]
name = "tinoc"
scope = "source.tinoc"
file-types = ["tnc"]
comment-tokens = ["//", "///", "//!"]
roots = ["tinoc.tncc", "tinoc.lock", ".tinoc", ".git"]
block-comment-tokens = { start = "/*", end = "*/" }
indent = { tab-width = 4, unit = "    " }
formatter = { command = "tinoc", args = ["fmt", "--stdin"] }
auto-format = true
language-servers = ["tinoc-lsp"]

[[grammar]]
name = "tinoc"
source = { path = "$RootEsc" }
# <<< tinoc <<<
"@

    if ($Content -match "(?s)# >>> tinoc >>>.*?# <<< tinoc <<<") {
        $Content = [regex]::Replace($Content, "(?s)# >>> tinoc >>>.*?# <<< tinoc <<<", $TinocBlock)
    } elseif ($Content -notmatch '(?m)^name\s*=\s*"tinoc"\s*$') {
        if ($Content.Length -gt 0 -and -not $Content.EndsWith("`n")) { $Content += "`n" }
        $Content += "`n$TinocBlock`n"
    }

    $TnccBlock = @"
# >>> tinoc-tncc >>>
[[language]]
name = "tncc"
scope = "source.tncc"
file-types = ["tncc", { glob = "tinoc.lock" }]
roots = ["tinoc.tncc", "tinoc.lock", ".tinoc", ".git"]
grammar = "tncc"
comment-tokens = ["//"]
block-comment-tokens = { start = "/*", end = "*/" }
indent = { tab-width = 4, unit = "    " }

[[grammar]]
name = "tncc"
source = { path = "$TnccEsc" }
# <<< tinoc-tncc <<<
"@

    if ($Content -match "(?s)# >>> tinoc-tncc >>>.*?# <<< tinoc-tncc <<<") {
        $Content = [regex]::Replace($Content, "(?s)# >>> tinoc-tncc >>>.*?# <<< tinoc-tncc <<<", $TnccBlock)
    } else {
        if ($Content.Length -gt 0 -and -not $Content.EndsWith("`n")) { $Content += "`n" }
        $Content += "`n$TnccBlock`n"
    }

    if ($Content -ne $Original) {
        if (Test-Path $LangToml) { Copy-Item -Force $LangToml "$LangToml.bak" }
        Set-Content -Path $LangToml -Value $Content -Encoding UTF8
        Write-Host "[install] updated Helix config -> $LangToml"
    } else {
        Write-Host "[install] Helix config already up to date ($LangToml)"
    }
}

if (Get-Command hx -ErrorAction SilentlyContinue) {
    hx --health tinoc
    hx --health tncc
}
