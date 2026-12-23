#!/bin/bash
# Mac管家 MacButler · Apple Silicon (arm64) 构建脚本
# 仅构建 arm64 原生二进制；需要 Xcode 工具链（SwiftUI 宏插件由 Xcode 提供）。
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="MacButler"
VERSION="3.0.0"
BUILD_NUMBER="300"
DIST_DIR="App/dist"
APP_BUNDLE="${DIST_DIR}/Mac管家.app"

# 1. 选择带 SwiftUI 宏插件的开发者目录
if ! xcodebuild -version >/dev/null 2>&1; then
  XCODE_APP="$(ls -d /Applications/Xcode*.app 2>/dev/null | sort -V | tail -1 || true)"
  if [ -n "${XCODE_APP}" ]; then
    export DEVELOPER_DIR="${XCODE_APP}/Contents/Developer"
    echo "==> 使用 Xcode 工具链: ${XCODE_APP}"
  else
    echo "错误：需要完整 Xcode（Command Line Tools 缺少 SwiftUI 宏插件）。请安装 Xcode 后重试。" >&2
    exit 1
  fi
fi

ARCH="$(uname -m)"
if [ "${ARCH}" != "arm64" ]; then
  echo "错误：本脚本仅支持在 Apple Silicon (arm64) 上构建，当前为 ${ARCH}。" >&2
  exit 1
fi

echo "==> 编译 Release (arm64)"
swift build -c release --arch arm64 --disable-sandbox

BIN_PATH="$(swift build -c release --arch arm64 --disable-sandbox --show-bin-path)/${APP_NAME}"
if [ ! -f "${BIN_PATH}" ]; then
  echo "错误：未找到构建产物 ${BIN_PATH}" >&2
  exit 1
fi

echo "==> 生成应用图标"
WORK_ICONSET="$(mktemp -d)/AppIcon.iconset"
swift scripts/make_icon.swift "${WORK_ICONSET}" >/dev/null
iconutil -c icns "${WORK_ICONSET}" -o "App/Resources/AppIcon.icns"

echo "==> 组装 App Bundle"
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"
cp "${BIN_PATH}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
cp "App/Resources/Info.plist" "${APP_BUNDLE}/Contents/Info.plist"
cp "App/Resources/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "${APP_BUNDLE}/Contents/PkgInfo"

echo "==> 校验架构（仅 arm64）"
ARCHS="$(lipo -archs "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}")"
echo "    二进制架构: ${ARCHS}"
if [ "${ARCHS}" != "arm64" ]; then
  echo "错误：期望仅 arm64，实际为 ${ARCHS}" >&2
  exit 1
fi

echo "==> Ad-hoc 签名"
codesign --force --deep --sign - "${APP_BUNDLE}" >/dev/null
codesign --verify --deep --strict "${APP_BUNDLE}"
echo "    签名校验通过"

echo "==> 内置自检"
"${APP_BUNDLE}/Contents/MacOS/${APP_NAME}" --selftest

echo "==> 打包分发"
ZIP_PATH="${DIST_DIR}/MacButler-${VERSION}-arm64.zip"
rm -f "${ZIP_PATH}" "${DIST_DIR}/MacButler-${VERSION}-arm64.dmg"
ditto -c -k --keepParent --sequesterRsrc "${APP_BUNDLE}" "${ZIP_PATH}"
if command -v hdiutil >/dev/null 2>&1; then
  STAGE_DIR="$(mktemp -d)"
  cp -R "${APP_BUNDLE}" "${STAGE_DIR}/"
  ln -s /Applications "${STAGE_DIR}/Applications"
  hdiutil create -volname "Mac管家 arm64" -srcfolder "${STAGE_DIR}" -ov -format UDZO -quiet "${DIST_DIR}/MacButler-${VERSION}-arm64.dmg" || true
  rm -rf "${STAGE_DIR}"
fi

echo ""
echo "构建完成："
echo "  App:  ${APP_BUNDLE}"
echo "  ZIP:  ${ZIP_PATH}"
[ -f "${DIST_DIR}/MacButler-${VERSION}-arm64.dmg" ] && echo "  DMG:  ${DIST_DIR}/MacButler-${VERSION}-arm64.dmg"
