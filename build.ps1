param(
    [switch]$NoGen,
    [switch]$Test
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not $NoGen) {
    Write-Host "[build] tree-sitter generate (tinoc)"
    tree-sitter generate
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    if (Test-Path "tncc\grammar.js") {
        Write-Host "[build] tree-sitter generate (tncc)"
        Push-Location "tncc"
        tree-sitter generate
        $rc = $LASTEXITCODE
        Pop-Location
        if ($rc -ne 0) { exit $rc }
    }
}

New-Item -ItemType Directory -Force -Path "out" | Out-Null

function Compile-Grammar($IncludeDir, $Srcs, $OutLib) {
    if (Get-Command clang -ErrorAction SilentlyContinue) {
        Write-Host "[build] clang -shared -O2 -I$IncludeDir $($Srcs -join ' ') -o $OutLib"
        & clang -shared -O2 "-I$IncludeDir" @Srcs -o $OutLib
    } elseif (Get-Command gcc -ErrorAction SilentlyContinue) {
        Write-Host "[build] gcc -shared -O2 -I$IncludeDir $($Srcs -join ' ') -o $OutLib"
        & gcc -shared -O2 "-I$IncludeDir" @Srcs -o $OutLib
    } elseif (Get-Command cl -ErrorAction SilentlyContinue) {
        Write-Host "[build] cl /nologo /LD /O2 /I$IncludeDir $($Srcs -join ' ') /Fe:$OutLib"
        & cl /nologo /LD /O2 "/I$IncludeDir" @Srcs "/Fe:$OutLib"
    } else {
        Write-Error "No C compiler found (install clang, gcc, or MSVC cl)."
        exit 1
    }
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

$BuiltLibs = @()
$Srcs = @("src\parser.c")
if (Test-Path "src\scanner.c") { $Srcs += "src\scanner.c" }
Compile-Grammar "src" $Srcs "out\tinoc.dll"
$BuiltLibs += "out\tinoc.dll"

if (Test-Path "tncc\src\parser.c") {
    $TnccSrcs = @("tncc\src\parser.c")
    if (Test-Path "tncc\src\scanner.c") { $TnccSrcs += "tncc\src\scanner.c" }
    Compile-Grammar "tncc\src" $TnccSrcs "out\tncc.dll"
    $BuiltLibs += "out\tncc.dll"
}

if ($Test) {
    Write-Host "[test] tree-sitter test (tinoc)"
    tree-sitter test
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    if (Test-Path "tncc\test\corpus") {
        Write-Host "[test] tree-sitter test (tncc)"
        Push-Location "tncc"
        tree-sitter test
        $rc = $LASTEXITCODE
        Pop-Location
        if ($rc -ne 0) { exit $rc }
    }
}

Write-Host "[build] ok -> $($BuiltLibs -join ', ')"
