require("hs.ipc")

local function usableWindows(app)
  local wins = {}
  for _, w in ipairs(app:allWindows()) do
    if w:isStandard() and w:isVisible() and not w:isMinimized() then
      table.insert(wins, w)
    end
  end
  -- Stable order so repeated presses cycle predictably
  table.sort(wins, function(a, b) return a:id() < b:id() end)
  return wins
end

-- Running app for a bundle ID. Avoids hs.application.get, which falls back to
-- matching window titles and can return an unrelated app. A name (app not
-- installed at build time) finds nothing here; open() handles it.
local function runningApp(appId)
  return hs.application.applicationsForBundleID(appId)[1]
end

local function indexOf(wins, win)
  local id = win and win:id()
  for i, w in ipairs(wins) do
    if w:id() == id then
      return i
    end
  end
end

-- Focus an app by bundle ID (preferred) or name. When it's already
-- frontmost, cycle through its windows.
function focusApp(appId)
  local app = runningApp(appId)

  if not app then
    hs.application.open(appId)
    return
  end

  local wins = usableWindows(app)
  if #wins == 0 then
    -- Running but no windows here (minimised, other Space, or closed):
    -- open sends a reopen event, which brings back or creates a window.
    hs.application.open(appId)
    return
  end

  local front = hs.application.frontmostApplication()
  local i = indexOf(wins, app:focusedWindow())

  if not (front and front:pid() == app:pid()) then
    -- Coming from another app: its last-used window if it's on this Space
    wins[i or 1]:focus()
  elseif i then
    wins[(i % #wins) + 1]:focus()
  else
    -- Frontmost but focus is on a panel or sheet
    wins[1]:focus()
  end
end

require("window-navigation")

hs.alert.show("Config loaded")
