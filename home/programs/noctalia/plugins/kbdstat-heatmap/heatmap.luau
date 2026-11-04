-- Keyboard usage heatmap. The keys, their labels and their positions all come
-- from `kbdstat export`, so this widget only decides how to colour them.

local window = noctalia.getConfig("window") or "7d"
local cell = noctalia.getConfig("cell") or 26
local showLabels = noctalia.getConfig("show_labels")
if showLabels == nil then showLabels = true end

local data = { keys = {}, peak = 0, total = 0, error = nil }

local function palette(role, fallback)
  local value = noctalia.getColor(role)
  if value == nil then
    return fallback
  end
  return value
end

-- cellBackground turns a press count into a translucent accent colour.
local function cellBackground(count)
  local accent = palette("primary", "#89b4fa")
  if count <= 0 then
    return palette("surface_container_high", "#45475a") .. "80"
  end
  local ratio = 0
  if data.peak > 0 then
    ratio = count / data.peak
  end
  local alpha = math.floor((0.2 + 0.8 * ratio) * 255)
  return string.format("%s%02x", accent, alpha)
end

-- dim halves a colour'"'"'s alpha: a continuation cell reads as the same key without
-- pretending to be a second one.
local function dim(color)
  local hex, alpha = string.match(color, "^(#%x%x%x%x%x%x)(%x%x)$")
  if hex == nil then
    return color
  end
  return string.format("%s%02x", hex, math.floor(tonumber(alpha, 16) / 2))
end

-- buildRows groups keys the way the plate is drawn, top to bottom. Every row
-- stays one key tall: a two-row key adds a dimmed continuation cell to the row
-- it covers instead of stretching its own row, which would push the rows below
-- it out of line.
-- withGeometry places keys by plate coordinates; without them a matrix grid is
-- good enough, which keeps the widget working on older kbdstat builds.
local function withGeometry(keys)
  for _, key in ipairs(keys) do
    if key.x ~= nil then
      return true
    end
  end
  return false
end

local function gridKeys(keys)
  local placed = {}
  for _, key in ipairs(keys) do
    local row, col = string.match(key.pos or "", "^r(%d+)c(%d+)$")
    if row ~= nil then
      table.insert(placed, {
        label = key.label,
        count = key.count,
        x = tonumber(col),
        y = tonumber(row),
        w = 1,
        h = 1,
      })
    end
  end
  return placed
end

local function buildRows()
  local rows, order = {}, {}
  local function row(bucket)
    if rows[bucket] == nil then
      rows[bucket] = {}
      table.insert(order, bucket)
    end
    return rows[bucket]
  end

  for _, key in ipairs(data.keys) do
    table.insert(row(math.floor(key.y + 0.5)), { x = key.x, w = key.w, count = key.count, key = key })
  end
  for _, key in ipairs(data.keys) do
    local span = math.floor((key.h or 1) + 0.5)
    local bucket = math.floor(key.y + 0.5)
    for extra = 1, span - 1 do
      table.insert(row(bucket + extra), { x = key.x, w = key.w, count = key.count, carried = true })
    end
  end

  table.sort(order)
  local result = {}
  for _, bucket in ipairs(order) do
    local line = rows[bucket]
    table.sort(line, function(a, b) return a.x < b.x end)
    table.insert(result, line)
  end
  return result
end

local function render()
  local header = ui.row({ gap = 10, align = "center", justify = "space_between" }, {
    ui.label({ text = "Keyboard", fontSize = 13, fontWeight = "bold" }),
    ui.row({ gap = 8, align = "center" }, {
      ui.label({
        text = string.format("%d presses", data.total),
        fontSize = 11,
        color = palette("on_surface_variant", "#bac2de"),
      }),
      ui.button({ text = "Refresh", variant = "ghost", controlSize = "sm", onClick = "refresh" }),
    }),
  })

  local children = { header }
  if data.error ~= nil then
    table.insert(children, ui.label({ text = data.error, fontSize = 11, color = palette("error", "#f38ba8") }))
  elseif #data.keys == 0 then
    table.insert(children, ui.label({ text = "Nothing recorded yet", fontSize = 11 }))
  end

  for _, line in ipairs(buildRows()) do
    local cells = {}
    local cursor = 0
    for _, slot in ipairs(line) do
      local left = math.floor(slot.x * cell + 0.5)
      if left > cursor then
        table.insert(cells, ui.spacer({ width = left - cursor }))
      end
      local width = math.floor(slot.w * cell + 0.5)
      local inner = {}
      if not slot.carried and showLabels then
        local text = slot.key.label or ""
        if text ~= "" then
          -- Longer labels shrink instead of being cut: KP7 and KPEN must stay apart.
          local size = math.floor(cell * 0.34)
          if #text >= 4 then
            size = math.floor(cell * 0.22)
          elseif #text == 3 then
            size = math.floor(cell * 0.28)
          end
          table.insert(inner, ui.label({ text = text, fontSize = math.max(7, size) }))
        end
      end
      local fill = cellBackground(slot.count or 0)
      if slot.carried then
        fill = dim(fill)
      end
      table.insert(cells, ui.column({
        width = math.max(4, width - 2),
        height = math.max(4, cell - 2),
        fill = fill,
        radius = 3,
        align = "center",
        justify = "center",
      }, inner))
      cursor = left + width
    end
    table.insert(children, ui.row({ gap = 2, align = "start" }, cells))
  end

  desktopWidget.render(ui.column({
    gap = 5,
    padding = 12,
    radius = 12,
    fill = "surface_container/0.85",
    border = "primary/0.55",
    borderWidth = 2,
  }, children))
end

function refresh()
  local argv = { "kbdstat", "export" }
  if window ~= "all" then
    table.insert(argv, "--since")
    table.insert(argv, window)
  else
    table.insert(argv, "--since")
    table.insert(argv, "2000-01-01")
  end
  noctalia.runAsync(argv, function(result)
    if result == nil or result.exitCode ~= 0 then
      data.error = "kbdstat failed: " .. tostring(result and result.stderr or "no result")
      render()
      return
    end
    local ok, decoded = pcall(noctalia.json.decode, result.stdout)
    if not ok or decoded == nil then
      data.error = "could not parse kbdstat output"
      render()
      return
    end
    data.keys = decoded.keys or {}
    data.total = decoded.total or 0
    if not withGeometry(data.keys) then
      data.keys = gridKeys(data.keys)
    end
    data.peak = decoded.peak or 0
    if data.peak <= 0 then
      for _, key in ipairs(data.keys) do
        if (key.count or 0) > data.peak then
          data.peak = key.count
        end
      end
    end
    data.error = nil
    render()
  end)
end

function onConfigChanged()
  window = noctalia.getConfig("window") or window
  cell = noctalia.getConfig("cell") or cell
  local labels = noctalia.getConfig("show_labels")
  if labels ~= nil then showLabels = labels end
  refresh()
end

noctalia.setUpdateInterval(30000)
refresh()
