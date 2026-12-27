-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- ターミナルによってはトラックパッドの横スクロールを Shift+ホイールとして送ってくる。
-- 既定では Shift+横ホイールは 1 ページ分飛ぶので、通常の横ホイール（mousescroll の hor）にそろえる
for _, dir in ipairs({ "Left", "Right" }) do
  vim.keymap.set({ "n", "v", "i" }, "<S-ScrollWheel" .. dir .. ">", "<ScrollWheel" .. dir .. ">")
end
