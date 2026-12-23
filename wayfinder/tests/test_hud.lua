-- The real HUD (ui/hud.lua) without the game: a pinhole camera at the origin, and the parts the HUD shows.
local H = dofile('tests/helper.lua')
local W, HIGH, FOCAL = 1600, 900, 780
require('window').install({ w = W, h = HIGH })

local pitch = 0 -- radians, positive = the player looks up; the camera always faces north (+Y)
local function vector3(x, y, z)
  return { x = x, y = y, z = z }
end
package.loaded['openmw.util'].vector3 = vector3
package.loaded['openmw.interfaces'].MWUI.templates = { textNormal = { props = { textSize = 16 } } }
package.loaded['openmw.camera'] = {
  getPosition = function()
    return vector3(0, 0, 0)
  end,
  viewportToWorldVector = function(at)
    local up = (0.5 - at.y) * HIGH / FOCAL
    return vector3(0, math.cos(pitch) - up * math.sin(pitch), math.sin(pitch) + up * math.cos(pitch))
  end,
  worldToViewportVector = function(p)
    local ahead = p.y * math.cos(pitch) + p.z * math.sin(pitch)
    local up = p.z * math.cos(pitch) - p.y * math.sin(pitch)
    return vector3(W / 2 + p.x / ahead * FOCAL, HIGH / 2 - up / ahead * FOCAL, ahead)
  end,
}
local Hud = require('scripts.wayfinder.ui.hud')
local root = Hud.create().layout

--- Every visible picture on the screen, by its file name.
local function shown(layout, out)
  out = out or {}
  local props = layout.props or {}
  if props.visible == false then
    return out
  end
  if type(props.resource) == 'table' then
    out[props.resource.path:match('([%w_]+)%.tga$') or props.resource.path] = props
  end
  for _, child in ipairs(layout.content or {}) do
    shown(child, out)
  end
  return out
end

local function look(x, y, z, more)
  local view = {
    hudVisible = true,
    showCompass = true,
    showMarker = true,
    showSecondary = true,
    units = 'meters',
    title = 'A quest',
    hint = 'A step of the quest',
    wp = { x = x, y = y, z = z },
  }
  for key, value in pairs(more or {}) do
    view[key] = value
  end
  Hud.update(view)
  return shown(root)
end

-- on the screen: the marker stands on the target
local seen = look(0, 1000, 0)
H.ok(seen.marker_float and not (seen.arrow_left or seen.arrow_right), 'in view: marker, no arrow')
H.near(seen.marker_float.position.x, W / 2, 1, 'in view: at the target')

-- straight ahead, but above or below the view: still the marker, at the nearest edge, and never an arrow to the side
for name, at in pairs({
  ['a door overhead'] = { 30, 300, 900 },
  ['a door overhead, left'] = { -30, 300, 900 },
  ['an item at the feet'] = { 10, 120, -400 },
  ['an item at the feet, left'] = { -10, 120, -400 },
}) do
  seen = look(at[1], at[2], at[3])
  H.ok(seen.marker_float, name .. ': marker')
  H.ok(not (seen.arrow_left or seen.arrow_right), name .. ': no arrow to the side')
  local spot = seen.marker_float and seen.marker_float.position or { x = 0, y = 0 }
  H.eq(spot.x > W / 2, at[1] > 0, name .. ': on its own side')
  H.ok(spot.y >= seen.marker_float.size.y and spot.y <= HIGH - 20, name .. ': whole marker on the screen')
  H.eq(spot.y < HIGH / 2, at[3] > 0, name .. ': at the edge it left by')
end
local under = look(0, 300, 900).marker_float.position.y
local bare = look(0, 300, 900, { showCompass = false }).marker_float.position.y
H.ok(under > bare, 'overhead: the marker keeps clear of the compass')
-- the same while the player looks at the ground or the sky: a target past the camera's plane has no place on the screen
for name, at in pairs({
  ['ground, far target'] = { -1.2, 0, 5000, 0 },
  ['ground, a little to the left'] = { -1.5, -1300, 5000, 0 },
  ['ground, a door on the next floor'] = { -1.1, 40, 300, 400 },
  ['ground, right overhead'] = { -1.1, -10, -10, 300 },
  ['sky, an item below'] = { 1.1, -40, 300, -400 },
}) do
  pitch = at[1]
  seen = look(at[2], at[3], at[4])
  H.ok(
    seen.marker_float and not (seen.arrow_left or seen.arrow_right),
    'looking at the ' .. name .. ': marker'
  )
  H.eq(
    seen.marker_float and seen.marker_float.position.y < HIGH / 2,
    pitch < 0,
    'looking at the ' .. name .. ': edge'
  )
end
pitch = -1.2
H.ok(look(3000, 300, 0).arrow_right, 'looking at the ground: a target to the right keeps its arrow')
H.ok(look(-200, -900, 0).arrow_left, 'looking at the ground: a target behind keeps its arrow')
pitch = 0

-- straight down and straight up the view has no bearing of its own, and a rounding error must not turn the compass round
local level = look(0, 5000, 0).marker.position.x
for name, at in pairs({ down = -math.pi / 2 - 1e-4, up = math.pi / 2 + 1e-4 }) do
  pitch = at
  seen = look(0, 5000, 0)
  H.near(seen.marker.position.x, level, 1, 'looking straight ' .. name .. ': bearing')
  H.ok(seen.marker_float, 'looking straight ' .. name .. ': still ahead')
end
pitch = 0

-- off to the side or behind: the arrow points the way to turn
H.ok(look(3000, 300, 0).arrow_right, 'right of the view')
H.ok(look(-3000, 300, 0).arrow_left, 'left of the view')
H.ok(look(200, -900, 0).arrow_right, 'behind, right')
H.ok(look(-200, -900, 0).arrow_left, 'behind, left')
H.ok(not look(-200, -900, 0).marker_float, 'behind: no marker')

-- the lever that opens the way: a mark of its own beside the door's, whatever the setting for other quests says
local lever = { { x = 800, y = 800, z = 0, lever = true }, { x = -800, y = 800, z = 0 } }
seen = look(0, 1000, 0, { secondary = lever, showSecondary = false })
H.ok(seen.act_activate, 'lever: on the compass')
H.eq(
  seen.act_activate and seen.act_activate.position.x > seen.marker.position.x,
  true,
  'lever: at its bearing'
)
H.ok(look(0, 1000, 0, { secondary = lever }).act_activate, 'lever: beside other quests')
H.ok(not look(0, 1000, 0, { secondary = { lever[2] } }).act_activate, 'another quest is no lever')

H.done('test_hud')
