-- The real quest window (ui/questlog.lua) without the game: just enough of OpenMW's UI for the window to build itself,
-- and a reader for the text it shows. Callbacks run like in the game, so a click is `Window.click`.
local Window = {}

local function vector2(x, y)
  return setmetatable({ x = x, y = y }, {
    __add = function(a, b)
      return vector2(a.x + b.x, a.y + b.y)
    end,
    __sub = function(a, b)
      return vector2(a.x - b.x, a.y - b.y)
    end,
    __mul = function(a, k)
      return vector2(a.x * k, a.y * k)
    end,
  })
end

-- ui.content: a list whose named entries can also be read by name
local Content = {
  add = function(self, item)
    self[#self + 1] = item
  end,
  indexOf = function(self, item)
    for i, own in ipairs(self) do
      if own == item or own.name == item then
        return i
      end
    end
  end,
}
local function content(items)
  local out = setmetatable({}, {
    __index = function(self, key)
      if Content[key] then
        return Content[key]
      end
      for _, item in ipairs(type(key) == 'string' and self or {}) do
        if item.name == key then
          return item
        end
      end
    end,
  })
  for i, item in ipairs(items) do
    out[i] = item
  end
  return out
end

local function names()
  return setmetatable({}, {
    __index = function(_, key)
      return key
    end,
  })
end

--- Install the engine modules. `size` is the screen; make it tall and every row of a page is built.
function Window.install(size)
  local clock, mode = 0, nil
  local nothing = function() end
  local screen = vector2(size.w, size.h)
  package.loaded['openmw.ui'] = {
    TYPE = names(),
    ALIGNMENT = names(),
    layers = setmetatable({ { size = screen } }, {
      __index = {
        indexOf = function()
          return 1
        end,
      },
    }),
    content = content,
    texture = function(options)
      return options
    end,
    screenSize = function()
      return screen
    end,
    create = function(layout)
      if layout.layer == 'Windows' then
        Window.root = layout
      end
      return { layout = layout, update = nothing, destroy = nothing }
    end,
  }
  package.loaded['openmw.util'] = {
    vector2 = vector2,
    color = {
      rgb = function(r, g, b)
        return { r = r, g = g, b = b }
      end,
      commaString = nothing,
    },
  }
  package.loaded['openmw.async'] = {
    callback = function(_, fn)
      return fn
    end,
  }
  package.loaded['openmw.core'] = {
    getRealTime = function()
      clock = clock + 0.001
      return clock
    end,
    getGMST = nothing,
  }
  package.loaded['openmw.input'] = {
    KEY = names(),
    CONTROLLER_BUTTON = names(),
    CONTROLLER_AXIS = names(),
    getAxisValue = function()
      return 0
    end,
    getMouseMoveX = function()
      return 0
    end,
    getMouseMoveY = function()
      return 0
    end,
    isMouseButtonPressed = function()
      return false
    end,
  }
  local template = setmetatable({}, {
    __index = function()
      return {}
    end,
  })
  package.loaded['openmw.interfaces'] = {
    MWUI = { templates = template },
    UI = {
      setMode = function(name)
        mode = name
      end,
      removeMode = function()
        mode = nil
      end,
      getMode = function()
        return mode
      end,
    },
  }
end

--- The quest list or the page beside it: QL.open adds them to its frame in this order.
function Window.pane(name)
  return Window.root.content[name == 'list' and 6 or 7]
end

--- Every visible text below a layout, in drawing order.
function Window.read(layout, out)
  out = out or {}
  layout = layout.layout or layout
  local props = layout.props or {}
  if props.visible == false then
    return out
  end
  if type(props.text) == 'string' and props.text ~= '' then
    out[#out + 1] = props.text
  end
  for _, child in ipairs(layout.content or {}) do
    Window.read(child, out)
  end
  return out
end

return Window
