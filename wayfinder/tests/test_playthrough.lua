-- Every quest the mod lists, played the way its steps say, against the conditions of the game's own dialogue and
-- scripts (tests/playthrough.lua, tests/fixtures/game_facts*.txt). A finding is one of:
--   early    offered as a quest to begin although the game would not begin it yet
--   locked   never offered, although its own conditions are met
--   refused  the step is shown, and the game does not answer it
--   rank     as refused, and all it lacks is a faction rank that the step does not mention
--   mood     as refused, and all it lacks is a disposition that the step does not mention
--   stuck    nothing to do is shown, although the game has a way on
--   dead     a kill step for somebody who is already dead
-- Each finding has to be repaired, or reviewed and listed here with its reason. An entry that no longer matches fails
-- too, so the list cannot hide a new defect of the same step.
local H = dofile('tests/helper.lua')
local Play = require('playthrough')
if not require('scripts.wayfinder.logic.data').new({ prefix = H.dataPrefix }):load('quests_index') then
  print('test_playthrough: no generated data, skipped')
  return
end

local reviewed = {
  -- what a script hands over or a spawned person says is not in the facts
  ['refused bm_beasts 30.1'] = 'pulling the arrow out of the bear puts it into the pack (beastbearscript)',
  ['stuck bm_beasts 30.0'] = 'the same arrow',
  ['refused bm_cursedcaptain 30.1'] = 'bm_sadseer comes first; logic/outcomes.lua words that step at run time',
  ['stuck bm_cursedcaptain 30.0'] = 'the same step',
  ['stuck c0_act_c 15.0'] = 'the citadels are quests of their own; this entry only sums them up',
  -- the game itself has no way on
  ['refused ic27_oracle 1.3'] = 'only when Adusamsi Assurnarairan was freed before the errand was given',
  ['stuck a1_dreams 15.0'] = 'a journal note; the dreams go on by themselves',
  ['stuck b8_all_hortator 50.0'] = 'a summary of the three Hortator quests; b8_meetvivec has begun by then',
  ['stuck ms_bouncer_galms 50.0'] = 'his part is over; the quest goes on under ms_bouncer',
  ['stuck romance_ahnassi 90.0'] = 'her line for an index of 90 and more answers before every other one',
  ['stuck mv_slavemule 101.0'] = 'Rabinna and Vorar Helas are both dead',
  -- the player said no: the last line in the journal is the end unless they kill for it
  ['stuck da_mephala 30.0'] = 'the errand was declined',
  ['stuck mv_lostring 30.0'] = 'fetching the ring was declined',
  ['stuck mv_richpilgrim 30.0'] = 'the escort was declined',
  ['stuck mv_wanderingpilgrim 40.0'] = 'the escort was declined',
}
-- the dialogue of these editions does not have the case
local absent = { de = { ['stuck mv_richpilgrim 30.0'] = true }, fr = { ['stuck mv_lostring 30.0'] = true } }
for key in pairs(absent[H.locale] or {}) do
  reviewed[key] = nil
end

local play = Play.new(H.dataPrefix, H.locale)
local quests = play:quests()
H.ok(#quests > 400, 'the quests of the game are listed: ' .. #quests)
for _, gid in ipairs(quests) do
  play:start(gid)
  play:quest(gid)
end

local keys = {}
for key in pairs(play.found) do
  keys[#keys + 1] = key
end
table.sort(keys)
for _, key in ipairs(keys) do
  H.ok(reviewed[key], 'playthrough: ' .. key .. ' | ' .. play.found[key])
end
for key in pairs(reviewed) do
  H.ok(play.found[key], 'playthrough: reviewed entry without a finding, take it out: ' .. key)
end

H.done('test_playthrough')
