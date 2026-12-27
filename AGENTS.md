# dotfiles

chezmoiでdotfilesを管理するリポジトリ
ここで管理している設定は、このリポジトリ内にあるソースファイルを変更する

設定終了後、`chezmoi apply`を実行

## Agent skills

ユーザー共通の skill は `~/.agents/skills` を実体とし、Claude Code と Codex の両方へ登録する。

外部リポジトリ由来の skill は chezmoi では管理せず、`gh skill install` で入れる。

このリポジトリで管理する自作の skill は `dot_agents/skills/<skill-name>/` に置き、`~/.agents/skills` へ適用する。
Codex と Claude Code には、それぞれ `dot_codex/skills/symlink_<skill-name>` と `dot_claude/skills/symlink_<skill-name>` から `../../.agents/skills/<skill-name>` へのリンクを配置する。
適用先へ直接作成・更新せず、対象パスを指定した `chezmoi diff` と `chezmoi apply` で反映する。
