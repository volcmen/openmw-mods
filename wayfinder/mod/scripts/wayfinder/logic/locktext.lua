-- Why a quest cannot be started, in the player's words (pure Lua 5.1). Locks come from State:unstartedGroups.
local M = {}

-- values of the VampClan global (Vampire_Aundae, Vampire_Berne and Vampire_Quarra set it)
local CLANS = { 'clan aundae', 'clan berne', 'clan quarra' }
-- CO_Choice, the side taken in the East Empire Company
local SIDES = { [40] = 'falco galenus', [50] = 'carnius magius' }

local function globalText(l, tr, names)
  if l.name == 'pcwerewolf' then
    return tr(l.current == nil and 'wf_lock_wolf_pending' or 'wf_lock_wolf')
  elseif l.current == nil then
    return tr('wf_lock_pending')
  elseif l.name == 'vampclan' and CLANS[l.need] then
    return tr('wf_lock_clan', { clan = names.faction(CLANS[l.need]) })
  elseif l.name == 'freedslavescounter' then
    return tr('wf_lock_freed', { have = l.current, need = l.op == '>' and l.need + 1 or l.need })
  elseif l.name == 'skaalattack' then
    return tr('wf_lock_skaal')
  elseif l.name == 'plagueactivate' then
    return tr('wf_lock_plague')
  elseif l.name == 'colonystate' then
    return tr('wf_lock_colony', { have = l.current, need = l.need })
  end
end

local BY_KIND = {
  report = 'wf_lock_report',
  choice = 'wf_lock_choice',
  rival = 'wf_lock_rival',
  faction = 'wf_lock_faction',
  rank = 'wf_lock_rank',
}
local BY_OP = { ['=='] = 'wf_lock_exact', ['>='] = 'wf_lock_stage' }

--- One sentence for a lock.
-- @param l      { kind, name, current?, need?, op?, source?, step? }: `step` is the text of the step that opens it
-- @param tr     function(key, args) -> translated text
-- @param names  { faction = function(id), actor = function(id) }: names as the installed game shows them
function M.describe(l, tr, names)
  if l.kind == 'global' then
    local text = globalText(l, tr, names)
    if text then
      return text
    end
  elseif l.kind == 'choice' and l.source == 'co_choice' and SIDES[l.current] then
    return tr('wf_lock_side', { name = names.actor(SIDES[l.current]) })
  end
  if l.step then
    return l.step
  end
  local key = BY_KIND[l.kind] or (l.kind == 'journal' and BY_OP[l.op])
  if key then
    return tr(key, { name = l.name, have = l.current, need = l.need })
  end
  return tr('log_locked_after', { list = l.name })
end

return M
