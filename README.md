# 闪念 Pensieve — iOS (SwiftUI)

按设计图用 SwiftUI 原生重写的 iOS App。目标设备 iPhone 13 Pro Max / iOS 17.0。

## 界面
- **闪念列表**：日期、语音笔记卡片、底部录音按钮
- **录音弹窗**：计时、实时波形、取消/停止
- **设置页**：应用信息卡、iCloud 备份、语音识别模式、AI 整理、App 语言（设置状态本地持久化）

## 本地编译（需 macOS + Xcode 15）
```bash
brew install xcodegen
xcodegen generate
open Pensieve.xcodeproj
```

## 打包 TrollStore IPA
推送到 `main` 分支或手动触发 GitHub Actions 工作流 `Build TrollStore IPA`，
macOS Runner 会生成 `Pensieve-TrollStore.ipa` 作为构建产物（Artifact）。

采用未签名构建 + `ldid` 假签名，依赖 TrollStore 的 CoreTrust 漏洞安装，
**无需 Apple Developer 账号 / 证书 / 设备 UDID**。

## 安装
1. 手机已安装 TrollStore（iOS 17.0 需 TrollStore 2 对应版本）。
2. 下载 `Pensieve-TrollStore.ipa`。
3. 用 TrollStore 打开 IPA → Install，或 share 到 TrollStore。
