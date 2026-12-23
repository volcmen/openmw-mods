-- Smoke test against the generated data (skipped when data/ is absent).
local H = dofile('tests/helper.lua')
local Data = require('scripts.wayfinder.logic.data')
local State = require('scripts.wayfinder.logic.state')
local Resolver = require('scripts.wayfinder.logic.resolver')
local Nav = require('scripts.wayfinder.logic.nav')
local data = Data.new({ prefix = H.dataPrefix })
if not data:load('quests_index') then
  print('test_realdata: no generated data, skipped')
  return
end
local t0 = os.clock()
local world = data:world()
local nav = Nav.new({ world = world })
print(
  string.format(
    'groups=%d world=%s router=%s load=%.2fs',
    data:groupCount(),
    tostring(world ~= nil),
    nav.real and 'real' or 'fallback',
    os.clock() - t0
  )
)
local st = State.new({ data = data })
local res = Resolver.new(data)
local id = 'ms_fargothring'
st:resync({ [id] = { stage = 10, started = true, finished = false } })
local g = st:group(id)
H.ok(g, 'group exists')
local list = res:resolve(g, {
  space = '@ext',
  from = { space = '@ext', x = 0, y = 0, z = 0 },
  stageOf = function(i)
    return st:stageOf(i)
  end,
  count = function()
    return 0
  end,
})
print('objectives:', #list)
for i, o in ipairs(list) do
  print(i, o.action, o.hint, #o.targets, o.targets[1] and o.targets[1].space)
end
-- run the resolver over EVERY quest at every defined stage: must never error
local n, errors = 0, 0
for gid, info in pairs(data:index().groups) do
  for _, qid in ipairs(info.ids) do
    local q = data:quest(qid)
    if q then
      for stage in pairs(q.stages or {}) do
        local s2 = State.new({ data = data })
        s2:resync({ [qid] = { stage = stage, started = true, finished = false } })
        local ok, err = pcall(res.resolve, res, s2:group(gid) or s2:group(qid), {
          space = '@ext',
          stageOf = function(i)
            return s2:stageOf(i)
          end,
          count = function()
            return 0
          end,
        })
        n = n + 1
        if not ok then
          errors = errors + 1
          if errors < 5 then
            print('ERR', qid, stage, err)
          end
        end
      end
    end
  end
end
print(string.format('resolved %d quest stages, %d errors, %.2fs', n, errors, os.clock() - t0))
H.eq(errors, 0, 'no resolver errors on real data')

-- doors that a crank uncovers: Arkngthand and Akulakhan's Chamber (two leaves each), Dagoth Ur, the shrine in Shishi
local space = dofile('tests/fixtures/locale_names_' .. H.locale .. '.lua').space
local levers = 0
for node, lever in pairs(world.node_lever) do
  local what = 'lever ' .. lever.id
  levers = levers + 1
  H.eq(world.node_kind[node], 'door', what .. ': belongs to a door')
  H.ok(data:name(lever.id), what .. ': has a name')
  local dx, dy = lever.pos[1] - world.node_x[node], lever.pos[2] - world.node_y[node]
  H.ok(math.sqrt(dx * dx + dy * dy) < 2000, what .. ': within sight of its door')
end
H.ok(levers >= 6, 'doors with a lever: ' .. levers)
for name, crank in pairs({
  ['arkngthand, hall of centrifuge'] = 'in_dwrv_crank_arkn',
  ['dagoth ur, outer facility'] = 'ex_dwrv_crank_dagoth',
}) do
  local target = { space = space[name], x = 0, y = 0, z = 0 }
  local route = nav.router:route({ space = '@ext', x = 0, y = 0, z = 0 }, { target }, {})
  local found
  for _, step in ipairs(route and route.steps or {}) do
    found = found or (step.to_space == target.space and step.lever and step.lever.id)
  end
  H.eq(found, crank, name .. ': the way in goes by its crank')
end
H.done('test_realdata')
