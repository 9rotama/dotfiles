-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- spell を切らないのは、markdown の英単語の綴り間違いは拾いたいから。
-- cjk を足さないと日本語がすべて SpellBad になる。
vim.opt.spelllang = { "en", "cjk" }
