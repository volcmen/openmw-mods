-- Apply to a freshly loaded copy of the settings. Never overwrite the player's preferences.
local P = {}
P.items = { 'wf_custom', 'wf_minimal', 'wf_classic', 'wf_full', 'wf_explorer' }

function P.apply(cfg)
  local p = cfg.guidanceProfile
  if p == 'wf_minimal' or p == 'wf_explorer' then
    cfg.enableCompass, cfg.enableMarker, cfg.showSecondary, cfg.pathMode = false, false, false, 'off'
    cfg.notifyHere = false
  elseif p == 'wf_classic' or p == 'wf_full' then
    cfg.enableCompass, cfg.enableMarker, cfg.notifyHere = true, true, true
    cfg.showSecondary = p == 'wf_full'
    cfg.pathMode = p == 'wf_full' and 'always' or 'spell'
  end
end
return P
