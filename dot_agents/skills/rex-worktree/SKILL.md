---
name: rex-worktree
description: Git worktreeを作り、Rexに1タブを開いて、左半分に実装用チャット（Claudeから起動したらclaude、Codexから起動したらcodex）、右半分にnvimと開発サーバを上下に並べる。リポジトリにStorybookがあれば、開発サーバのpaneを左右に分けて起動する。既定では起動するだけで、チャットの進捗は追わない。オーケストレーターとして進捗を追う・指示を送るよう明示されたときだけ、セッションIDを使ったアプリ間連携でやりとりする。このRex worktreeワークフローを依頼されたときに使う。
---

# Rex Worktree

worktreeを作り、その上で対話型エージェントのチャットを起動する場を用意する。
実装はチャットpaneのエージェントとユーザーが直接進める。
新しく開くRexタブは1つだけとし、次のレイアウトにする。

```
+-----------------+-----------------+
|                 |  nvim           |
|  チャット        +-----------------+
|  (claude/codex) |  開発サーバ      |
+-----------------+-----------------+
```

リポジトリにStorybookがある場合は、開発サーバのpaneを左右に分け、右側でStorybookを起動する。

```
+-----------------+-----------------+
|                 |  nvim           |
|  チャット        +--------+--------+
|  (claude/codex) | 開発   | Story- |
|                 | サーバ  | book   |
+-----------------+--------+--------+
```

Rexはレイアウトの作成と表示だけに使う。

## 動作モード

既定は「起動のみ」とする。
タブを開いてチャット・nvim・開発サーバを起動し、各ハンドルを報告したら、このスキルの作業を終える。
起動のみのときは、次のことをしない。

- チャットのセッションへ`SendMessage`や`codex queue`で指示を送る
- `notify_when_idle`などで完了通知を受け取る、状態やJSONLを監視する
- チャット側の作業結果（差分・検証・完了）を確認して報告する

ユーザーがチャットpaneで直接やりとりするため、起動元の会話が割り込むと二重に指示や報告が出る。

「オーケストレーターとして進めて」「完了まで見て」「結果を確認して報告して」のように、起動元が進捗を追うよう明示された場合だけ、オーケストレーターモードにする。
オーケストレーターモードでは「セッションとの連携」と「完了確認」に従う。
起動のみで始めたあとに、ユーザーがそのセッションへの指示や結果確認を頼んだ場合も、その依頼の範囲だけ同じ手順を使う。
チャットとのやりとりは、セッションIDを使ったアプリ間連携で行い、画面キャプチャや`rex send`には頼らない。

## 使用するエージェント

チャットpaneで起動するエージェントは、このスキルを実行しているエージェントと同じものにする。

- Claude Codeから起動した場合は`claude`
- Codexから起動した場合は`codex`

連携手段がそれぞれ同種のエージェント間でしか使えないため、ユーザーの明示がない限り組み合わせを変えない。
既定のモデルと承認制御を維持し、サンドボックスや承認を迂回するオプションを付けない。
`--ephemeral`などセッションを残さないオプションは使わない。

## 準備

Rexの操作は、このスキルの`scripts/`にある2つのスクリプトで行う。
`rex`スキルや`rex --help`は毎回読まない。スクリプトが失敗し、原因がRexのCLIにありそうなときだけ読む。

- `scripts/rex-layout.sh`: タブと3〜4つのpaneを作り、各paneのプロンプトを待ってから、渡されたコマンドを並行して入力する。window・block IDをJSONで出す。`--wait-url SEC`を付けると、渡した開発サーバとStorybookのURLも`dev_url`・`storybook_url`に入る。paneの分割に失敗したら、作りかけのタブを自分で閉じる。
- `scripts/rex-send.sh`: 1つのpaneでプロンプトを待ってコマンドを入力する。`--wait-url SEC`を付けると、localhostの待ち受けURLが出るまで待ってURLを出す。出なければ画面の末尾を出して終了コード3で終わる。

スクリプトの場所は`~/.agents/skills/rex-worktree/scripts/`。

