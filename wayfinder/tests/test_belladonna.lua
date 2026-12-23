-- The ripe berries marker: the nearest patch first, picked patches rechecked without moving the marker.
local H = dofile('tests/helper.lua')
local Belladonna = require('scripts.wayfinder.logic.belladonna')

local berries, asked = Belladonna.new(), {}
local from = { space = '@ext', x = -185000, y = 176500 } -- next to Eddard Barrow, then Jolgeirr Barrow
local function targets(now)
  return berries.targets(from, {}, {}, now, function(site, seq)
    asked[#asked + 1] = { site = site, seq = seq }
  end)
end
local function answer(now, points)
  local last = asked[#asked]
  return berries.accept({ seq = last.seq, site = last.site, points = points }, now)
end

H.eq(targets(0)[1].berrySite, 'area', 'the nearest barrow until its plants are known')
local first = asked[1].site
H.ok(answer(0.1, {}), 'the patch is picked clean')
H.ok(targets(0.2)[1].x ~= -185119, 'go to the next barrow')
local second = asked[#asked].site
H.ok(second ~= first, 'the next barrow is asked for')
local plant = { x = -193000, y = 184400, z = 1600 }
answer(0.3, { plant })
H.eq(targets(0.4)[1], plant, 'marked plant')

-- the plants stay marked while their own answer is renewed and while the picked patch is looked at again
local shown = {}
for now = 1, 200 do
  shown[#shown + 1] = targets(now)[1] == plant
  local last = asked[#asked]
  if not last.done then
    last.done = true
    answer(now, last.site == second and { plant } or {})
  end
end
local steady = true
for _, v in ipairs(shown) do
  steady = steady and v
end
H.ok(steady, 'the marker never jumps back to a picked patch')
local rechecks = 0
for i = 3, #asked do
  rechecks = rechecks + (asked[i].site == first and 1 or 0)
end
H.ok(rechecks >= 2, 'the picked patch is still rechecked')

-- once it has grown back, it is the nearest one again
local now = 400
targets(now)
while asked[#asked].site ~= first do
  answer(now, { plant })
  now = now + 5
  targets(now)
end
local regrown = { x = -185100, y = 176500, z = 880 }
H.ok(answer(now, { regrown }), 'new plants are news')
H.eq(targets(now)[1], regrown, 'back to the nearest patch')

berries.reset()
H.eq(targets(now)[1].berrySite, 'area', 'a loaded save starts over')

H.done('test_belladonna')
