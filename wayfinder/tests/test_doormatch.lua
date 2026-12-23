-- Which loaded door stands for a door node: moved, replaced and look-alike doors.
local H = dofile('tests/helper.lua')
local DoorMatch = require('scripts.wayfinder.logic.doormatch')

local node = { x = 0, y = 0, z = 0, ref = 'ex_door', dest = { space = 'balmora, guild', x = 0, y = 0 } }
local function door(id, x, space, extra)
  local d =
    { recordId = id, enabled = true, position = { x = x, y = 0, z = 0 }, space = space, teleport = true }
  for k, v in pairs(extra or {}) do
    d[k] = v
  end
  return d
end
local function leadsTo(d)
  return { teleport = d.teleport, space = d.space, x = d.exitX, y = d.exitX and 0 }
end
local function present(doors, n)
  return DoorMatch.present(doors, n or node, leadsTo)
end

H.eq(present({}), nil, 'nothing loaded: no evidence')
H.eq(present({ door('ex_door', 0, 'balmora, guild') }), true, 'the door itself')
H.eq(present({ door('EX_Door', 1500, 'balmora, guild') }), true, 'the same record moved by a mod')
H.eq(present({ door('ex_door', 2500, 'balmora, guild') }), false, 'too far to be the same door')
H.eq(present({ door('mod_door', 20, 'balmora, guild') }), true, 'a mod replaced the record in place')
H.eq(present({ door('mod_door', 900, 'balmora, guild') }), false, 'another record is not a moved door')
H.eq(present({ door('ex_door', 0, 'balmora, tomb') }), false, 'leads somewhere else')
H.eq(present({ door('mod_door', 20, 'balmora, tomb') }), false, 'a neighbour that leads somewhere else')
H.eq(present({ door('ex_door', 0, 'balmora, guild', { enabled = false }) }), false, 'disabled')
H.eq(present({ door('ex_door', 0, 'balmora, guild', { teleport = false }) }), false, 'an ordinary room door')
H.eq(present({ door('ex_door', 0, nil) }), nil, 'leads to a place the data does not know')
H.eq(
  present({ door('mod_door', 20, 'balmora, tomb'), door('ex_door', 300, 'balmora, guild') }),
  true,
  'the right one among several'
)

-- without a known destination only the same record at the same spot counts, anything else close by is unclear
local blind = { x = 0, y = 0, z = 0, ref = 'ex_door' }
H.eq(present({ door('ex_door', 10, 'x') }, blind), true, 'same record at the spot')
H.eq(present({ door('mod_door', 10, 'x') }, blind), nil, 'replaced record: unclear')
H.eq(present({ door('ex_door', 900, 'x') }, blind), nil, 'moved record: unclear')
H.eq(present({ door('mod_door', 900, 'x') }, blind), false, 'unrelated door')

-- every exterior cell has the same space key: the exit point tells copies of one record apart
local out = { x = 0, y = 0, z = 0, ref = 'in_door', dest = { space = '@ext', x = 0, y = 0 } }
H.eq(present({ door('in_door', 0, '@ext', { exitX = 100 }) }, out), true, 'exit where the data has it')
H.eq(present({ door('in_door', 0, '@ext', { exitX = 9000 }) }, out), nil, 'exit far away: unclear')

-- an object the engine refuses to read is no evidence that the door is gone
local broken = setmetatable({}, {
  __index = function()
    error('invalid object')
  end,
})
H.eq(present({ broken }), nil, 'unreadable door')

H.done('test_doormatch')