Rexセッションは、このスキルを実行しているpaneのセッションに固定し、新しいタブを同じセッションへ開く。
スクリプトにも、手で打つ`rex`コマンドにも、常に`-s "$REX_BLOCK"`を付け、`-s`の省略やフォーカス中のクライアントからのセッション推定、`rex new`による新規セッション作成をしない。
省略すると、実行元のタブとは別のセッションにタブが開く場合があるため。
`REX_BLOCK`は実行元のpaneのblock IDで、`-s`にblock IDを渡すと、Rexはそのblockを含むセッションを使う。
`REX_SESSION`を使わないのは、ユーザーが明示的に設定する変数で、Rexがpaneのシェルに設定するものではないため。
`REX_BLOCK`が未設定か、Rexがそのblockを見つけられなければ、セッションを推測せず現在の会話でユーザーに確認する。
ユーザーが別のセッションを明示した場合だけ、そのセッションを使う。
無関係なタブやpaneは保持する。

worktreeの作成はプロジェクトのスキルや文書化されたコマンドに従う。
ベースブランチ、命名、依存関係の導入、検証、環境ファイルの扱いもプロジェクトの方針に従う。
セットアップは実行ツール経由で行い、出力をツール上かログに残す。Rexにセットアップ用タブを開かない。
コピー対象の環境ファイルを共通スキル側で決めない。
プロジェクト側で人の確認が必要なら、ユーザーに代わって回答せず現在の会話で確認する。

開発コマンド、Storybookの有無、パッケージマネージャは、元のリポジトリのファイルで調べられるので、worktreeの作成を待たずに調べる。
調べるときは、ファイルの読み取りを1回のBashにまとめる（例: `package.json`の`scripts`、ロックファイル、`.storybook/`、`.claude/commands/`、`command -v nvim`）。

- 開発コマンド: プロジェクトの指示とパッケージスクリプトから決める。
- Storybook: worktree内の`package.json`（モノレポなら各パッケージも）の`scripts`に`storybook`があるか、`.storybook/`ディレクトリがあれば「あり」とする。
  起動コマンドはプロジェクトの`storybook`スクリプト（例: `pnpm storybook`）を使い、パッケージマネージャはロックファイルに合わせる。
  `build-storybook`のようなビルド用スクリプトは起動コマンドにしない。
  モノレポで複数のパッケージにStorybookがある場合は、どれを起動するか現在の会話でユーザーに確認する。

チャット、nvim、開発サーバ、Storybookのすべてで、作成結果として返されたworktreeパスを作業ディレクトリに使う。

## タブを開く

各paneはコマンドを直接起動せず、まず対話シェルとして開き、そこへコマンドを入力して実行する。
コマンドをpaneに固定すると、プロセス終了でpaneが`exited`になり、再起動もシェルへの復帰もできなくなるため。
シェル経由なら、ユーザーがプロセスを落としても同じpaneのシェルに戻り、履歴から再実行できる。
スクリプトはこの方式で開く。手で補うときも、`rex window new`、`rex split`、`rex run`に`--`以降のコマンドや`--keep-open`を付けない。

paneに入力するコマンドは次のとおり。

- チャット:
  - claude: `uuidgen | tr A-Z a-z`でUUIDを作り、`claude --session-id UUID "$(cat PROMPT_FILE)"`。
  - codex: `codex "$(cat PROMPT_FILE)"`。セッションIDは起動後に特定する（後述）。
  - 初期プロンプトが無ければ、`"$(cat PROMPT_FILE)"`を付けない。
- nvim: `nvim .`。差分はnvimの中で`<leader>gv`（diffview）を使って見る。
- 開発サーバ: プロジェクトの開発コマンド。先頭に`BROWSER=none `を付ける（例: `BROWSER=none pnpm dev`）。
- Storybook: プロジェクトの`storybook`スクリプト。先頭に`BROWSER=none `を付ける（例: `BROWSER=none pnpm storybook`）。開発サーバとポートが衝突する場合は、プロジェクトの方針に従って別ポートを指定する。

開発サーバとStorybookはプロセスだけ起動し、ブラウザを開かない。
URLは`--wait-url`の出力から報告する。
Storybookは起動時にChromeをAppleScriptで開く。そのため、chrome-devtools-mcpのChromeが起動していると、普段のプロファイルではなくそちらのウィンドウに開き、フォーカスも奪う。
`--no-open`ではなく`BROWSER=none`を使うのは、npmとpnpmで追加引数の渡し方（`--`の要否）が違っても同じ書き方で済み、Viteなど`BROWSER`を見る開発サーバにも効くため。

