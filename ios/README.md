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
python3 tools/build_site.py && python3 tools/sync_ios.py
```
そのあと Xcode でビルドし直します。

## 自分の iPhone で動かす
1. `Tsugiha.xcodeproj` をダブルクリックして Xcode で開く
2. 左の「Tsugiha」→「Signing & Capabilities」→ Team に自分の Apple ID を選ぶ（無料の Apple ID でも7日間は動きます）
3. iPhone を Mac につなぎ、上の機種名で自分の iPhone を選んで ▶︎ を押す
4. 初回は iPhone の「設定」→「一般」→「VPNとデバイス管理」で開発元を信頼する

## App Store に出すとき（参考）
- Apple Developer Program（年額 $99）への登録が必要です
- 中身が Web ページだけのアプリは審査で断られることがあります（ガイドライン 4.2）。このアプリはオフライン動作・振動・通知・共有シートを足していますが、通るかは審査しだいです
- プライバシーの申告で、Google アナリティクス（利用状況の計測）を使っていることを書く必要があります
