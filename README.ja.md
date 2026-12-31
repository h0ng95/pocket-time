<p align="center">
  <a href="README.md">한국어</a> · <a href="README.en.md">English</a> · <strong>日本語</strong>
</p>

<p align="center">
  <img src="design/readme-logo.png" width="88" alt="画面にモンスターボールが浮かぶ、チャコールグレーのポケットタイムのゲーム機">
</p>

<h1 align="center">Pocket Time · ポケットタイム</h1>

<p align="center">
  <a href="https://github.com/h0ng95/pocket-time/releases/latest"><img src="https://img.shields.io/github/v/release/h0ng95/pocket-time?label=Release&amp;color=6356ce" alt="最新リリース"></a>
  <a href="https://github.com/h0ng95/pocket-time/releases"><img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2Fh0ng95%2Fpocket-time%2Fbadges%2Fdownloads.json" alt="全バージョンのWindows・macOSインストーラーの累計ダウンロード数"></a>
  <a href="https://github.com/h0ng95/pocket-time/stargazers"><img src="https://img.shields.io/github/stars/h0ng95/pocket-time?style=flat&amp;label=Stars&amp;color=ad6200" alt="GitHubスター数"></a>
</p>

<p align="center">
  <strong>あなたが集中している間、相棒はデスクトップで探検に出かけます。</strong>
</p>

<p align="center">
  ポケモンが大好きで、仕事中も相棒と一緒に過ごしたい。そんな思いでポケットタイムを作りました。<br>
  ポケットタイムは<strong>営利を目的としない非公式のファンゲーム</strong>です。無料で遊べます。
</p>

<p align="center">
  <strong><a href="https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-windows-x64.exe">Windows x64 版をダウンロード</a></strong>
  &nbsp;·&nbsp; <strong><a href="https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-macos.dmg">macOS 版をダウンロード（DMG）</a></strong>
  &nbsp;·&nbsp; <a href="https://github.com/h0ng95/pocket-time/releases/tag/v0.4.5">v0.4.5 リリースノート</a>
</p>

<p align="center">
  <a href="#インストール方法">インストール方法</a> ·
  <a href="#画面紹介">画面紹介</a> ·
  <a href="#aiボーナス">AIボーナス</a> ·
  <a href="#開発に参加する">開発に参加する</a> ·
  <a href="docs/PLAY.md">遊び方</a> ·
  <a href="docs/DEVELOPMENT.md">開発ガイド</a> ·
  <a href="ROADMAP.md">ロードマップ</a>
</p>

![25分間の探検の様子。ゲーム機が隠れ、デスクトップのアリゲイツが残り時間を知らせます。探検が終わると、レベルや報酬を確認できます。](design/screens/pocket-time.ja.gif)

ポケットタイムは、**集中した時間に応じてポケモンが育つデスクトップタイマー**です。作業中はゲーム機をしまっておき、休憩時間にたまった「出会いチケット」を使って野生のポケモンに会いに行きましょう。席を離れても、捕まえるチャンスを逃す心配はありません。

**日本語・英語・韓国語に対応しています。** 初期設定ではパソコンの言語に合わせて表示し、対応する言語がない場合は英語で開きます。[最初の相棒を選ぶ画面](design/screens/starter.ja.png)か[設定](design/screens/settings.ja.png)の地球儀ボタンですぐに切り替えられます。選んだ言語は端末ごとに保存されます。

[ゲーム画面](design/screens/home.ja.png)のタブはホーム・ショップ・手持ち・図鑑・バトル・センターの6つです。設定を開くには、右上の **歯車** か本体の **SELECT** ボタンを押します。

「遊び方」「開発ガイド」「ロードマップ」は韓国語でご覧いただけます。

## インストール方法

お使いのOSに合ったインストーラーをダウンロードしてください。Flutterや開発ツールは不要です。

**v0.4.5の変更点**

- 探検で伝説のポケモン26種と幻のポケモン9種の手がかりを集められます。**図鑑 → 伝説の手がかり** で、探検する場所や一緒に連れていくポケモン、残り時間を確認できます。
- 条件を満たしたら、好きなタイミングで挑戦できます。特別な出会いではポケモンごとに背景が変わり、初回だけ短い登場演出が流れます。体の大きな伝説のポケモンはバトルでも大きく表示されます。
- すでに挑戦できるようになったポケモンや、再挑戦までの待ち時間はそのまま引き継がれます。

**v0.3.0以前をお使いの方は**、以下の手順で一度だけv0.4.5を手動でインストールしてください。セーブデータは引き継がれます。

**v0.4.0以降をお使いの方は**、**設定 → アップデート → 今すぐ確認** を選んでください。新しいバージョンがある場合は、探検やバトルを終えてから **更新して再起動** を選びます。セーブデータをバックアップし、更新ファイルを検証してからインストールします。

