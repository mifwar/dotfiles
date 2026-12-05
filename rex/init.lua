-- Migrated from ~/.tmux.conf (prefix ctrl+a) and Ghostty config.

-- Prefix pass-through (~/.tmux.conf:14)
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })

-- Splits, tabs, reload (~/.tmux.conf:21-30)
rex.bind("ctrl+a>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })
rex.bind("ctrl+a>c", "client.tab.new")
rex.bind("ctrl+a>r", "client.config.reload")

-- Resize (~/.tmux.conf:32-35)
rex.bind("ctrl+a>j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("ctrl+a>k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("ctrl+a>l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("ctrl+a>h", "pane.resize", { amount = 5, direction = "left" })

-- Tabs (~/.tmux.conf:43-47)
rex.bind("ctrl+a>a", "client.tab.next")
rex.bind("ctrl+a>shift+a", "session.switch")
rex.bind("ctrl+alt+left", "client.tab.previous")
rex.bind("ctrl+alt+right", "client.tab.next")

-- Zoom and layout (~/.tmux.conf:49-59 + tmux default prefix Space next-layout)
rex.bind("ctrl+a>m", "pane.zoom")

local layout_order = {
  "even-horizontal",
  "even-vertical",
  "main-horizontal",
  "main-vertical",
  "tiled",
}
local window_layout_idx = {}

rex.action{
  name = "pane_layout",
  title = "Apply Pane Layout",
  args = { layout = "string" },
  run = function(_, args)
    local view, err = rex.session.view{}
    if view == nil then error(err, 0) end
    local win
    for _, w in ipairs(view.windows or {}) do
      if w.window_id == view.active_window_id then win = w end
    end
    if win == nil then return end

    local tiled
    for _, layer in ipairs(win.layers or {}) do
      if layer.kind == "tiled" then tiled = layer; break end
    end
    if tiled == nil then return end

    local panes = {}
    local function walk(node)
      if type(node) ~= "table" then return end
      if node.block_id and node.rect then
        table.insert(panes, { id = node.block_id, x = node.rect[1], y = node.rect[2] })
        return
      end
      if node.split then
        walk(node.split.before)
        walk(node.split.after)
      end
    end
    walk(tiled.layout)

    local n = #panes
    if n < 2 then return end

    local eps = 1e-4
    table.sort(panes, function(a, b)
      if math.abs(a.y - b.y) > eps then return a.y < b.y end
      return a.x < b.x
    end)

    local kind = args.layout
    if kind == "next" then
      if n == 2 then
        -- For 2 panes, toggle horizontal <-> vertical on every press.
        local is_horiz = math.abs(panes[1].y - panes[2].y) <= eps
        kind = is_horiz and "even-vertical" or "even-horizontal"
      else
        local idx = ((window_layout_idx[win.window_id] or 0) % #layout_order) + 1
        window_layout_idx[win.window_id] = idx
        kind = layout_order[idx]
      end
    else
      for i, name in ipairs(layout_order) do
        if name == kind then window_layout_idx[win.window_id] = i; break end
      end
    end

    if win.tiled_zoomed_block_id ~= nil then
      rex.session.zoom_block{ block_id = win.tiled_zoomed_block_id, zoom = false }
    end

    local function move(block_id, anchor_id, direction, ratio)
      local _, merr = rex.session.move_block{
        block_id = block_id,
        anchor_block_id = anchor_id,
        direction = direction,
        side = "after",
        ratio = ratio,
      }
      if merr ~= nil then error(merr, 0) end
    end

    if kind == "even-horizontal" or kind == "even-vertical" then
      local dir = (kind == "even-horizontal") and "horizontal" or "vertical"
      for k = 2, n do
        move(panes[k].id, panes[k - 1].id, dir, 1 / (n - k + 2))
      end
    elseif kind == "main-vertical" or kind == "main-horizontal" then
      local main_dir = (kind == "main-vertical") and "horizontal" or "vertical"
      local stack_dir = (kind == "main-vertical") and "vertical" or "horizontal"
      move(panes[2].id, panes[1].id, main_dir, 0.5)
      for k = 3, n do
        move(panes[k].id, panes[k - 1].id, stack_dir, 1 / (n - k + 2))
      end
    elseif kind == "tiled" then
      local cols = math.ceil(math.sqrt(n))
      local rows = {}
      local idx = 1
      while idx <= n do
        local row = {}
        for _ = 1, cols do
          if idx <= n then
            table.insert(row, panes[idx])
            idx = idx + 1
          end
        end
        table.insert(rows, row)
      end
      local R = #rows
      for r = 2, R do
        move(rows[r][1].id, rows[r - 1][1].id, "vertical", 1 / (R - r + 2))
      end
      for r = 1, R do
        local C = #rows[r]
        for c = 2, C do
          move(rows[r][c].id, rows[r][c - 1].id, "horizontal", 1 / (C - c + 2))
        end
      end
    end
  end,
}

rex.bind("ctrl+a>space", "pane_layout", { layout = "next" })
rex.bind("ctrl+a>b", "pane_layout", { layout = "tiled" })
rex.bind("ctrl+a>shift+h", "pane_layout", { layout = "even-horizontal" })
rex.bind("ctrl+a>shift+v", "pane_layout", { layout = "even-vertical" })
rex.bind("ctrl+a>=", "pane_layout", { layout = "main-vertical" })

-- Break pane / pick (~/.tmux.conf:71-72)
rex.bind("ctrl+a>shift+m", "pane.move_to_new_tab")
rex.bind("ctrl+a>shift+r", "pane.move_to_tab")

-- Repeat mode for tmux `bind -r` bindings
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+a>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("repeat/h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("repeat/m", "pane.zoom")
rex.bind("repeat/space", "pane_layout", { layout = "next" })
rex.bind("repeat/b", "pane_layout", { layout = "tiled" })
rex.bind("repeat/shift+h", "pane_layout", { layout = "even-horizontal" })
rex.bind("repeat/shift+v", "pane_layout", { layout = "even-vertical" })
rex.bind("repeat/=", "pane_layout", { layout = "main-vertical" })

-- Tmux defaults and the rest of ~/.tmux.conf
-- x closes at once, without the app's confirmation (the running program ends)
rex.action{
  name = "pane_close_now",
  title = "Close Pane (no confirmation)",
  run = function(ctx)
    local _, err = rex.call("block.close", {
      session_id = ctx.session_id, block_id = ctx.block_id, undoable = true,
    })
    if err ~= nil then error(err, 0) end
  end,
}
rex.bind("ctrl+a>x", "pane_close_now")
rex.bind("ctrl+a>u", "session.undo_close")
rex.bind("ctrl+a>shift+7", "client.tab.close")          -- &
rex.bind("ctrl+a>,", "client.tab.rename")
rex.bind("ctrl+a>shift+4", "session.rename")            -- $
rex.bind("ctrl+a>s", "session.switch")
rex.bind("ctrl+a>n", "pane.rename")
rex.bind("ctrl+a>p", "client.navigate.back")            -- last window
rex.bind("ctrl+a>;", "client.navigate.back")            -- last pane
rex.bind("ctrl+a>o", "pane.focus_next")
-- tmux display-panes: numbered list of this tab's panes; type the number, Return.
-- Numbered top to bottom, then left to right. Stays zoomed if already zoomed.
rex.action{
  name = "pane_number",
  title = "Go to Pane Number",
  args = { pane = "integer?" },
  run = function(ctx, args)
    local view, err = rex.session.view{}
    if view == nil then error(err, 0) end
    local win
    for _, w in ipairs(view.windows or {}) do
      if w.window_id == view.active_window_id then win = w end
    end
    if win == nil then return end

    local panes = {}
    for _, layer in ipairs(win.layers or {}) do
      local labels = {}
      for _, b in ipairs(layer.blocks or {}) do labels[b.block_id] = b.label end
      local function walk(node)
        if type(node) ~= "table" then return end
        if node.block_id and node.rect then
          table.insert(panes, { id = node.block_id, label = labels[node.block_id],
            x = layer.bounds[1] + node.rect[1], y = layer.bounds[2] + node.rect[2] })
          return
        end
        for _, child in pairs(node) do walk(child) end
      end
      walk(layer.layout)
    end
    table.sort(panes, function(a, b)
      if a.y ~= b.y then return a.y < b.y end
      return a.x < b.x
    end)

    local id = args.pane and panes[args.pane] and panes[args.pane].id
    if args.pane == nil then
      local items = {}
      for i, p in ipairs(panes) do
        local info = rex.call("com.superlogical.terminal.process",
          { session_id = view.session_id, block_id = p.id, args = {} })
        local fg = info and info.foreground or {}
        items[i] = { id = p.id, icon = "terminal",
          title = i .. "  " .. (p.label or "pane") .. " · " .. (fg.name or "?"),
          subtitle = fg.cwd }
      end
      id = rex.ui.pick{ title = "Pane number", items = items }
      if id == nil then return end
      -- ponytail: the closing palette puts focus back on the old pane, so wait
      -- it out. Raise the delay if the jump still bounces. (rex.sleep is script-only.)
      rex.exec{ "sleep", "0.3" }
    end
    if id == nil then error("no pane " .. args.pane, 0) end

    local zoomed = win.tiled_zoomed_block_id ~= nil
    local _, ferr = rex.session.focus_block{ block_id = id }
    if ferr ~= nil then error(ferr, 0) end
    if zoomed then rex.session.zoom_block{ block_id = id, zoom = true } end
    return { block_id = id }
  end,
}
rex.bind("ctrl+a>q", "pane_number")
rex.bind("ctrl+a>y", "pane.copy_id")                    -- address to hand to an agent
rex.bind("ctrl+a>[", "pane.copy_mode.enter")            -- v, y, ctrl+v work by default
rex.bind("ctrl+a>]", "pane.paste")
for i = 1, 9 do
  rex.bind("ctrl+a>" .. i, "client.tab.goto", { index = i })
end
for _, dir in ipairs({ "left", "right", "up", "down" }) do
  rex.bind("ctrl+a>" .. dir, "pane.focus", { direction = dir })
end

-- Reorder tabs (< >) and swap panes (Tab, Shift+Tab, J, K)
rex.bind("ctrl+a>shift+,", "client.tab.move.backward")
rex.bind("ctrl+a>shift+.", "client.tab.move.forward")

-- Swap with the neighboring pane in `direction`, wrapping around window edges
-- to match tmux `swap-pane -s '{right-of}'` / '{left-of}' / '{down-of}' / '{up-of}'.
rex.action{
  name = "pane_swap",
  title = "Swap Pane (wrap)",
  args = { direction = "string" },
  run = function(ctx, args)
    local dir = args.direction
    local view, err = rex.session.view{}
    if view == nil then error(err, 0) end
    local win
    for _, w in ipairs(view.windows or {}) do
      if w.window_id == view.active_window_id then win = w end
    end
    if win == nil then return end

    local cur_id = win.focused_block_id or ctx.block_id
    if cur_id == nil then return end

    -- Collect panes from the layer containing the focused pane (deterministic order).
    local panes, cur
    for _, layer in ipairs(win.layers or {}) do
      local list, found = {}, nil
      local function walk(node)
        if type(node) ~= "table" then return end
        if node.block_id and node.rect then
          local r = node.rect
          local p = {
            id = node.block_id,
            x1 = r[1], y1 = r[2],
            x2 = r[1] + r[3], y2 = r[2] + r[4],
            cx = r[1] + r[3] / 2, cy = r[2] + r[4] / 2,
          }
          table.insert(list, p)
          if p.id == cur_id then found = p end
          return
        end
        if node.split then
          walk(node.split.before)
          walk(node.split.after)
        end
      end
      walk(layer.layout)
      if found ~= nil then
        panes, cur = list, found
        break
      end
    end
    if cur == nil or #panes < 2 then return end

    local eps = 1e-4
    local horiz = (dir == "left" or dir == "right")
    local overlapping = {}
    for _, p in ipairs(panes) do
      if p.id ~= cur.id then
        local overlap = horiz
          and (math.min(cur.y2, p.y2) - math.max(cur.y1, p.y1))
          or  (math.min(cur.x2, p.x2) - math.max(cur.x1, p.x1))
        if overlap > eps then table.insert(overlapping, p) end
      end
    end
    if #overlapping == 0 then return end

    local function pick(list, score)
      local best, best_a, best_b, best_c
      for _, p in ipairs(list) do
        local a, b, c = score(p)
        if a ~= nil then
          local better = best == nil
            or a < best_a - eps
            or (math.abs(a - best_a) <= eps and (
              b < best_b - eps
              or (math.abs(b - best_b) <= eps and c < best_c)
            ))
          if better then
            best, best_a, best_b, best_c = p, a, b, c
          end
        end
      end
      return best
    end

    local target
    if dir == "right" then
      target = pick(overlapping, function(p)
        if p.x1 >= cur.x2 - eps then return p.x1 - cur.x2, math.abs(p.cy - cur.cy), p.y1 end
      end) or pick(overlapping, function(p)
        return p.x1, math.abs(p.cy - cur.cy), p.y1
      end)
    elseif dir == "left" then
      target = pick(overlapping, function(p)
        if p.x2 <= cur.x1 + eps then return cur.x1 - p.x2, math.abs(p.cy - cur.cy), p.y1 end
      end) or pick(overlapping, function(p)
        return -p.x2, math.abs(p.cy - cur.cy), p.y1
      end)
    elseif dir == "down" then
      target = pick(overlapping, function(p)
        if p.y1 >= cur.y2 - eps then return p.y1 - cur.y2, math.abs(p.cx - cur.cx), p.x1 end
      end) or pick(overlapping, function(p)
        return p.y1, math.abs(p.cx - cur.cx), p.x1
      end)
    elseif dir == "up" then
      target = pick(overlapping, function(p)
        if p.y2 <= cur.y1 + eps then return cur.y1 - p.y2, math.abs(p.cx - cur.cx), p.x1 end
      end) or pick(overlapping, function(p)
        return -p.y2, math.abs(p.cx - cur.cx), p.x1
      end)
    end

    if target == nil then return end
    -- Unzoom first (matches tmux `swap-pane` without `-Z` so the swap is visible).
    if win.tiled_zoomed_block_id ~= nil then
      rex.session.zoom_block{ block_id = win.tiled_zoomed_block_id, zoom = false }
    end
    local _, serr = rex.session.swap_blocks{ block_id = cur.id, other_block_id = target.id }
    if serr ~= nil then error(serr, 0) end
  end,
}
rex.bind("ctrl+a>tab", "pane_swap", { direction = "right" })
rex.bind("ctrl+a>shift+tab", "pane_swap", { direction = "left" })
rex.bind("ctrl+a>shift+j", "pane_swap", { direction = "down" })
rex.bind("ctrl+a>shift+k", "pane_swap", { direction = "up" })
rex.bind("repeat/tab", "pane_swap", { direction = "right" })
rex.bind("repeat/shift+tab", "pane_swap", { direction = "left" })
rex.bind("repeat/shift+j", "pane_swap", { direction = "down" })
rex.bind("repeat/shift+k", "pane_swap", { direction = "up" })

-- N / P: cycle panes, staying zoomed if already zoomed
local function cycle(name, title, method)
  rex.action{
    name = name,
    title = title,
    run = function()
      local view, err = rex.session.view{}
      if view == nil then error(err, 0) end
      local zoomed = false
      for _, w in ipairs(view.windows or {}) do
        if w.window_id == view.active_window_id then
          zoomed = w.tiled_zoomed_block_id ~= nil
        end
      end
      local _, ferr = rex.session[method]{}
      if ferr ~= nil then error(ferr, 0) end
      if zoomed then rex.session.zoom_block{ zoom = true } end
    end,
  }
end
cycle("pane_next_zoomed", "Next Pane (keep zoom)", "focus_next_pane")
cycle("pane_previous_zoomed", "Previous Pane (keep zoom)", "focus_previous_pane")
rex.bind("ctrl+a>shift+n", "pane_next_zoomed")
rex.bind("ctrl+a>shift+p", "pane_previous_zoomed")

-- vim-tmux-navigator: ctrl+h/j/k/l moves between panes, but goes to the
-- program itself when it handles these keys.
local passthrough = { nvim = true, vim = true, fzf = true, tmux = true, ssh = true }
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, function()
    local p = rex.block.call("com.superlogical.terminal", "process", {})
    local fg = p and p.foreground
    if fg == nil or passthrough[fg.name] then return false end
    local _, err = rex.session.focus_direction{ direction = dir, wrap = false }
    return err == nil
  end)
end

-- Newer in the dotfiles tmux.conf: prefix S, slowhy report in a popup
rex.action{
  name = "slowhy_popup",
  title = "What is slowing the Mac down",
  run = function(ctx)
    local _, err = rex.call("session.new_layer", {
      session_id = ctx.session_id, bounds = { 0.05, 0.15, 0.9, 0.7 }, focus = true,
      layout = { block = {
        flavor = "com.superlogical.terminal.shell",
        label = "slowhy",
        options = { command = { "bash", "-c",
          '"$HOME/.local/bin/slowhy" --stop; read -rsn1 -p "Press any key to close"' } },
      } },
    })
    if err ~= nil then error(err, 0) end
  end,
}
rex.bind("ctrl+a>shift+s", "slowhy_popup")

-- Local to this machine (earlier tmux/Herdr migration), not in the shared config
rex.bind("ctrl+a>shift+x", "client.tab.close")
rex.mode("resize", { exclusive = true })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
for _, dir in ipairs({ "left", "right", "up", "down" }) do
  rex.bind("resize/" .. dir, "pane.resize", { direction = dir })
end
