-- Outside tmux, inside Rex: move between nvim splits, and hand off to the
-- neighbouring Rex pane at the edge. ~/.config/rex/init.lua passes ctrl+hjkl
-- through to nvim.
local function navigate(key, direction, tmux_cmd)
  return function()
    if vim.env.TMUX or not vim.env.REX_BLOCK then
      vim.cmd(tmux_cmd)
      return
    end
    local win = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(key)
    if vim.api.nvim_get_current_win() == win then
      vim.system({
        "rex", "api", "call", "-s", vim.env.REX_BLOCK, "session.focus_direction",
        vim.json.encode({ direction = direction, wrap = false }),
      })
    end
  end
end

return {
  "christoomey/vim-tmux-navigator",
  cmd = {
    "TmuxNavigateLeft",
    "TmuxNavigateDown",
    "TmuxNavigateUp",
    "TmuxNavigateRight",
    "TmuxNavigatePrevious",
  },
  init = function()
    -- The plugin's own mappings would replace the ones below once it loads.
    vim.g.tmux_navigator_no_mappings = 1
  end,
  keys = {
    { "<c-h>", navigate("h", "left", "TmuxNavigateLeft") },
    { "<c-j>", navigate("j", "down", "TmuxNavigateDown") },
    { "<c-k>", navigate("k", "up", "TmuxNavigateUp") },
    { "<c-l>", navigate("l", "right", "TmuxNavigateRight") },
    { "<c-\\>", "<cmd><C-U>TmuxNavigatePrevious<cr>" },
  },
  lazy = true,
}
