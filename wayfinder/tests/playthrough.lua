-- Plays every quest the way the mod tells it to, against what the game itself checks.
--
-- The world is a journal, a list of the dead, a pack and faction ranks. The real State and Resolver say what to do
-- next; tests/fixtures/game_facts*.txt (tools/game_facts.py) say whether the game would answer. A step the game
-- refuses, a target that is already dead, a stage without a way on or a start that can never open is a finding.
--
-- What the facts cannot tell (most globals, script locals, distances, hours) counts as true, so a finding is about a
-- condition the mod should have known. Each has a key without any text, the same in every language.
local Data = require('scripts.wayfinder.logic.data')
local Resolver = require('scripts.wayfinder.logic.resolver')
local State = require('scripts.wayfinder.logic.state')

local FIXTURE = 'tests/fixtures/game_facts%s.txt'
local MAX_STATES = 300
local RICH = 1e6
-- what every new character has on them, and who lies dead in the world from the start
local AT_START = { bk_a1_1_caiuspackage = 1 }
local BODIES = { ['tadera andules'] = 1 }
-- the replies that write CO_Choice 40 and 50 set the global ColonySide in the same script
local SIDES = { [40] = 1, [50] = 2 }
local LETTERS = { j = 'stage', d = 'kills', i = 'items', f = 'ranks', g = 'globals' }

-- the referee has its own comparison: it must not repeat a mistake of the mod
local COMPARE = {
  ['>='] = function(a, b)
    return a >= b
  end,
  ['>'] = function(a, b)
    return a > b
  end,
  ['<='] = function(a, b)
    return a <= b
  end,
  ['<'] = function(a, b)
    return a < b
  end,
  ['=='] = function(a, b)
    return a == b
  end,
  ['!='] = function(a, b)
    return a ~= b
  end,
}

local Play = {}
Play.__index = Play

-- ------------------------------------------------------------------ facts

