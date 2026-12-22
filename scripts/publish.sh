#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ZAN_LANG_DIR="${ZAN_LANG_DIR:-$ROOT/../zan-lang}"
ZANC="${ZANC:-$ZAN_LANG_DIR/build/zanc}"
PKG_DIR="${ZAN_PKG_DIR:-$ROOT/../zan-packages-split}"
VERSION="${VERSION:-0.2.0}"
DIST="$ROOT/dist"

# 自动探测 LLVM lib & bin（兼容 ~/.homebrew / /opt/homebrew / CMakeCache）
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

# 补充 Homebrew bin（确保 lld / lld-link / ld.lld 在 PATH 中）
for hbin in "/Users/qq/.homebrew/bin" "$HOME/.homebrew/bin" "/opt/homebrew/bin" "/usr/local/bin"; do
  if [[ -d "$hbin" ]]; then
    export PATH="${hbin}:$PATH"
  fi
done
# 兼容沙箱中 HOME 与真实用户目录不一致的场景
if [[ -f "/Users/qq/.homebrew/opt/llvm/lib/libLLVM.dylib" ]]; then
  export DYLD_LIBRARY_PATH="/Users/qq/.homebrew/opt/llvm/lib${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}"
  export PATH="/Users/qq/.homebrew/opt/llvm/bin:$PATH"
fi

SOURCES=()
while IFS= read -r f; do
  SOURCES+=("$f")
done < <(find "$ROOT/src" -name "*.zan" | sort)

TARGETS="${1:-all}"
mkdir -p "$DIST"

build_macos_arm64() {
  local out_dir="$DIST/ZanDBAdmin-macos-arm64"
  local app_dir="$out_dir/ZanDBAdmin.app"
  rm -rf "$out_dir"
  mkdir -p "$app_dir/Contents/MacOS" "$app_dir/Contents/Resources"

  echo "[publish] macOS arm64 — ZanDBAdmin.app (${#SOURCES[@]} files)..."
  "$ZANC" \
    "${SOURCES[@]}" \
    --entry "$ROOT/src/Program.zan" \
    --target macos-arm64 \
    --auto-stdlib \
    --pkg-dir "$PKG_DIR" \
    -O2 \
    --strip \
    -o "$app_dir/Contents/MacOS/ZanDBAdmin"

  cp "$ROOT/assets/ZanDBAdmin.icns" "$app_dir/Contents/Resources/ZanDBAdmin.icns"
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

  # Ensure @executable_path rpath resolves bundled libsqlite3.dylib
  if [[ -f "$app_dir/Contents/MacOS/libsqlite3.dylib" ]]; then
    install_name_tool -add_rpath "@executable_path" "$app_dir/Contents/MacOS/ZanDBAdmin" 2>/dev/null || true
  fi

  # Ad-hoc sign bundle so macOS Gatekeeper / Apple Silicon loads cleanly
  codesign --force --deep -s - "$app_dir" >/dev/null 2>&1 || true

  (cd "$DIST" && rm -f "ZanDBAdmin-v${VERSION}-macos-arm64.zip" && zip -qry "ZanDBAdmin-v${VERSION}-macos-arm64.zip" "ZanDBAdmin-macos-arm64")
  echo "[publish] Ready: $DIST/ZanDBAdmin-v${VERSION}-macos-arm64.zip"
}

build_win_x64() {
  local out_dir="$DIST/ZanDBAdmin-win-x64"
  local shim_c="$ROOT/build/win_crt_shim.c"
  local shim_obj="$ROOT/build/win_crt_shim.obj"
  rm -rf "$out_dir"
  mkdir -p "$out_dir" "$ROOT/build"

  # 提供极简 MSVC x64 运行时辅助符号（__chkstk / _fltused），便于在 macOS 上用 ld.lld 交叉链接
  cat > "$shim_c" << 'SHIM_EOF'
int _fltused = 0x9875;

__attribute__((naked)) void __chkstk(void) {
    __asm__ volatile(
        "subq   $0x10, %rsp\n\t"
        "movq   %r10, (%rsp)\n\t"
        "movq   %r11, 8(%rsp)\n\t"
        "xorq   %r11, %r11\n\t"
        "leaq   0x18(%rsp), %r10\n\t"
        "subq   %rax, %r10\n\t"
        "cmovbq %r11, %r10\n\t"
        "movq   %gs:0x10, %r11\n\t"
        "cmpq   %r11, %r10\n\t"
        "jae    1f\n\t"
        "andw   $0xF000, %r10w\n\t"
        "2:\n\t"
        "leaq   -0x1000(%r11), %r11\n\t"
        "movb   $0, (%r11)\n\t"
        "cmpq   %r11, %r10\n\t"
        "jne    2b\n\t"
        "1:\n\t"
        "movq   (%rsp), %r10\n\t"
        "movq   8(%rsp), %r11\n\t"
        "addq   $0x10, %rsp\n\t"
        "ret\n\t"
    );
}
SHIM_EOF

  local clang_bin="/Users/qq/.homebrew/opt/llvm/bin/clang"
  [[ -x "$clang_bin" ]] || clang_bin="$(command -v clang)"
  "$clang_bin" -target x86_64-pc-windows-msvc -c -O2 -fno-stack-protector -mno-stack-arg-probe "$shim_c" -o "$shim_obj"

  echo "[publish] Windows x64 — ZanDBAdmin.exe (${#SOURCES[@]} files)..."
  "$ZANC" \
    "${SOURCES[@]}" \
    --entry "$ROOT/src/Program.zan" \
    --target win-x64 \
    --subsystem windows \
    --icon "$ROOT/assets/ZanDBAdmin.ico" \
    --link-obj "$shim_obj" \
    --auto-stdlib \
    --pkg-dir "$PKG_DIR" \
    -O2 \
    --strip \
    -o "$out_dir/ZanDBAdmin.exe"

  (cd "$DIST" && rm -f "ZanDBAdmin-v${VERSION}-win-x64.zip" && zip -qry "ZanDBAdmin-v${VERSION}-win-x64.zip" "ZanDBAdmin-win-x64")
  echo "[publish] Ready: $DIST/ZanDBAdmin-v${VERSION}-win-x64.zip"
}

if [[ "$TARGETS" == "mac" || "$TARGETS" == "macos" || "$TARGETS" == "all" ]]; then
  build_macos_arm64
fi

if [[ "$TARGETS" == "win" || "$TARGETS" == "windows" || "$TARGETS" == "all" ]]; then
  build_win_x64
fi
