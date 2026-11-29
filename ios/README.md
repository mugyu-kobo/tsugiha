# ツギハ？ iPhoneアプリ

Webのツギハ？をアプリの中に入れて、iPhoneならではの機能を足したアプリです（SwiftUI）。

## アプリだけの機能
- **オフラインで遊べる**：ゲームのファイルをアプリの中に入れています
- **振動**：正解・はずれのときに iPhone が震えます（Webでは iPhone は震えません）
- **毎日の通知**：カレンダーを使わず、アプリから毎日決まった時間に通知します
- **共有**：「画像でシェア」で iPhone の共有シートが開きます
- 外部リンク（X・Googleフォームなど）は Safari で開きます

## ファイル
| 場所 | 内容 |
|---|---|
| `Tsugiha.xcodeproj` | Xcode のプロジェクト |
| `Tsugiha/TsugihaApp.swift` | アプリの入口 |
| `Tsugiha/GameView.swift` | ゲーム画面（WKWebView） |
| `Tsugiha/BundleSchemeHandler.swift` | アプリ内のゲームファイルを `tsugiha://app/` で読み込ませる |
| `Tsugiha/AppBridge.swift` | 振動・共有・通知・外部リンク |
| `Web/` | ゲーム本体（`tools/sync_ios.py` が `docs/` からコピー。直接は編集しない） |

## ゲームを直したあとの手順
```bash
python3 tools/build_site.py && python3 tools/check.py && python3 tools/sync_ios.py
```
`tools/check.py` は、Web版・英語・アプリの3通りで全画面を自動で動かし、エラーがあれば NG を出します（Google Chrome が必要）。
そのあと Xcode でビルドし直します。

## 自分の iPhone で動かす
1. `Tsugiha.xcodeproj` をダブルクリックして Xcode で開く
2. 左の「Tsugiha」→「Signing & Capabilities」→ Team に自分の Apple ID を選ぶ（無料の Apple ID でも7日間は動きます）
3. iPhone を Mac につなぎ、上の機種名で自分の iPhone を選んで ▶︎ を押す
4. 初回は iPhone の「設定」→「一般」→「VPNとデバイス管理」で開発元を信頼する

## ホーム画面ウィジェット（TsugihaWidget）
- 小・中サイズとロック画面用。今日の駅の文字数・何回目か・正解した駅・連続記録・難読駅の結果を表示
- ゲームの画面が変わるたびに、アプリが App Group（group.com.mugyukobo.tsugiha）に状態を書き、ウィジェットを更新します

## 応援パック（アプリ内課金）と広告
- **応援パック**（買い切り）：広告が消える・スタンプのインク色を選べる・スタンプ帳に「応援団」。`Tsugiha/SupportStore.swift`
  - 商品ID：`com.mugyukobo.tsugiha.supporter`（種類：非消耗型）。App Store Connect でこの ID の商品を作ると、本番で買えるようになります
  - Xcode の ▶︎ で動かすと、`Tsugiha.storekit`（テスト用の店）で購入を試せます。お金はかかりません
- **広告**（`Tsugiha/Ads.swift`）。Debug ビルドは Google のテスト用広告、Release ビルド（App Store）は本番の広告
  - ネイティブ広告：結果画面のいちばん下に、ゲームのカードと同じ見た目で1つ。ページが空けた場所に重ねて表示し、ページと一緒にスクロールします。ダイアログを開いている間は隠します
  - ご褒美動画：見たい人だけ。ミニゲームを1回つづける／過去の難読駅を1日分あそぶ
  - 最初の広告の前に、iOS のトラッキング許可を一度だけ確認します
- アプリの中では投げ銭リンクは出しません（App Store のルールで、アプリ内の寄付・投げ銭はアプリ内課金にする必要があるため）

## Web版の広告と投げ銭
`site.config.json` の `money` に書くと出るようになります（空のままなら出ません）。
- `adsense_client`（例 `ca-pub-1234…`）と `adsense_slot`：Google AdSense の広告ユニット
- `tip_url`：OFUSE や Ko-fi などの応援ページの URL
- 書いたら `python3 tools/build_site.py` で作り直して公開。`?adpreview=1` を付けて開くと、広告の場所だけ確認できます

## App Store に出すとき（参考）
- Apple Developer Program（年額 $99）への登録が必要です
- 中身が Web ページだけのアプリは審査で断られることがあります（ガイドライン 4.2）。このアプリはオフライン動作・振動・通知・共有シートを足していますが、通るかは審査しだいです
- プライバシーの申告で、Google アナリティクス（利用状況の計測）と AdMob（広告）を使っていることを書く必要があります