local function split(text, separator)
  local out = {}
  for part in (text .. separator):gmatch('(.-)' .. separator) do
    out[#out + 1] = part
  end
  return out
end

local function list(text)
  return text ~= '' and split(text, '|') or {}
end

-- 'j:quest>=10' -> { store = 'stage', id = 'quest', op = '>=', value = 10, text = <the same> }; others stay opaque
local function condition(text)
  local kind, id, op, value = text:match('^(%a):(.-)([<>=!]+)(%-?[%d.e+]+)$')
  if not kind then
    return { text = text }
  end
  return { store = LETTERS[kind], id = id, op = op, value = tonumber(value), text = text }
end

local function map(items, fn)
  local out = {}
  for i, item in ipairs(items) do
    out[i] = fn(item)
  end
  return out
end

local function effect(text)
  local kind, id, value = text:match('^(.):(.-)=(%-?%d+)$')
  return { kind = kind, id = id, value = tonumber(value) }
end

local function readRows(locale)
  local rows, dropped = {}, {}
  local function read(path, into)
    for row in assert(io.open(path)):lines() do
      if row:sub(1, 1) == '-' then
        dropped[row:sub(2)] = true
      else
        into[#into + 1] = row
      end
    end
  end
  local base, own = {}, {}
  read(FIXTURE:format(''), base)
  if locale ~= 'en' then
    read(FIXTURE:format('_' .. locale), own)
  end
  for _, part in ipairs({ base, own }) do
    for _, row in ipairs(part) do
      if part == own or not dropped[row] then
        rows[#rows + 1] = row
      end
    end
  end
  return rows
end

local function readFacts(locale)
  local facts = { lines = {}, byQuest = {}, final = {}, answers = {} }
  local triggers = {}
  for _, row in ipairs(readRows(locale)) do
    local f = split(row, '\t')
    if f[1] == 'Q' then
      facts.final[f[2]] = {}
      for _, n in ipairs(list(f[3])) do
        facts.final[f[2]][tonumber(n)] = true
      end
    elseif f[1] == 'L' then
      facts.lines[tonumber(f[2])] = {
        id = f[3],
        anybody = f[4] == '*',
        who = list(f[4]),
        conditions = map(list(f[5]), condition),
        effects = map(list(f[6]), effect),
        rivals = map(list(f[7]), tonumber),
      }
    else
      triggers[#triggers + 1] = f
    end
  end
  for _, f in ipairs(triggers) do
    local t = {
      quest = f[2],
      next = tonumber(f[3]),
      line = facts.lines[tonumber(f[4])],
      offers = {},
      guards = map(list(f[6]), condition),
    }
    for _, n in ipairs(list(f[5])) do
      t.offers[#t.offers + 1] = facts.lines[tonumber(n)]
    end
    facts.byQuest[t.quest] = facts.byQuest[t.quest] or {}
    table.insert(facts.byQuest[t.quest], t)
    for _, line in ipairs({ t.line, unpack(t.offers) }) do
      facts.answers[line] = facts.answers[line] or {}
      table.insert(facts.answers[line], t)
    end
  end
  return facts
end

-- ------------------------------------------------------------------ world

local function newWorld()
  local world = { stage = {}, kills = {}, items = { gold_001 = RICH }, ranks = {}, globals = {} }
  for id, n in pairs(AT_START) do
    world.items[id] = n
  end
  for id, n in pairs(BODIES) do
    world.kills[id] = n
  end
  return world
end

local function copy(world)
  local out = {}
  for name, store in pairs(world) do
    out[name] = {}
    for k, v in pairs(store) do
      out[name][k] = v
    end
  end
  return out
end

local function holds(c, world)
  if not c.store then
    return true
  elseif c.store == 'ranks' then
    return (world.ranks[c.id] or -1) >= c.value
  elseif c.id == 'colonyside' and world.stage then
    return COMPARE[c.op](SIDES[world.stage.co_choice] or 0, c.value)
  elseif c.store == 'globals' and world.globals[c.id] == nil then
    return true
  elseif c.id == 'gold_001' then
    return true -- the player is as rich or as poor as the answer needs
  end
  local have = world[c.store][c.id] or 0
  if c.op == '!=' then
    return have ~= c.value
  elseif c.store == 'items' and c.op == '==' and c.value > 0 then
    return have >= c.value -- the player hands over one and keeps the spare ones elsewhere
  end
  return COMPARE[c.op](have, c.value)
end

local function apply(line, world)
  for _, e in ipairs(line.effects) do
    if e.kind == 'J' then
      world.stage[e.id] = math.max(world.stage[e.id] or 0, e.value)
    elseif e.kind == '+' then
      world.items[e.id] = (world.items[e.id] or 0) + e.value
    elseif e.kind == '-' and e.id ~= 'gold_001' then
      world.items[e.id] = math.max(0, (world.items[e.id] or 0) - e.value)
    elseif e.kind == 'F' then
      world.ranks[e.id] = math.max(world.ranks[e.id] or 0, e.value)
    end
  end
end

local function signature(world)
  local parts = {}
  for name, store in pairs(world) do
    for k, v in pairs(store) do
      if v ~= 0 and k ~= 'gold_001' then
        parts[#parts + 1] = name .. k .. v
      end
    end
  end
  table.sort(parts)
  return table.concat(parts, '|')
end

--- Raise a journal index until the condition holds; false when it cannot.
local function satisfy(world, id, op, value)
  op = op or '>='
  if not COMPARE[op](world.stage[id] or 0, value) then
    world.stage[id] = op == '>' and value + 1 or value
  end
  return COMPARE[op](world.stage[id] or 0, value)
end

-- ------------------------------------------------------------------ the game's answer

-- A line that records something or takes the item that made it possible is heard once, then the other one is reached.
local function saidOnce(line)
  for _, e in ipairs(line.effects) do
    for _, c in ipairs(line.conditions) do
      if e.kind == '-' and c.store == 'items' and c.id == e.id then
        return true
      elseif
        e.kind == 'J'
        and c.store == 'stage'
        and c.id == e.id
        and not holds(c, { stage = { [e.id] = e.value } })
      then
        return true
      end
    end
  end
  return false
end

function Play:rival(line, world)
  for _, n in ipairs(line.rivals) do
    local other, all = self.facts.lines[n], true
    for _, c in ipairs(other.conditions) do
      all = all and c.id ~= 'gold_001' and holds(c, world)
    end
    if all and not saidOnce(other) then
      return other
    end
  end
end

--- What the line lacks in this world; a new world when the game answers.
function Play:hear(line, trigger, world, deep)
  local missing = {}
  if #line.who == 1 and line.id:sub(1, 5) == 'info:' and (world.kills[line.who[1]] or 0) > 0 then
    missing[1] = line.who[1] .. ' is dead'
  end
  for _, c in ipairs(line.conditions) do
    if not holds(c, world) then
      missing[#missing + 1] = c.text
    end
  end
  local rival = self:rival(line, world)
  if rival and #missing == 0 then
    -- another line comes first: as good, when it leads on in the same quest
    for _, t in ipairs(not deep and self.facts.answers[rival] or {}) do
      if self.data:groupOf(t.quest) == self.data:groupOf(trigger.quest) then
        local after = self:accept(t, world, true)
        if after then
          return missing, after
        end
      end
    end
    missing[#missing + 1] = 'first ' .. rival.id
  end
  return missing
end

--- The world after the game accepts the trigger, or nil and what it asks for.
function Play:accept(trigger, world, deep)
  local stage = world.stage[trigger.quest] or 0
  if trigger.next <= stage then
    return nil, { 'index not higher' }
  end
  local after, missing = copy(world), {}
  -- a choice still on screen needs no second question
  local open = false
  for _, offer in ipairs(trigger.offers) do
    for _, e in ipairs(offer.effects) do
      open = open or (e.kind == 'J' and e.id == trigger.quest and e.value == stage)
    end
  end
  local heard = { trigger.line }
  if not open and trigger.offers[1] then
    heard = { false, trigger.line }
    local best
    for _, offer in ipairs(trigger.offers) do
      local lacks, instead = self:hear(offer, trigger, world, deep)
      if instead then
        return instead
      end
      -- of several ways to the choice the one that also records what the answer asks for
      local told = copy(world)
      apply(offer, told)
      local count = #lacks + #self:hear(trigger.line, trigger, told, true)
      if not best or count < best then
        best, heard[1] = count, offer
      end
    end
  end
  for _, line in ipairs(heard) do
    local lacks, instead = self:hear(line, trigger, after, deep)
    if instead then
      return instead
    end
    for _, text in ipairs(lacks) do
      missing[#missing + 1] = text
    end
    if line ~= trigger.line then
      apply(line, after)
    end
  end
  for _, c in ipairs(trigger.guards) do
    if not holds(c, after) then
      missing[#missing + 1] = c.text
    end
  end
  if #missing > 0 then
    return nil, missing
  end
  apply(trigger.line, after)
  after.stage[trigger.quest] = math.max(after.stage[trigger.quest] or 0, trigger.next)
  for _, c in ipairs(trigger.line.conditions) do
    if c.text == '?:ondeath' and #trigger.line.who == 1 then
      after.kills[trigger.line.who[1]] = math.max(after.kills[trigger.line.who[1]] or 0, 1)
    end
  end
  return after
end

-- ------------------------------------------------------------------ the mod's advice

function Play:state(world)
  local state = State.new({
    data = self.data,
    showBlocked = function()
      return true
    end,
  })
  local journal, factions = {}, {}
  for id, n in pairs(world.stage) do
    if n > 0 then
      journal[id] = { stage = n, started = true, finished = (self.facts.final[id] or {})[n] or false }
    end
  end
  for id in pairs(world.ranks) do
    factions[#factions + 1] = id
  end
  state.kills = world.kills
  state:setFactions(factions, world.ranks, {})
  state:setGlobals(world.globals, true)
  state:resync(journal)
  return state
end

function Play:context(world)
  return {
    space = '@ext',
    from = { space = '@ext', x = -20000, y = -70000, z = 0 },
    stageOf = function(id)
      local n = world.stage[id] or 0
      return n, n > 0, (self.facts.final[id] or {})[n] or false
    end,
    count = function(id)
      return world.items[id] or 0
    end,
    dead = function(id)
      return world.kills[id] or 0
    end,
    gold = function()
      return RICH
    end,
  }
end

function Play:objective(step)
  local quest = self.data:quest(step.quest)
  local stage = step.stageUsed == 'start' and quest.start or (quest.stages or {})[step.stageUsed]
  return stage and stage.objectives and stage.objectives[step.idx]
end

local function shares(a, b)
  for _, x in ipairs(a or {}) do
    for _, y in ipairs(b or {}) do
      if x == y then
        return true
      end
    end
  end
  return false
end

local function finding(self, kind, step, world, detail)
  local key = string.format('%s %s %s.%s', kind, step.quest, tostring(step.stageUsed), tostring(step.idx))
  if not self.found[key] then
    local at = {}
    for id, n in pairs(world.stage) do
      at[#at + 1] = id .. '=' .. n
    end
    table.sort(at)
    self.found[key] =
      string.format('%s [%s] %s :: %s', step.action, table.concat(at, ','), step.hint or '', detail or '')
  end
end

-- A step the resolver derived from a requirement: something to find, somebody to kill.
local function gather(step, world)
  local after = copy(world)
  local item = step.sub == 'item'
  local store, id = after[item and 'items' or 'kills'], item and step.item or step.deadId
  store[id] = math.max(store[id] or 0, step.progress.need)
  return { after }
end

--- The kills and pick-ups the step names: the world after them, whether there was one, whether all were done before.
function Play:handiwork(step, o, world)
  local after = copy(world)
  local kill = o.action == 'kill'
  local did, idle = false, kill and #o.targets > 0
  local store = kill and after.kills or (o.action == 'get' or o.action == 'equip') and after.items
  for _, id in ipairs(store and o.targets or {}) do
    local need = math.max(o.count or 1, kill and self:pack(step, id) or 1)
    if (store[id] or 0) < need then
      store[id], did, idle = need, true, false
    end
  end
  if did and kill then
    after = self:bury(o.targets, step, after)
  end
  return after, did, idle
end

--- The worlds in which the game writes the promised index, or what it asks for.
function Play:answers(step, o, world)
  local out, missing = {}, nil
  for _, t in ipairs(self.facts.byQuest[step.quest] or {}) do
    local mine = t.line.id == o.src or t.line.id:gsub('#%d+$', '') == o.src
    local reviewed = o.src == 'override' or t.line.anybody or shares(t.line.who, o.targets)
    if t.next == o.next and (mine or reviewed) then
      local next, lacks = self:accept(t, world)
      if next then
        out[#out + 1] = next
        if mine then
          break
        end
      elseif not missing or #lacks < #missing then
        missing = lacks
      end
    end
  end
  return out, missing
end

-- Do what the step says, then ask the game for the promised index.
function Play:perform(step, world, promoted)
  local o = not step.gold and self:objective(step)
  if step.derived and not step.gold then
    return gather(step, world)
  elseif not o then
    return {} -- a step made at runtime has suites of its own
  end
  local after, did, idle = self:handiwork(step, o, world)
  if not o.next then
    return did and { after } or self:errand(step, o, after)
  end
  if o.gossip then
    satisfy(after, o.gossip.id, '>=', o.gossip.value) -- the step says which question comes first
  end
  self:mood(step, o, world)
  local out, missing = self:answers(step, o, after)
  if #out > 0 then
    return out
  elseif step.over then
    return {} -- they are dead and nothing else is left: the step says so
  end
  local ranked = not promoted and self:promote(step, o, after)
  if ranked then
    return self:perform(step, ranked, true)
  elseif step.lastResort then
    return {} -- shown for want of anything better
  elseif idle then
    finding(self, 'dead', step, world, 'nobody left to kill')
    return {}
  elseif did then
    return { after } -- one of several to kill or collect; a dead end shows up as such
  end
  finding(self, 'refused', step, world, table.concat(missing or { 'no such line' }, '; '))
  return {}
end

--- A step without a promised index: whatever the people or things it names move in this quest.
function Play:errand(step, objective, world)
  local out = {}
  for _, id in ipairs(self.data:groupInfo(self.data:groupOf(step.quest)).ids) do
    for _, t in ipairs(self.facts.byQuest[id] or {}) do
      if shares(t.line.who, objective.targets) then
        out[#out + 1] = self:accept(t, world)
      end
    end
  end
  return out
end

--- The speaker answers only friends: the step has to say so.
function Play:mood(step, objective, world)
  local function wanted(line)
    local most = 0
    for _, c in ipairs(line.conditions) do
      most = c.id == 'disposition' and math.max(most, c.value) or most
    end
    return most
  end
  local least
  for _, t in ipairs(self.facts.byQuest[step.quest] or {}) do
    if t.next == objective.next and shares(t.line.who, objective.targets) then
      local offered
      for _, line in ipairs(t.offers) do
        offered = math.min(offered or 100, wanted(line))
      end
      local need = math.max(wanted(t.line), offered or 0)
      least = math.min(least or need, need)
    end
  end
  if (least or 0) > 0 and not objective.disposition and not step.hint:find(tostring(least), 1, true) then
    finding(self, 'mood', step, world, 'disposition ' .. least)
  end
end

--- How many of a kind the quest counts: "kill werewolves" means the whole pack.
function Play:pack(step, id)
  local need = 1
  for _, t in ipairs(self.facts.byQuest[step.quest] or {}) do
    for _, c in ipairs(t.line.conditions) do
      if c.store == 'kills' and c.id == id and c.op:sub(1, 1) ~= '<' then
        need = math.max(need, c.op == '>' and c.value + 1 or c.value)
      end
    end
  end
  return need
end

--- A death runs the script of the dead, which may write a journal of the same quest.
function Play:bury(ids, step, world)
  for _, id in ipairs(self.data:groupInfo(self.data:groupOf(step.quest)).ids) do
    for _, t in ipairs(id ~= step.quest and self.facts.byQuest[id] or {}) do
      if shares(t.line.who, ids) and t.line.id:sub(1, 7) == 'script:' then
        world = self:accept(t, world) or world
      end
    end
  end
  return world
end

--- Guilds promote for other work, so a rank is granted here; the step has to say that it needs one.
function Play:promote(step, objective, world)
  local after, wanted = copy(world), nil
  for _, t in ipairs(self.facts.byQuest[step.quest] or {}) do
    if t.next == objective.next and (t.line.anybody or shares(t.line.who, objective.targets)) then
      for _, line in ipairs({ t.line, unpack(t.offers) }) do
        for _, c in ipairs(line.conditions) do
          if c.store == 'ranks' then
            if not holds(c, after) then
              wanted, after.ranks[c.id] = c.text, c.value
            end
          end
        end
      end
    end
  end
  if not wanted then
    return nil
  end
  local told = false
  for _, r in ipairs(objective.requires or {}) do
    told = told or r.type == 'stat'
  end
  if not told then
    finding(self, 'rank', step, world, wanted)
  end
  return after
end

--- Worlds one step further, and whether the mod showed anything to do.
function Play:advance(gid, world)
  local group = self:state(world):group(gid)
  if not group or group.finished then
    return {}, true
  end
  local steps = self.resolver:resolve(group, self:context(world))
  local before, out = signature(world), {}
  for _, step in ipairs(steps) do
    if not step.locked and not step.waiting then
      for _, after in ipairs(self:perform(step, world)) do
        if signature(after) ~= before then
          out[#out + 1] = after
        end
      end
    end
  end
  if #out == 0 then
    -- "After <quest>": the way on leads through another quest
    for _, step in ipairs(steps) do
      local after = copy(world)
      for _, r in ipairs(step.locked and self:objective(step).requires or {}) do
        if r.type == 'journal' and r.id ~= step.quest and not r.any then
          satisfy(after, r.id, r.op, r.value)
        end
      end
      if signature(after) ~= before then
        out[#out + 1] = after
      end
    end
  end
  return out, false, steps
end

--- Play one quest from its start through everything the mod suggests.
function Play:quest(gid)
  local queue, seen, first, opening = {}, {}, 1, {}
  for _, way in ipairs(self:ways(gid)) do
    local world = self:opened(way)
    queue[#queue + 1], seen[signature(world)], opening[world] = world, true, true
  end
  while queue[first] and first <= MAX_STATES do
    local world = queue[first]
    first = first + 1
    if not opening[world] then
      world.globals = {} -- they opened the quest; what they are later is anybody's guess
    end
    local nexts, finished = self:advance(gid, world)
    for _, after in ipairs(nexts) do
      local s = signature(after)
      if not seen[s] and not self:finishes(gid, world, after) then
        seen[s] = true
        queue[#queue + 1] = after
      end
    end
    if #nexts == 0 and not finished then
      self:deadEnd(gid, world)
    end
  end
end

--- The quest leaves the list with the entry that ends it, whatever its other journals could still say.
function Play:finishes(gid, before, after)
  for _, id in ipairs(self.data:groupInfo(gid).ids) do
    local n = after.stage[id] or 0
    if n ~= (before.stage[id] or 0) and (self.facts.final[id] or {})[n] then
      return true
    end
  end
  return false
end

--- The mod has nothing useful to say although the game would still move the quest.
function Play:deadEnd(gid, world)
  local ways, at = {}, nil
  for _, id in ipairs(self.data:groupInfo(gid).ids) do
    if (world.stage[id] or 0) > 0 and (not at or world.stage[id] > at.stageUsed) then
      at = { quest = id, stageUsed = world.stage[id], idx = 0, action = 'none' }
    end
    for _, t in ipairs(self.facts.byQuest[id] or {}) do
      if self:accept(t, world) then
        ways[#ways + 1] = string.format('%s->%d %s (%s)', id, t.next, t.line.id, t.line.who[1] or '*')
      end
    end
  end
  if #ways > 0 then
    finding(
      self,
      'stuck',
      at or { quest = gid, stageUsed = 'start', idx = 0, action = 'none' },
      world,
      table.concat(ways, ', ')
    )
  end
end

-- ------------------------------------------------------------------ starts

--- Every way into the quest that the mod knows, the main one first. "One of these gates" is as many ways.
function Play:ways(gid)
  local start = self.data:starts()[gid]
  local out = {}
  for _, way in ipairs({ start, unpack(start and start.ways or {}) }) do
    for _, gate in ipairs(way.gatesAny or { false }) do
      local one = {}
      for k, v in pairs(way) do
        one[k] = v
      end
      one.gates = { unpack(way.gates or {}) }
      one.gates[#one.gates + 1] = gate or nil
      out[#out + 1] = one
    end
  end
  return out
end

--- Whether the way goes together with what is already decided ("ColonySide is Falco's").
local function agrees(way, world)
  for _, gate in ipairs(way.gates or {}) do
    local have = world.stage[gate.id] or 0
    if gate.op == '==' and have > 0 and have ~= gate.value then
      return false
    end
  end
  return true
end

--- The least the mod asks for before it offers the quest.
function Play:opened(start, world, depth)
  world, depth = world or newWorld(), depth or 0
  for _, gate in ipairs(start.gates or {}) do
    satisfy(world, gate.id, gate.op, gate.value)
  end
  -- a quest that is done was opened before: what it asked for holds too
  for _, gate in ipairs(depth < 12 and start.gates or {}) do
    if (world.stage[gate.id] or 0) > 0 then
      for _, way in ipairs(self:ways(self.data:groupOf(gate.id))) do
        if agrees(way, world) then
          self:opened({ gates = way.gates }, world, depth + 1)
          break
        end
      end
    end
  end
  if start.requireFaction then
    world.ranks[start.requireFaction] = start.requireRank or 0
  end
  if start.reportDeath then
    world.kills[start.reportDeath] = 1
  end
  for _, g in ipairs(start.requireGlobals or {}) do
    world.globals[g.global:lower()] = g.op == '>' and g.value + 1 or g.value
  end
  return world
end

--- Something that is not so in a new game, and the mod says nothing about when it is.
local function unexplained(c, start)
  return c.store == 'globals'
    and not COMPARE[c.op](0, c.value)
    and #(start.requireGlobals or {}) == 0
    and #(start.gates or {}) == 0
end

function Play:ownIds(gid)
  local own = {}
  for _, id in ipairs(self.data:groupInfo(gid).ids) do
    own[id] = true
  end
  return own
end

function Play:start(gid)
  for _, way in ipairs(self:ways(gid)) do
    self:way(gid, way)
  end
  self:doors(gid)
end

-- Conditions of a trigger that stand before the quest: of its line, the choice and the script around it. Nil when the
-- trigger only continues the quest.
local function terms(trigger, own)
  local out = {}
  for _, line in ipairs({ trigger.line, trigger.offers[1], { conditions = trigger.guards } }) do
    for _, c in ipairs(line.conditions) do
      if c.store == 'stage' and own[c.id] then
        if not holds(c, { stage = {} }) then
          return nil
        end
      elseif c.store then
        out[#out + 1] = c
      end
    end
  end
  return out
end

--- The game lets somebody begin here, and the mod keeps the quest locked over the terms of another line.
function Play:doors(gid)
  local own, doors, named = self:ownIds(gid), {}, {}
  for id in pairs(own) do
    for _, t in ipairs(self.facts.byQuest[id] or {}) do
      local world, gates = newWorld(), {}
      -- a line that ends the quest at once is not a way into it
      for _, c in ipairs(not (self.facts.final[id] or {})[t.next] and terms(t, own) or {}) do
        if c.store == 'stage' and (c.op == '==' or c.op:sub(1, 1) == '>') and c.value > 0 then
          gates[#gates + 1] = c
        elseif c.id == 'colonyside' then
          gates[#gates + 1] = { id = 'co_choice', op = '==', value = c.value == 1 and 40 or 50 }
        elseif c.store ~= 'stage' and not holds(c, world) then
          world[c.store][c.id] = c.op == '>' and c.value + 1 or c.value
        end
      end
      for _, gate in ipairs(gates) do
        named[gate.id] = true
      end
      if #gates > 0 then
        doors[#doors + 1] = { trigger = t, world = self:opened({ gates = gates }, world) }
      end
    end
  end
  for _, door in ipairs(doors) do
    local group = self:state(door.world):group(gid)
    for _, lock in ipairs(group and group.locked or {}) do
      if named[lock.id] then
        local step =
          { quest = door.trigger.quest, stageUsed = 'start', idx = door.trigger.next, action = 'talk' }
        finding(self, 'barred', step, door.world, door.trigger.line.id .. ' needs no ' .. lock.id)
      end
    end
  end
end

--- A quest offered to somebody the game would turn away, or offered to nobody at all.
function Play:way(gid, start)
  local world, own = self:opened(start), self:ownIds(gid)
  local step = { quest = gid, stageUsed = 'start', idx = 0, action = start.action, hint = start.hint }
  for id in pairs(own) do
    if (world.stage[id] or 0) > 0 then
      finding(self, 'locked', step, world, 'waits for its own journal ' .. id)
      return
    end
  end
  local group = self:state(world):group(gid)
  if group and group.unstarted and group.status ~= 'available' then
    finding(self, 'locked', step, world, 'its own conditions do not open it')
  end
  local ways, best = 0, nil
  for id in pairs(own) do
    for _, t in ipairs(self.facts.byQuest[id] or {}) do
      local opens, lacks = true, {}
      for _, line in ipairs({ t.line, t.offers[1], { conditions = t.guards } }) do
        for _, c in ipairs(line.conditions) do
          if c.store == 'stage' and own[c.id] and not holds(c, { stage = {} }) then
            opens = false
          elseif c.store ~= 'items' and (not holds(c, world) or unexplained(c, start)) then
            lacks[#lacks + 1] = c.text
          end
        end
      end
      if opens then
        ways = ways + 1
        if not best or #lacks < #best then
          best = lacks
        end
      end
    end
  end
  if ways > 0 and #best > 0 then
    finding(self, 'early', step, world, table.concat(best, '; '))
  end
end

-- ------------------------------------------------------------------ entry points

function Play.new(prefix, locale)
  local data = Data.new({ prefix = prefix })
  return setmetatable({
    data = data,
    resolver = Resolver.new(data),
    facts = readFacts(locale),
    found = {},
  }, Play)
end

--- Ids of every quest the mod lists, sorted.
function Play:quests()
  local out, starts = {}, self.data:starts()
  for gid, group in pairs(self.data:index().groups) do
    if starts[gid] and not group.hidden then
      out[#out + 1] = gid
    end
  end
  table.sort(out)
  return out
end

return Play