### 手順

ツールの呼び出しを減らすため、次の順で、なるべく1回のBashにまとめて進める。

1. 初期プロンプトを、リポジトリ外の一時ファイル（scratchpadなど）に書く。シェルのクォートを壊さないため、プロンプトは常にファイルから読ませる。
2. worktreeを作る（`git worktree add`など、依存の導入より前の部分）。
3. 依存の導入とタブの作成を、同じBashの中で並行させる。

   ```sh
   S=~/.agents/skills/rex-worktree/scripts
   "$S/rex-layout.sh" -s "$REX_BLOCK" -w "$WT" -n NAME [--storybook] \
     [--chat "$CHAT_CMD"] > "$SCRATCH/layout.json" & LAYOUT_P=$!
   <プロジェクトの依存の導入・環境ファイルの準備>   # 出力はこのツールに残る
   wait "$LAYOUT_P" || echo "layout: exit $?"
   cat "$SCRATCH/layout.json"
   ```

   `rex-layout.sh`は、チャット・nvim・開発サーバ（とStorybook）のpaneを開き、nvimには`nvim .`を入力する。
   `--chat`を渡したときだけチャットを起動する。開発サーバとStorybookのpaneはシェルのまま残す。
   新しいタブにはフォーカスが移る。移さないよう頼まれた場合だけ`--no-focus`を付ける。
4. 依存の導入が終わったら、残りのpaneへ並行してコマンドを送る。

   ```sh
   block() { jq -r ".$1" "$SCRATCH/layout.json"; }
   "$S/rex-send.sh" -s "$REX_BLOCK" -b "$(block dev)" --wait-url 90 -- "$DEV_CMD" > "$SCRATCH/dev.url" & DEV_P=$!
   # Storybookがあれば
   "$S/rex-send.sh" -s "$REX_BLOCK" -b "$(block storybook)" --wait-url 120 -- "$SB_CMD" > "$SCRATCH/sb.url" & SB_P=$!
   # 3でチャットを起動していなければ
   "$S/rex-send.sh" -s "$REX_BLOCK" -b "$(block chat)" -- "$CHAT_CMD" & CHAT_P=$!
   wait "$DEV_P" || echo "dev: exit $?"
   wait "$SB_P" || echo "storybook: exit $?"
   wait "$CHAT_P" || echo "chat: exit $?"
   echo "dev: $(cat "$SCRATCH/dev.url")"; echo "storybook: $(cat "$SCRATCH/sb.url")"
   ```

   引数なしの`wait`を使わないのは、失敗やURL待ちのタイムアウト（終了コード3）を拾えないため。

チャットを手順3で起動するか4で起動するかは、初期プロンプトの有無で決める。

- 初期プロンプトが無い: 手順3で起動する。ユーザーは依存の導入を待たずにチャットを使える。
- 初期プロンプトがある: 手順4で起動する。チャットのエージェントが、導入中の`node_modules`の上で検証や再導入を始めて衝突しないようにするため。

プロジェクトの手順が、worktreeの作成と依存の導入を分けられない1つのコマンドなら、そのコマンドを先に終えてから、`rex-layout.sh`に`--chat`・`--dev`・`--storybook-cmd`・`--wait-url 120`をすべて渡して1回で起動する。
依存の導入が要らないプロジェクトも同じにする。

スクリプトが失敗したら、エラーと画面の末尾を読んで原因を直す。同じpaneに送り直すときは`rex-send.sh`を使い、新しいタブを作り直さない。
`rex-layout.sh`がpaneの分割に失敗してタブを閉じた場合だけ、`rex-layout.sh`をやり直す。

返されたwindowとblockのIDを保存する。
ユーザーが既存タブを指定した場合は、確認してそのタブを使う。その場合はスクリプトを使わず、`rex split`と`rex-send.sh`で足りないpaneを補う。
ログや会話用のタブを追加しない。

