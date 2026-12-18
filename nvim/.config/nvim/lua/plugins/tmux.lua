-- Move to the next vim split in a direction; if there isn't one (we're at
-- vim's own edge), hand off to whatever multiplexer is actually running:
-- a Rex pane if this nvim is inside one, else a tmux pane via the plugin's
-- own tmux integration below.
local function navigate(wincmd_dir, rex_dir)
  return function()
    local cur = vim.api.nvim_get_current_win()
    vim.cmd("wincmd " .. wincmd_dir)
    if vim.api.nvim_get_current_win() ~= cur then
      return
    end
    if vim.env.REX_BLOCK then
      vim.system({ "rex", "focus", rex_dir }, {}, function(result)
        if result.code ~= 0 then
          vim.schedule(function()
            vim.notify(
              "rex focus " .. rex_dir .. " failed (" .. result.code .. "): " .. (result.stderr or ""),
              vim.log.levels.WARN
            )
          end)
        end
      end)
    elseif vim.env.TMUX then
      vim.cmd("TmuxNavigate" .. rex_dir:sub(1, 1):upper() .. rex_dir:sub(2))
    end
  end
end

return {
  {
    "christoomey/vim-tmux-navigator",
    -- The plugin's own plugin/tmux_navigator.vim sets its own <C-h/j/k/l>
    -- mappings on load unless told not to, clobbering the ones below the
    -- moment it loads (which is on the very first press, since these keys
    -- are also its lazy-load trigger).
    init = function()
      vim.g.tmux_navigator_no_mappings = 1
    end,
    cmd = { "TmuxNavigateLeft", "TmuxNavigateDown", "TmuxNavigateUp", "TmuxNavigateRight", "TmuxNavigatePrevious" },
    keys = {
      { "<c-h>", navigate("h", "left") },
      { "<c-j>", navigate("j", "down") },
      { "<c-k>", navigate("k", "up") },
      { "<c-l>", navigate("l", "right") },
      { "<c-\\>", "<cmd><C-U>TmuxNavigatePrevious<cr>" },
    },
  },
}
