// ===========================================================
// アプリ設定ファイル
// 利用環境に合わせてこのファイルを編集してください。
// ===========================================================

// ----------------------------------------------------------
// Googleフォーム設定
// ----------------------------------------------------------
// GoogleフォームのURL（viewform）を設定してください。
// 例: https://docs.google.com/forms/d/e/xxxxxxxxxx/viewform
const String kFormBaseUrl =
    'https://docs.google.com/forms/d/e/YOUR_FORM_ID/viewform';

// 満足度を自動入力するフィールドのエントリーID
// 例: entry.123456789
const String kFormEntryId = 'entry.YOUR_ENTRY_ID';

// ----------------------------------------------------------
// GAS（Google Apps Script）設定
// 「いいえ」回答をスプレッドシートに記録する場合に設定。
// 不要な場合は空文字のままにしてください。
// ----------------------------------------------------------
const String kGasUrl =
    'https://script.google.com/macros/s/YOUR_GAS_DEPLOYMENT_ID/exec';

// ----------------------------------------------------------
// 画面文言
// ----------------------------------------------------------
// トップ画面
const String kWelcomeText = 'ご利用ありがとうございます';
const String kQuestionText = '本日のサービスはいかがでしたか？';

// コメント確認画面
const String kCommentQuestionText = 'コメントを書きますか？';

// 完了画面（コメントあり）
const String kReceiptText = 'レシートをお取りください。';
const String kQrCommentText = 'QRからコメントをお願いします。';

// 完了画面（コメントなし）
const String kThankYouText = 'ありがとうございました。\nまたのご利用をお待ちしております。';

// ----------------------------------------------------------
// レシート（プリンター）文言
// ----------------------------------------------------------
const String kReceiptHeader =
    'ご利用ありがとう\nございました。\n以下のQRコードより\nコメント記載をお願いします。';
const String kReceiptDateNote = '※QRは当日のみ有効です。';
