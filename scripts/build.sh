#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ZAN_LANG_DIR="${ZAN_LANG_DIR:-$ROOT_DIR/../zan-lang}"
ZANC="${ZANC:-$ZAN_LANG_DIR/build/zanc}"
PKG_DIR="${PKG_DIR:-${ZAN_PKG_DIR:-$ROOT_DIR/../zan-packages-split}}"
OUT_DIR="$ROOT_DIR/build"

# 自动探测 LLVM lib & bin（兼容 ~/.homebrew / /opt/homebrew / CMakeCache）
LLVM_LIB=""
if [ -f "$ZAN_LANG_DIR/build/CMakeCache.txt" ]; then
    CMAKE_LLVM_DIR="$(grep -m1 '^LLVM_DIR:' "$ZAN_LANG_DIR/build/CMakeCache.txt" | cut -d= -f2- || true)"
    if [ -n "$CMAKE_LLVM_DIR" ] && [ -f "$CMAKE_LLVM_DIR/../../libLLVM.dylib" ]; then
        LLVM_LIB="$(cd "$CMAKE_LLVM_DIR/../.." && pwd)"
    fi
fi
for cand in "$LLVM_LIB" "$HOME/.homebrew/opt/llvm/lib" "/opt/homebrew/opt/llvm/lib" "/usr/local/opt/llvm/lib"; do
    if [ -n "$cand" ] && [ -f "$cand/libLLVM.dylib" ]; then
        LLVM_LIB="$cand"
        break
    fi
done
if [ -n "$LLVM_LIB" ]; then
    export DYLD_LIBRARY_PATH="${LLVM_LIB}${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}"
    LLVM_BIN="$(cd "$LLVM_LIB/../bin" && pwd)"
    export PATH="${LLVM_BIN}:$PATH"
fi

mkdir -p "$OUT_DIR"

SOURCES=()
while IFS= read -r f; do
    SOURCES+=("$f")
done < <(find "$ROOT_DIR/src" -name "*.zan" | sort)
while IFS= read -r sf; do
    SOURCES+=("$sf")
done < <(find "$ROOT_DIR/tests" -name "Smoke*.zan" | sort)

PKG_ARGS=()
if [ ! -d "$ZAN_LANG_DIR/packages/Zan.Data" ]; then
    PKG_ARGS=(--pkg-dir "$PKG_DIR")
fi

echo "[build] zanc: $ZANC"
echo "[build] pkg-dir: $([ ${#PKG_ARGS[@]} -gt 0 ] && echo "$PKG_DIR" || echo "$ZAN_LANG_DIR/packages (auto)")"
echo "[build] files: ${#SOURCES[@]} (single-file static sqlite3 + smoke suite)"

rm -f "$OUT_DIR/libsqlite3.dylib" "$OUT_DIR/libsqlite3-0.dll"
"$ZANC" "${SOURCES[@]}" \
    --entry "$ROOT_DIR/src/Program.zan" \
    -D ZANDBADMIN_SMOKE \
    --link-mode static \
    --auto-stdlib \
    ${PKG_ARGS[@]+"${PKG_ARGS[@]}"} \
    -o "$OUT_DIR/ZanDBAdmin"

echo "[build] ok -> $OUT_DIR/ZanDBAdmin"
