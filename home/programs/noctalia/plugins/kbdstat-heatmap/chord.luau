-- chord.luau holds the grouping rules: keys pressed while others are held join
-- the same chord, and any release closes that chord and starts a new one from
-- whatever is still held.

local Chord = {}
Chord.__index = Chord

function Chord.new(keepMs, maxBlocks, releaseGraceMs)
  return setmetatable({
    keepMs = keepMs or 5000,
    maxBlocks = maxBlocks or 5,
    -- Nobody lifts several keys on the same millisecond, so releases this close
    -- together are one release: the states in between are not worth recording.
    releaseGraceMs = releaseGraceMs or 500,
    held = {},
    order = {},
    blocks = {},
    lastReleaseAt = nil,
    lastPressAt = nil,
  }, Chord)
end

local function add(labels, label)
  for _, existing in ipairs(labels) do
    if existing == label then
      return
    end
  end
  table.insert(labels, label)
end

function Chord:openBlock(now)
  local block = self.blocks[#self.blocks]
  if block ~= nil and block.open then
    return block
  end
  local fresh = { labels = {}, open = true, ts = now }
  table.insert(self.blocks, fresh)
  return fresh
end

function Chord:press(pos, label, now)
  if self.held[pos] == nil then
    self.held[pos] = label
    table.insert(self.order, pos)
  end
  self.lastPressAt = now
  add(self:openBlock(now).labels, label)
end

function Chord:release(pos, now)
  if self.held[pos] ~= nil then
    self.held[pos] = nil
    for index, held in ipairs(self.order) do
      if held == pos then
        table.remove(self.order, index)
        break
      end
    end
  end

  -- A release right after another one belongs to the same release, unless a key
  -- went down in between: then the earlier block was already a real chord.
  local coalesce = self.lastReleaseAt ~= nil
    and (now - self.lastReleaseAt) <= self.releaseGraceMs
    and (self.lastPressAt == nil or self.lastPressAt < self.lastReleaseAt)

  local block = self.blocks[#self.blocks]
  if block ~= nil and block.open then
    if coalesce then
      table.remove(self.blocks)
    else
      block.open = false
      block.ts = now
      if #block.labels == 0 then
        table.remove(self.blocks)
      end
    end
  end

  if #self.order > 0 then
    local nextBlock = self:openBlock(now)
    for _, held in ipairs(self.order) do
      add(nextBlock.labels, self.held[held])
    end
  end
  self.lastReleaseAt = now
end

-- prune drops confirmed chords that outlived keepMs and keeps the newest blocks.
function Chord:prune(now)
  local changed = false
  local kept = {}
  for _, block in ipairs(self.blocks) do
    if block.open or block.ts > now - self.keepMs then
      table.insert(kept, block)
    else
      changed = true
    end
  end
  while #kept > self.maxBlocks do
    table.remove(kept, 1)
    changed = true
  end
  self.blocks = kept
  return changed
end

return Chord
