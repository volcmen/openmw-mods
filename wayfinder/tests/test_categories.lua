local H = dofile('tests/helper.lua')
local C = require('scripts.wayfinder.logic.categories')
H.eq(C.classify('a1_1_findspymaster', 'Report to Caius Cosades'), 'main', 'main a1')
H.eq(C.classify('c3_destroydagoth', 'x'), 'main', 'main c3')
H.eq(C.classify('urshilaku_nerevarine', ''), 'main', 'nerevarine suffix')
H.eq(C.classify('hlaalu_hortator', ''), 'main', 'hortator beats house')
H.eq(C.classify('tr_dbattack', 'Dark Brotherhood Attacks'), 'tribunal', 'tribunal')
H.eq(C.classify('tr07_guard', 'Disloyalty Among the Guards'), 'tribunal', 'tr07')
H.eq(C.classify('bm_morale', 'Rebellion at Frostmoth'), 'bloodmoon', 'bloodmoon')
H.eq(C.classify('mt_db_contact'), 'mages', 'id override')
H.eq(C.classify('mt_writbaladas', 'Morag Tong: Writ for Baladas'), 'moragtong', 'morag tong')
H.eq(C.classify('ms_hannat', 'Hannat Zainsubani'), 'misc', 'misc')
H.eq(C.classify(nil, nil), 'misc', 'nil safe')
-- quests that several journal ids share are grouped under their title: the ids say what they are. Asked with the groups
-- of a real state, not started and started, as the quest list does
if pcall(require, H.dataPrefix .. 'quests_index') then
  local data = require('scripts.wayfinder.logic.data').new({ prefix = H.dataPrefix })
  local state = require('scripts.wayfinder.logic.state').new({
    data = data,
    showBlocked = function()
      return true
    end,
  })
  state:resync({})
  local chapters =
    { 'a2_3_corpruscure', 'a2_1_meetsulmatuul', 'a1_11_zainsubaniinformant', 'a2_4_milogone', 'c0_act_c' }
  for _, id in ipairs(chapters) do
    local gid = data:groupOf(id)
    local group = gid and state:unstartedGroup(gid)
    if group then
      H.eq(C.forGroup(group), 'main', 'main quest chapter, not started: ' .. id)
      local later = require('scripts.wayfinder.logic.state').new({ data = data })
      later:resync({ [id] = { stage = 1, started = true, finished = false } })
      H.eq(C.forGroup(later:group(gid)), 'main', 'main quest chapter, started: ' .. id)
    end
  end
  -- no quest of the main story, a faction or an expansion is left under "Miscellaneous"
  for _, group in ipairs(state:unstartedGroups()) do
    local kind = C.forGroup(group)
    for _, id in ipairs(kind == 'misc' and group.started or {}) do
      H.eq(C.classify(id), 'misc', group.id .. ' by its journal id ' .. id)
    end
  end
end
-- language independence: classification uses ids only, and equals the golden English-build result for every group
local golden = dofile('tests/fixtures/categories_golden.lua')
local ok, idx = pcall(require, H.dataPrefix .. 'quests_index')
if ok then
  local counts, n = {}, 0
  for gid, g in pairs(idx.groups) do
    local k = C.classify(gid)
    H.ok(C.RANK[k], 'valid category for ' .. gid)
    H.eq(C.classify(gid, g.name), k, 'name is ignored: ' .. gid)
    if golden[gid] then
      H.eq(k, golden[gid], 'same category as the English build: ' .. gid)
      n = n + 1
    end
    if not g.hidden then
      counts[k] = (counts[k] or 0) + 1
    end
  end
  H.ok(n >= 580, 'golden covers the data (' .. n .. ' groups)')
  for _, k in ipairs({
    'main',
    'tribunal',
    'bloodmoon',
    'houses',
    'fighters',
    'mages',
    'thieves',
    'temple',
    'cult',
    'legion',
    'moragtong',
    'daedric',
    'vampire',
  }) do
    H.ok((counts[k] or 0) > 0, 'category populated: ' .. k)
  end
end
H.done('test_categories')
