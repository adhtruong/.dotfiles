-- Migrated from ~/.tmux.conf (prefix `)

rex.bind("`>`", "pane.send_key", { key = "`" })
rex.bind("`>r", "client.config.reload")
rex.bind("`>v", "pane.split", { direction = "right" })
rex.bind("`>s", "pane.split", { direction = "down" })
rex.bind("`>b", "pane.move_to_new_tab")
rex.bind("`>shift+v", "session.switch")
rex.bind("`>shift+s", "session.switch")
rex.bind("`>shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("`>shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("`>shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("`>shift+l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("`>e", "pane.balance")
rex.bind("`>shift+e", "pane.balance")
rex.bind("`>m", "pane.zoom")
-- ~/.tmux.conf:38 `bind l send-keys 'C-l'`
-- Matches readline's clear-screen widget: scrolls so the current line sits
-- at the top, leaves scrollback untouched. com.superlogical.terminal.clear
-- (tried first) wipes scrollback too, which isn't what this binding wants.
-- pane.send_key (tried second) simulates a real keypress, which re-enters
-- the same dispatch the real ctrl+l binding below listens on -- it looped
-- into vim_nav("right") instead of ever reaching the terminal. write types
-- the raw byte directly, bypassing key dispatch entirely.
rex.action{
	name = "redraw_line",
	title = "Redraw Line (ctrl+l)",
	run = function(ctx, args)
		rex.block.call("com.superlogical.terminal", "write", { data = "\012" })
	end,
}
rex.bind("`>l", "redraw_line")

-- ~/.tmux.conf:49-52 copy-mode-vi: tmux's own default entry key is
-- prefix+[ (never in this file since it's tmux's built-in, not a custom
-- bind), so that's what this mirrors. v/V/y and vim motions inside copy
-- mode are Rex's own built-in handling, not something this file binds --
-- verify they already work as expected; if not, they need a real fix here,
-- not a guessed one.
rex.bind("`>[", "pane.copy_mode.enter")

rex.bind("`>c", "client.tab.new")
rex.bind("`>n", "client.tab.next")
rex.bind("`>p", "client.tab.previous")
rex.bind("`>x", "pane.close")

-- Repeatable (bind -r) bindings: ` then ctrl+r enters, enter or escape leaves
rex.mode("repeat", { exclusive = true })
rex.bind("`>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("repeat/shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/shift+l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("repeat/m", "pane.zoom")

-- Shell-command tmux bindings (tmux's run-shell), as Rex popups.
-- These run as floating layers that close when the command exits, like
-- tmux's `display-popup -E`. A backtick-prefixed key is consumed by Rex
-- before tmux (nested inside the block) ever sees it, so these must be
-- Rex actions, not tmux bindings, to fire at all.

local function popup(command, opts)
	opts = opts or {}
	rex.session.new_layer{
		bounds = opts.bounds or { 0.05, 0.05, 0.9, 0.9 },
		focus = true,
		layout = rex.layout.block{
			flavor = "com.superlogical.terminal.shell",
			options = {
				command = command,
				cwd = opts.cwd,
				exit = { on_completion = true },
			},
		},
	}
end

local function foreground_cwd()
	local proc = rex.block.call("com.superlogical.terminal", "process", {})
	return proc and proc.foreground and proc.foreground.cwd or nil
end

-- ~/.tmux.conf:80 `bind-key "f" run-shell "tmux-session-switcher"`
-- sesh >=2.35 detects Rex vs tmux from the calling shell's own context, so
-- the original unmodified script now works under both -- confirmed live
-- (shows Rex sessions correctly, sesh connect/kill both work). The
-- rex-session-switcher reimplementation this replaced is no longer needed.
rex.action{
	name = "session_switcher",
	title = "Switch Session",
	run = function(ctx, args)
		popup({ "tmux-session-switcher" })
	end,
}
rex.bind("`>f", "session_switcher")

-- pane.go_to ("Go to Anything"): native, searches sessions/blocks/tabs/
-- agents in one list. Navigation only, no create-new (confirmed by hand) --
-- session_switcher above still covers that (zoxide dirs + preview + kill),
-- so this is additive, not a replacement. Gated behind the
-- new_quick_switcher experimental setting, enabled separately.
rex.bind("`>a", "pane.go_to")

-- ~/.tmux.conf:81 `bind-key "d" run-shell "TMUX_PANE=#{pane_id} agent-view"`
rex.action{
	name = "agent_view",
	title = "Agent View",
	run = function(ctx, args)
		popup({ "agent-view" })
	end,
}
rex.bind("`>d", "agent_view")

-- ~/.tmux.conf:82 `bind -N "last-session (via sesh)" o run-shell "sesh last || tmux display-message 'No last session'"`
-- sesh's own documented pattern (plain rex.exec + SESH_REX_CLIENT) failed on
-- three separate real keypresses. A floating popup worked but flashed
-- visibly. session.new_block creates a real PTY-backed block that's never
-- placed in any window -- confirmed live (switch history A->B->A, then
-- this exact call) that it still runs and still correctly calls
-- session.select, with no floating popup window ever appearing. Rex still
-- shows its own small "Go to Session" pill on a successful switch regardless
-- of this -- that's generic session-focus feedback from Rex itself (the
-- same pill appears on reconnect too), not something this hidden block
-- controls either way, so there was never a version of this without it.
-- Trade-off: on failure ("no last session"), nothing visible happens either
-- -- a hidden block has no way to show a message without defeating the
-- point of avoiding the popup flash.
rex.action{
	name = "sesh_last",
	title = "Last Session (sesh)",
	run = function(ctx, args)
		rex.session.new_block{
			flavor = "com.superlogical.terminal.shell",
			options = {
				command = { "sesh", "last" },
				exit = { on_completion = true },
			},
		}
	end,
}
rex.bind("`>o", "sesh_last")

-- ~/.tmux.conf:47 `bind W run-shell "worktree"`
rex.action{
	name = "worktree_popup",
	title = "Worktree",
	run = function(ctx, args)
		popup({ "worktree" }, { cwd = foreground_cwd() })
	end,
}
rex.bind("`>shift+w", "worktree_popup")

-- ~/.tmux.conf:41 `bind g if-shell '...rev-parse --is-inside-work-tree...' 'display-popup -E ... "lazygit"' 'display-message "Not a git repository"'`
rex.action{
	name = "lazygit_popup",
	title = "Lazygit",
	run = function(ctx, args)
		local cwd = foreground_cwd()
		local check = rex.exec({ "git", "rev-parse", "--is-inside-work-tree" }, { cwd = cwd })
		if not (check and check.ok) then
			-- error(), not rex.ui.pick{}: a key-triggered action's error is
			-- Rex's own native one-line message surface (see sesh's
			-- `sesh_url` action for the same pattern) -- no modal needed
			-- just to show text.
			error("Not a git repository", 0)
		end
		popup({ "lazygit" }, { cwd = cwd })
	end,
}
rex.bind("`>g", "lazygit_popup")

-- vim-tmux-navigator (ctrl+h/j/k/l): move between vim's own splits when vim
-- or nvim has focus (by not handling the key, letting it pass through to the
-- terminal as normal input), otherwise move between Rex panes directly. No
-- tmux involved any more, so no fallback to a tmux pane move from inside vim.
local function vim_nav(direction)
	return function(ctx, ev)
		local proc = rex.block.call("com.superlogical.terminal", "process", {})
		local name = proc and proc.foreground and proc.foreground.name or ""
		if name == "vim" or name == "nvim" then
			return false
		end
		rex.session.focus_direction{ direction = direction }
		return true
	end
end
rex.bind("ctrl+h", vim_nav("left"))
rex.bind("ctrl+j", vim_nav("down"))
rex.bind("ctrl+k", vim_nav("up"))
rex.bind("ctrl+l", vim_nav("right"))

-- zsh's edit-command-line-popup widget (vicmd 'v'): opens nvim on a tmpfile
-- in a floating pane, blocking until it exits so the widget can read the
-- edited buffer back. Replaces rex-edit-popup's raw `rex api call
-- session.new_layer` + `rex wait` -- same two calls, just made directly in
-- Lua instead of shelling out and parsing JSON by hand.
rex.action{
	name = "edit_command_line",
	title = "Edit Command Line",
	args = { file = "string" },
	run = function(ctx, args)
		local layer, err = rex.session.new_layer{
			bounds = { 0.05, 0.05, 0.9, 0.9 },
			focus = true,
			layout = rex.layout.block{
				flavor = "com.superlogical.terminal.shell",
				options = {
					command = { "nvim", "+normal! G$", args.file },
					exit = { on_completion = true },
				},
			},
		}
		if err ~= nil then
			error(err, 0)
		end
		rex.wait("block_closed", { block_id = layer.block_ids[1] })
	end,
}

-- tmux-pick (prefix+u in ~/.tmux.conf, your own project at ~/Code/tmux-pick):
-- extract/select/act on patterns (URLs, hashes, paths) from a pane. Passes
-- the originating session/block so rex-pick captures the right pane, not
-- this popup's own.
local function tmux_pick_bin()
	local home = os.getenv("HOME")
	local candidates = {
		home .. "/Code/tmux-pick/bin/pattern_select",
		home .. "/.tmux/plugins/tmux-pick/bin/pattern_select",
	}
	for _, path in ipairs(candidates) do
		local check = rex.exec({ "test", "-x", path })
		if check and check.ok then
			return path
		end
	end
	return nil
end

rex.action{
	name = "tmux_pick",
	title = "Pick Pattern",
	run = function(ctx, args)
		local bin = tmux_pick_bin()
		if not bin then
			error("tmux-pick not found", 0)
		end
		-- Precheck (same pattern as sesh's sesh_url action): run the extract
		-- step headlessly before opening anything, so a pane with nothing to
		-- pick shows a real message instead of a popup that flashes and
		-- closes with nothing in it.
		local cap = rex.block.call("com.superlogical.terminal", "format", {})
		local content = cap and cap.content or ""
		local check = rex.exec({ bin, "extract" }, { stdin = content })
		if not (check and check.stdout and check.stdout:match("%S")) then
			error("No patterns found", 0)
		end
		popup({ "rex-pick", ctx.session_id, ctx.block_id })
	end,
}
rex.bind("`>u", "tmux_pick")
