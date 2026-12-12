-- Budget the two HUD lines independently of the compass scale. Never cut a
-- distance or a route warning off the end of a long place name.
local Measure = require('scripts.wayfinder.logic.measure')
local M = {}

local function fits(text, width, size)
  return Measure.lines(text, width, size) <= 2
end

function M.fit(place, hint, suffix, width, size)
  hint = hint:gsub("%s+", " ")
  place = place:gsub("%s+", " ")
  local prefix = ''
  if place ~= '' then
    prefix = Measure.truncate(place, width * 0.65, size) .. (hint ~= '' and ': ' or '')
  end
  local line = prefix .. hint .. suffix
  if fits(line, width, size) then return line end

  local words, best = {}, prefix
  for word in hint:gmatch('%S+') do
    words[#words + 1] = word
    local part = prefix .. table.concat(words, ' ') .. '...'
    if not fits(part .. suffix, width, size) then break end
    best = part
  end
  if best == prefix then
    -- One very long word, or a prefix that leaves no room for the action.
    best = Measure.truncate(hint ~= '' and hint or place, width, size)
  end
  return best .. suffix
end

return M
