-- luajit tools/places_dump.lua <locale> : dumps what build_places.py needs from the generated Lua data as JSON on stdout
-- (door edges + interior space keys of world.lua, quest start objectives, locations of the givers, categories.forGroup).
package.path = 'mod/?.lua;' .. package.path
local locale = arg[1] or 'en'
local pre = 'scripts.wayfinder.data.' .. locale .. '.'
local function esc(s)
  return '"'
    .. s:gsub('[%c"\\]', function(c)
      local m = { ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
      return m[c] or string.format('\\u%04x', c:byte())
    end)
    .. '"'
end
local function enc(v, out)
  local t = type(v)
  if t == 'string' then
    out[#out + 1] = esc(v)
  elseif t == 'number' then
    out[#out + 1] = string.format('%.10g', v)
  elseif t == 'boolean' then
    out[#out + 1] = tostring(v)
  elseif t == 'table' then
    if #v > 0 or next(v) == nil then
      out[#out + 1] = '['
      for i = 1, #v do
        if i > 1 then
          out[#out + 1] = ','
        end
        enc(v[i], out)
      end
      out[#out + 1] = ']'
    else
      out[#out + 1] = '{'
      local first = true
      for k, x in pairs(v) do
        if not first then
          out[#out + 1] = ','
        end
        first = false
        out[#out + 1] = esc(tostring(k)) .. ':'
        enc(x, out)
      end
      out[#out + 1] = '}'
    end
  else
    out[#out + 1] = 'null'
  end
end

local W = require(pre .. 'world')
local data = require('scripts.wayfinder.logic.data').new({ prefix = pre })
local idx = data:index()
local loc = require(pre .. 'locations')
local cats = require('scripts.wayfinder.logic.categories')

local res = { spaces = {}, doors = {}, groups = {}, loc = {} }
for k in pairs(W.spaces) do
  if k ~= '@ext' then
    res.spaces[#res.spaces + 1] = k
  end
end
table.sort(res.spaces)
for i = 1, #W.node_space do
  local e = W.edges[i] or {}
  for j = 1, #e, 3 do
    if e[j + 2] == 'door' then
      local to = e[j]
      res.doors[#res.doors + 1] = { W.node_space[i], W.node_space[to], W.node_x[to], W.node_y[to] }
    end
  end
end
-- A start that waits for the quest itself can never be the way into it.
local function ownProgress(o, ids)
  for _, r in ipairs(o.requires or {}) do
    if r.type == 'journal' and (r.value or 0) > 0 and (r.op or '>='):match('^[>=]') then
      for _, id in ipairs(ids) do
        if r.id == id then
          return true
        end
      end
    end
  end
  return false
end
local function opening(g)
  local order, first = { g.start or g.ids[1] }, nil
  for _, id in ipairs(g.ids) do
    order[#order + 1] = id
  end
  for _, id in ipairs(order) do
    local q = data:quest(id)
    for _, o in ipairs(q and q.start and q.start.objectives or {}) do
      if not ownProgress(o, g.ids) then
        return o
      end
      first = first or o
    end
  end
  return first
end
-- Start steps that open the quest on other terms than the first one (overrides: `_ways`, or `way: true` in a step).
local function otherWays(g, main)
  local ways = {}
  for _, id in ipairs(g.ids) do
    local q = data:quest(id)
    for i, o in ipairs(q and q.start and q.start.objectives or {}) do
      if o.way and o ~= main then
        o.step = i
        o.quest = id ~= (g.start or g.ids[1]) and id or nil
        ways[#ways + 1] = o
      end
    end
  end
  return ways
end
local function locate(o)
  for i, t in ipairs(o.targets) do
    if i <= 8 then
      res.loc[t] = loc.get(t)
    end
  end
end
local gids = {}
for gid in pairs(idx.groups) do
  gids[#gids + 1] = gid
end
table.sort(gids)
for _, gid in ipairs(gids) do
  local g = idx.groups[gid]
  local o = not g.hidden and not g.unobtainable and opening(g)
  -- nothing in this edition can open the quest: not one to look for (House Redoran's duel in the French game, where
  -- Bolvyn Venim has only his arena greeting)
  if o then
    local ways = otherWays(g, o)
    res.groups[gid] = {
      cat = cats.forGroup({ id = gid, ids = g.ids, mainland = g.mainland }),
      obj = o,
      ways = #ways > 0 and ways or nil,
    }
    locate(o)
    for _, way in ipairs(ways) do
      locate(way)
    end
  end
end
local out = {}
enc(res, out)
io.write(table.concat(out))