起動時とその後6時間ごとに最新版を自動で確認します。オフラインでも探検とセーブができます。

### Windows x64

1. [PocketTime-0.4.5-windows-x64.exe](https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-windows-x64.exe) をダウンロードします。
2. インストーラーを実行します。現在のWindowsユーザーのみにインストールされます。
3. スタートメニューから **Pocket Time** を開き、最初の相棒を選びます。

**手動で更新する場合**は、[セーブデータのバックアップ](docs/PLAY.md#백업과-복원)を取ってから、タスクトレイのモンスターボールを右クリックし、**アプリを終了**（v0.2.0では「앱 종료」）を選びます。ウィンドウの×を押すだけではアプリは終了しません。古いバージョンをアンインストールせずに、新しいインストーラーを実行してください。

Windows版のインストーラーにはコード署名がありません。

### macOS

Appleシリコン搭載MacとIntel搭載Macで同じDMGを使えます。Appleシリコン搭載MacのmacOS 26で起動を確認しました。アプリの最低動作環境はmacOS 12に設定されていますが、同梱のフレームワークの一つがmacOS 13を指定しています。**macOS 12での動作は未確認です。**

1. [PocketTime-0.4.5-macos.dmg](https://github.com/h0ng95/pocket-time/releases/download/v0.4.5/PocketTime-0.4.5-macos.dmg) をダウンロードして開きます。
2. **Pocket Time** を **Applications（アプリケーション）** フォルダにドラッグします。
3. FinderでPocket Timeのディスクを取り出し、アプリケーションフォルダから **Pocket Time** を開きます。

**手動で更新する場合**は、[セーブデータのバックアップ](docs/PLAY.md#백업과-복원)を取り、メニューバーの肉球アイコンから **アプリを終了**（v0.2.0では「앱 종료」）を選んで、既存のアプリを新しいものに置き換えます。

両方のファイルのSHA-256ハッシュ値を[リリースノート](https://github.com/h0ng95/pocket-time/releases/tag/v0.4.5)に掲載しています。[ファイルの確認手順](docs/PLAY.md#설치와-업데이트)に沿って、ダウンロードしたファイルと照合できます。

#### 初回起動時に「Pocket Time」を開けない場合

現在のMac版は、AppleのDeveloper IDによる署名とAppleの公証を受けていません。そのため、初めて開くときに、アプリにマルウェアが含まれていないことをAppleが確認できないという警告が表示されることがあります。

このプロジェクトのGitHubリリースから直接ダウンロードしたDMGで、SHA-256の値が一致し、入手元を信頼できる場合にのみ、以下の手順に進んでください。**アプリが破損している、またはMacに損害を与えるという警告が表示された場合は、開かないでください。**

1. **「完了」** をクリックして警告を閉じます。
2. アップルメニュー（）から **「システム設定」→「プライバシーとセキュリティ」** を開きます。下にスクロールし、**「Pocket Time」** の横にある **「このまま開く」** をクリックします。macOS 12では **「システム環境設定」→「セキュリティとプライバシー」→「一般」→「このまま開く」** を選びます。
3. 認証を求められたら、Macのログインパスワードを入力し、**「開く」** をクリックします。次回からは「アプリケーション」フォルダから **Pocket Time** を直接開けます。

ボタンはアプリを開こうとしてから約1時間表示されます。見当たらない場合は、もう一度 **Pocket Time** を開いてから設定を確認してください。[Appleのサポート記事](https://support.apple.com/ja-jp/102445)もご覧ください。

**ターミナルで許可する方法（任意）**

設定画面からすでに開けた場合は、この手順は不要です。以下のコマンドは、インストールした **Pocket Time** の隔離属性を削除するため、初回起動時にmacOSのセキュリティチェックが省略されることがあります。**入手元を信頼でき、DMGのSHA-256の値がリリースノートと一致する場合にのみ** ターミナルで実行してください。

```sh
xattr -d com.apple.quarantine "/Applications/Pocket Time.app"
```

コマンドの実行が終わったら、「アプリケーション」フォルダから **Pocket Time** をもう一度開きます。

## はじめての探検

1. **相棒を選びます。** カントー、ジョウト、ホウエン、シンオウの中から好きな地方でスタート。別の地方に移動しても、手持ちのポケモンは一緒です。
2. **集中する時間を決めます。** ホームで5〜120分の範囲から選べます。初期設定は25分です。**探検開始**を押すとタイマーが動き始め、ゲーム機が隠れます。
3. **「！」が出たら相棒をクリック。** 探検の結果画面で、獲得した経験値やなつき度の変化、新しく覚えられる技を確認しましょう。
4. **休憩時間にバトルを開きます。** 初回はチケットなしで野生のポケモンに会えます。2回目からは出会いチケットを使います。探検時間が20分たまるごとに1枚もらえます。

## 画面紹介

<table>
  <tr>
    <td width="42%" align="center">
      <img src="design/screens/exploring.ja.png" width="252" alt="残り時間と、探検を続けるボタン、一時停止してゲーム機を開くボタンが並ぶ探検ウィンドウ">
    </td>
    <td width="58%" valign="middle">
      <h3>作業中はそっと見守る相棒</h3>
      <p>相棒にマウスポインタを合わせて0.5秒待つと、頭上の吹き出しに残り時間が表示されます。クリックすると小さな探検ウィンドウが開きます。<strong>探検を続ける</strong>を押せば、そのまま作業に戻れます。</p>
      <p>ひと休みするなら、<strong>一時停止して開く</strong>を選びましょう。ゲーム機が開き、タイマーと報酬の加算がどちらも止まります。</p>
      <a href="docs/PLAY.md#바탕화면-파트너와-트레이">相棒を隠す・位置を固定する</a>
    </td>
  </tr>
  <tr>
    <td valign="middle">
      <h3>同じ25分でも、成長はそれぞれ</h3>
      <p>手持ちを入れ替えずに25分間の探検を終えると、基本経験値は相棒が<strong>4,050</strong>、ほかのポケモンは1匹につき<strong>2,700</strong>です。誰がレベルアップしたか、次の進化まであとどのくらいか、1匹ずつ見てみましょう。</p>
      <p>CodexやClaude Codeを使っていますか？ <a href="#aiボーナス">AIボーナス</a>をオンにすると、探検中の使用量に応じて経験値が最大<strong>50%</strong>増えます。</p>
      <a href="design/screens/level_up.ja.png">レベルアップ</a> · <a href="design/screens/move_lesson.ja.png">技の入れ替え</a> · <a href="docs/PLAY.md#혼자서-진화하기">進化の条件</a>
    </td>
    <td align="center">
      <img src="design/screens/party_growth.ja.png" width="252" alt="アリゲイツとエイパムの経験値、なつき度、次の進化条件がわかる手持ちの成長記録">
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="design/screens/ball_throw.ja.png" width="210" alt="アリゲイツと野生のホーホー（レベル13）のバトルでハイパーボールが揺れる場面">
    </td>
    <td valign="middle">
      <h3>休憩時間に1ターンずつ</h3>
      <p>相手のHPを減らして、ボールごとの捕まえやすさを比べましょう。捕まえたポケモンは出会ったときのレベルのまま仲間になります。手持ちがすでに6匹なら、ボックスに送られます。</p>
      <p>ジムリーダーへの挑戦に出会いチケットは不要です。ジムバッジを手に入れると、その地方で探検できるエリアが増えます。</p>
      <a href="design/screens/catch_report.ja.png">初めての図鑑登録</a> · <a href="docs/GYMS.md">ジムリーダーごとの手持ち</a>
    </td>
  </tr>
</table>

**4つの地方にある36のエリアを探検し、図鑑に493種のポケモンを登録して、32個のジムバッジを集めましょう。** [スクリーンショット一覧](design/screens/README.ja.md)では、図鑑やポケモンセンター、ショップ、ジムの画面も見られます。

図鑑とボックスでは、表示言語に関係なく、3言語の名前やタイプで検索できます。一度出会ったアリゲイツなら、**アリゲイツ**、**ありげいつ**、**Croconaw**、**엘리게이** のどれでも見つかります。

## AIボーナス

[設定 → AIボーナス](design/screens/ai_settings.ja.png)で、CodexとClaude Codeのうち、使っているツールを連携します。初期設定ではどちらもオフです。探検中はゲーム機を隠していても、**10秒ごと**に使用量が更新されます。

<table>
  <tr>
    <th width="44%">相棒にマウスポインタを合わせると</th>
    <th width="56%">相棒をクリックすると</th>
  </tr>
  <tr>
    <td align="center" valign="middle">
      <img src="design/screens/ai_hover.ja.png" width="150" alt="残り18分30秒、累計7,500トークン、予想ボーナス30%を表示するデスクトップの相棒">
      <p>残り時間、累計トークン数、ボーナスの見込みがひと目でわかります。</p>
    </td>
    <td align="center" valign="middle">
      <img src="design/screens/ai_exploring.ja.png" width="252" alt="Codexが5,000トークン、Claude Codeが2,500トークン、40%のボーナスまであと2,500トークンと表示された探検ウィンドウ">
      <p>探検を止めずに、ツール別の使用量と次のボーナスに必要な残りトークン数を確認できます。</p>
    </td>
  </tr>
</table>

上の例では、25分間の探検で **7,500トークン** を使うと **30%のボーナス** がもらえます。さらに2,500トークン使うと40%になり、合計30,000トークンに達すると `MAX +50%` と表示されます。各ボーナスに必要なトークン数は設定した探検時間に比例します。

キャッシュ分と一時停止中の使用量は集計に含めません。ボーナス経験値は[探検終了時](design/screens/ai_result.ja.png)に一度だけ加算されます。ポケットタイムは連携したツールのログをこの端末内でのみ読み取り、会話やコードを保存したり送信したりしません。[集計方法とボーナスの計算例](docs/PLAY.md#ai-경험치)

## 開発に参加する

探検中に見つけた不具合や不自然な翻訳、原作と異なる技の情報などをぜひお知らせください。新しいAIツールへの対応など、大きな変更は実装前にIssueで相談しましょう。

[不具合を報告](https://github.com/h0ng95/pocket-time/issues/new?template=bug.yml) · [機能を提案](https://github.com/h0ng95/pocket-time/issues/new?template=feature.yml) · [参加ガイド](CONTRIBUTING.ja.md)

Issueやプルリクエストは公開されます。AIの生ログや会話、セーブデータ、個人情報や社内情報は載せないでください。

## ソースから実行する

開発用に実行する場合は、GitとFVMを用意してから、以下のコマンドでプロジェクトと必要なパッケージを取得してください。

```sh
git clone https://github.com/h0ng95/pocket-time.git
cd pocket-time
fvm install 3.50.1
fvm flutter pub get
```

プロジェクトのフォルダで、お使いのOSに合ったコマンドを実行します。ドット絵とゲームデータはリポジトリに含まれています。

| OS | 必要なツール | 実行コマンド |
| --- | --- | --- |
| Windows | Visual Studioの「C++ によるデスクトップ開発」ワークロード | `fvm flutter run -d windows` |
| macOS | Xcode | `fvm flutter run -d macos` |

[ビルドとテスト](docs/DEVELOPMENT.md#실행과-검사) · [WindowsインストーラーとmacOS用DMGの作成](packaging/README.md) · [インストールとアップデート](docs/PLAY.md#설치와-업데이트)

## よくある質問

<details>
<summary><strong>ゲーム機を閉じると探検も終わりますか？</strong></summary>

右上の <kbd>×</kbd> を押すとウィンドウだけが隠れ、探検は続きます。アプリを完全に終了した場合は、次に起動したときに残り時間の範囲内で探検が進みます。たとえば残り10分で終了し、1時間後に開くと、10分だけ進みます。一時停止した探検はそのまま再開を待ちます。

</details>

<details>
<summary><strong>今日の集中時間はどこで確認できますか？</strong></summary>

[ホーム](design/screens/home.ja.png)に今日の目標と直近7日間の記録が表示されます。完了した探検だけが、終了した日の記録に加算されます。**今日の目標**を押すと[1日の目標](design/screens/focus_goal.ja.png)を変更できます。初期設定は25分を4回、合計100分です。

</details>

<details>
<summary><strong>別のパソコンにセーブデータを移すには？</strong></summary>

セーブデータはお使いのパソコンに保存されます。**設定 → バックアップと復元 → フォルダに保存** で作成した `.ptbackup` ファイルを新しいパソコンに移し、**ファイルから復元** を選んでください。事前に[バックアップの対象と復元方法](docs/PLAY.md#백업과-복원)をご確認ください。

</details>

<details>
<summary><strong>自分で描いたドット絵を相棒に使えますか？</strong></summary>

**設定 → ドット絵** でPNG画像を1枚選ぶか、フォルダごと読み込めます。通常の姿、色違いの姿、手持ちのアイコンを区別する方法は[ファイル名と画像サイズのガイド](docs/PLAY.md#내-도트-사용하기)をご覧ください。

</details>

---

## ライセンスと著作権

ポケットタイムは、ポケモンが大好きなファンが非営利で制作した非公式ゲームです。

独自に作成したコードと文書の本文には[ポケットタイム非商用ライセンス](LICENSE)が適用されます。非商用での改変・共有・開発への参加や、職場で個人が集中タイマーとして使うことができます。販売、広告による収益化、商用製品やサービスへの組み込み、組織による社内配布や導入は認めていません。

ポケモンに関する素材や外部ライブラリはこのライセンスの対象外です。

ポケモンの名称、キャラクター、ドット絵などに関する知的財産権は、任天堂、ゲームフリーク、クリーチャーズ、株式会社ポケモンなど、各権利者に帰属します。

[企画の背景](PLAN.md#주요-결정과-이유) · [データの出典](docs/DEVELOPMENT.md#데이터-출처와-재생성) · [収録したドット絵と図鑑](docs/PLAY.md#기본-도트와-도감)
