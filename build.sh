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
    echo "[build] tree-sitter generate (tinoc)"
    tree-sitter generate
    if [ -f "tncc/grammar.js" ]; then
        echo "[build] tree-sitter generate (tncc)"
        (cd tncc && tree-sitter generate)
    fi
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

BUILT_LIBS=()
OUT_LIB="out/tinoc.${EXT}"
echo "[build] ${CC} ${SHARED_FLAG} -fPIC -O2 -Isrc ${SRCS[*]} -o ${OUT_LIB}"
"$CC" "$SHARED_FLAG" -fPIC -O2 -Isrc "${SRCS[@]}" -o "$OUT_LIB"
BUILT_LIBS+=("$OUT_LIB")

OUT_TNCC="out/tncc.${EXT}"
if [ -f "tncc/src/parser.c" ]; then
    TNCC_SRCS=("tncc/src/parser.c")
    if [ -f "tncc/src/scanner.c" ]; then
        TNCC_SRCS+=("tncc/src/scanner.c")
    fi
    echo "[build] ${CC} ${SHARED_FLAG} -fPIC -O2 -Itncc/src ${TNCC_SRCS[*]} -o ${OUT_TNCC}"
    "$CC" "$SHARED_FLAG" -fPIC -O2 -Itncc/src "${TNCC_SRCS[@]}" -o "$OUT_TNCC"
    BUILT_LIBS+=("$OUT_TNCC")
fi

if [ "$DO_TEST" -eq 1 ]; then
    PARSE_ENV=()
    if [ -n "${TERMUX_VERSION:-}" ] || [ "$(uname -o 2> /dev/null || true)" = "Android" ]; then
        PARSE_ENV=(env "CFLAGS=--target=aarch64-linux-android24")
    fi

    echo "[test] tree-sitter test (tinoc)"
    "${PARSE_ENV[@]}" tree-sitter test

    if [ -d "tncc/test/corpus" ]; then
        echo "[test] tree-sitter test (tncc)"
        (cd tncc && "${PARSE_ENV[@]}" tree-sitter test)
    fi

    for sample in ../tinoc_compiler/syntax/generics.tnc ../tinoc_compiler/tests/test_generics_3b.tnc ../tinoc_compiler/tests/test_associated_receiver_procs.tnc ../tinoc_compiler/tests/test_phase3c.tnc ../tinoc_compiler/std/fmt.tnc ../tinoc_compiler/std/io.tnc; do
        if [ -f "$sample" ]; then
            echo "[test] tree-sitter parse -q $sample"
            "${PARSE_ENV[@]}" tree-sitter parse -q "$sample"
        fi
    done
fi

echo "[build] ok -> ${BUILT_LIBS[*]}"
