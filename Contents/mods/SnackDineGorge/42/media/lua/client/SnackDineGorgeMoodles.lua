-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Snack, Dine, Gorge: shows the minor fullness moodles, Satiated and Well Fed (per-player option,
    SnackDineGorgeOptions.lua, off by default).

    The game tracks both as levels 1 and 2 of the food eaten moodle, but its moodle display (MoodlesUI, Java) skips
    that moodle below level 3 (Stuffed), and Lua can't change that. A skipped moodle takes up no slot, so this file
    draws it in the first free slot, below the moodles the game shows, with the game's own icon, colors, and text.
    From Stuffed on, the game draws the moodle itself and this file draws nothing.

    The game's wiggle and slide-in are part of its display too, so this file animates its moodle itself, to match: a new
    moodle slides up into its slot, and one that changes level wiggles from side to side.

    Moodle Framework (another mod) puts other mods' moodles in the same slots, below the game's. When it's loaded, this
    file's moodle goes below those too.

    It draws through the moodle display's own drawing methods, so the position, size, and split screen follow it.
    OnPreUIDraw fires just before the game draws its UI, so windows cover the moodle like they cover the others.
    Checked against build 27379912 (MoodlesUI, UIManager.render, Moodles).
]]

SnackDineGorge = SnackDineGorge or {}

local STUFFED = 3           -- the first level the game draws itself
local MAX_LEVEL = 4
local SLOT_GAP = 10         -- pixels between two moodles, as in MoodlesUI
local SLIDE_LEFT = 0.85     -- the share of the way to its slot a moodle still has to go after each game frame, as in MoodlesUI
local SLIDE_IN = 500        -- pixels below its slot where a new moodle starts, as in MoodlesUI
local WIGGLE_WIDTH = 15.6   -- pixels to each side at full strength; this and the next three match MoodlesUI
local WIGGLE_SPEED = 0.012  -- radians per ms
local WIGGLE_FADE = 0.96    -- the share of its strength a wiggle keeps after each WIGGLE_FADE_TIME
local WIGGLE_FADE_TIME = 33.3 -- ms
local WIGGLE_END = 0.01     -- the strength at which a wiggle stops

-- Each player's moodle while it's shown, else nil: its level, y (pixels below the top of the moodle display), and
-- wiggle (strength from 1 down to 0, and angle).
local shown = {}

-- How many moodles the game is showing for this character, which is also the first free slot (counted from 0).
local function shownMoodles(moodles)
    local types = Registries.MOODLE_TYPE:values()
    local number = 0
    for i = 0, types:size() - 1 do
        local moodleType = types:get(i)
        if moodleType ~= MoodleType.FOOD_EATEN and moodles:getMoodleLevel(moodleType) > 0 then number = number + 1 end
    end
    return number
end

-- How many moodles Moodle Framework is showing for this player; 0 without that mod. Its own list is the only way to tell
-- (MF.MoodlesStorage: player number, then name; checked against its 2.8). If an update of it changes that list so that
-- reading it fails, this stops trying until the game restarts, and the moodle goes right below the game's.
local frameworkFailed = false
local function frameworkMoodles(playerNum)
    if not MF or not MF.MoodlesStorage or frameworkFailed then return 0 end
    local ok, number = pcall(function()
        local count = 0
        for _, moodle in pairs(MF.MoodlesStorage[playerNum] or {}) do
            if not moodle.disable and moodle:getLevel() > 0 then count = count + 1 end
        end
        return count
    end)
    if ok then return number end
    frameworkFailed = true
    print("SnackDineGorge: can't read Moodle Framework's moodles, so they may overlap this mod's: " .. tostring(number))
    return 0
end

-- Moves the moodle toward its slot, so it slides in when it's new, and along when the game's moodles above it come and go.
-- The game moves its moodles once per game frame, so they're faster at a higher frame rate. The UI can be drawn less often
-- than that (the UI FPS option), so this works out how many game frames have passed.
local function slide(moodle, target, elapsed)
    moodle.y = target + (moodle.y - target) * SLIDE_LEFT ^ (elapsed / 1000 * getAverageFPS())
    if math.abs(target - moodle.y) < 1 then moodle.y = target end
    return math.floor(moodle.y)
end

