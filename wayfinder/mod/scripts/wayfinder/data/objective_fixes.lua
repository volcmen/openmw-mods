-- Objective corrections applied when quest packs are decoded, for every locale (logic/questpack.lua).
-- Only for what the game files do not say in a readable way (counters, a wait, several stones at one stage). A condition
-- that the generator loses belongs in tools/build_quests.py, a single wrong step in overrides/: a fix here is tied to a
-- hash of the generated rule and has to be keyed again whenever that rule changes.
-- Keyed by objective rule id (the hash shared by data/rules and data/<locale>/quests). The id of one locale is enough:
-- the other locales' rows of the same game rule (same dialogue, stage, targets) get the fix too (logic/questpack.lua).
--   requires : added to the objective's requirements (all must hold)
--   action, any, targets : replace the generated ones
--   hintIf : { [generated English hint] = better hint }; applied only when the row still has that text, so native
--            translations keep theirs (overlay locales translate the new text in data/<locale>/extra.lua)
--
-- The Skaal Test of Loyalty (bm_stones): each stage lists the stones still to visit, but the generic "Activate the
-- <X> Stone" rows carry no condition, so a stone whose ritual is done kept being offered (e.g. stage 66 after the
-- Ritual of Beasts). A stone counts as done once its ritual quest reaches 100 (bm_beasts also 105). The rows that
-- already require the ritual's last step (== 40/50) are left alone.
-- Script conditions on another quest, read from the scripts that write the journal step:
-- Pilgrimages of the Four Corners (shrinealdsotha, vampiremolag): Ald Sotha counts only after Dagon Fel (Malacath),
-- Bal Ur only after both; UESP lists the same order (Malacath -> Mehrunes Dagon -> Molag Bal of the House of Troubles).
-- House Hlaalu writs (writalen, writberano, writhloggar): the kill is logged only once TR08_Hlaalu is at 70 or later.
local function journalAtLeast(...)
  local r = {}
  for i = 1, select('#', ...), 2 do
    r[#r + 1] = { type = 'journal', id = select(i, ...), op = '>=', value = select(i + 1, ...) }
  end
  return { requires = r }
end
-- `closing`: the ritual step at which the stone's own gated row ("ritual at 40/50 -> activate the stone") takes over;
-- the generic row steps aside there so the stone is not listed twice.
local function ritualOpen(id, closing)
  local r = { { type = 'journal', id = id, op = '<', value = 100 } }
  if closing then
    r[2] = { type = 'journal', id = id, op = '~=', value = closing }
  end
  return { requires = r }
end
-- Stage additions: `stages = { [quest] = { at = { stages }, rows = { rule ids }, gated = { rule ids } } }` adds a pack
-- row to a stage: `rows` when no unconditioned row there has the same first target, `gated` when that exact row is
-- missing. Each stone script sets BM_Stones to a fixed stage (Water 60, Earth 62, Trees 64, Beasts 66, Sun 68, Wind 70), so the stage only
-- says which stone was done last; the generated stages list only some stones (stage 62 has no Water). Every stage 60-70 gets all six, each shown while its ritual is open (see above).
-- Under Siege (co_13): Falco takes the Tattered Note only once ColonyNord is 10, i.e. all ten fake Skaal in Raven
-- Rock Mine are dead (his INFO checks the global before the note; UESP 'Bloodmoon:Under Siege' lists them). Before
-- that he keeps repeating "go into the mine" even with the note in hand. Six of them are the mine's _b copies; the
-- plain records stand outside for Drastic Measures (co_13a).
local colonyNords = {}
for _, nord in ipairs({
  'alfbrand_b',
  'audmund_b',
  'balfring',
  'bryngrim_b',
  'eifid',
  'fjorkvar',
  'ormvard_b',
  'toralf_b',
  'valgeir_b',
  'vigunn',
}) do
  colonyNords[#colonyNords + 1] = { type = 'dead', id = nord, count = 1 }
end
-- Steps whose dialogue needs a script counter or a wait the generated rule does not show (the INFO checks a global or
-- one of the speaker's local variables): the hint says what is still needed, so the step no longer sends the player to
-- an NPC who has nothing to say yet.
local function hintOnly(old, new)
  return { hintIf = { [old] = new } }
end
local function needs(...)
  local r = {}
  for i = 1, select('#', ...) do
    local g = select(i, ...)
    r[#r + 1] = { type = 'journal', id = g[1], op = g[2], value = g[3] }
  end
  return { requires = r }
end
local fixes = {
  ['aefc20458a37439e'] = ritualOpen('bm_beasts', 50),
  ['6fb366b2c6fd34d7'] = ritualOpen('bm_beasts', 50),
  ['265ef52066bfb10f'] = ritualOpen('bm_earth', 50),
  ['d0ede4d5d21ba7a8'] = ritualOpen('bm_earth', 50),
  ['bff01028cedc12fa'] = ritualOpen('bm_trees', 40),
  ['845133be77aa7b09'] = ritualOpen('bm_sun', 40),
  ['bec87a0533b8cb93'] = ritualOpen('bm_sun', 40),
  ['75dcf5bd3e3ca008'] = ritualOpen('bm_wind', 50),
  ['fd25031c54891542'] = ritualOpen('bm_wind', 50),
  ['23cd44e250370560'] = ritualOpen('bm_water'),
  -- Razing the Forest: Unel Lloran is led to the roots in the abandoned mine shaft (colonyUnel); the rule has no
  -- destination of its own
  ['d104d96aa9a937f2'] = { escortTo = 'act_ex_colony_root_3' },
  ['1a2396948c5d9ac1'] = { requires = colonyNords },
  ['12eff33fc265e7cc'] = { requires = colonyNords },
  -- the French edition's own dialogue ids
  ['e83a310e387f8cf1'] = { requires = colonyNords },
  ['4e414ba150e63d40'] = { requires = colonyNords },
  -- Escorts the generated rules give no destination: the cell whose GetPCCell check ends the escort, or the NPC
  -- the companion must reach (GetDistance), read from each escort script
  ['bcb0b0166fd560bd'] = { escortTo = { cell = 'koal cave' } },
  ['09ab03abf6ce42ee'] = { escortTo = { cell = 'ebonheart, hawkmoth legion garrison' } },
  ['7cdd57e187d883a3'] = { escortTo = { cell = 'fort frostmoth, imperial cult shrine' } },
  ['9a62a4672dbd0a6b'] = { escortTo = { cell = 'ebonheart, argonian mission' } },
  ['d68089e3652b33c9'] = { escortTo = { cell = "balmora, vorar helas' house" } },
  ['710f470532a8fd9a'] = { escortTo = { cell = "vivec, jobasha's rare books" } },
  ['0ed51b4bce1dcdbb'] = { escortTo = { cell = "zainab camp, ashkhan's yurt" } },
  ['fe956338d027a541'] = { escortTo = { cell = "zainab camp, ashkhan's yurt" } },
  ['11c7578def288a69'] = { escortTo = { cell = 'maar gan, shrine' } },
  ['087046fab9fb48e3'] = { escortTo = { cell = 'ald velothi, outpost' } },
  ['2adeec28fc95da8c'] = { escortTo = { cell = 'ald velothi, outpost' } },
  ['aeb8be1eb120d383'] = { escortTo = { cell = "sterdecan's farmhouse" } },
  ['6cadccc480b0cbe0'] = { escortTo = { cell = 'pelagiad, halfway tavern' } },
  ['9f54884e347d9ef6'] = { escortTo = 'novor drethan' },
  ['4dcf04b9a1d019ae'] = { escortTo = 'athyn sarethi' },
  ['7f1d6417893642ae'] = { escortTo = 'remasa othril' },
  ['c30f75860301f6a6'] = { escortTo = 'galyn arvel' },
  -- these scripts end the escort once the player is no longer in the cell: lead the companion out of it
  ['5e678237a24be153'] = {
    hintIf = {
      ['Escort Frelene Acques to Vivec, Hlaalu Prison Cells.'] = 'Escort Frelene Acques out of the Hlaalu Prison Cells in Vivec.',
    },
  },
  ['f197550f7dd279a8'] = {
    hintIf = {
      ['Escort Sondaale of Shimmerene to Telasero, Lower Level.'] = 'Escort Sondaale of Shimmerene out of Telasero.',
    },
  },
  -- Jobasha's thanks (FreedSlavesCounter > 30, counted by the slave scripts when a slave is freed)
  ['fe9f50250c949ae4'] = hintOnly(
    'Talk to Jobasha about "Twin Lamps".',
    'Free more than 30 slaves, then talk to Jobasha about "Twin Lamps".'
  ),
  -- Arnsa Thendas sells the Droth Dagger for 600 gold (PCGold >= 600, removed in the result)
  ['491891d3b9453b23'] = { requires = { { type = 'gold', count = 600 } } },
  -- Svenja reports the mead and the pelts after 7 and 5 days (localdaysPassed)
  ['d2d09a72efc330d1'] = hintOnly(
    'Talk to Svenja Snow-Song about "mead hall business" (choose: "Order mead from Skyrim").',
    'Wait 7 days, then talk to Svenja Snow-Song about "mead hall business" (choose: "Order mead from Skyrim").'
  ),
  ['14541668323a3a7f'] = hintOnly(
    'Talk to Svenja Snow-Song about "mead hall business" (choose: "Send out hunters to kill snow bears and snow wolves, and return with their pelts").',
    'Wait 5 days, then talk to Svenja Snow-Song about "mead hall business" (choose: "Send out hunters to kill snow bears and snow wolves, and return with their pelts").'
  ),
  -- Yagrum Bagarn needs a day with the artifact (dayspassed >= 1)
  ['efb950b11b2ded4b'] = hintOnly(
    'Give Unique Dwemer Artifact to Yagrum Bagarn (ask about "mythopoeic enchantments") (choose: "Please activate Wraithguard.").',
    'Wait a day while Yagrum Bagarn studies the artifact, then give him the Unique Dwemer Artifact (ask about "mythopoeic enchantments") (choose: "Please activate Wraithguard.").'
  ),
  ['1c49f8f2a522acea'] = hintOnly(
    'Give Unique Dwemer Artifact to Yagrum Bagarn (ask about "mythopoeic enchantments") (choose: "Please activate Wraithguard.").',
    'Wait a day while Yagrum Bagarn studies the artifact, then give him the Unique Dwemer Artifact (ask about "mythopoeic enchantments") (choose: "Please activate Wraithguard.").'
  ),
  ['5e64dacdd235ad1b'] = hintOnly(
    'Give Unique Dwemer Artifact to Yagrum Bagarn (ask about "mythopoeic enchantments") (choose: "Please activate Wraithguard").',
    'Wait a day while Yagrum Bagarn studies the artifact, then give him the Unique Dwemer Artifact (ask about "mythopoeic enchantments") (choose: "Please activate Wraithguard").'
  ),
  ['7565bc0483228d56'] = hintOnly(
    'Give Unique Dwemer Artifact to Yagrum Bagarn (ask about "mythopoeic enchantments") (choose: "Please activate Wraithguard").',
    'Wait a day while Yagrum Bagarn studies the artifact, then give him the Unique Dwemer Artifact (ask about "mythopoeic enchantments") (choose: "Please activate Wraithguard").'
  ),
  -- Nibani Maesa judges you only on a later day: her day counter (localdaysPassed) must reach 2
  ['844933ecb0d9f13c'] = hintOnly(
    'Talk to Nibani Maesa about "My judgement" (choose: "Continue > Tell how I got corprus disease and was cured").',
    'Come back another day, then talk to Nibani Maesa about "My judgement" (choose: "Continue > Tell how I got corprus disease and was cured").'
  ),
  -- Krish opens the way upstairs only once the eight grahls are dead (trollsdead == 8)
  ['99105bb130696283'] = hintOnly(
    'Talk to Krish.',
    'Kill all eight grahls in the Caverns of Karstaag, then talk to Krish.'
  ),
  ['8833776d59d929cf'] = hintOnly(
    'Talk to Krish about "get upstairs".',
    'Kill all eight grahls in the Caverns of Karstaag, then talk to Krish about "get upstairs".'
  ),
  -- Crassius Curio promotes you only with nothing on (his INFO checks PCClothingModifier <= 0)
  ['7ff83c1ae6e72f72'] = hintOnly(
    'Talk to Crassius Curio.',
    'Take off all your clothes and armor, then talk to Crassius Curio.'
  ),
  -- Steps whose every dialogue variant needs another quest's stage, which the generated rule left out: the step is
  -- now shown as locked behind that quest instead of sending the player to an NPC who does not answer yet.
  ['74cb5f7a41ea6697'] = needs({ 'a1_v_vivecinformants', '>=', 1 }), -- a1_7huleeyainformant -> 2
  ['b7bc5d0cb878b478'] = needs({ 'a2_1_meetsulmatuul', '>=', 60 }), -- a2_2_6thhouse -> 2
  ['07112c806c5767a5'] = needs({ 'a2_1_meetsulmatuul', '>=', 60 }), -- a2_2_6thhouse -> 5
  ['161a6f425d037693'] = needs({ 'a2_1_meetsulmatuul', '>=', 60 }), -- a2_2_6thhouse -> 5
  ['31ce55052e647bbd'] = needs({ 'a2_1_meetsulmatuul', '>=', 60 }), -- a2_2_6thhouse -> 5
  ['8dc8de3165a3c9c3'] = needs({ 'a2_1_meetsulmatuul', '>=', 60 }), -- a2_2_6thhouse -> 7
  ['05b63b4946903bca'] = needs({ 'a2_6_incarnate', '>=', 1 }), -- b1_unifyurshilaku -> 5
  ['97ef566e196bedba'] = needs({ 'a2_6_incarnate', '>=', 50 }), -- b3_zainabbride -> 4
  ['36063d22bc5e8023'] = needs({ 'a2_6_incarnate', '>=', 50 }), -- b3_zainabbride -> 5
  ['774e813a60a97f60'] = needs({ 'a2_6_incarnate', '>=', 50 }), -- b5_arobarhort -> 10
  ['03cb4389d23e68fa'] = needs({ 'a2_6_incarnate', '>=', 50 }), -- b5_llethrihort -> 10
  ['bae706f2cd01df0c'] = needs({ 'a2_6_incarnate', '>=', 50 }), -- b5_morvaynhort -> 10
  ['9a998519f726ed54'] = needs({ 'a2_6_incarnate', '>=', 50 }), -- b5_ramoranhort -> 10
  ['e41c4ca262ebad91'] = needs({ 'a2_6_incarnate', '>=', 50 }), -- b5_sarethihort -> 25
  ['4366eaa617e36694'] = needs({ 'ic12_dinner', '>=', 1 }), -- ic12_benunius -> 5
  ['6f6197553c58f628'] = needs({ 'ic15_missing_not', '~=', 1 }), -- ic15_missing_limeware -> 50
  ['73ad9b8dd0fd8ac2'] = needs({ 'ic15_missing_not', '~=', 1 }), -- ic15_missing_limeware -> 50 (fr)
  ['6fb95683cb548293'] = needs({ 'ic15_missing_not', '~=', 1 }), -- ic15_missing_limeware -> 50
  ['732ea26deffd9405'] = needs({ 'ic15_missing_not', '~=', 1 }), -- ic15_missing_limeware -> 50 (fr)
  ['2068e886fb35539f'] = needs({ 'ic16_haunting_not', '~=', 1 }), -- ic16_haunting -> 50
  ['aef3fc884a55edee'] = needs({ 'ic16_haunting_not', '~=', 1 }), -- ic16_haunting -> 50
  ['fbb8e0fa9d9a9019'] = needs({ 'ic17_witch_not', '~=', 1 }), -- ic17_witch -> 50
  ['71cc55932c8e070e'] = needs({ 'ic19_restless_not', '~=', 1 }), -- ic19_restless_spirit -> 50
  ['5a7f6600dd6e83fe'] = needs({ 'tg_ss_enamor', '>=', 100 }), -- tg_ss_greedyslaver -> 10
  ['8648b9917d018af7'] = needs({ 'tg_ss_enamor', '>=', 100 }), -- tg_ss_greedyslaver -> 10 (fr)
  ['6a614ff239beaf0c'] = needs({ 'town_tel_vos', '>=', 10 }), -- town_tel_vos_ashur -> 5
  ['928d490f5d60432a'] = journalAtLeast('tt_dagonfel', 100),
  ['ae13ea9528b1abf4'] = journalAtLeast('tt_dagonfel', 100, 'tt_aldsotha', 100),
  ['594c93124ea5b86f'] = journalAtLeast('tr08_hlaalu', 70),
  ['6f42ce7ddd53b238'] = journalAtLeast('tr08_hlaalu', 70),
  ['a3e96773764e9896'] = journalAtLeast('tr08_hlaalu', 70),
}
fixes.stages = {
  bm_stones = {
    at = { 60, 62, 64, 66, 68, 70 },
    rows = {
      '23cd44e250370560',
      '265ef52066bfb10f',
      'bff01028cedc12fa',
      'aefc20458a37439e',
      '845133be77aa7b09',
      '75dcf5bd3e3ca008',
    },
    -- the gated closing rows (Earth 50, Trees 40, Beasts 50, Sun 40, Wind 50), added where the stage lacks them
    gated = {
      '7ce56b28e5481d11',
      'efb080b858483fe2',
      '811a884f33ed1f0e',
      'c6464e0a4e817b14',
      '95d830e2c8b42ee8',
    },
  },
  -- Stages that stay without a step on purpose (dead ends in the game's own dialogue, so nothing is added):
  -- Bal Molagmer, The Dwemer Goblet 60: Stacey's INFO for == 60 (no result) answers before the one that writes 100, and
  -- Danso Indules refuses at 60 too; no other record writes TG_SS_ChurchPolice.
  -- Ahnassi 90: the "share a gift" INFO for >= 90 (no result) answers before every robe INFO; no record leaves 90.
}
-- Apply before translation and area discovery, to each pack's own objects.
function fixes.wolfGiver(stages)
  for n, stage in pairs(stages) do
    local objs = stage.objectives
    for i = #objs, 1, -1 do
      local obj = objs[i]
      -- RitualTransform is started at 105. Its generated two-kill rule
      -- never describes the ritual. Stage 90 has a dedicated heart step.
      if n <= 105 and obj.src == 'script:ritualtransform' and obj.action == 'kill' then
        table.remove(objs, i)
      end
    end
  end
  -- Isobel assigns her errand at 50 and can only accept berries from 60.
  -- Get her greeting before turning in the petals, even if already held.
  if stages[50] then
    stages[50].objectives = {
      {
        src = 'info:231671119666316135',
        action = 'talk',
        targets = { 'glenmoril_witch_cave_3' },
        hintKey = 'hint_wf_isobel',
        hint = 'Talk to Isobel in the cave before giving Fallaise the petals.',
        stepKey = 'isobel_greeting',
        space = false,
        topic = false,
        choice = false,
        any = false,
        confidence = 3,
        next = 60,
        requires = {},
      },
    }
  end
  -- The petals and the berries are two errands of one stage, neither is an alternative to the other.
  for _, obj in ipairs(stages[60] and stages[60].objectives or {}) do
    obj.parallel = true
  end
end

return fixes
