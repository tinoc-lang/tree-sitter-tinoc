param(
    [switch]$NoGen,
    [switch]$Test
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not $NoGen) {
    Write-Host "[build] tree-sitter generate"
    tree-sitter generate
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

New-Item -ItemType Directory -Force -Path "out" | Out-Null

$Srcs = @("src\parser.c")
if (Test-Path "src\scanner.c") {
    $Srcs += "src\scanner.c"
}

$OutLib = "out\tinoc.dll"

if (Get-Command clang -ErrorAction SilentlyContinue) {
    Write-Host "[build] clang -shared -O2 -Isrc $($Srcs -join ' ') -o $OutLib"
    & clang -shared -O2 -Isrc @Srcs -o $OutLib
} elseif (Get-Command gcc -ErrorAction SilentlyContinue) {
    Write-Host "[build] gcc -shared -O2 -Isrc $($Srcs -join ' ') -o $OutLib"
    & gcc -shared -O2 -Isrc @Srcs -o $OutLib
} elseif (Get-Command cl -ErrorAction SilentlyContinue) {
    Write-Host "[build] cl /nologo /LD /O2 /Isrc $($Srcs -join ' ') /Fe:$OutLib"
    & cl /nologo /LD /O2 /Isrc @Srcs "/Fe:$OutLib"
} else {
    Write-Error "No C compiler found (install clang, gcc, or MSVC cl)."
    exit 1
}

if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ($Test) {
    $Samples = @(
        "..\tinoc_compiler\syntax\generics.tnc",
        "..\tinoc_compiler\tests\test_generics_3b.tnc"
    )
    foreach ($s in $Samples) {
        if (Test-Path $s) {
            Write-Host "[test] tree-sitter parse -q $s"
            tree-sitter parse -q $s
            if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        }
    }
}

Write-Host "[build] ok -> $OutLib"
