# Kiosk App（満足度収集キオスクアプリ）

Androidタブレット向けの満足度収集キオスクアプリです。  
Googleフォームと連携して、タッチ操作で簡単にアンケートを収集できます。

## 主な機能

- 4段階の満足度タッチボタン（大変満足 / 満足 / 普通 / 不満）
- 選択後にGoogleフォームのQRコードをレシートとして印刷（Star MCP31LB 対応）
- 「コメントなし」の場合はGAS（Google Apps Script）へサイレント送信
- 一定時間後にトップ画面へ自動リセット

## セットアップ

### 1. 設定ファイルを作成

`lib/config.example.dart` をコピーして `lib/config.dart` を作成し、利用環境に合わせて編集してください。

```bash
cp lib/config.example.dart lib/config.dart
```

`lib/config.dart` を開いて以下を設定してください：

```dart
// Googleフォームの URL と エントリーID
const String kFormBaseUrl = 'https://docs.google.com/forms/d/e/YOUR_FORM_ID/viewform';
const String kFormEntryId = 'entry.YOUR_ENTRY_ID';

// GAS URL（「いいえ」回答記録用、不要なら空のまま）
const String kGasUrl = 'https://script.google.com/macros/s/YOUR_GAS_DEPLOYMENT_ID/exec';

// 画面に表示する文言
const String kWelcomeText = 'ご利用ありがとうございます';
const String kQuestionText = '本日のサービスはいかがでしたか？';
// ... など
```

> `lib/config.dart` は `.gitignore` に含まれているため、誤ってコミットされる心配はありません。

### 2. ロゴ画像を配置

`assets/images/logo.png` に施設のロゴを配置してください。

### 3. ビルド

```bash
flutter pub get
flutter build apk
```

## 構成

| 項目 | 内容 |
|------|------|
| フレームワーク | Flutter（Dart） |
| 対象端末 | Android タブレット（横向き） |
| アンケート | Google フォーム |
| データ保存 | Google スプレッドシート（フォーム経由） |
| プリンター | Star MCP31LB（Bluetooth） |

## 注意事項

- `flutter_star_prnt` パッケージはAndroid向けにpub cacheのパッチが必要な場合があります。
- プリンター機能はBluetooth接続が必要です。