初回起動のフォルダ信頼確認が出た場合だけ、チャットpaneをキャプチャして確認する。
オーケストレーターが作成したworktreeであれば承認してよい。それ以外は現在の会話でユーザーに確認する。

初期プロンプトには、ユーザーが依頼した文面をそのまま渡す。
依頼が現在の会話の文脈に依存していて単独では通じない場合は、現在の会話でユーザーに確認する。

## 起動後の報告（起動のみ）

開発サーバ（とStorybook）のURLは`--wait-url`の出力を使い、改めてキャプチャしない。
チャットは、起動から数秒後に1回だけキャプチャし、起動したことと信頼確認が出ていないことを確かめる。
ブランチ、worktreeパス、Rexのwindow・block ID、チャットのセッションID（claudeはUUID、codexは特定できた場合のID）、待ち受けURLを報告して終える。
`--wait-url`がタイムアウトした場合は、出力された画面の末尾を添えて報告する。
チャットのターン完了を待たない。

## セッションとの連携（オーケストレーターモード）

起動したセッションのIDを会話に記録し、以降のやりとりはすべてそのIDで行う。
ユーザーもチャットpaneへ直接入力できる。

### claude

- 宛先: `claude agents --json`で`sessionId`が一致する項目の`name`を取る。`ListAgents`にも同じ名前で表示される。
- 指示: `SendMessage`で`to`にその名前を指定して送る。チャットpaneにはメッセージとして表示され、そのセッションの作業として処理される。返信は現在の会話に届く。
- 完了待ち: `SendMessage`の`notify_when_idle: true`を使う。ポーリングや「終わった？」の送信はしない。
- 状態: `claude agents --json`の`status`（`busy`/`idle`）。
- 中身: `~/.claude/projects/<worktreeの絶対パスの/と.を-に置換>/<UUID>.jsonl`。`system`の`turn_duration`がターン終了の印になる。

配送通知で保留や拒否が伝えられた場合は、ユーザーにチャットpaneでの許可を依頼する。

### codex

- セッションID: 起動後、`~/.codex/sessions/`配下で起動時刻より新しいJSONLのうち、先頭の`session_meta`の`cwd`がworktreeと一致するものを探し、その`id`を使う。
- 指示: `codex queue --thread ID --message TEXT`。実行中の対話画面に届き、そのセッションの作業として処理される。
- 状態と中身: 同じJSONLを読む。`event_msg`の`task_started`と`task_complete`がターンの開始と終了で、`task_complete`の`last_agent_message`が最後の応答になる。

### 承認待ちと失敗

承認要求の扱いは各エージェントの設定に従う。Claudeのauto modeやCodexの自動承認レビューでは、人の承認なしで進む場合がある。
`busy`や`task_complete`の欠落が続き、JSONLに進展がない場合に限り、チャットpaneをキャプチャして承認待ちや質問が出ていないか確認する。
承認や質問にはユーザーに代わって回答せず、現在の会話でユーザーに伝える。
ユーザーからの追加指示は、新しいセッションを作らず同じセッションへ送る。
プロセス失敗を放置したり、黙って再起動したりしない。
チャットのプロセスが終了していた場合は、同じpaneのシェルで`claude --resume UUID`または`codex resume ID`により同じセッションを再開する（ユーザーに確認してから）。

## 完了確認（オーケストレーターモード）

完了の通知またはJSONLのターン終了を確認したら、worktreeで`git status`と`git diff`を読み、必要な検証をオーケストレーター側でも実行する。
nvim paneでnvimが起動し、開発サーバ（Storybookを起動した場合はStorybookも）が待ち受けURLを出力していることを確認する。ここだけは画面キャプチャを使う。
ブランチ、worktree、URL、セッションID、残っている失敗を報告する。
チャット、nvim、開発サーバ、Storybookは起動したままにする。
ユーザーが各プロセスを終了してシェルに戻っていても異常とみなさず、再起動が必要なら同じpaneのシェルへコマンドを送る。

追加実装や片付けに使えるよう、各ハンドルを会話に残す。
片付けを依頼された場合も、このワークフローで作成したリソースだけを閉じる。
タブは、保存したwindow IDを指定して`rex window close -s "$REX_BLOCK" WINDOW_ID`で閉じる。
