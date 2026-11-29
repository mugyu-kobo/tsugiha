# App Review への回答（Guideline 2.1 Information Needed, 2026-11-30）

Apple から「情報が足りない」と返ってきました。リジェクトではありません。
2026-11-30 05:25 に再提出済み。録画は ツギハ_審査用録画_小.mp4（40MB、元の198MBはアップロードが終わらなかったため縮小）を返信に添付。メモ欄では「最新のiOS」の一文を外して入力。

次の2つをそろえて再提出しました。

1. iPhone 実機での画面収録（運営者が撮る）
2. 下の英文（App Store Connect のバージョン1.0 ＞「App Review に関する情報」＞「メモ」に貼る。今あるメモは消して置き換え）

---

## メモに貼る英文

```
Thank you for reviewing Tsugiha. Here is the requested information.

1. SCREEN RECORDING
Recorded on a physical iPhone running the latest iOS. It starts at launch from the Home Screen and shows a full daily puzzle and its result, a mini game, the menu, daily notification settings, the terms and privacy page, the feedback form, and the In-App Purchase screen: Restore purchase, and buying both tips through the sandbox purchase sheet with the thank-you screen. The account used for the recording had already bought the Supporter Pack in TestFlight, so it shows as active (no Buy button) and ads are already off. The video is attached to our reply in App Review.
The app has no accounts, no login and no user-generated content.

2. PURPOSE AND TARGET AUDIENCE
Tsugiha ("What's next?") is a daily guessing puzzle about train stations in the Tokyo metropolitan area. Every day one station is chosen. The player sees the number of characters in its name and its neighbouring stations, and has six guesses. After each guess the app shows the distance and direction to the answer and whether the two stations share a line.
For train fans, commuters and puzzle lovers of all ages (4+). It offers a short daily brain exercise (about 3 minutes) and helps people learn the stations and geography of the Tokyo area.

3. HOW TO USE THE MAIN FEATURES
No login, setup or sample files are needed. Works offline.
- Launch the app. Today's puzzle opens. Type a station name (Japanese, or romaji in English mode) and pick it from the suggestions. After six guesses, or a correct guess, the result screen appears with a Share button.
- Open the menu (top right) for: Tricky Station Names (5 daily reading quizzes), Stamp Book (stamps for solved stations, line badges), Mini Games (High & Low, Odd One Out), Past Puzzles, Appearance, Notifications and the home/lock screen widgets.
- In-App Purchases: Menu > "Support Tsugiha?" (ツギハ？を応援する).
  * Supporter Pack (non-consumable, com.mugyukobo.tsugiha.supporter): removes ads; unlocks colour themes and stamp shapes/colours, past Tricky Station Names and puzzles older than 8 days. "Restore purchase" is on the same screen.
  * "Buy me a bento" / "Buy me an express ticket" (consumable tips, com.mugyukobo.tsugiha.tip.ekiben / .tip.tokkyu): voluntary tips. They show a thank-you illustration and unlock nothing.
- Free users may watch an optional rewarded ad to continue a mini game once or play an extra past puzzle. Ads are never required.

4. EXTERNAL SERVICES
- Apple StoreKit: In-App Purchases.
- Apple iCloud key-value storage: syncs the player's stamps and streak across their devices.
- Google AdMob and Google User Messaging Platform: ads and the consent form; App Tracking Transparency is asked before personalised ads.
- Google Analytics: anonymous usage events and error logs.
- Wikipedia REST API (ja.wikipedia.org): an optional station summary and photo on the result screen, shown with CC BY-SA attribution.
- Bundled station data: National Land Numerical Information (MLIT, Japanese government) and Wikidata (CC0). No own server, no AI services, no login providers.

5. REGIONAL DIFFERENCES
The app works the same in every region. The content is always Tokyo-area stations. The interface is in Japanese, or in English when the device language is not Japanese. The daily puzzle changes at midnight Japan time for all players. The ad consent form follows Google's regional rules (e.g. shown in the EEA and UK).

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
The app is not in a regulated industry. Station names and locations are public facts. The station data comes from the National Land Numerical Information (MLIT), which allows this use with attribution (shown in the app and on the App Store page). Wikipedia text and photos are used under CC BY-SA with attribution. Some readings come from Wikidata (CC0). The app uses no railway company logos or other protected material.
```

`[VIDEO LINK]` は動画の置き場所が決まったら置き換えます（下の「動画の渡し方」参照）。

---

## 画面収録の撮り方（運営者の iPhone で）

最新の iOS に更新してから撮ります。

**使うビルド**：TestFlight アプリから「ツギハ？ 1.0 (1)」を入れます（審査に出したものと同じビルド）。
TestFlight では購入が「サンドボックス」になるので、お金はかかりません。

1. コントロールセンターに「画面収録」を出しておきます（設定 ＞ コントロールセンター）。
2. ツギハ？を一度削除して、TestFlight から入れ直します（最初の起動から撮るため）。
3. 画面収録を始めて、ホーム画面からツギハ？を起動します。
4. 出てくる確認（通知・トラッキング・広告の同意）に答えます。
5. 今日の問題を最後まで遊びます。結果画面と「シェア」ボタンを見せます。
6. メニューを開いて、難読駅スペシャル、スタンプ帳、ミニゲーム、過去問を順に少しずつ見せます。
7. メニュー ＞「ツギハ？を応援する」を開きます。
8. 「応援パック」を購入します（サンドボックスの購入画面が出ます）。結果画面の広告が消えたことを見せます。
9. 同じ画面の「購入を復元」を押します。
10. 駅弁（投げ銭）を1つ買って、お礼のイラストを見せます。
11. 画面収録を止めます。全部で3〜5分くらいが目安です。

**動画の渡し方**（どちらか）
- App Store Connect の審査のメッセージ（App Review のページ）に返信して、動画を添付します。いちばん簡単です。
- Google ドライブなどに置いて「リンクを知っている人は見られる」にして、そのリンクを `[VIDEO LINK]` に入れます。
