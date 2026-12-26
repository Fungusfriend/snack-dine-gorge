-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Offline tests for the minor fullness moodles, Satiated and Well Fed (SnackDineGorgeMoodles.lua): LuaJIT with stubs for the game API,
-- with parameters from build 27379912's bytecode. They check when, where, and with what the mod draws. Whether it looks
-- right next to the game's own moodles is for TESTING.md. Run tests/run-tests.ps1.
local root = arg[1]

local count, fails = 0, 0
local function check(name, ok)
    count = count + 1
    if ok then print("ok   " .. name) else fails = fails + 1; print("FAIL " .. name) end
end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-9 end

-- Stubs ---------------------------------------------------------------------
local draw
Events = { OnPreUIDraw = { Add = function(f) draw = f end } }

MoodleType = { FOOD_EATEN = "FoodEaten", HUNGRY = "Hungry", PANIC = "Panic", PAIN = "Pain" }
local moodleTypes = { MoodleType.HUNGRY, MoodleType.FOOD_EATEN, MoodleType.PANIC, MoodleType.PAIN }
Registries = { MOODLE_TYPE = { values = function(self)
    return { size = function() return #moodleTypes end, get = function(_, i) return moodleTypes[i + 1] end }
end } }

local function newPlayer(levels)
    local moodles = {}
    function moodles:getMoodleLevel(moodleType) return levels[moodleType] or 0 end
    function moodles:getMoodleDisplayString(moodleType) return moodleType .. "_lvl" .. levels[moodleType] end
    function moodles:getMoodleDescriptionString(moodleType) return moodleType .. "_desc_lvl" .. levels[moodleType] end
    return { levels = levels, getMoodles = function() return moodles end }
end

local function newMoodleUI(x, y, size)
    local ui = { visible = true, size = size, drawn = {}, text = {} }
    function ui:isVisible() return self.visible end
    function ui:getX() return x end
    function ui:getY() return y end
    function ui:getWidth() return self.size end
    function ui:DrawTextureColor(tex, dx, dy, r, g, b, a)
        self.drawn[#self.drawn + 1] = { tex = tex, x = dx, y = dy, r = r, g = g, b = b, a = a }
    end
    function ui:DrawTexture(tex, dx, dy, alpha)
        self.drawn[#self.drawn + 1] = { tex = tex, x = dx, y = dy, a = alpha }
    end
    function ui:DrawTextureScaledColor(tex, dx, dy, width, height, r, g, b, a)
        self.box = { x = dx, y = dy, width = width, height = height }
    end
    function ui:DrawTextRight(font, text, dx, dy, r, g, b, alpha) self.text[#self.text + 1] = text end
    return ui
end

local players, uis = {}, {}
local playerCount = 1
getSpecificPlayer = function(n) return players[n] end
getNumActivePlayers = function() return playerCount end
local frameTime = 1000
local fps = 60
getAverageFPS = function() return fps end
UIManager = {
    getMoodleUI = function(index) return uis[index] end,
    getMillisSinceLastRender = function() return frameTime end,
}
local noTextures = false
---@return any
getTexture = function(filename) if noTextures then return nil end return filename end
getCore = function() return { getGoodHighlitedColor = function()
    return { getR = function() return 0 end, getG = function() return 1 end, getB = function() return 0.5 end }
end } end
local function newColor(r, g, b)
    return { getRedFloat = function() return r end, getGreenFloat = function() return g end,
        getBlueFloat = function() return b end }
end
Color = { gray = newColor(0.5, 0.5, 0.5) }
UIFont = { Small = "Small" }
getTextManager = function() return {
    getFontHeight = function(self, fontID) return 18 end,
    MeasureStringX = function(self, font, str) return #str end,
} end
local mouseX, mouseY = 0, 0
getMouseX = function() return mouseX end
getMouseY = function() return mouseY end

local on = true
SnackDineGorge = { showMinorFullnessMoodles = function() return on end }
dofile(root .. "/client/SnackDineGorgeMoodles.lua")

-- One frame; returns what player 0's display drew.
local function frame()
    for _, ui in pairs(uis) do ui.drawn, ui.text, ui.box = {}, {}, nil end
    draw()
    return uis[0] and uis[0].drawn or {}
end

-- When ------------------------------------------------------------------------
uis[0] = newMoodleUI(1000, 64, 32)
check("no character (main menu): draws nothing, no error", #frame() == 0)
players[0] = newPlayer({})
check("timer empty (level 0): draws nothing", #frame() == 0)
players[0].levels.FoodEaten = 1
check("Satiated: background, border, icon", #frame() == 3)
players[0].levels.FoodEaten = 2
check("Well Fed: background, border, icon", #frame() == 3)
players[0].levels.FoodEaten = 3
check("Stuffed: left to the game", #frame() == 0)
players[0].levels.FoodEaten = 4
check("Full to Bursting: left to the game", #frame() == 0)
players[0].levels.FoodEaten = 1
on = false
check("option off: draws nothing", #frame() == 0)
on = true
uis[0].visible = false
check("UI hidden: draws nothing", #frame() == 0)
uis[0].visible = true
noTextures = true
check("images not found: draws nothing, no error", #frame() == 0)
noTextures = false
uis[0] = nil
check("no moodle display: no error", pcall(frame))
uis[0] = newMoodleUI(1000, 64, 32)

-- What ------------------------------------------------------------------------
local drawn = frame()
check("the game's images for the display's size", drawn[1].tex == "media/ui/Moodles/32/_Moodles_BGsolid.png"
    and drawn[2].tex == "media/ui/Moodles/32/_Moodles_BGoutline.png"
    and drawn[3].tex == "media/ui/Moodles/32/Status_Hunger.png")
check("Satiated: a quarter of the way from gray to the good color",
    near(drawn[1].r, 0.375) and near(drawn[1].g, 0.625) and near(drawn[1].b, 0.5) and drawn[1].a == 1)
players[0].levels.FoodEaten = 2
drawn = frame()
check("Well Fed: halfway to the good color", near(drawn[1].r, 0.25) and near(drawn[1].g, 0.75))
Color.gray = newColor(1, 0.8, 0.6)
drawn = frame()
check("base color changed by another mod: mixed from that",
    near(drawn[1].r, 0.5) and near(drawn[1].g, 0.9) and near(drawn[1].b, 0.55))
Color.gray = newColor(0.5, 0.5, 0.5)
uis[0].size = 64.0
check("larger moodle size: its own images", frame()[3].tex == "media/ui/Moodles/64/Status_Hunger.png")
uis[0].size = 32

-- Where -----------------------------------------------------------------------
check("no other moodles: top slot", frame()[3].y == 0)
players[0].levels.Hungry, players[0].levels.Pain = 1, 4
check("two other moodles: third slot", frame()[3].y == 84 and uis[0].drawn[1].y == 84)
frameTime = 1000 / 60
players[0].levels.Pain = 0
local y = frame()[3].y
check("a moodle above ends: slides up, not at once", y > 42 and y < 84)
for _ = 1, 40 do frame() end
check("and settles in the second slot", uis[0].drawn[3].y == 42)

-- Slide-in ----------------------------------------------------------------------
players[0].levels.FoodEaten = 0
frame()
players[0].levels.FoodEaten, players[0].levels.Hungry = 1, 0
y = frame()[3].y
check("new moodle: 15% of the way up after one game frame", y == 425)
check("new moodle: slides up", frame()[3].y < y)
check("new moodle: no wiggle", uis[0].drawn[3].x == 0)
for _ = 1, 40 do frame() end
check("new moodle: settles in its slot", uis[0].drawn[3].y == 0)

-- The first y of a new moodle, with the game at gameFps and the UI drawn at uiFps.
local function firstY(gameFps, uiFps)
    players[0].levels.FoodEaten = 0
    frame()
    players[0].levels.FoodEaten = 1
    fps, frameTime = gameFps, 1000 / uiFps
    return frame()[3].y
end
check("slide: the same step per game frame at 120 FPS", firstY(120, 120) == 425)
check("slide: UI drawn at half the game's FPS moves two steps", firstY(120, 60) == 361)
fps, frameTime = 60, 1000 / 60
for _ = 1, 40 do frame() end
uis[0].visible = false
frame()
uis[0].visible = true
check("UI hidden and shown again: still in its slot", frame()[3].y == 0)
players[0].levels.FoodEaten = 3
frame()
players[0].levels.FoodEaten = 2
check("back from Stuffed: slides in as a new moodle", frame()[3].y > 300 and uis[0].drawn[3].x == 0)
for _ = 1, 40 do frame() end

-- Wiggle --------------------------------------------------------------------------
-- Runs frames for the given ms; returns the furthest x to each side.
local function wiggled(ms)
    local left, right = 0, 0
    for _ = 1, ms / frameTime do
        local x = frame()[3].x
        left, right = math.min(left, x), math.max(right, x)
    end
    return left, right
end
frameTime = 10
local left, right = wiggled(1000)
check("same level: no wiggle", left == 0 and right == 0)
players[0].levels.FoodEaten = 1
left, right = wiggled(1000)
check("Well Fed to Satiated: wiggles to both sides, at most 16 px",
    left <= -8 and left >= -16 and right >= 8 and right <= 16)
players[0].levels.FoodEaten = 2
for _ = 1, 10 do frame() end
drawn = uis[0].drawn
check("Satiated to Well Fed: background, border, and icon move together",
    drawn[1].x ~= 0 and drawn[1].x == drawn[2].x and drawn[1].x == drawn[3].x)
check("wiggle: stays in its slot", drawn[3].y == 0)
wiggled(4000)
left, right = wiggled(1000)
check("wiggle: over within 4 seconds", left == 0 and right == 0)
players[0].levels.FoodEaten = 1
frameTime = 5000
frame()

-- Text ------------------------------------------------------------------------
players[0].levels.Hungry = 1
frameTime = 1000
frame()
check("mouse elsewhere: no text", #uis[0].text == 0)
mouseX, mouseY = 1010, 64 + 42 + 5
frame()
check("mouse on the moodle: the game's name and description",
    table.concat(uis[0].text, ",") == "FoodEaten_lvl1,FoodEaten_desc_lvl1" and uis[0].box ~= nil)
check("text box ends left of the moodle", uis[0].box.x + uis[0].box.width < 0)
mouseY = 64 + 5
frame()
check("mouse on the moodle above: no text", #uis[0].text == 0)
mouseX, mouseY = 990, 64 + 42 + 5
frame()
check("mouse left of the moodle: no text", #uis[0].text == 0)

-- Split screen ------------------------------------------------------------------
playerCount = 2
players[1] = newPlayer({ FoodEaten = 2, Panic = 1, Pain = 1 })
uis[1] = newMoodleUI(2000, 64, 32)
frame()
check("split screen: each player's own moodle and slot", uis[0].drawn[3].y == 42 and uis[1].drawn[3].y == 84)

-- Moodle Framework --------------------------------------------------------------
local function frameworkMoodle(level, disable)
    return { disable = disable, getLevel = function(self) return level end }
end
MF = {}
frame()
check("Moodle Framework without its list: slot unchanged", uis[0].drawn[3].y == 42)
MF.MoodlesStorage = {}
frame()
check("Moodle Framework, no moodles made: slot unchanged", uis[0].drawn[3].y == 42)
MF.MoodlesStorage[0] = { A = frameworkMoodle(1, false), B = frameworkMoodle(0, false), C = frameworkMoodle(4, false),
    D = frameworkMoodle(2, true) }
frame()
check("Moodle Framework: below its two shown moodles, not its hidden or disabled ones", uis[0].drawn[3].y == 126)
check("Moodle Framework: the other player's slot unchanged", uis[1].drawn[3].y == 84)
MF.MoodlesStorage[0].A = frameworkMoodle(0, false)
frame()
check("Moodle Framework: moves up when one of its moodles ends", uis[0].drawn[3].y == 84)
local realPrint, logged = print, 0
print = function(...) logged = logged + 1 end
MF.MoodlesStorage[0].A = {}
frame()
frame()
print = realPrint
check("Moodle Framework's list changed: right below the game's moodles", uis[0].drawn[3].y == 42)
check("Moodle Framework's list changed: logged once", logged == 1)

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
