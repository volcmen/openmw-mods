-- LOAD-context script: creates Wayfinder's custom magic effect and spell when content is loaded.
-- Records created here are part of the content set, so ids are stable across saves.
local content = require('openmw.content')

-- The LOAD context has no player settings and no build-time language: the spell language follows the game content it can
-- see. Every shipped locale's names.lua is compared with the names of a few content records (potions); the best match picks
-- the strings table (fallback: Cyrillic month name -> ru, else English).
local ENGLISH = { spell_name = "Wayfinder's Sight", spell_desc = 'Reveals the way to your current quest destination as a trail in the world.' }
local function chooseStrings()
  local okL, locales = pcall(require, 'scripts.wayfinder.data.locales')
  if not okL or type(locales) ~= 'table' then return ENGLISH, 'en', 'no locales' end
  local function readName(id)
    for _, list in ipairs({ content.potions, content.miscs, content.ingredients, content.lights }) do
      local ok, r = pcall(function() return list.records[id] end)
      if ok and r and type(r.name) == 'string' and r.name ~= '' then return r.name end
    end
  end
  local Locale = require('scripts.wayfinder.logic.locale')
  local best, bestN, info = locales.default or 'en', 0, {}
  for _, l in ipairs(locales.available or {}) do
    local okN, names = pcall(require, Locale.prefix(l) .. 'names')
    local n, p = Locale.score(okN and names or nil, readName)
    info[#info + 1] = l .. '=' .. n .. '/' .. p
    if n > bestN then best, bestN = l, n end
  end
  if bestN < 2 then
    local ok, m = pcall(function() return content.gameSettings.records.sMonthMorningstar end)
    if ok and type(m) == 'string' and m:find('[\208\209]') then best = 'ru' end
  end
  local okS, strings = pcall(require, 'scripts.wayfinder.logic.strings_' .. best)
  if not okS then return ENGLISH, best, 'no strings ' .. table.concat(info, ',') end
  return strings, best, table.concat(info, ',')
end
local strings, strLocale, strInfo = chooseStrings()
print('[Wayfinder] load: spell language=' .. strLocale .. ' probe=' .. strInfo)

local EFFECT_ID = 'wayfinderssight'
local SPELL_ID = 'wayfinders_sight'

-- Template: detectkey. A custom id has no engine behaviour bound to it, so the effect does nothing on its own;
-- the player script only polls whether the spell is active.
local template = content.magicEffects.records['detectkey']
if template then
  content.magicEffects.records[EFFECT_ID] = {
    template = template,
    name = strings.spell_name,
    description = strings.spell_desc,
    icon = 'icons\\s\\tx_s_mark.dds',
    school = 'mysticism',
    harmful = false,
    allowsSpellmaking = false,
    allowsEnchanting = false,
  }
  content.spells.records[SPELL_ID] = {
    name = strings.spell_name,
    type = content.spells.TYPE.Spell,
    cost = 5,
    isAutocalc = false,
    starterSpellFlag = false,
    alwaysSucceedFlag = true,
    effects = {
      { id = EFFECT_ID, range = content.RANGE.Self, area = 0, duration = 30, magnitudeMin = 1, magnitudeMax = 1 },
    },
  }
end
