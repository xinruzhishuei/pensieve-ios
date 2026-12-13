#!/bin/bash
# 本地 Mac 一键打包 TrollStore IPA
set -euo pipefail
cd "$(dirname "$0")"

echo "==> 安装依赖 (XcodeGen / ldid)"
brew install xcodegen ldid 2>/dev/null || true

echo "==> 生成 Xcode 工程"
xcodegen generate --spec project.yml

echo "==> 未签名编译"
xcodebuild clean archive \
  -project Pensieve.xcodeproj \
  -scheme Pensieve \
  -configuration Release \
  -archivePath "$PWD/build/Pensieve.xcarchive" \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""

echo "==> 组装 IPA (ldid 假签名)"
rm -rf Payload && mkdir -p Payload
cp -R "$PWD/build/Pensieve.xcarchive/Products/Applications/Pensieve.app" Payload/
find Payload/Pensieve.app -type f -perm +111 -print0 | while IFS= read -r -d '' f; do
  if file "$f" | grep -q 'Mach-O'; then ldid -S "$f" || true; fi
done
zip -qry Pensieve-TrollStore.ipa Payload
ls -lh Pensieve-TrollStore.ipa
echo "==> 完成：Pensieve-TrollStore.ipa"
