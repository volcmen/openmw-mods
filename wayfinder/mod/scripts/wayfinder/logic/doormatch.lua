-- Which loaded door stands for a door node of the world graph (pure Lua 5.1).
-- Mods move doors and replace their records, so neither the position nor the record id is enough on its own:
-- a door counts when it stands at the node (any record) or is the same record moved nearby, and leads to the same place.
local Compass = require('scripts.wayfinder.logic.compass')
local M = {}

M.MATCH = 250 -- any record this close to the node can be the door
M.MOVED = 2000 -- the node's own record can be moved by a mod this far

-- true: this is the door, false: it is not, nil: it could be, but the game does not tell where it leads
local function matches(door, node, leadsTo)
  if door.enabled == false then
    return false
  end
  local p = door.position
  local dist = Compass.dist3d(p, { x = node.x, y = node.y, z = node.z or p.z })
  local same = node.ref ~= nil and door.recordId:lower() == node.ref
  if dist >= (same and M.MOVED or M.MATCH) then
    return false
  end
  local dest = node.dest
  local to = dest and leadsTo(door)
  if not to then
    return same and dist < M.MATCH or nil
  end
  if not to.teleport then
    return false
  end
  if not to.space then
    return nil
  end
  if to.space ~= dest.space then
    return false
  end
  -- All exterior cells share '@ext'. Compare the exit point as well when several doors of a room could be copies of
  -- the same record.
  if to.space == '@ext' and to.x and dest.x and Compass.dist2d(to.x, to.y, dest.x, dest.y) > M.MOVED then
    return nil
  end
  return true
end

--- Is the door of `node` among the loaded doors? true / false, nil when there is not enough evidence to say no.
-- @param doors    array of objects with position, recordId, enabled
-- @param node     { x, y, z?, ref? = record id (lowercase), dest? = { space, x, y } }
-- @param leadsTo  function(door) -> { teleport = bool, space = key of a known space | nil, x, y }, nil when unreadable
function M.present(doors, node, leadsTo)
  local any, uncertain = false, false
  for _, d in ipairs(doors) do
    any = true
    local ok, here = pcall(matches, d, node, leadsTo)
    if ok and here then
      return true
    end
    uncertain = uncertain or not ok or here == nil
  end
  if any and not uncertain then
    return false
  end
  return nil
end

return M
