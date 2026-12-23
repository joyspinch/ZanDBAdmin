#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ZAN_LANG_DIR="${ZAN_LANG_DIR:-$ROOT_DIR/../zan-lang}"
ZANC="${ZANC:-$ZAN_LANG_DIR/build/zanc}"
PKG_DIR="${PKG_DIR:-${ZAN_PKG_DIR:-$ROOT_DIR/../zan-packages-split}}"
PKG_ARGS=()
if [ ! -d "$ZAN_LANG_DIR/packages/Zan.Data" ]; then
    PKG_ARGS=(--pkg-dir "$PKG_DIR")
fi
OUT_DIR="$ROOT_DIR/build"

LLVM_LIB=""
if [ -f "$ZAN_LANG_DIR/build/CMakeCache.txt" ]; then
    CMAKE_LLVM_DIR="$(grep -m1 '^LLVM_DIR:' "$ZAN_LANG_DIR/build/CMakeCache.txt" | cut -d= -f2- || true)"
    if [ -n "$CMAKE_LLVM_DIR" ] && [ -f "$CMAKE_LLVM_DIR/../../libLLVM.dylib" ]; then
        LLVM_LIB="$(cd "$CMAKE_LLVM_DIR/../.." && pwd)"
    fi
fi
for cand in "$LLVM_LIB" "/Users/qq/.homebrew/opt/llvm/lib" "$HOME/.homebrew/opt/llvm/lib" "/opt/homebrew/opt/llvm/lib" "/usr/local/opt/llvm/lib"; do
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

echo "=== [1/5] Commercial Compliance & Code Hygiene Gate ==="
PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT_DIR/scripts/verify_compliance.py"
python3 - "$ROOT_DIR" << 'PYEOF'
import glob, os, re, sys
root = sys.argv[1]
files = sorted(glob.glob(f"{root}/src/**/*.zan", recursive=True) + glob.glob(f"{root}/tests/**/*.zan", recursive=True))
over_limit = []
bad_sub = []
for fp in files:
    rel = os.path.relpath(fp, root)
    lines = open(fp, encoding="utf-8").read().splitlines()
    if len(lines) > 1200:
        over_limit.append(f"{rel} ({len(lines)} lines > 1200)")
    for idx, line in enumerate(lines, 1):
        if re.search(r"\.Substring\([^,]+,\s*1\)", line):
            bad_sub.append(f"{rel}:{idx}: {line.strip()}")
if over_limit or bad_sub:
    for x in over_limit: print("[FAIL] file exceeds 1200 lines:", x, file=sys.stderr)
    for x in bad_sub: print("[FAIL] per-char Substring(_, 1) regression:", x, file=sys.stderr)
    sys.exit(1)
print(f"[HYGIENE_OK] {len(files)} .zan files verified (max <= 1200 lines, 0 Substring(i, 1) loops)")
PYEOF

echo "=== [2/5] Strict-Null & Dead-Code Publish Check (--publish --check-only) ==="
ALL_SRC=()
LIB_SRC=()
while IFS= read -r f; do
    ALL_SRC+=("$f")
    if [[ "$f" != *"/src/Program.zan" ]]; then
        LIB_SRC+=("$f")
    fi
done < <(find "$ROOT_DIR/src" -name "*.zan" | sort)

"$ZANC" "${ALL_SRC[@]}" --auto-stdlib ${PKG_ARGS[@]+"${PKG_ARGS[@]}"} --publish --check-only -ferror-limit=0
"$ZANC" "${LIB_SRC[@]}" "$ROOT_DIR/tests/test_security_commercial.zan" --auto-stdlib ${PKG_ARGS[@]+"${PKG_ARGS[@]}"} --publish --check-only -ferror-limit=0
echo "[STRICT_NULL_OK] src + tests passed --publish --check-only with 0 errors"

echo "=== [3/5] Build & Core Engine Smoke Suite (--smoke + ARC leak check) ==="
bash "$ROOT_DIR/scripts/build.sh"
SMOKE_OUT="$("$OUT_DIR/ZanDBAdmin" --smoke 2>&1)"
echo "$SMOKE_OUT"
if echo "$SMOKE_OUT" | grep -qi "memory leak detected"; then
    echo "[FAIL] ARC memory leak detected in --smoke" >&2
    exit 1
fi
if ! echo "$SMOKE_OUT" | grep -q "SMOKE PASS:"; then
    echo "[FAIL] --smoke did not report SMOKE PASS" >&2
    exit 1
fi

echo "=== [4/5] Security, Keychain, RS256 License, AppUpdate & CrashDiagnostics Suite ==="
"$ZANC" "${LIB_SRC[@]}" "$ROOT_DIR/tests/test_security_commercial.zan" \
    --auto-stdlib ${PKG_ARGS[@]+"${PKG_ARGS[@]}"} --publish \
    -o "$OUT_DIR/test_security_commercial"
SEC_OUT="$("$OUT_DIR/test_security_commercial" 2>&1)"
echo "$SEC_OUT"
if echo "$SEC_OUT" | grep -qi "memory leak detected"; then
    echo "[FAIL] ARC memory leak detected in test_security_commercial" >&2
    exit 1
fi

echo "=== [5/5] Live GUI Window + UiWorkQueue Background Worker & Layout Resize Gate ==="
UI_TMP="$(mktemp -d /tmp/zandbadmin_uidrv_XXXXXX)"
trap 'rm -rf "$UI_TMP"' EXIT
cat > "$UI_TMP/smoke.uidrv" << 'UIDRV'
redraw full
wait 550
redraw full
resize 1024 640
resize 1200 640
dump tree tree.json
quit
UIDRV

GUI_OUT="$(HOME="$UI_TMP/home" ZAN_UI_SCRIPT="$UI_TMP/smoke.uidrv" ZAN_UI_OUT="$UI_TMP/out" "$OUT_DIR/ZanDBAdmin" 2>&1 || true)"
if echo "$GUI_OUT" | grep -qi "memory leak detected"; then
    echo "[FAIL] ARC memory leak detected in GUI UiDriver session" >&2
    exit 1
fi
if [ -f "$UI_TMP/out/results.log" ] && grep -q "DONE pass=0 fail=0 command_errors=0" "$UI_TMP/out/results.log" && [ -s "$UI_TMP/out/tree.json" ]; then
    python3 - "$UI_TMP/out/tree.json" << 'PYTREE'
import sys
tree_text = open(sys.argv[1], encoding="utf-8").read()
for expected in ("4 表 · 1 视图", "users", "orders", "核心指标", "活跃会话与锁", "库表与空间分布", "热点统计与等待", "服务端慢查询", "实时趋势与本地剖析", "导出报告"):
    if expected not in tree_text:
        print(f"[FAIL] GUI semantic tree missing expected background-loaded state: {expected}", file=sys.stderr)
        sys.exit(1)
for removed_top_card in ("连接配置", "切换库 / Schema"):
    if removed_top_card in tree_text:
        print(f"[FAIL] Redundant top sidebar connection card item still present: {removed_top_card}", file=sys.stderr)
        sys.exit(1)
PYTREE
    echo "[GUI_UIDRIVER_OK] Live window rendered, background UiWorkQueue connected & introspected DB, resized cleanly, 0 command errors, 0 leaks"
else
    echo "[FAIL] UiDriver GUI session failed:" >&2
    cat "$UI_TMP/out/results.log" >&2 || true
    echo "$GUI_OUT" >&2
    exit 1
fi

rm -f "$OUT_DIR/test_security_commercial"
echo "=== ALL 5 GATES PASSED ==="
