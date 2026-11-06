-- Live keystroke overlay. Keys held together form one chord; a press while
-- another key is down joins that chord, and any release confirms it and starts
-- a new chord from the keys still held. The rules live in chord.luau.

local Chord = require("./chord.luau")
local KeyIcons = require("./keyicons.luau")

-- Labels are rendered one at a time, so a cell size that puts plain text at 28px
-- decides the rest: glyphs come out a little larger than the letters beside them.
local KEY_CELL = 62

local KEEP_MS = 3000
local MAX_BLOCKS = 5

local chord = Chord.new(KEEP_MS, MAX_BLOCKS)
local failed = false

local function nowMs()
  local now = noctalia.nowMs()
  if now == nil then
    return os.time() * 1000
  end
  return now
end

local function render()
  local children = {}
  for index, block in ipairs(chord.blocks) do
    local labels = {}
    if #block.labels == 0 then
      table.insert(labels, ui.label({ text = "...", fontSize = 21, fontWeight = "bold" }))
    end
    for _, label in ipairs(block.labels) do
      table.insert(labels, ui.label({
        text = KeyIcons.text(label),
        fontSize = math.max(8, KeyIcons.fontSize(label, KEY_CELL)),
        fontWeight = "bold",
      }))
    end
    table.insert(children, ui.column({
      key = "b" .. index,
      fill = block.open and "primary/0.35" or "surface_container/0.75",
      radius = 12,
      paddingH = 15,
      paddingV = 8,
      border = block.open and "primary/0.9" or "primary/0.45",
      borderWidth = 2,
      align = "center",
      justify = "center",
    }, {
      ui.row({ gap = 8, align = "center" }, labels),
    }))
  end
  if failed then
    table.insert(children, ui.column({
      fill = "error/0.3",
      radius = 8,
      paddingH = 10,
      paddingV = 6,
    }, {
      ui.label({ text = "kbdstat watch stopped", fontSize = 12 }),
    }))
  end
  layer.render(ui.row({ gap = 12, align = "bottom", padding = 18 }, children))
end

local function onLine(line)
  local ok, event = pcall(noctalia.json.decode, line)
  if not ok or event == nil then
    return
  end
  failed = false
  local label = event.label or event.pos or "?"
  if event.down then
    chord:press(event.pos or label, label, nowMs())
  else
    chord:release(event.pos or label, nowMs())
  end
  render()
end

function update()
  if chord:prune(nowMs()) then
    render()
  end
end

noctalia.setUpdateInterval(250)
layer.render(ui.row({ gap = 12, padding = 18 }, {}))

if noctalia.commandExists("kbdstat") then
  noctalia.runStream("kbdstat watch", onLine, function(result)
    failed = true
    noctalia.log("kbdstat watch ended (" .. tostring(result and result.status or "?") .. ")")
    render()
  end)
else
  failed = true
  noctalia.log("kbdstat is not on PATH, no keystrokes will show")
  render()
end
