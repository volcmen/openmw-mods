-- Decode only the requested pack. A rule creates fresh targets and requirements
-- for each occurrence, even when multiple stages use the same localized row.
local outcomes = require('scripts.wayfinder.logic.outcomes')
local okFix, fixes = pcall(require, 'scripts.wayfinder.data.objective_fixes')
if not okFix or type(fixes) ~= 'table' then
  fixes = {}
end

-- Rule ids hash the locale's own texts (stat requirements, names), so one game rule has another id in each
-- language. The fix tables are keyed by the id found in one locale; a row whose id is not listed still gets the
-- fix of the listed rule that is the same game rule: same source dialogue, stage, action, targets and
-- non-textual requirements. Stat texts and the count of unreadable conditions (`unk`) differ per locale and are left
-- out, so two listed keys can share a signature (one game rule listed under two ids, or two rules that differ only
-- in stat text). The row's own id always wins; for an id that is not listed the fixes of all listed keys with that
-- signature are merged (`mergeFixes`), and tests/test_objective_fixes.lua fails when they conflict.
local function serialize(v)
  if type(v) ~= 'table' then
    return tostring(v)
  end
  local keys = {}
  for k in pairs(v) do
    keys[#keys + 1] = k
  end
  table.sort(keys, function(a, b)
    return tostring(a) < tostring(b)
  end)
  local out = {}
  for i, k in ipairs(keys) do
    out[i] = tostring(k) .. '=' .. serialize(v[k])
  end
  return '{' .. table.concat(out, ',') .. '}'
end

local function sigOf(r)
  local reqs = {}
  for _, q in ipairs(r.requires or {}) do
    if q.type ~= 'stat' then
      reqs[#reqs + 1] = serialize(q)
    end
  end
  table.sort(reqs)
  return table.concat({
    tostring(r.src),
    tostring(r.action),
    tostring(r.any),
    tostring(r.confidence),
    tostring(r.next),
    tostring(r.failure),
    tostring(r.prereq_of),
    table.concat(r.targets or {}, ','),
    table.concat(reqs, ';'),
  }, '|')
end

local function isList(t)
  return t[1] ~= nil
end

-- Combine two fix entries of one game rule: fields only one has are kept, maps (such as `hintIf`) are merged
-- recursively, everything else must be equal. Returns nil when they contradict each other.
local function mergeFixes(a, b)
  if type(a) ~= 'table' or type(b) ~= 'table' then
    return a == b and a or nil
  end
  if isList(a) or isList(b) then
    return serialize(a) == serialize(b) and a or nil
  end
  local out = {}
  for k, v in pairs(a) do
    out[k] = v
  end
  for k, v in pairs(b) do
    if out[k] == nil then
      out[k] = v
    else
      local m = mergeFixes(out[k], v)
      if m == nil then
        return nil
      end
      out[k] = m
    end
  end
  return out
end

--- The listed fix keys of `tbl` that exist in a rule pack, grouped by rule signature: { [sig] = { sorted keys } }.
local function listedBySig(rules, tbl)
  local groups = {}
  for k in pairs(tbl) do
    if type(k) == 'string' and rules[k] then
      local sig = sigOf(rules[k]())
      groups[sig] = groups[sig] or {}
      table.insert(groups[sig], k)
    end
  end
  for _, keys in pairs(groups) do
    table.sort(keys)
  end
  return groups
end

--- The fix for the keys of one signature group: merged when compatible, else nil.
local function groupFix(tbl, keys)
  local fx = tbl[keys[1]]
  for i = 2, #keys do
    fx = mergeFixes(fx, tbl[keys[i]])
    if fx == nil then
      return nil
    end
  end
  return fx
end

--- Ids of the fixes that were applied (by rule id or by equivalent rule), for tests: hits[id] = true.
-- The ids listed for one game rule in several locales all count once any of them applies.
local hits = {}
-- source dialogues of the rows decoded so far, and of every listed fix key (a locale may lack a dialogue altogether)
local seenSrc, keySrc = {}, {}

local function expandQuests(quests, expand)
  for id, q in pairs(quests) do
    expand(q.start)
    outcomes(id, 'start', q.start)
    for n, stage in pairs(q.stages) do
      expand(stage)
      outcomes(id, n, stage)
    end
  end
  if quests.bm_wolfgiver and fixes.wolfGiver then
    fixes.wolfGiver(quests.bm_wolfgiver.stages)
  end
end

local function decode(name, rows, quests)
  local rules = require('scripts.wayfinder.data.rules.' .. name)
  -- signature -> sorted listed keys of this pack, and signature -> merged fix of those keys
  local bySig, merged, listedSrc = listedBySig(rules, fixes), {}, {}
  for k in pairs(fixes) do
    if type(k) == 'string' and rules[k] then
      local r = rules[k]()
      keySrc[k] = r.src
      listedSrc[tostring(r.src)] = true
    end
  end
  -- the fix of a row: its own id first, else the listed rules that are the same game rule (merged)
  local function lookup(id, sig)
    local keys = sig and bySig[sig]
    local fx = fixes[id]
    if fx ~= nil then
      hits[id] = true
    elseif keys then
      if merged[sig] == nil then
        -- keys that contradict each other (a test fails on that) fall back to the first key
        merged[sig] = groupFix(fixes, keys) or fixes[keys[1]]
      end
      fx = merged[sig]
    end
    -- the listed ids of the same game rule (one per locale) all count as found
    for _, alias in ipairs(fx ~= nil and keys or {}) do
      hits[alias] = true
    end
    return fx
  end
  local function expand(stage)
    for i, index in ipairs(stage.objectives) do
      local row = rows[index]
      local obj = rules[row[1]]()
      obj.hint, obj.topic, obj.choice, obj.space = row[2], row[3], row[4], row[5]
      -- taken before the fixes add requirements to the rule
      seenSrc[obj.src] = true
      local sig = listedSrc[tostring(obj.src)] and sigOf(obj) or nil
      local fx = lookup(row[1], sig)
      if fx then
        if fx.action then
          obj.action = fx.action
        end
        if fx.any ~= nil then
          obj.any = fx.any
        end
        if fx.escortTo then
          obj.escortTo = fx.escortTo
        end
        if fx.targets then
          local t = {}
          for k, v in ipairs(fx.targets) do
            t[k] = v
          end
          obj.targets = t
        end
        -- text only where the pack still has the generated English row: native translations keep their own
        if fx.hintIf and fx.hintIf[obj.hint] then
          obj.hint = fx.hintIf[obj.hint]
        end
      end
      if fx and fx.requires then
        -- fresh tables: requirements are per occurrence (see above)
        local reqs = {}
        for _, r in ipairs(obj.requires or {}) do
          reqs[#reqs + 1] = r
        end
        for _, r in ipairs(fx.requires) do
          local c = {}
          for k, v in pairs(r) do
            c[k] = v
          end
          reqs[#reqs + 1] = c
        end
        obj.requires = reqs
      end
      stage.objectives[i] = obj
    end
  end
  -- stage additions (data/objective_fixes.lua `stages`): rows of this pack added to stages that miss their target
  local add = fixes.stages
  if type(add) == 'table' then
    local rowOf = {}
    for i, row in ipairs(rows) do
      rowOf[row[1]] = rowOf[row[1]] or i
    end
    for qid, spec in pairs(add) do
      local q = quests[qid]
      if q then
        for _, n in ipairs(spec.at or {}) do
          local stage = q.stages[n]
          if stage then
            local have = {}
            -- only unconditioned rows count: a row gated on another step (e.g. "ritual at 40") is a different step
            for _, index in ipairs(stage.objectives) do
              local r = rules[rows[index][1]]()
              local t = r.targets
              if t and t[1] and #(r.requires or {}) == 0 then
                have[t[1]] = true
              end
            end
            local hashes = {}
            for _, index in ipairs(stage.objectives) do
              hashes[rows[index][1]] = true
            end
            for _, h in ipairs(spec.gated or {}) do
              if rowOf[h] and not hashes[h] then
                stage.objectives[#stage.objectives + 1] = rowOf[h]
                hashes[h] = true
              end
            end
            for _, h in ipairs(spec.rows or {}) do
              local i = rowOf[h]
              local t = i and rules[h]().targets
              if i and t and t[1] and not have[t[1]] then
                stage.objectives[#stage.objectives + 1] = i
                have[t[1]] = true
              end
            end
          end
        end
      end
    end
  end
  expandQuests(quests, expand)
  return quests
end

return setmetatable({
  hits = hits,
  seenSrc = seenSrc,
  keySrc = keySrc,
  sigOf = sigOf,
  listedBySig = listedBySig,
  groupFix = groupFix,
}, {
  __call = function(_, name, rows, quests)
    return decode(name, rows, quests)
  end,
})
