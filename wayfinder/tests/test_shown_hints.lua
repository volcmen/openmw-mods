-- What the player reads: no step or start of any quest shows a record id, a script name or a placeholder of the
-- generator, in every edition. A hint "Go to active_bm_smugglers" was the most common report after a wrong marker.
local H = dofile('tests/helper.lua')
local Data = require('scripts.wayfinder.logic.data')
local I18n = require('scripts.wayfinder.logic.i18n')
local Resolver = require('scripts.wayfinder.logic.resolver')
local State = require('scripts.wayfinder.logic.state')
local data = Data.new({ prefix = H.dataPrefix })
if not data:load('quests_index') then
  print('test_shown_hints: no generated data, skipped')
  return
end
I18n.configure(H.locale, H.locale)
local resolver = Resolver.new(data)

local function raw(hint)
  return hint:find('%w_%w')
    or hint:find('unknown trigger')
    or hint:find('No target for this step')
    or hint == ''
end

local function hintsAt(gid, id, stage)
  local state = State.new({ data = data })
  state:resync({ [id] = { stage = stage, started = true } })
  local group = state:group(gid)
  if not group or group.finished then
    return {}
  end
  return resolver:resolve(group, {
    space = '@ext',
    from = { space = '@ext', x = 0, y = 0, z = 0 },
    stageOf = function(quest)
      return state:stageOf(quest)
    end,
    count = function()
      return 0
    end,
    dead = function()
      return 0
    end,
  })
end

local bad, seen, steps = {}, {}, 0
-- without any hint the window names the target instead
local function check(hint, where)
  steps = steps + 1
  if hint and raw(hint) and not seen[hint] then
    seen[hint] = true
    bad[#bad + 1] = where .. ': ' .. hint
  end
end
for gid, group in pairs(data:index().groups) do
  for _, id in ipairs(group.ids) do
    local quest = data:quest(id)
    for stage in pairs(quest and quest.stages or {}) do
      for _, step in ipairs(hintsAt(gid, id, stage)) do
        check(step.hint, id .. ' ' .. stage)
      end
    end
  end
end
for gid, start in pairs(data:starts()) do
  check(start.hint, 'start of ' .. gid)
end
table.sort(bad)
H.ok(steps > 4000, 'the steps of the game are read: ' .. steps)
H.eq(#bad, 0, 'hints with a record id or a placeholder: ' .. table.concat(bad, '; '))

H.done('test_shown_hints')
