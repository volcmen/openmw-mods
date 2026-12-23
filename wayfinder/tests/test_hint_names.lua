-- The hand-written hints name people and items the way each edition of the game does.
local H = dofile('tests/helper.lua')
local U = require('scripts.wayfinder.logic.utf8x')
local I18n = require('scripts.wayfinder.logic.i18n')
local data = require('scripts.wayfinder.logic.data').new({ prefix = H.dataPrefix })
local strings = I18n.tables[H.locale]

local WITCH = 'glenmoril_witch_cave'
local actors = {
  hint_wf_isobel = { WITCH .. '_3', WITCH .. '_2' },
  hint_wf_berries = { WITCH .. '_3' },
  hint_wf_plant = { WITCH .. '_3' },
  hint_wf_barrow = { WITCH .. '_3' },
  hint_wf_ritual_heart = { WITCH },
  wf_isobel_restored = { WITCH .. '_3', WITCH },
  wf_isobel_given = { WITCH .. '_3', WITCH },
  wf_isobel_missing = { WITCH .. '_2', WITCH .. '_3' },
  wf_isobel_failed = { WITCH .. '_3' },
  wf_curse_over = { 'thormoor gray-wave', 'geilir the mumbling' },
  wf_curse_report = { 'thormoor gray-wave', 'geilir the mumbling' },
  wf_curse_help = { 'geilir the mumbling', 'misc_skull_oddfrid' },
  wf_curse_skull = { 'geilir the mumbling', 'misc_skull_oddfrid' },
  wf_curse_lift = { 'thormoor gray-wave', 'geilir the mumbling' },
  wf_darts_sell = { 'aengoth' },
  wf_darts_keep = { 'aengoth' },
  wf_kaye_staff = { 'kaye' },
  wf_picks = { 'falco galenus' },
  wf_garding = { 'garding' },
  wf_giras = { 'giras indaram' },
  wf_seler = { 'seler favelnim' },
  wf_seler_alt = { 'seler favelnim', 'falco galenus' },
  wf_hroldar = { 'hroldar the strange_b' },
  wf_tadera = { 'tadera andules' },
  wf_ahnia = { 'ahnia' },
  wf_ahnia_talk = { 'ahnia' },
  wf_elbert = { 'elbert nermarc' },
  wf_dilborn = { 'drathas nerus', 'melur savil', 'alam merys', 'thrud', 'dilborn' },
  wf_drerel = { 'drerel indaren', 'falanu indaren' },
}
-- full names where the hint uses them, and items whose whole name matters
local whole = {
  wf_giras = { 'giras indaram' },
  wf_tadera = { 'tadera andules' },
  wf_elbert = { 'elbert nermarc' },
  wf_dilborn = { 'drathas nerus', 'melur savil', 'alam merys' },
  wf_darts_sell = { 'dart_uniq_judgement' },
  wf_darts_keep = { 'dart_uniq_judgement' },
  wf_kaye_staff = { 'silver staff of shaming' },
}

--- A word without its ending, so that declined forms match ("Хролдар" in "Хролдаром").
local function stem(word)
  local chars = {}
  for c in U.lower(word):gmatch('[%z\1-\127\194-\244][\128-\191]*') do
    chars[#chars + 1] = c
  end
  return table.concat(chars, '', 1, math.min(#chars, math.max(3, #chars - 2))), #chars
end
local function check(key, word)
  local s, n = stem(word)
  if n > 3 then
    H.ok(U.lower(strings[key]):find(s, 1, true), key .. ': ' .. word)
  end
end

for key, ids in pairs(actors) do
  for _, id in ipairs(ids) do
    check(key, data:name(id):match('^%S+'))
  end
end
for key, ids in pairs(whole) do
  for _, id in ipairs(ids) do
    -- the English data spells the dart "Judgment" and its topic "Judgement"
    if not (H.locale == 'en' and id == 'dart_uniq_judgement') then
      for word in data:name(id):gsub("%a'", ' '):gmatch('%S+') do
        check(key, word)
      end
    end
  end
end
check('wf_ahnia_talk', data:name('ten-tongues_weerhat'):match('%S+$'))

H.done('test_hint_names')
