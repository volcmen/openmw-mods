-- Lazy, fault-tolerant loader for the generated data modules (see docs/DATA_CONTRACT.md).
-- Pure Lua 5.1. Every accessor tolerates missing modules / ids.
local Data = {}
Data.__index = Data

function Data.new(opts)
  opts = opts or {}
  local self = setmetatable({}, Data)
  self.prefix = opts.prefix or 'scripts.wayfinder.data.en.'
  self.live = opts.live -- function(id) -> live engine name (used when preferLive)
  self.preferLive = opts.preferLive
  self.require = opts.require or require
  -- Optional: modules missing from this locale are read from fallbackPrefix, then passed to translate(name, mod)
  -- (used by the Italian locale, which ships translations instead of a separate data build).
  self.fallbackPrefix = opts.fallbackPrefix
  self.translate = opts.translate
  self.cache = {}
  self.errors = {}
  return self
end

-- require caches module tables. Copy only text that this loader changes.
-- Large read-only navigation graphs and location chunks stay shared.
local function copyText(value)
  if type(value) ~= 'table' then
    return value
  end
  local copy = {}
  for k, v in pairs(value) do
    copy[k] = copyText(v)
  end
  return copy
end

-- data/quest_title_fixes.lua: name and list quests the index hid only because their title entry lacked its flag
local function fixTitles(mod, fixes)
  local groups = type(mod) == 'table' and mod.groups
  if type(groups) ~= 'table' or type(fixes) ~= 'table' then
    return mod
  end
  local copy = nil
  for gid, title in pairs(fixes) do
    local g = groups[gid]
    if type(g) == 'table' and g.hidden and not g.unobtainable and type(title) == 'string' then
      copy = copy or copyText(mod)
      copy.groups[gid].name = title
      copy.groups[gid].hidden = false
    end
  end
  return copy or mod
end

function Data:load(name)
  local c = self.cache[name]
  if c ~= nil then
    return c or nil
  end
  local ok, mod = pcall(self.require, self.prefix .. name)
  local fallback = (not ok or type(mod) ~= 'table') and self.fallbackPrefix
  if fallback then
    ok, mod = pcall(self.require, fallback .. name)
  end
  if ok and type(mod) == 'table' then
    if name == 'quests_index' then
      local okFix, fixes = pcall(self.require, 'scripts.wayfinder.data.quest_title_fixes')
      mod = fixTitles(mod, okFix and fixes or nil)
    end
    local translate = fallback
      and self.translate
      and (name == 'quests_index' or name == 'starts' or name == 'places' or name:match('^quests%.'))
    if translate then
      local copy = copyText(mod)
      local success, err = pcall(self.translate, name, copy)
      if success then
        mod = copy
      else
        self.errors[name .. ':translate'] = tostring(err)
        if name == 'starts' then
          mod = copyText(mod)
        end
      end
    elseif name == 'starts' then
      mod = copyText(mod)
    end
    self.cache[name] = mod
    return mod
  end
  self.cache[name] = false
  if not ok then
    self.errors[name] = tostring(mod)
  end
  return nil
end

function Data:index()
  return self:load('quests_index') or { groups = {}, quest_group = {} }
end

function Data:world()
  return self:load('world')
end
--- Quest discovery modules (docs/DATA_CONTRACT.md); nil when the data was built without them.
function Data:places()
  return self:load('places')
end
--- The hint of a start entry after a fix (data/start_fixes.lua): `hintIf` replaces an exact generated text.
local function betterHint(hint, fx)
  if type(hint) ~= 'string' then
    return hint
  end
  if fx.hintIf and fx.hintIf[hint] then
    return fx.hintIf[hint]
  end
  return hint
end

