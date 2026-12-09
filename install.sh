#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

DO_BUILD=1
USE_SYMLINK=0
BUILD_ARGS=()

for arg in "$@"; do
    case "$arg" in
        --no-build) DO_BUILD=0 ;;
        --symlink) USE_SYMLINK=1 ;;
        --no-gen | --test) BUILD_ARGS+=("$arg") ;;
        -h | --help)
            echo "Usage: ./install.sh [--no-build] [--no-gen] [--test] [--symlink]"
            exit 0
            ;;
        *)
            echo "install.sh: unknown option '$arg'" >&2
            exit 1
            ;;
    esac
done

if [ "$DO_BUILD" -eq 1 ]; then
    ./build.sh "${BUILD_ARGS[@]}"
fi

UNAME_S="$(uname -s)"
EXT="so"
if [ "$UNAME_S" = "Darwin" ]; then
    EXT="dylib"
fi

HELIX_RUNTIME_DIR="${HELIX_RUNTIME:-${XDG_CONFIG_HOME:-$HOME/.config}/helix/runtime}"
GRAMMAR_DIR="${HELIX_RUNTIME_DIR}/grammars"
QUERY_DIR="${HELIX_RUNTIME_DIR}/queries/tinoc"

mkdir -p "$GRAMMAR_DIR"
cp -f "out/tinoc.${EXT}" "${GRAMMAR_DIR}/tinoc.${EXT}"
echo "[install] grammar -> ${GRAMMAR_DIR}/tinoc.${EXT}"

if [ -d "queries" ]; then
    if [ "$USE_SYMLINK" -eq 1 ]; then
        mkdir -p "${HELIX_RUNTIME_DIR}/queries"
        if [ ! -e "$QUERY_DIR" ] || [ -L "$QUERY_DIR" ]; then
            ln -sfn "${ROOT_DIR}/queries" "$QUERY_DIR"
            echo "[install] queries symlink -> ${QUERY_DIR}"
        else
            echo "[install] ${QUERY_DIR} exists as a directory; copying queries instead"
            USE_SYMLINK=0
        fi
    fi

    if [ "$USE_SYMLINK" -eq 0 ]; then
        mkdir -p "$QUERY_DIR"
        SRC_REAL="$(cd queries && pwd -P)"
        DST_REAL="$(cd "$QUERY_DIR" && pwd -P)"
        if [ "$SRC_REAL" = "$DST_REAL" ]; then
            echo "[install] queries already linked (${QUERY_DIR})"
        else
            cp -f queries/*.scm "$QUERY_DIR/"
            echo "[install] queries -> ${QUERY_DIR}"
        fi
    fi
fi

if command -v hx > /dev/null 2>&1; then
    hx --health tinoc
fi
