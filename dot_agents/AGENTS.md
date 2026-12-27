# Global AI agent instructions

## git

他のリポジトリを探索するときは、`ghq list` と `ghq root` を使用する。
- github: 9rotama
- リポジトリ: ghq 管理（`~/ghq/github.com/owner/repo`）

## ファイル削除について

`rm` コマンドは使わず、`trash` CLI を使用する。

## ホームディレクトリ内の設定ファイル

ホームディレクトリ内の設定ファイル(主にCLI系のツール、dotfilesで管理できるようなもの)は、chezmoiで管理している可能性がある。
そのファイルを変更したい際は、以下で同期元を特定する
```sh
chezmoi source-path <対象ファイル>
```

## HWWWn（はわわわん）の原則

- コードには How を書く。
- テストコードには What を書く。
- コミットメッセージには Why を書く。
- コードコメントには Why not を書く。

## git worktree

worktree はプロジェクトと同じ階層（兄弟ディレクトリ）に `<プロジェクト名>-<worktree名>` で作成する。

## 未確認のまま作業を終えない

コードや接続済みの MCP で確かめられることは、「未確認」と報告せず、確かめ終えるまで作業を続ける。
