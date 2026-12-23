-- Which steps are shown: conditions the game checks before it answers, and what is over once somebody is dead.
-- Each case is one that players reported or that tests/test_playthrough.lua found, on data of its own.
local H = dofile('tests/helper.lua')
local Categories = require('scripts.wayfinder.logic.categories')
local Gate = require('scripts.wayfinder.logic.journalgate')
local I18n = require('scripts.wayfinder.logic.i18n')
local Resolver = require('scripts.wayfinder.logic.resolver')
local State = require('scripts.wayfinder.logic.state')
I18n.configure('en', 'en')

local quests, places
local function step(action, target, more)
  local o = { action = action, targets = { target }, requires = {}, hint = action .. ' ' .. target .. '.' }
  for k, v in pairs(more or {}) do
    o[k] = v
  end
  return o
end
local data = {
  quest = function(_, id)
    return quests[id]
  end,
  locations = function(_, id)
    return places[id] or { { '@ext', 100, 0, 0 } }
  end,
  name = function(_, id)
    return id
  end,
  groupOf = function(_, id)
    return id
  end,
  groupInfo = function(_, id)
    return { name = 'Quest ' .. id }
  end,
}

-- The hints at stage 10 of a quest made of `steps`; `world` holds dead, items and the stages of other quests.
local function shown(steps, world)
  world = world or {}
  quests = { quest = { stages = { [10] = { finished = false, objectives = steps } } } }
  places = world.places or {}
  local list = Resolver.new(data):resolve({ id = 'quest', started = { 'quest' }, finished = false }, {
    space = '@ext',
    from = { space = '@ext', x = 0, y = 0, z = 0 },
    stageOf = function(id)
      local n = id == 'quest' and 10 or (world.stage or {})[id]
      return n or 0, n ~= nil, false
    end,
    count = function(id)
      return (world.items or {})[id] or 0
    end,
    dead = function(id)
      return (world.dead or {})[id] or 0
    end,
  })
  local hints = {}
  for i, o in ipairs(list) do
    hints[i] = o.hint
  end
  return table.concat(hints, ' | '), list
end

-- journalgate ---------------------------------------------------------------------------------------------------
local function at(map)
  return function(id)
    return map[id]
  end
end
H.eq(Gate.holds({ id = 'a', value = 10 }, at({ a = 10 })), true, 'gate: >= is the default')
H.eq(Gate.holds({ id = 'a', op = '<', value = 10 }, at({})), true, 'gate: an unknown quest is at 0')
local either =
  { id = 'a', any = { { id = 'a', op = '>=', value = 100 }, { id = 'b', op = '>=', value = 50 } } }
H.eq(Gate.holds(either, at({ b = 50 })), true, 'gate: one of several is enough')
H.eq(Gate.holds(either, at({ a = 99, b = 49 })), false, 'gate: none of several')

-- finished kills ------------------------------------------------------------------------------------------------
local kill, report = step('kill', 'thief'), step('talk', 'giver')
H.eq(shown({ kill, report }), 'kill thief. | talk giver.', 'kill first while the thief lives')
H.eq(
  shown({ kill, report }, { dead = { thief = 1 } }),
  'talk giver.',
  'the kill leaves the list when he is dead'
)
H.eq(shown({ kill }, { dead = { thief = 1 } }), 'kill thief.', 'alone it stays: an empty quest says less')
H.eq(
  shown({ step('kill', 'rat'), report }, { dead = { rat = 1 }, places = { rat = { {}, {} } } }),
  'kill rat. | talk giver.',
  'a kind that is placed several times is not finished by one body'
)
H.eq(
  shown({ step('talk', 'victim'), report }, { dead = { victim = 1 } }),
  'talk giver.',
  'nobody is sent to talk to the dead'
)

