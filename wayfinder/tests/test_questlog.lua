-- The quest window, opened on every quest: before it starts and at each of its journal entries. The logic modules have
-- their own suites; this one reads the finished page, so it also covers what lies between them (ui/questlog.lua).
local H = dofile('tests/helper.lua')
local Window = require('window')
Window.install({ w = 1600, h = 20000 }) -- tall enough to show every row at once
local QuestLog = require('scripts.wayfinder.ui.questlog')
local Categories = require('scripts.wayfinder.logic.categories')
local Discover = require('scripts.wayfinder.logic.discover')
local I18n = require('scripts.wayfinder.logic.i18n')
local Text = require('scripts.wayfinder.logic.text')
local Play = require('playthrough')

local play = Play.new(H.dataPrefix, H.locale)
if not play then
  print('test_questlog: no generated data, skipped')
  return
end
I18n.configure('auto', H.locale)

local ROUTE = { lines = { 'a step of the route' } }
local problems, done = {}, {}
local world
local nothing = function() end
local deps = {
  l10n = I18n.get,
  log = function(message)
    problems[#problems + 1] = message
  end,
  loadPrefs = nothing,
  savePrefs = nothing,
  loadGeometry = function()
    return { x = 0, y = 0, w = 1600, h = 19000 }
  end,
  saveGeometry = nothing,
  objectivesFor = function(group)
    return (play.resolver:resolve(group, play:context(world)))
  end,
  routeRevision = function()
    return ''
  end,
  routeFor = function()
    return ROUTE
  end,
  journalFor = function(group)
    return { { text = 'Entry for ' .. group.name, day = 1, month = 1, dayOfMonth = 1 } }
  end,
  markDone = function(key)
    done[#done + 1] = key
  end,
  debug = function()
    return false
  end,
  currentArea = nothing,
  toggleTracked = nothing,
  setHidden = nothing,
  setActive = nothing,
  changed = nothing,
}
QuestLog.init(deps)

local function open(journal)
  QuestLog.close()
  world = { stage = journal, kills = {}, items = {}, ranks = {}, globals = {} }
  deps.state = play:state(world)
  deps.discover = Discover.new({ data = play.data, state = deps.state })
  QuestLog.open()
end

--- The page of one quest: its lines, and the lines as one text.
local function page(gid)
  QuestLog.select(gid)
  QuestLog.test.alts(gid, true)
  local lines = Window.read(Window.pane('doc'))
  return lines, table.concat(lines, '\n')
end

local function clean(lines, what)
  for _, line in ipairs(lines) do
    local bad = line:find('[{}]') or line:find('%w_%w') or line:find('%f[%w]nil%f[%W]')
    H.ok(not bad, what .. ' shows raw text: ' .. line)
  end
  H.eq(problems[1], nil, what .. ' without an error')
  problems = {}
end

-- quests nobody started: name, state, category, and either the way in or what is missing ------------------------
open({})
QuestLog.setFilter('unstarted', true)
local groups = deps.state:unstartedGroups()
H.ok(#groups > 400, 'every quest is on offer')
for _, group in ipairs(groups) do
  local lines, text = page(group.id)
  H.eq(lines[1], Text.safe(group.name), group.id .. ': title')
  local locked = group.status == 'locked'
  local category = I18n.get('cat_' .. Categories.forGroup(group))
  H.ok(lines[2]:find(category, 1, true), group.id .. ': category ' .. category)
  H.ok(
    text:find(I18n.get(locked and 'wf_lock_title' or 'log_sec_how'), 1, true),
    group.id .. ': how to start'
  )
  clean(lines, group.id)
end

-- the list files a quest under the same heading as its page --------------------------------------------------------
local heading, rows = nil, 0
for _, line in ipairs(Window.read(Window.pane('list'))) do
  for _, key in ipairs(Categories.ORDER) do
    if line:find(I18n.get('cat_' .. key) .. ' (', 1, true) == 1 then
      heading = key
    end
  end
  rows = rows + 1
end
H.ok(heading, 'the list has headings')
H.ok(rows >= #groups, 'the list has every quest')

-- every journal entry of every quest ------------------------------------------------------------------------------
QuestLog.setFilter('unstarted', false) -- a short list, so the window opens quickly
local pages = 0
for gid, info in pairs(play.data:load('quests_index').groups) do
  for _, id in ipairs(info.ids) do
    local quest = play.data:quest(id)
    for stage in pairs(quest and quest.stages or {}) do
      open({ [id] = stage })
      local group = deps.state:group(gid)
      if stage > 0 and group and not group.hidden then
        local lines, text = page(gid)
        local what = id .. ' ' .. stage
        H.ok(text:find('Entry for ' .. Text.safe(group.name), 1, true), what .. ': its journal')
        clean(lines, what)
        pages = pages + 1
      end
    end
  end
end
H.ok(pages > 1500, 'pages read: ' .. pages)

-- a topic the journal has not heard of: the page says so, the hint that the HUD shows stays short -----------------------
local NOTE = I18n.get('hint_topic_undiscussed')
local objectivesFor = deps.objectivesFor
for _, heard in ipairs({ false, true }) do
  local hints = {}
  deps.objectivesFor = function(group)
    local ctx = play:context(world)
    ctx.topicDiscussed = function()
      return heard
    end
    local list = play.resolver:resolve(group, ctx)
    for _, objective in ipairs(list) do
      hints[#hints + 1] = objective.hint
    end
    return list
  end
  open({ a1_1_findspymaster = 10 })
  local lines, text = page(deps.state:group('ms_fargothring').id)
  H.eq(
    text:find(NOTE, 1, true) ~= nil,
    not heard,
    'new topic: the page has the note, heard = ' .. tostring(heard)
  )
  H.ok(#hints > 0 and not table.concat(hints, '\n'):find(NOTE, 1, true), 'new topic: the hint has no note')
  clean(lines, 'new topic')
end
deps.objectivesFor = objectivesFor

H.done('test_questlog')
