-- Route step names: the name the journal uses, never a record id.
local H = dofile('tests/helper.lua')
local RouteText = require('scripts.wayfinder.logic.routetext')

local function tr(key, args)
  local v = args and (args.name or args.key or args.item)
  return key .. (v and (':' .. v) or '')
end
local function lines(names, id)
  return RouteText.describe(
    { steps = { { kind = 'walk', target = true, id = id } } },
    { names = names, tr = tr }
  )
end

-- a names accessor like player.lua's (data:name behind a metatable)
local names = setmetatable({}, {
  __index = function(_, id)
    if id == 'tharsten heart-fang' then
      return 'Tharsten Cuor-di-Zanna'
    end
  end,
})
H.eq(
  lines(names, 'tharsten heart-fang')[1],
  'rt_target:Tharsten Cuor-di-Zanna',
  'named target: the game name'
)
H.eq(
  lines(names, 'act_bm_pipe_05')[1],
  'rt_target_default',
  'unnamed marker: generic line, not the record id'
)
H.eq(lines(nil, 'act_bm_pipe_05')[1], 'rt_target_default', 'no names table: generic line')

-- lock keys and required items: the name when one is known, never the record id
local function describe(step, names2)
  return RouteText.describe({ steps = { step } }, { names = names2, tr = tr })[1]
end
local keyNames = { key_x = 'Silver Key' }
local door = { kind = 'door', label = 'Vault', lock = { level = 50, key = 'key_x' } }
H.ok(
  describe(door, keyNames):find('rt_key', 1, true),
  'door lock: the key line is shown when the key has a name'
)
local noKey = describe(door, {})
H.ok(not noKey:find('key_x', 1, true), 'door lock: no record id as the key: ' .. noKey)
H.ok(noKey:find('rt_locked', 1, true), 'door lock: the lock level stays')
local tele = { kind = 'teleport', label = 'Mages Guild', requires = 'misc_x' }
H.ok(
  describe(tele, { misc_x = 'Red Token' }):find('rt_needs', 1, true),
  'teleport: the requirement is shown when named'
)
H.ok(not describe(tele, {}):find('misc_x', 1, true), 'teleport: no record id as the requirement')

-- a door behind a slab: the lever comes first, with its name or not at all
local told = {}
local function trAll(key, args)
  told[key] = args or {}
  return key
end
local shut = { kind = 'door', label = 'Vault', lever = { id = 'crank_x', pos = { 1, 2, 3 } } }
local function first(leverNames)
  told = {}
  return RouteText.describe({ steps = { shut } }, { names = leverNames, tr = trAll })[1]
end
H.eq(first({ crank_x = 'Dwarven Crank' }), 'rt_lever', 'lever: the step starts with it')
H.eq(told.rt_lever.item, 'Dwarven Crank', 'lever: by its name')
H.eq(told.rt_lever.door, 'rt_door_enter', 'lever: then the door')
H.eq(first({}), 'rt_door_enter', 'lever without a name: the door alone, no record id')

H.done('test_routetext_names')