local function joined(a, b)
  local out = {}
  for _, list in ipairs({ a or {}, b or {} }) do
    for _, v in ipairs(list) do
      out[#out + 1] = v
    end
  end
  return out
end

--- Conditions of a start fix that hold whoever offers the quest: factions, globals, choices.
local function fixTerms(e, fx)
  if fx.requireFaction then
    e.requireFaction = fx.requireFaction
    e.requireRank = fx.requireRank
  end
  if fx.excludeIfFaction then
    e.excludeIfFaction = fx.excludeIfFaction
    e.unlessFaction = fx.unlessFaction
  end
  if fx.requireGlobals then
    e.requireGlobals = joined(e.requireGlobals, fx.requireGlobals)
  end
  if fx.excludedBy then
    e.excludedBy = joined(e.excludedBy, fx.excludedBy)
  end
end

--- Conditions of one way into the quest.
local function fixWay(e, fx)
  -- the fix first: of two gates on one quest only the first is named ("after the choice", not "after choosing X")
  e.gates = joined(fx.gates, not fx.resetGates and e.gates or nil)
  e.gatesAny = fx.gatesAny or e.gatesAny
  if fx.noFixedGiver then
    e.giver = nil
  end
  e.hint = betterHint(e.hint, fx)
end

--- "Member of the Temple, rank Curate or higher" is a note for the player as far as the mod does not check it.
local function noteMembership(e)
  local member = e.member
  if member and not (e.requireFaction and (e.requireRank or 0) >= member.rank) then
    e.notes = joined({ member.text }, e.notes)
  end
end

--- Apply shared start corrections to this loader's private copy once.
function Data:starts()
  local st = self:load('starts')
  if not st or self.startsFixed then
    return st
  end
  self.startsFixed = true
  local ok, fixes = pcall(require, 'scripts.wayfinder.data.start_fixes')
  if not ok or type(fixes) ~= 'table' then
    return st
  end
  for gid, fx in pairs(fixes) do
    local e = st[gid]
    if type(e) == 'table' then
      fixTerms(e, fx)
      fixWay(e, fx)
      for i, way in ipairs(e.ways or {}) do
        local own = fx.ways and fx.ways[i] or {}
        fixTerms(way, fx)
        fixTerms(way, own)
        fixWay(way, own)
      end
    end
  end
  for _, e in pairs(st) do
    noteMembership(e)
    for _, way in ipairs(e.ways or {}) do
      noteMembership(way)
    end
  end
  -- INFO 3216815506253812603 is a report to Thormoor at his watch.
  -- Copy the location, never the main quest's topic or the generated kill hint.
  local report, captain = st.bm_cursedcaptain_a, st.bm_cursedcaptain
  if report and captain then
    report.area, report.areas, report.pos = captain.area, captain.areas, captain.pos
    report.giver, report.space = captain.giver, captain.space
    report.action, report.hint, report.reportDeath = 'talk', nil, 'geilir the mumbling'
  end
  return st
end

function Data:groupOf(questId)
  local idx = self:index()
  return idx.quest_group and idx.quest_group[questId]
end

function Data:groupInfo(gid)
  local idx = self:index()
  return idx.groups and idx.groups[gid]
end

function Data:groupCount()
  local n = 0
  for _ in pairs(self:index().groups or {}) do
    n = n + 1
  end
  return n
end

--- Quest data for one journal id: { stages = {...}, start = {...} } or nil.
function Data:quest(questId)
  local gid = self:groupOf(questId)
  local info = gid and self:groupInfo(gid)
  local file = info and info.file or gid
  if not file then
    return nil
  end
  local mod = self:load('quests.' .. file)
  return mod and mod[questId] or nil
end

--- Where a base record id can be found: array of { space, x, y, z [, holder] } or nil.
function Data:locations(id)
  local L = self:load('locations')
  if not L then
    return nil
  end
  local g = rawget(L, 'get')
  if type(g) == 'function' then
    local ok, r = pcall(g, id)
    return ok and r or nil
  end
  return L[id]
end

function Data:name(id)
  if self.preferLive and self.live then
    local ok, lv = pcall(self.live, id)
    if ok and type(lv) == 'string' and lv ~= '' then
      return lv
    end
  end
  local N = self:load('names')
  local n = N and N[id] or nil
  -- a record the generated names don't cover (e.g. an item only a fix refers to): ask the installed game
  -- (remembered, misses included: names are asked for every frame)
  if n == nil and not self.preferLive and self.live and id ~= nil then
    self._liveNames = self._liveNames or {}
    local c = self._liveNames[id]
    if c == nil then
      local ok, lv = pcall(self.live, id)
      c = (ok and type(lv) == 'string' and lv ~= '') and lv or false
      self._liveNames[id] = c
    end
    if c then
      return c
    end
  end
  return n
end

return Data
