#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ZAN_LANG_DIR="${ZAN_LANG_DIR:-$ROOT/../zan-lang}"
ZANC="${ZANC:-$ZAN_LANG_DIR/build/zanc}"
PKG_DIR="${PKG_DIR:-${ZAN_PKG_DIR:-$ROOT/../zan-packages-split}}"
PKG_ARGS=()
if [[ ! -d "$ZAN_LANG_DIR/packages/Zan.Data" ]]; then
  PKG_ARGS=(--pkg-dir "$PKG_DIR")
fi
PIPELINE="$ZAN_LANG_DIR/scripts/zan_release_pipeline.py"
VERSION="${VERSION:-0.3.0}"
DIST="$ROOT/dist"
OPT_FLAG="${OPT_FLAG:--Oz}"

if [[ -z "${DYLD_LIBRARY_PATH:-}" ]]; then
  LLVM_LIB=""
  if [[ -f "$ZAN_LANG_DIR/build/CMakeCache.txt" ]]; then
    CMAKE_LLVM_DIR="$(grep -m1 '^LLVM_DIR:' "$ZAN_LANG_DIR/build/CMakeCache.txt" | cut -d= -f2- || true)"
    if [[ -n "$CMAKE_LLVM_DIR" && -f "$CMAKE_LLVM_DIR/../../libLLVM.dylib" ]]; then
      LLVM_LIB="$(cd "$CMAKE_LLVM_DIR/../.." && pwd)"
    fi
  fi
  for cand in \
    "${LLVM_LIB_DIR:-}" \
    "$LLVM_LIB" \
    "$HOME/.homebrew/opt/llvm/lib" \
    "/opt/homebrew/opt/llvm/lib" \
    "/opt/homebrew/opt/llvm@20/lib" \
    "/usr/local/opt/llvm/lib"; do
    if [[ -n "$cand" && -f "$cand/libLLVM.dylib" ]]; then
      export DYLD_LIBRARY_PATH="$cand"
      llvm_bin="${cand%/lib}/bin"
      if [[ -d "$llvm_bin" ]]; then export PATH="$llvm_bin:$PATH"; fi
      break
    fi
  done
fi

for hbin in "/Users/qq/.homebrew/opt/lld/bin" "/Users/qq/.homebrew/bin" "$HOME/.homebrew/bin" "/opt/homebrew/bin" "/usr/local/bin"; do
  if [[ -d "$hbin" ]]; then
    export PATH="${hbin}:$PATH"
  fi
done
if [[ -f "/Users/qq/.homebrew/opt/llvm/lib/libLLVM.dylib" ]]; then
  export DYLD_LIBRARY_PATH="/Users/qq/.homebrew/opt/llvm/lib${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}"
  export PATH="/Users/qq/.homebrew/opt/llvm/bin:$PATH"
fi

SOURCES=()
while IFS= read -r f; do
  SOURCES+=("$f")
done < <(find "$ROOT/src" -name "*.zan" | sort)

TARGETS="${1:-all}"
PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/scripts/verify_compliance.py"
if [[ "$TARGETS" == "check" || "$TARGETS" == "--check-compliance" ]]; then
  exit 0
fi
mkdir -p "$DIST"
if [[ "$TARGETS" == "all" ]]; then
  rm -f "$DIST"/ZanDBAdmin-v*.zip "$DIST"/ZanDBAdmin-v*.zip.sha256 "$DIST"/SHA256SUMS.txt
fi

