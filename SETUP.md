# 別のマシンで使う

```sh
chezmoi init 9rotama/dotfiles
git -C "$(chezmoi source-path)" config user.email 65887771+9rotama@users.noreply.github.com
chezmoi diff
chezmoi apply
```

マシンの global な `user.email` が何であっても、このリポジトリへのコミットには GitHub の noreply アドレスを使う。
すでに古い履歴の clone がある場合は、`trash "$(chezmoi source-path)"` で消してから `chezmoi init` する。
