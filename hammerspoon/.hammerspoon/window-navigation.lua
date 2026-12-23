-- Hammerspoon's direction methods, keyed by the names Karabiner uses.
-- (Methods live on window/screen objects, not the module tables.)
local directions = {
	left = {
		windowsToward = function(win, ...)
			return win:windowsToWest(...)
		end,
		screenToward = function(screen)
			return screen:toWest()
		end,
		isToward = function(point, origin)
			return point.x < origin.x - 1
		end,
	},
	right = {
		windowsToward = function(win, ...)
			return win:windowsToEast(...)
		end,
		screenToward = function(screen)
			return screen:toEast()
		end,
		isToward = function(point, origin)
			return point.x > origin.x + 1
		end,
	},
	up = {
		windowsToward = function(win, ...)
			return win:windowsToNorth(...)
		end,
		screenToward = function(screen)
			return screen:toNorth()
		end,
		isToward = function(point, origin)
			return point.y < origin.y - 1
		end,
	},
	down = {
		windowsToward = function(win, ...)
			return win:windowsToSouth(...)
		end,
		screenToward = function(screen)
			return screen:toSouth()
		end,
		isToward = function(point, origin)
			return point.y > origin.y + 1
		end,
	},
}

local function focusAndWarp(w)
	w:focus()
	hs.mouse.absolutePosition(w:frame().center)
end

-- Standard windows, front to back, whose centre lies on `screen`
-- (orderedWindows already returns only visible windows).
local function windowsOn(screen, exclude)
	local bounds = screen:fullFrame()
	local out = {}
	for _, w in ipairs(hs.window.orderedWindows()) do
		if w ~= exclude and w:isStandard() and w:frame().center:inside(bounds) then
			table.insert(out, w)
		end
	end
	return out
end

-- Focus the nearest window in `direction` ("left" | "right" | "up" | "down"):
--   1. Hammerspoon's directional search over uncovered windows (best for tiled layouts)
--   2. otherwise the most recently used window, covered or not, whose centre is on
--      that side (e.g. from a maximised window, h reaches a left-half window behind it)
--   3. otherwise the frontmost window on the adjacent screen in that direction
function focusWindow(direction)
	local d = directions[direction]
	local win = hs.window.focusedWindow()
	if not win then
		local front = windowsOn(hs.screen.mainScreen())[1]
		if front then
			focusAndWarp(front)
		end
		return
	end

	local screen = win:screen()
	local others = windowsOn(screen, win)

	-- The focused window goes first: the search uses its z-position to skip
	-- windows hidden behind it.
	local target = d.windowsToward(win, { win, table.unpack(others) }, true, true)[1]

	if not target then
		local origin = win:frame().center
		for _, w in ipairs(others) do
			if d.isToward(w:frame().center, origin) then
				target = w
				break
			end
		end
	end

	if not target then
		local nextScreen = d.screenToward(screen)
		target = nextScreen and windowsOn(nextScreen)[1]
	end

	if target then
		focusAndWarp(target)
	end
end

-- Focus the frontmost window on the next or previous screen ("next" | "previous")
function focusMonitor(which)
	local win = hs.window.focusedWindow()
	local screen = win and win:screen() or hs.screen.mainScreen()
	local target = which == "next" and screen:next() or screen:previous()
	local front = windowsOn(target)[1]
	if front then
		focusAndWarp(front)
	end
end
