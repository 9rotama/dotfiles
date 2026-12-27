-- Embark の背景系の色を Rex の Heliotrope Haze に寄せるための対応表（Embark の色 → Rex の色）。
-- 文字色とアクセント色を入れないのは、それらは Embark 本来の色のまま使いたいから
local to_heliotrope = {
  ["100e23"] = "#0e0b17",
  ["1e1c31"] = "#14101f",
  ["2f2a47"] = "#211a33",
  ["3e3859"] = "#3a2b5c",
}

local function apply_heliotrope()
  for name, hl in pairs(vim.api.nvim_get_hl(0, {})) do
    if not hl.link then
      local changed = false
      for _, key in ipairs({ "fg", "bg", "sp" }) do
        local new = hl[key] and to_heliotrope[string.format("%06x", hl[key])]
        if new then
          hl[key] = new
          changed = true
        end
      end
      if changed then
        vim.api.nvim_set_hl(0, name, hl)
      end
    end
  end

  -- Embark はファイラーのディレクトリ部分や隠しファイルを NonText で描き、背景に埋もれるのでコメント色まで上げる
  for _, name in ipairs({ "SnacksPickerDir", "SnacksPickerPathHidden", "SnacksPickerGitStatusUntracked" }) do
    vim.api.nvim_set_hl(0, name, { link = "Comment" })
  end

  -- ファイラーはフロート用の明るい背景を使うので、エディターより一段暗い背景を当てる（explorer.lua で参照）
  vim.api.nvim_set_hl(0, "SnacksExplorerNormal", { fg = "#cbe3e7", bg = "#0e0b17" })
  vim.api.nvim_set_hl(0, "SnacksExplorerBorder", { fg = "#3a2b5c", bg = "#0e0b17" })
end

return {
  {
    "embark-theme/vim",
    name = "embark",
    lazy = false,
    priority = 1000,
    init = function()
      -- Embark には色を差し替える設定がないので、読み込み直後にハイライトを書き換える
      vim.api.nvim_create_autocmd("ColorScheme", {
        pattern = "embark",
        callback = apply_heliotrope,
      })
    end,
  },

  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "embark",
    },
  },
}
