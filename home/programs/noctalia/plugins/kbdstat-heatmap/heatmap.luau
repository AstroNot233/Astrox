-- Keyboard usage heatmap. The keys, their labels and their positions all come
-- from `kbdstat export`, so this widget only decides how to colour them.

local KeyIcons = require("./keyicons.luau")

local RANGE_TODAY, RANGE_ALL = "today", "all"

local ICON_REFRESH = utf8.char(0xf0450)
local ICON_TODAY = utf8.char(0xf00ed)
local ICON_TOTAL = utf8.char(0xf00f1)

local range = noctalia.getConfig("range") or RANGE_TODAY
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

-- oklchToHex converts an OKLCH colour to #RRGGBB. The host takes hex or a
-- theme role, so the ramp is computed here instead of shipping colours.
local function oklchToHex(lightness, chroma, hueDegrees)
  local hue = hueDegrees * math.pi / 180
  local a = chroma * math.cos(hue)
  local b = chroma * math.sin(hue)

  local l = lightness + 0.3963377774 * a + 0.2158037573 * b
  local m = lightness - 0.1055613458 * a - 0.0638541728 * b
  local s = lightness - 0.0894841775 * a - 1.2914855480 * b
  l, m, s = l * l * l, m * m * m, s * s * s

  local function encode(value)
    local linear = math.max(0, math.min(1,
      value > 0 and value or 0))
    if linear <= 0.0031308 then
      return 12.92 * linear
    end
    return 1.055 * linear ^ (1 / 2.4) - 0.055
  end

  local channels = {
    encode(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
    encode(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
    encode(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
  }

  local hex = "#"
  for _, channel in ipairs(channels) do
    local byte = math.floor(math.max(0, math.min(1, channel)) * 255 + 0.5)
    hex = hex .. string.format("%02x", byte)
  end
  return hex
end

local function curve(x)
  return 2 * math.log(1 + x) - x
end
local function unify(x)
  return (curve(x) - curve(0)) / (curve(1) - curve(0))
end

-- heatColor maps a press count onto the ramp: hue falls from 240 (cold blue) to
-- 30 (hot red) as the count climbs, with lightness and chroma held constant so
-- only the hue carries the heat. The curve leans on the logarithm for small
-- counts - a handful of presses already read as cool-warm - and on the linear
-- term for large ones, and both ends land exactly on 240 and 30.
local function heatColor(count)
  if count <= 0 then
    return palette("surface_container_high", "#45475a") .. "80"
  end
  local ratio = 0
  if data.peak > 0 then
    ratio = math.min(1, count/ data.peak)
  end
  return oklchToHex(0.7, 0.115, 240 - 240 * unify(ratio))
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

-- mergeColumn finds the column that can be drawn key by key instead of row by
-- row: it has to hold a two-row key, every key in it has to be one unit wide,
-- and nothing may sit to its right. That is what lets KP+ and KPEN stay single
-- keys instead of two cells with a seam.
local function mergeColumn()
  local cut, tall = nil, false
  for _, key in ipairs(data.keys) do
    if (key.h or 1) > 1 then
      tall = true
      if cut == nil or key.x > cut then
        cut = key.x
      end
    end
  end
  if not tall then
    return nil
  end
  for _, key in ipairs(data.keys) do
    if key.x > cut then
      return nil
    end
    if key.x == cut and (key.w or 1) ~= 1 then
      return nil
    end
  end
  return cut
end

local ROW_GAP = 5

local function keyCell(label, count, width, height)
  local inner = {}
  if showLabels and label ~= nil and label ~= "" then
    table.insert(inner, ui.label({
      text = KeyIcons.text(label),
      fontSize = math.max(7, KeyIcons.fontSize(label, cell)),
    }))
  end
  return ui.column({
    width = math.max(4, width),
    height = math.max(4, height),
    fill = heatColor(count or 0),
    radius = 3,
    align = "center",
    justify = "center",
  }, inner)
end

-- buildRows groups keys the way the plate is drawn, top to bottom. Without a
-- merge column every row stays one key tall and a two-row key adds a dimmed
-- continuation cell to the row it covers; with one, that key moves out of the
-- rows and is drawn in its own column.
local function buildRows(cut)
  local rows, order = {}, {}
  local function row(bucket)
    if rows[bucket] == nil then
      rows[bucket] = {}
      table.insert(order, bucket)
    end
    return rows[bucket]
  end

  for _, key in ipairs(data.keys) do
    if cut == nil or key.x ~= cut then
      table.insert(row(math.floor(key.y + 0.5)), { x = key.x, w = key.w, count = key.count, key = key })
    end
  end
  if cut == nil then
    for _, key in ipairs(data.keys) do
      local span = math.floor((key.h or 1) + 0.5)
      local bucket = math.floor(key.y + 0.5)
      for extra = 1, span - 1 do
        table.insert(row(bucket + extra), { x = key.x, w = key.w, count = key.count, carried = true })
      end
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

local function rowNodes(cut)
  local nodes = {}
  for _, line in ipairs(buildRows(cut)) do
    local cells = {}
    local cursor = 0
    for _, slot in ipairs(line) do
      local left = math.floor(slot.x * cell + 0.5)
      if left > cursor then
        table.insert(cells, ui.spacer({ width = left - cursor }))
      end
      local width = math.floor(slot.w * cell + 0.5)
      local label, count = slot.key.label, slot.count or 0
      if slot.carried then
        label, count = nil, 0
      end
      table.insert(cells, keyCell(label, count, width - 2, cell - 2))
      cursor = left + width
    end
    table.insert(nodes, ui.row({ gap = 2, align = "start" }, cells))
  end
  return nodes
end

local function mergeColumnNodes(cut)
  local keys = {}
  for _, key in ipairs(data.keys) do
    if key.x == cut then
      table.insert(keys, key)
    end
  end
  table.sort(keys, function(a, b) return a.y < b.y end)
  local cells = {}
  for _, key in ipairs(keys) do
    local span = math.floor((key.h or 1) + 0.5)
    local width = math.floor((key.w or 1) * cell + 0.5)
    table.insert(cells, keyCell(key.label, key.count, width - 2, span * (cell - 2) + (span - 1) * ROW_GAP))
  end
  return ui.column({ gap = ROW_GAP, align = "start" }, cells)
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
      ui.button({
        text = range == RANGE_ALL and ICON_TOTAL or ICON_TODAY,
        variant = "ghost",
        controlSize = "sm",
        onClick = "toggleRange",
      }),
      ui.button({ text = ICON_REFRESH, variant = "ghost", controlSize = "sm", onClick = "refresh" }),
    }),
  })

  local children = { header }
  if data.error ~= nil then
    table.insert(children, ui.label({ text = data.error, fontSize = 11, color = palette("error", "#f38ba8") }))
  elseif #data.keys == 0 then
    table.insert(children, ui.label({ text = "Nothing recorded yet", fontSize = 11 }))
  end

  local cut = mergeColumn()
  if cut == nil then
    for _, node in ipairs(rowNodes(nil)) do
      table.insert(children, node)
    end
  else
    table.insert(children, ui.row({ gap = 2, align = "start" }, {
      ui.column({ gap = ROW_GAP, align = "start" }, rowNodes(cut)),
      mergeColumnNodes(cut),
    }))
  end

  panel.render(ui.column({
    gap = 5,
    padding = 8,
    radius = 12,
    fill = "surface_container/0.85",
    border = "primary/0.55",
    borderWidth = 2,
  }, children))
end

-- A panel is created once and drawn on demand, so refresh when it opens.
function onOpen()
  refresh()
end

-- sinceForRange asks for today by date, and for everything from a date no press
-- can predate.
local function sinceForRange()
  if range == RANGE_ALL then
    return "2000-01-01"
  end
  local now = os.date("*t")
  return string.format("%04d-%02d-%02d", now.year, now.month, now.day)
end

function toggleRange()
  range = range == RANGE_ALL and RANGE_TODAY or RANGE_ALL
  refresh()
end

function refresh()
  local argv = { "kbdstat", "export", "--since", sinceForRange() }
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
  range = noctalia.getConfig("range") or range
  cell = noctalia.getConfig("cell") or cell
  local labels = noctalia.getConfig("show_labels")
  if labels ~= nil then showLabels = labels end
  refresh()
end

noctalia.setUpdateInterval(30000)
refresh()
