# 日常帳本 DailyLedger

以 SwiftUI 製作的 Mac 與 iPhone 個人記帳 App。帳目儲存在 `.dailyledger` 文件中，可將文件放在 iCloud Drive，供同一個 Apple 帳號的裝置開啟。

## 功能

- 新增、編輯與刪除收入及支出
- 選擇日期、類別，填寫金額與備註
- 顯示總收入、總花費與剩餘金額
- 依月份查看紀錄
- 支援離線編輯已下載的文件

## 開啟專案

1. 安裝完整 Xcode。
2. 開啟 [DailyLedger.xcodeproj](NativeLedger/DailyLedger.xcodeproj)。
3. 在 Target 的 Signing & Capabilities 選擇自己的 Team，並將 Bundle Identifier 改為自己可使用的唯一識別碼。
4. 在 Xcode 上方選擇 My Mac 或已連接的 iPhone，按 Command + R。

iPhone 安裝需依照裝置提示完成開發者模式與簽署設定。若要保留本機 Team 設定，可在 `NativeLedger/LocalSigning.xcconfig` 設定 `DEVELOPMENT_TEAM`。此檔案已由 Git 忽略。

## 使用 iCloud Drive

1. 在 App 建立帳本，儲存位置選 iCloud Drive。
2. 在另一台裝置開啟同一份 `.dailyledger` 文件。
3. 離線前確認文件已下載，連網後等待 iCloud Drive 同步。

兩台裝置同時離線修改同一份文件可能產生版本衝突。請等待同步完成後再換裝置編輯。App 目前沒有逐筆合併衝突的功能。

## 專案結構

- `NativeLedger/DailyLedger.swift` — App 介面、帳目與文件處理
- `NativeLedger/Assets.xcassets` — App 圖標
- `NativeLedger/DailyLedger.xcodeproj` — Xcode 專案
- `NativeLedger/Tools` — 圖標產生工具

請勿將個人帳本、簽署設定或建置產物提交到公開儲存庫。
