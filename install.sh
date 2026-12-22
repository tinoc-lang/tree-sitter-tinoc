#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

DO_BUILD=1
DO_CONFIG=1
USE_SYMLINK=0
BUILD_ARGS=()

for arg in "$@"; do
    case "$arg" in
        --no-build) DO_BUILD=0 ;;
        --no-config) DO_CONFIG=0 ;;
        --symlink) USE_SYMLINK=1 ;;
        --no-gen | --test) BUILD_ARGS+=("$arg") ;;
        -h | --help)
            echo "Usage: ./install.sh [--no-build] [--no-gen] [--no-config] [--test] [--symlink]"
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

HELIX_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/helix"
HELIX_RUNTIME_DIR="${HELIX_RUNTIME:-${HELIX_CONFIG_DIR}/runtime}"
GRAMMAR_DIR="${HELIX_RUNTIME_DIR}/grammars"

install_queries() {
    local src_dir="$1"
    local dst_dir="$2"
    if [ ! -d "$src_dir" ]; then
        return
    fi
    if [ "$USE_SYMLINK" -eq 1 ]; then
        mkdir -p "${HELIX_RUNTIME_DIR}/queries"
        if [ ! -e "$dst_dir" ] || [ -L "$dst_dir" ]; then
            ln -sfn "${ROOT_DIR}/${src_dir}" "$dst_dir"
            echo "[install] queries symlink -> ${dst_dir}"
            return
        else
            echo "[install] ${dst_dir} exists as a directory; copying queries instead"
        fi
    fi
    mkdir -p "$dst_dir"
    local src_real dst_real
    src_real="$(cd "$src_dir" && pwd -P)"
    dst_real="$(cd "$dst_dir" && pwd -P)"
    if [ "$src_real" = "$dst_real" ]; then
        echo "[install] queries already linked (${dst_dir})"
    else
        cp -f "${src_dir}"/*.scm "$dst_dir/"
        echo "[install] queries -> ${dst_dir}"
    fi
}

mkdir -p "$GRAMMAR_DIR"
cp -f "out/tinoc.${EXT}" "${GRAMMAR_DIR}/tinoc.${EXT}"
echo "[install] grammar -> ${GRAMMAR_DIR}/tinoc.${EXT}"
install_queries "queries" "${HELIX_RUNTIME_DIR}/queries/tinoc"

if [ -f "out/tncc.${EXT}" ]; then
    cp -f "out/tncc.${EXT}" "${GRAMMAR_DIR}/tncc.${EXT}"
    echo "[install] grammar -> ${GRAMMAR_DIR}/tncc.${EXT}"
    install_queries "tncc/queries" "${HELIX_RUNTIME_DIR}/queries/tncc"
fi

update_helix_languages_toml() {
    local lang_toml="${HELIX_CONFIG_DIR}/languages.toml"
    mkdir -p "$HELIX_CONFIG_DIR"

    if ! command -v python3 > /dev/null 2>&1; then
        echo "[install] python3 not found; skipping automatic languages.toml update (${lang_toml})"
        return
    fi

    python3 - "$lang_toml" "$ROOT_DIR" <<'PYEOF'
import os, re, shutil, sys
from pathlib import Path

lang_path = Path(sys.argv[1])
root_dir = sys.argv[2]
tncc_dir = os.path.join(root_dir, "tncc")

content = lang_path.read_text(encoding="utf-8") if lang_path.exists() else ""
original = content

# 1. Ensure `tinoc` language entry exists or upgrade roots & comment-tokens in place
has_tinoc_lang = re.search(
    r'(?m)^\[\[language\]\]\s*\n(?:(?!^\[)[\s\S])*?^name\s*=\s*"tinoc"\s*$',
    content,
) is not None

tinoc_block = f"""# >>> tinoc >>>
[language-server.tinoc-lsp]
command = "tinoc"
args = ["lsp"]

[[language]]
name = "tinoc"
scope = "source.tinoc"
file-types = ["tnc"]
comment-tokens = ["//", "///", "//!"]
roots = ["tinoc.tncc", "tinoc.lock", ".tinoc", ".git"]
block-comment-tokens = {{ start = "/*", end = "*/" }}
indent = {{ tab-width = 4, unit = "    " }}
formatter = {{ command = "tinoc", args = ["fmt", "--stdin"] }}
auto-format = true
language-servers = ["tinoc-lsp"]

[[grammar]]
name = "tinoc"
source = {{ path = "{root_dir}" }}
# <<< tinoc <<<"""

if not has_tinoc_lang:
    if content and not content.endswith("\n"):
        content += "\n"
    if content:
        content += "\n"
    content += tinoc_block + "\n"
else:
    # Upgrade existing `[[language]] name = "tinoc"` block in place (roots & comment-tokens)
    def upgrade_tinoc_section(m: re.Match) -> str:
        blk = m.group(0)
        if re.search(r'(?m)^comment-tokens\s*=', blk):
            blk = re.sub(
                r'(?m)^comment-tokens\s*=\s*\[[^\]]*\]',
                'comment-tokens = ["//", "///", "//!"]',
                blk,
                count=1,
            )
        if re.search(r'(?m)^roots\s*=', blk):
            blk = re.sub(
                r'(?m)^roots\s*=\s*\[[^\]]*\]',
                'roots = ["tinoc.tncc", "tinoc.lock", ".tinoc", ".git"]',
                blk,
                count=1,
            )
        return blk

    content = re.sub(
        r'(?m)^\[\[language\]\]\s*\n(?:(?!^\[)[\s\S])*?^name\s*=\s*"tinoc"\s*\n(?:(?!^\[)[\s\S])*',
        upgrade_tinoc_section,
        content,
        count=1,
    )

# 2. Upsert `# >>> tinoc-tncc >>> ... # <<< tinoc-tncc <<<` with native `tncc` grammar
tncc_block = f"""# >>> tinoc-tncc >>>
[[language]]
name = "tncc"
scope = "source.tncc"
file-types = ["tncc", {{ glob = "tinoc.lock" }}]
roots = ["tinoc.tncc", "tinoc.lock", ".tinoc", ".git"]
grammar = "tncc"
comment-tokens = ["//"]
block-comment-tokens = {{ start = "/*", end = "*/" }}
indent = {{ tab-width = 4, unit = "    " }}

[[grammar]]
name = "tncc"
source = {{ path = "{tncc_dir}" }}
# <<< tinoc-tncc <<<"""

marker_re = re.compile(r'# >>> tinoc-tncc >>>[\s\S]*?# <<< tinoc-tncc <<<')
if marker_re.search(content):
    content = marker_re.sub(lambda _: tncc_block, content, count=1)
else:
    if content and not content.endswith("\n"):
        content += "\n"
    if content:
        content += "\n"
    content += tncc_block + "\n"

if content != original:
    if lang_path.exists():
        shutil.copy2(lang_path, str(lang_path) + ".bak")
    lang_path.write_text(content, encoding="utf-8")
    print(f"[install] updated Helix config -> {lang_path} (backup: {lang_path}.bak)")
else:
    print(f"[install] Helix config already up to date ({lang_path})")
PYEOF
}

if [ "$DO_CONFIG" -eq 1 ]; then
    update_helix_languages_toml
fi

if command -v hx > /dev/null 2>&1; then
    hx --health tinoc || true
    hx --health tncc || true
fi
