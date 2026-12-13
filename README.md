# 闪念 Pensieve — iOS (SwiftUI)

按设计图用 SwiftUI 原生重写的 iOS App。目标设备 iPhone 13 Pro Max / iOS 17.0。
仓库地址：https://github.com/xinruzhishuei/pensieve-ios

## 界面
- 闪念列表：日期、语音笔记卡片、底部录音按钮
- 录音弹窗：计时、实时波形、取消/停止
- 设置页：应用信息卡、iCloud 备份、语音识别模式、AI 整理、App 语言（设置状态本地持久化）

## 本地编译（需 macOS + Xcode 15）
```bash
brew install xcodegen ldid
cd Pensieve
xcodegen generate
xcodebuild clean archive \
  -project Pensieve.xcodeproj -scheme Pensieve \
  -configuration Release \
  -archivePath "$PWD/build/Pensieve.xcarchive" \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""
mkdir -p Payload
cp -R build/Pensieve.xcarchive/Products/Applications/Pensieve.app Payload/
find Payload/Pensieve.app -type f -perm +111 -print0 | while IFS= read -r -d '' f; do
  file "$f" | grep -q 'Mach-O' && ldid -S "$f" || true
done
zip -qry Pensieve-TrollStore.ipa Payload
```

## GitHub Actions 打包
`.github/workflows/build.yml` 已配置好在 macOS Runner 上自动构建并产出 IPA（Artifact）。
采用未签名构建 + `ldid` 假签名，依赖 TrollStore 的 CoreTrust 漏洞安装，
无需 Apple Developer 账号 / 证书 / 设备 UDID。

### ⚠️ 当前阻塞
该 GitHub 账号的 macOS Runner 会**在数秒内被取消且无日志**（ubuntu Runner 正常，
macos-13 / macos-14 / macos-latest 均被取消，切换公开仓库也无效）。
这是账号层面的 macOS 分钟配额/权限限制，与代码无关。需任选其一解决：
1. 为 GitHub 账号绑定付款方式或提升 Actions 额度后重跑 workflow；
2. 改用提供 macOS Runner 的其他 CI（Codemagic / Bitrise / MacCatalyst 云构建）；
3. 在有 Mac 的机器上按上面「本地编译」步骤产出 IPA。

## 安装到 iPhone 13 Pro Max (iOS 17.0)
1. 手机已安装 TrollStore（iOS 17.0 需对应的 TrollStore 2 版本）。
2. 拿到 `Pensieve-TrollStore.ipa` 后用 TrollStore 打开并安装。
