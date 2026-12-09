#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

DO_GEN=1
DO_TEST=0

for arg in "$@"; do
    case "$arg" in
        --no-gen) DO_GEN=0 ;;
        --test) DO_TEST=1 ;;
        -h | --help)
            echo "Usage: ./build.sh [--no-gen] [--test]"
            exit 0
            ;;
        *)
            echo "build.sh: unknown option '$arg'" >&2
            exit 1
            ;;
    esac
done

if [ "$DO_GEN" -eq 1 ]; then
    echo "[build] tree-sitter generate"
    tree-sitter generate
fi

CC="${CC:-}"
if [ -z "$CC" ]; then
    if command -v clang > /dev/null 2>&1; then
        CC="clang"
    elif command -v gcc > /dev/null 2>&1; then
        CC="gcc"
    else
        echo "build.sh: no C compiler found (install clang or gcc)" >&2
        exit 1
    fi
fi

UNAME_S="$(uname -s)"
EXT="so"
SHARED_FLAG="-shared"
if [ "$UNAME_S" = "Darwin" ]; then
    EXT="dylib"
    SHARED_FLAG="-dynamiclib"
fi

mkdir -p out
SRCS=("src/parser.c")
if [ -f "src/scanner.c" ]; then
    SRCS+=("src/scanner.c")
fi

OUT_LIB="out/tinoc.${EXT}"
echo "[build] ${CC} ${SHARED_FLAG} -fPIC -O2 -Isrc ${SRCS[*]} -o ${OUT_LIB}"
"$CC" "$SHARED_FLAG" -fPIC -O2 -Isrc "${SRCS[@]}" -o "$OUT_LIB"

if [ "$DO_TEST" -eq 1 ]; then
    PARSE_ENV=()
    if [ -n "${TERMUX_VERSION:-}" ] || [ "$(uname -o 2> /dev/null || true)" = "Android" ]; then
        PARSE_ENV=(env "CFLAGS=--target=aarch64-linux-android24")
    fi

    for sample in ../tinoc_compiler/syntax/generics.tnc ../tinoc_compiler/tests/test_generics_3b.tnc; do
        if [ -f "$sample" ]; then
            echo "[test] tree-sitter parse -q $sample"
            "${PARSE_ENV[@]}" tree-sitter parse -q "$sample"
        fi
    done
fi

echo "[build] ok -> ${OUT_LIB}"