build_macos_arm64() {
  local out_dir="$DIST/ZanDBAdmin-macos-arm64"
  local app_dir="$out_dir/ZanDBAdmin.app"
  rm -rf "$out_dir"
  mkdir -p "$app_dir/Contents/MacOS" "$app_dir/Contents/Resources"

  echo "[publish] macOS arm64 — ZanDBAdmin.app (${#SOURCES[@]} files, single-file static -Oz whole-program)..."
  "$ZANC" \
    "${SOURCES[@]}" \
    --entry "$ROOT/src/Program.zan" \
    --target macos-arm64 \
    --link-mode static \
    --auto-stdlib \
    ${PKG_ARGS[@]+"${PKG_ARGS[@]}"} \
    --publish \
    "$OPT_FLAG" \
    --codegen-units 1 \
    --runtime-from-source \
    --strip \
    -o "$app_dir/Contents/MacOS/ZanDBAdmin"

  if [[ -f "$app_dir/Contents/MacOS/libsqlite3.dylib" ]]; then
    echo "[FAIL] Unexpected companion dylib in single-file macOS bundle: libsqlite3.dylib" >&2
    exit 1
  fi

  cp "$ROOT/assets/ZanDBAdmin.icns" "$app_dir/Contents/Resources/ZanDBAdmin.icns"
  for doc in LICENSE EULA.md PRIVACY.md THIRD_PARTY_NOTICES.md; do
    cp "$ROOT/$doc" "$app_dir/Contents/Resources/$doc"
  done
  printf 'APPL????' > "$app_dir/Contents/PkgInfo"
  cat > "$app_dir/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>ZanDBAdmin</string>
  <key>CFBundleDisplayName</key>
  <string>ZanDBAdmin</string>
  <key>CFBundleIdentifier</key>
  <string>dev.zan.zandbadmin</string>
  <key>CFBundleVersion</key>
  <string>${VERSION}</string>
  <key>CFBundleShortVersionString</key>
  <string>${VERSION}</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleExecutable</key>
  <string>ZanDBAdmin</string>
  <key>CFBundleIconFile</key>
  <string>ZanDBAdmin.icns</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>LSMinimumSystemVersion</key>
  <string>11.0</string>
</dict>
</plist>
EOF

  PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/scripts/verify_compliance.py" --stage-dir "$app_dir" --require-staged-legal --quiet
  python3 "$PIPELINE" verify-mac "$app_dir" --arch macos-arm64 --manifest-out "$out_dir/release-manifest.json"
  local sign_args=(--identity "${ZAN_CODESIGN_IDENTITY:--}")
  if [[ -n "${ZAN_ENTITLEMENTS:-}" ]]; then sign_args+=(--entitlements "$ZAN_ENTITLEMENTS"); fi
  if [[ "${ZAN_NOTARIZE:-0}" == "1" ]]; then sign_args+=(--notarize); fi
  if [[ -n "${ZAN_NOTARY_PROFILE:-}" ]]; then sign_args+=(--notary-profile "$ZAN_NOTARY_PROFILE"); fi
  python3 "$PIPELINE" sign-mac "$app_dir" "${sign_args[@]}"
  python3 "$PIPELINE" archive-zip "$out_dir" "$DIST/ZanDBAdmin-v${VERSION}-macos-arm64.zip"
  echo "[publish] Ready: $DIST/ZanDBAdmin-v${VERSION}-macos-arm64.zip"
}

build_win_x64() {
  local out_dir="$DIST/ZanDBAdmin-win-x64"
  rm -rf "$out_dir"
  mkdir -p "$out_dir" "$ROOT/build"

  local shim_obj
  shim_obj="$(python3 "$PIPELINE" build-win-shim "$ROOT/build")"

  echo "[publish] Windows x64 — ZanDBAdmin.exe (${#SOURCES[@]} files, single-file static -Oz whole-program)..."
  "$ZANC" \
    "${SOURCES[@]}" \
    --entry "$ROOT/src/Program.zan" \
    --target win-x64 \
    --subsystem windows \
    --icon "$ROOT/assets/ZanDBAdmin.ico" \
    --link-obj "$shim_obj" \
    --link-mode static \
    --auto-stdlib \
    ${PKG_ARGS[@]+"${PKG_ARGS[@]}"} \
    --publish \
    "$OPT_FLAG" \
    --codegen-units 1 \
    --runtime-from-source \
    --strip \
    -o "$out_dir/ZanDBAdmin.exe"

  if [[ -f "$out_dir/libsqlite3-0.dll" ]]; then
    echo "[FAIL] Unexpected companion DLL in single-file Windows bundle: libsqlite3-0.dll" >&2
    exit 1
  fi

  for doc in LICENSE EULA.md PRIVACY.md THIRD_PARTY_NOTICES.md; do
    cp "$ROOT/$doc" "$out_dir/$doc"
  done
  PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/scripts/verify_compliance.py" --stage-dir "$out_dir" --require-staged-legal --quiet
  python3 "$PIPELINE" verify-win "$out_dir" --arch win-x64 --allow-binary ZanDBAdmin.exe --manifest-out "$out_dir/release-manifest.json"
  if [[ -n "${ZAN_WIN_CERT_PFX:-}" || -n "${ZAN_WIN_CERT_THUMBPRINT:-}" ]]; then
    python3 "$PIPELINE" sign-win "$out_dir"
  fi
  python3 "$PIPELINE" archive-zip "$out_dir" "$DIST/ZanDBAdmin-v${VERSION}-win-x64.zip"
  echo "[publish] Ready: $DIST/ZanDBAdmin-v${VERSION}-win-x64.zip"
}

if [[ "$TARGETS" == "mac" || "$TARGETS" == "macos" || "$TARGETS" == "all" ]]; then
  build_macos_arm64
fi

if [[ "$TARGETS" == "win" || "$TARGETS" == "windows" || "$TARGETS" == "all" ]]; then
  build_win_x64
fi

python3 - "$DIST" "$VERSION" <<'PY'
import hashlib, pathlib, sys
dist = pathlib.Path(sys.argv[1])
ver = sys.argv[2]
lines = []
for z in sorted(dist.glob(f"ZanDBAdmin-v{ver}-*.zip")):
    h = hashlib.sha256(z.read_bytes()).hexdigest()
    lines.append(f"{h}  {z.name}")
if lines:
    out = dist / "SHA256SUMS.txt"
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"[publish] Ready: {out} ({len(lines)} checksums)")
PY
