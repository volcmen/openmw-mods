-- Every reason a quest is locked reads as a sentence with the names of the installed game.
local H = dofile('tests/helper.lua')
local LockText = require('scripts.wayfinder.logic.locktext')
local Text = require('scripts.wayfinder.logic.text')
local State = require('scripts.wayfinder.logic.state')
local data = require('scripts.wayfinder.logic.data').new({ prefix = H.dataPrefix })

local names = {
  faction = function(id)
    return '<' .. id .. '>'
  end,
  actor = function(id)
    return '<' .. id .. '>'
  end,
}
local function key(lock)
  local got, args
  LockText.describe(lock, function(k, a)
    got, args = k, a or {}
    return k
  end, names)
  return got, args
end
local function global(name, need, current, op)
  return { kind = 'global', name = name, need = need, current = current, op = op or '==' }
end

H.eq(key(global('pcwerewolf', 1, 0)), 'wf_lock_wolf')
H.eq(key(global('pcwerewolf', 1)), 'wf_lock_wolf_pending')
H.eq(key(global('vampclan', 1)), 'wf_lock_pending', 'not read from the game yet')
for value, clan in ipairs({ 'aundae', 'berne', 'quarra' }) do
  local k, args = key(global('vampclan', value, 0))
  H.eq(k .. args.clan, 'wf_lock_clan<clan ' .. clan .. '>', 'clan ' .. value)
end
local _, freed = key(global('freedslavescounter', 30, 4, '>'))
H.eq(freed.need, 31, 'more than 30')
_, freed = key(global('freedslavescounter', 30, 4, '>='))
H.eq(freed.need, 30, 'at least 30')
H.eq(key(global('skaalattack', 1, 0)), 'wf_lock_skaal')
H.eq(key(global('colonystate', 2, 1)), 'wf_lock_colony')
H.eq(key(global('plagueactivate', 1, 0)), 'wf_lock_plague')
H.eq(key(global('othermod', 2, 1)), 'log_locked_after', 'unknown global')

local k, side = key({ kind = 'choice', source = 'co_choice', current = 40, name = 'x' })
H.eq(k .. side.name, 'wf_lock_side<falco galenus>')
k, side = key({ kind = 'choice', source = 'co_choice', current = 50, name = 'x' })
H.eq(k .. side.name, 'wf_lock_side<carnius magius>')
H.eq(key({ kind = 'choice', source = 'other', current = 50, name = 'x' }), 'wf_lock_choice')
for _, kind in ipairs({ 'rival', 'faction', 'rank', 'report' }) do
  H.eq(key({ kind = kind, name = 'x' }), 'wf_lock_' .. kind)
end
H.eq(key({ kind = 'journal', op = '==', name = 'x' }), 'wf_lock_exact')
H.eq(key({ kind = 'journal', op = '>=', name = 'x' }), 'wf_lock_stage')
H.eq(key({ kind = 'journal', op = '<', name = 'x' }), 'log_locked_after')
H.eq(key({ kind = 'expelled', name = 'x' }), 'log_locked_after')

-- faction names of the four editions
H.eq(Text.factionName('de la guilde des Voleurs'), 'Guilde des Voleurs')
H.eq(Text.factionName("de l'Ordre des Lames"), 'Ordre des Lames')
H.eq(Text.factionName('du Temple'), 'Temple')
H.eq(Text.factionName('des Cendrais'), 'Cendrais')
H.eq(Text.factionName(" Compagnie de l'Empire oriental"), "Compagnie de l'Empire oriental")
H.eq(Text.factionName('Great House Hlaalu'), 'Great House Hlaalu')
H.eq(Text.factionName('Великий Дом Хлаалу'), 'Великий Дом Хлаалу')
H.eq(Text.factionName('Das Sechste Haus'), 'Das Sechste Haus')

-- every lock of the real data gets a text and leaves no placeholder, in every interface language
local I18n = require('scripts.wayfinder.logic.i18n')
local actor = function(id)
  return data:name(id) or Text.humanize(id)
end
local st = State.new({
  data = data,
  showBlocked = function()
    return true
  end,
})
st:resync({ co_choice = { stage = 50, started = true } })
st:setFactions({ 'redoran', 'fighters guild' }, { redoran = 0, ['fighters guild'] = 0 }, {})
st:setGlobals(
  { pcwerewolf = 0, vampclan = 0, freedslavescounter = 0, skaalattack = 0, colonystate = 0 },
  true
)
local faction = function(id)
  return st:factionLabel(id)
end
for lang in pairs(I18n.tables) do
  I18n.configure(lang)
  local broken, count = nil, 0
  for _, g in ipairs(st:unstartedGroups()) do
    for _, l in ipairs(g.locked) do
      local text = LockText.describe(l, I18n.get, { faction = faction, actor = actor })
      count = count + 1
      if text:find('[{}]') or text == '' then
        broken = broken or (g.id .. ': ' .. text)
      end
    end
  end
  H.eq(broken, nil, lang .. ': complete sentences')
  H.ok(count > 50, lang .. ': locks checked')
end

H.done('test_locktext')
