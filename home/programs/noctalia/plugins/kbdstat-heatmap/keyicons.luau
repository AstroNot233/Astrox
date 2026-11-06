local M = {}

M.calculator = utf8.char(0xf1ec)

local MAP = {
  CAPS = 0xf0632,
  LCTL = 0xf0634, RCTL = 0xf0634,
  LGUI = 0xf0633, RGUI = 0xf0633,
  LALT = 0xf0635, RALT = 0xf0635,
  LSFT = 0xf0636, RSFT = 0xf0636,
  TAB = 0xf0312,
  BKSP = 0xf030d,
  ENTR = 0xf0311,
  SPC = 0xf1050,
  ESC = 0xf12b7,
  MENU = 0xf313,
  DOWN = 0xf0d7,
  LEFT = 0xf0d9,
  RGHT = 0xf0da, RIGHT = 0xf0da,
  UP = 0xf0d8,
  HOME = 0xf4f1,
  END = 0xf4f0,
  PGUP = 0xf4f2,
  PGDN = 0xf4ef,
  NUM = 0xf4f7,
  ["TD(0)"] = 0xf0871,
}

local GLYPHS = {}
for name, codepoint in pairs(MAP) do
  GLYPHS[name] = utf8.char(codepoint)
end

-- text returns the glyph for a label. The numpad keeps its key visible, only the
-- "KP" prefix turns into a calculator so KP7, KP/ and KPEN stay tellable apart.
function M.text(label)
  local glyph = GLYPHS[label]
  if glyph ~= nil then
    return glyph
  end
  if label == "KPEN" then
    return M.calculator .. GLYPHS.ENTR
  end
  local numpad = label:match("^KP(.+)$")
  if numpad ~= nil then
    return M.calculator .. numpad
  end
  return label
end

-- fontSize keeps glyphs optically larger than text: one glyph fills the cap,
-- while "calculator plus sign" needs room for two. Plain text keeps the sizes it
-- had before icons, which is why the two cases are told apart first.
function M.fontSize(label, cell)
  local text = M.text(label)
  if text == label then
    if #label >= 4 then
      return math.floor(cell * 0.22)
    end
    if #label == 3 then
      return math.floor(cell * 0.28)
    end
    return math.floor(cell * 0.34)
  end
  local points = utf8.len(text) or #text
  if points == 1 then
    return math.floor(cell * 0.42)
  end
  return math.floor(cell * 0.26)
end

return M
