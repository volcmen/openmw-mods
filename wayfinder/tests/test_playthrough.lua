-- Every quest the mod lists, played the way its steps say, against the conditions of the game's own dialogue and
-- scripts (tests/playthrough.lua, tests/fixtures/game_facts*.txt). A finding is one of:
--   early    offered as a quest to begin although the game would not begin it yet
--   locked   never offered, although its own conditions are met
--   barred   the game has another way into the quest, and there the mod still waits for the terms of the first one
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
  ['stuck ms_bouncer_galms 50.0'] = 'his part is over; the quest goes on under ms_bouncer',
  ['stuck romance_ahnassi 90.0'] = 'her line for an index of 90 and more answers before every other one',
  ['stuck mv_slavemule 101.0'] = 'Rabinna and Vorar Helas are both dead',
  -- another line answers as well, but nobody is sent there by it: the topic, the script or the person comes with the
  -- first way into the quest
  ['barred b1_unifyurshilaku start.5'] = '"need" is a topic of the quest itself',
  ['barred b6_ynglinghort start.5'] = 'the topic "Hlaalu Hortator" comes with stage 50 of the Incarnate',
  ['barred b6_drenhortator start.50'] = 'the same topic',
  ['barred b6_omanihort start.50'] = 'the same topic',
  ['barred b6_uleshort start.50'] = 'the same topic',
  ['barred b8_backdoor1 start.1'] = 'the shortcut for level 20 and reputation 50; b8_meetvivec 1 names it',
  ['barred b8_backdoor2 start.1'] = 'the same shortcut',
  ['barred b8_backdoor3 start.1'] = 'the same shortcut',
  ['barred b8_backdoor4 start.1'] = 'the same shortcut',
  ['barred b8_backdoor5 start.1'] = 'the same shortcut',
  ['barred b8_backdoor6 start.1'] = 'the same shortcut',
  ['barred b8_meetvivec start.1'] = 'a councilor of House Redoran only speaks of it on the way to the Hortator',
  ['barred b8_meetvivec start.30'] = 'the same shortcut',
  ['barred bm_bearhunt2 start.10'] = 'the dreams only run from stage 30 of the Skaal attack (WereCheckScript)',
  ['barred bm_frostgiant2 start.10'] = 'the same script',
  ['barred co_11 start.30'] = 'the guards can be asked before the order; the order comes first',
  ['barred co_6 start.20'] = 'a topic of the quest itself',
  ['barred co_6 start.70'] = 'a topic of the quest itself',
  ['barred co_8 start.10'] = 'a topic of the quest itself',
  ['barred co_8a start.10'] = 'a topic of the quest itself',
  ['barred co_8a start.30'] = 'a topic of the quest itself',
  ['barred fg_egg_poachers start.1'] = 'Eydis Fire-Eye pays for the rat hunt first, in the same talk',
  ['barred ic12_dinner start.1'] = 'waits for ic11_shirt_not 5, which nothing in the game writes',
  ['barred tr_blade start.30'] = 'a topic of the quest itself',
  ['barred tr_blade start.35'] = 'the same',
  -- the player said no: the last line in the journal is the end unless they kill for it
  ['stuck da_mephala 30.0'] = 'the errand was declined',
  ['stuck mv_lostring 30.0'] = 'fetching the ring was declined',
  ['stuck mv_richpilgrim 30.0'] = 'the escort was declined',
  ['stuck mv_wanderingpilgrim 40.0'] = 'the escort was declined',
}
-- the dialogue of these editions does not have the case
local absent = {
  de = { ['stuck mv_richpilgrim 30.0'] = true, ['barred co_11 start.30'] = true },
  fr = { ['stuck mv_lostring 30.0'] = true, ['barred co_8 start.10'] = true },
}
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
