return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          explorer = {
            hidden = true,
            -- ignored = true にすると node_modules や .next まで並ぶので、gitignore された .env* だけを拾う
            include = { ".env*" },
            -- SnacksPicker をグローバルに変えないのは、ファイル検索などのフロートまで暗くなるから。
            -- winhighlight を書き換えないのは、Snacks が更新のたびに自前の値で戻すから。
            on_show = function(picker)
              -- ウィンドウに名前空間を当てると winhighlight が効かなくなるので、Snacks が winhighlight で
              -- 付け替えていたグループ（カーソル行・タイトル）も元の色のまま名前空間に入れ直す
              local ns = vim.api.nvim_create_namespace("explorer_bg")
              local function resolved(name)
                return vim.api.nvim_get_hl(0, { name = name, link = false })
              end
              local normal = resolved("SnacksExplorerNormal")
              local border = resolved("SnacksExplorerBorder")
              for group, hl in pairs({
                Normal = normal,
                NormalNC = normal,
                NormalFloat = normal,
                FloatBorder = border,
                WinSeparator = border,
                CursorLine = resolved("SnacksPickerListCursorLine"),
                FloatTitle = resolved("SnacksPickerTitle"),
              }) do
                vim.api.nvim_set_hl(ns, group, hl)
              end
              local wins = { picker.layout.root, picker.list.win, picker.input.win }
              vim.list_extend(wins, vim.tbl_values(picker.layout.box_wins))
              for _, win in ipairs(wins) do
                if win:win_valid() then
                  vim.api.nvim_win_set_hl_ns(win.win, ns)
                end
              end
            end,
          },
        },
      },
    },
  },
}
