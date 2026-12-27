local function toggle(open)
  if require("diffview.lib").get_current_view() then
    vim.cmd("DiffviewClose")
  else
    open()
  end
end

local function default_base()
  local base = vim.trim(vim.fn.system({ "git", "symbolic-ref", "--short", "refs/remotes/origin/HEAD" }))
  if vim.v.shell_error ~= 0 or base == "" then
    return "origin/main"
  end
  return base
end

local function fetch_and_open(base)
  local remote, branch = base:match("^([^/]+)/(.+)$")
  vim.notify("fetch " .. base .. " ...")
  vim.system({ "git", "fetch", "--quiet", remote, branch }, {}, function(res)
    vim.schedule(function()
      -- オフラインでも差分は見たいので、fetch の失敗では止めない
      if res.code ~= 0 then
        vim.notify(base .. " を fetch できなかったので手元の状態で比べる", vim.log.levels.WARN)
      end
      vim.cmd("DiffviewOpen " .. base .. "...HEAD")
    end)
  end)
end

local function open_pr_diff()
  -- stack の PR は base が main ではないので、default branch と比べると親 PR の差分まで混ざる
  local ok = pcall(vim.system, { "gh", "pr", "view", "--json", "baseRefName", "--jq", ".baseRefName" }, { text = true }, function(res)
    vim.schedule(function()
      local pr_base = res.code == 0 and vim.trim(res.stdout or "") or ""
      fetch_and_open(pr_base ~= "" and ("origin/" .. pr_base) or default_base())
    end)
  end)
  -- gh が入っていない環境でも、default branch との差分は見られるようにする
  if not ok then
    fetch_and_open(default_base())
  end
end

return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
    keys = {
      { "<leader>gv", function() toggle(function() vim.cmd("DiffviewOpen") end) end, desc = "Diffview (working tree)" },
      { "<leader>gV", function() toggle(open_pr_diff) end, desc = "Diffview (PR: base...HEAD)" },
      { "<leader>gH", "<cmd>DiffviewFileHistory %<cr>", desc = "Diffview File History" },
    },
    opts = function()
      local close = { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } }
      return {
        keymaps = {
          view = { close },
          file_panel = { close },
          file_history_panel = { close },
        },
      }
    end,
  },
}
