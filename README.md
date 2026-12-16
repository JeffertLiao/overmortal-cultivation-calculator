# 一念逍遙-計算助手

[使用網頁版](https://jeffertliao.github.io/overmortal-cultivation-calculator/) · [下載與安裝](https://jeffertliao.github.io/overmortal-cultivation-calculator/download/) · [Android 發布紀錄](https://github.com/JeffertLiao/overmortal-cultivation-calculator/releases)

玩家製作的修為試算工具。支援每日修練、不同品質的化靈台、萬妖果食用日期與主修、次修、三修的境界目標。

## 使用方式

1. 填寫當前境界、階段與百分比，選擇目標。返墟不提供大成和準。
2. 新增每日修為或化靈台。吐納加乘包含基礎 100%，額外加成 50% 時請填 150%。
3. 全部填寫天數會計算總量。若要推算日期，至少留一筆每日修為的天數空白。
4. 按下「計算」。模擬從今天開始，先依序計入固定天數，再合計其餘每日收益。萬妖果依日期計入，過期項目略過。

計算結果使用期望值，實際收益可能不同。重新整理頁面會清除目前清單。

## 安裝

- Android 可從 [Releases](https://github.com/JeffertLiao/overmortal-cultivation-calculator/releases) 下載 cultivation.apk。測試版每次建置採用不同簽章，更新前須移除舊測試版。正式簽署版採用不同的應用程式 ID。
- iPhone 與 iPad 請用 Safari 開啟網頁版，選擇分享 → 加入主畫面。也可從 Releases 取得未簽章的 cultivation.ipa，自行簽署後安裝。請參閱上方「下載與安裝」。

## 開發與部署

Flutter 3.47.9。於專案根目錄執行：

```sh
flutter pub get
flutter test
flutter run -d chrome
```

在儲存庫 Settings → Pages → Source 選擇 GitHub Actions。Publish 工作流程會建置網頁、發布 Android APK 及封裝未簽章 IPA。iOS 建置成功後可從 Actions 的 ios-unsigned 取得檔案，Android 發布成功後會附加到同一個 Release。若尚未啟用 Pages，啟用後重新執行 Publish。

Android 正式發布前，在 Actions secrets 設定 ANDROID_KEYSTORE_BASE64 和 ANDROID_KEY_PASSWORD。金鑰別名為 cultivation，金鑰與金鑰庫使用相同密碼。請在本機安全備份私鑰，勿提交金鑰或密碼。若兩者皆未設定，工作流程會使用暫時金鑰建立獨立的測試版。