-- `unless`: the line is over ------------------------------------------------------------------------------------
local ring = { { type = 'item', id = 'ring', count = 1 } }
local ask = step('talk', 'giver', { unless = ring, hint = 'Ask for the ring.' })
local give = step('bring', 'giver', { requires = ring, hint = 'Give the ring.' })
H.ok(shown({ ask, give }):find('Ask for the ring', 1, true), 'unless: shown without the item')
H.eq(
  shown({ ask, give }, { items = { ring = 1 } }),
  'Give the ring.',
  'unless: gone with the item in the pack'
)
H.eq(
  shown({ ask }, { items = { ring = 1 } }),
  'Ask for the ring.',
  'unless: the last resort is better than nothing'
)
local alive = step('talk', 'giver', { unless = { { type = 'dead', id = 'thief', count = 1 } } })
H.eq(
  shown({ alive, step('talk', 'guard') }, { dead = { thief = 1 } }),
  'talk guard.',
  'unless: gone with the death'
)

-- one of several ------------------------------------------------------------------------------------------------
local journal = { { type = 'journal', id = 'a', op = '>=', value = 100, any = either.any } }
local gated = step('talk', 'giver', { requires = journal })
H.eq(shown({ gated }, { stage = { b = 50 } }), 'talk giver.', 'any: the second quest opens the step')
local text, list = shown({ gated })
H.ok(list[1].locked, 'any: locked while neither quest is far enough')
H.ok(text:find('Quest a / Quest b', 1, true), 'any: the note names both quests: ' .. text)
local deaths =
  step('talk', 'giver', { requires = { { type = 'dead', id = 'x', ids = { 'x', 'y' }, count = 1 } } })
H.eq(shown({ deaths }, { dead = { y = 1 } }), 'talk giver.', 'ids: the report on either death')
text = shown({ deaths, step('talk', 'guard') })
H.eq(text, 'talk guard.', 'ids: nobody is told to kill one of them')

-- what the speaker wants ----------------------------------------------------------------------------------------
text = shown({ step('talk', 'giver', { disposition = 70 }) })
H.ok(text:find('70', 1, true), 'disposition: the hint says how much: ' .. text)
local rumour = step('talk', 'giver', { gossip = { id = 'a', value = 10 } })
H.ok(shown({ rumour }):find('Solstheim', 1, true), 'gossip: the hint names the question that comes first')
H.eq(shown({ rumour }, { stage = { a = 10 } }), 'talk giver.', 'gossip: said once only')

-- a reviewed text keeps its words when the kills are counted ----------------------------------------------------
local wolves = { requires = { { type = 'dead', id = 'wolf', count = 5 } } }
local reviewed =
  step('kill', 'wolf', { src = 'override', hint = 'Kill the wolves by the lake.', prereq_of = 2 })
text = shown(
  { reviewed, step('talk', 'giver', wolves) },
  { dead = { wolf = 2 }, places = { wolf = { {}, {} } } }
)
H.ok(text:find('Kill the wolves by the lake (2/5).', 1, true), 'override: words and count: ' .. text)

-- the id that opens a shared quest comes first ------------------------------------------------------------------
local shared = {
  groups = { shared = { name = 'Shared', ids = { 'a_votes', 'b_given' }, start = 'b_given' } },
  byQuest = { a_votes = 'shared', b_given = 'shared' },
}
local state = State.new({
  data = {
    index = function()
      return shared
    end,
    starts = function()
      return { shared = { gates = {}, notes = {}, cat = 'misc' } }
    end,
    groupOf = function(_, id)
      return shared.byQuest[id]
    end,
    groupInfo = function(_, gid)
      return shared.groups[gid]
    end,
    quest = function() end,
  },
})
H.eq(state:unstartedGroup('shared').started[1], 'b_given', 'the opening id is asked for its start step')

-- quests that share a title are filed by their journal ids ------------------------------------------------------
H.eq(
  Categories.forGroup({ id = 'corprus_cure', started = { 'a2_3_corpruscure' } }),
  'main',
  'a main quest chapter'
)
H.eq(Categories.forGroup({ id = 'a_favour', ids = { 'ms_favour' } }), 'misc', 'a miscellaneous quest')

H.done('test_step_rules')