-- How far to the side the moodle is drawn, in whole pixels. A change of level starts the wiggle, which then fades out.
local function wiggle(moodle, level, elapsed)
    if moodle.level ~= level then
        moodle.level, moodle.strength, moodle.angle = level, 1, 0
    end
    if moodle.strength == 0 then return 0 end
    moodle.angle = moodle.angle + elapsed * WIGGLE_SPEED
    moodle.strength = moodle.strength * WIGGLE_FADE ^ (elapsed / WIGGLE_FADE_TIME)
    if moodle.strength < WIGGLE_END then moodle.strength = 0 end
    return math.floor(math.sin(moodle.angle) * WIGGLE_WIDTH * moodle.strength + 0.5)
end

-- The name and description to the left of the moodle, on a dark box, as the game shows them for its own.
local function drawText(ui, moodles, y, size)
    local name = moodles:getMoodleDisplayString(MoodleType.FOOD_EATEN)
    local description = moodles:getMoodleDescriptionString(MoodleType.FOOD_EATEN)
    local textManager = getTextManager()
    local lineHeight = textManager:getFontHeight(UIFont.Small)
    local width = math.max(textManager:MeasureStringX(UIFont.Small, name),
        textManager:MeasureStringX(UIFont.Small, description))
    local height = (lineHeight + 2) * 2
    local top = y + 1 + math.max(0, math.floor((size - height) / 2))
    ui:DrawTextureScaledColor(nil, -16 - width, top - 2, width + 12, height, 0, 0, 0, 0.6)
    ui:DrawTextRight(UIFont.Small, name, -10, top, 1, 1, 1, 1)
    ui:DrawTextRight(UIFont.Small, description, -10, top + lineHeight, 0.8, 0.8, 0.8, 1)
end

local function drawMoodle(playerNum)
    local ui = UIManager.getMoodleUI(playerNum)
    local character = getSpecificPlayer(playerNum)
    local moodles = character and character:getMoodles()
    local level = moodles and moodles:getMoodleLevel(MoodleType.FOOD_EATEN) or 0
    if level < 1 or level >= STUFFED then
        shown[playerNum] = nil
        return
    end
    -- Hidden with the rest of the UI: keep the moodle's place, so it doesn't slide in again afterward.
    if not ui or not ui:isVisible() then return end

    -- The display is as wide as one moodle, and the game has a set of images for each size it offers.
    local size = ui:getWidth()
    local folder = string.format("media/ui/Moodles/%d/", size)
    local background = getTexture(folder .. "_Moodles_BGsolid.png")
    local border = getTexture(folder .. "_Moodles_BGoutline.png")
    local icon = getTexture(folder .. "Status_Hunger.png")
    if not background or not border or not icon then return end

    local slot = (shownMoodles(moodles) + frameworkMoodles(playerNum)) * (size + SLOT_GAP)
    local moodle = shown[playerNum] or { level = level, y = slot + SLIDE_IN, strength = 0, angle = 0 }
    shown[playerNum] = moodle
    local elapsed = UIManager.getMillisSinceLastRender()
    local x, y = wiggle(moodle, level, elapsed), slide(moodle, slot, elapsed)
    -- The game mixes the good color into Color.gray. Read it each time: Moodle Framework changes it (to white by default).
    local gray, good, share = Color.gray, getCore():getGoodHighlitedColor(), level / MAX_LEVEL
    local function mix(from, to) return from + (to - from) * share end
    ui:DrawTextureColor(background, x, y, mix(gray:getRedFloat(), good:getR()), mix(gray:getGreenFloat(), good:getG()),
        mix(gray:getBlueFloat(), good:getB()), 1)
    ui:DrawTexture(border, x, y, 1)
    ui:DrawTexture(icon, x, y, 1)

    local mouseX, mouseY = getMouseX() - ui:getX(), getMouseY() - ui:getY()
    if mouseX >= 0 and mouseX < size and mouseY >= y and mouseY < y + size then
        drawText(ui, moodles, y, size)
    end
end

Events.OnPreUIDraw.Add(function()
    if not SnackDineGorge.showMinorFullnessMoodles() then
        shown = {}
        return
    end
    for playerNum = 0, getNumActivePlayers() - 1 do drawMoodle(playerNum) end
end)
