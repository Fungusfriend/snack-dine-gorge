-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Snack, Dine, Gorge: shows the Satiated and Well Fed moodles (per-player option, SnackDineGorgeOptions.lua,
    off by default).

    The game tracks both as levels 1 and 2 of the food eaten moodle, but its moodle display (MoodlesUI, Java) skips
    that moodle below level 3 (Stuffed), and Lua can't change that. A skipped moodle takes up no slot, so this file
    draws it in the first free slot, below the moodles the game shows, with the game's own icon, colors, and text.
    From Stuffed on, the game draws the moodle itself and this file draws nothing.

    It draws through the moodle display's own drawing methods, so the position, size, and split screen follow it.
    OnPreUIDraw fires just before the game draws its UI, so windows cover the moodle like they cover the others.
    Checked against build 27379912 (MoodlesUI, UIManager.render, Moodles).
]]

SnackDineGorge = SnackDineGorge or {}

local STUFFED = 3           -- the first level the game draws itself
local MAX_LEVEL = 4
local SLOT_GAP = 10         -- pixels between two moodles, as in MoodlesUI
local GRAY = 0.5            -- the game's background color for a moodle, before the good color is mixed in
local SLIDE_TIME = 200      -- ms; how quickly the moodle moves to a new slot (close to the game's own)

-- Where each player's moodle is now, in pixels below the top of the moodle display; nil while it isn't shown.
local position = {}

-- How many moodles the game is showing for this character, which is also the first free slot (counted from 0).
local function shownMoodles(moodles)
    local types = Registries.MOODLE_TYPE:values()
    local shown = 0
    for i = 0, types:size() - 1 do
        local moodleType = types:get(i)
        if moodleType ~= MoodleType.FOOD_EATEN and moodles:getMoodleLevel(moodleType) > 0 then shown = shown + 1 end
    end
    return shown
end

-- Moves the player's moodle toward its slot, so it slides along when the game's moodles above it come and go.
local function slideTo(playerNum, target)
    local y = position[playerNum] or target
    y = y + (target - y) * math.min(1, UIManager.getMillisSinceLastRender() / SLIDE_TIME)
    if math.abs(target - y) < 1 then y = target end
    position[playerNum] = y
    return math.floor(y)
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
    if not ui or not ui:isVisible() or level < 1 or level >= STUFFED then
        position[playerNum] = nil
        return
    end

    -- The display is as wide as one moodle, and the game has a set of images for each size it offers.
    local size = ui:getWidth()
    local folder = string.format("media/ui/Moodles/%d/", size)
    local background = getTexture(folder .. "_Moodles_BGsolid.png")
    local border = getTexture(folder .. "_Moodles_BGoutline.png")
    local icon = getTexture(folder .. "Status_Hunger.png")
    if not background or not border or not icon then return end

    local y = slideTo(playerNum, shownMoodles(moodles) * (size + SLOT_GAP))
    local good, share = getCore():getGoodHighlitedColor(), level / MAX_LEVEL
    local function mix(channel) return GRAY + (channel - GRAY) * share end
    ui:DrawTextureColor(background, 0, y, mix(good:getR()), mix(good:getG()), mix(good:getB()), 1)
    ui:DrawTexture(border, 0, y, 1)
    ui:DrawTexture(icon, 0, y, 1)

    local mouseX, mouseY = getMouseX() - ui:getX(), getMouseY() - ui:getY()
    if mouseX >= 0 and mouseX < size and mouseY >= y and mouseY < y + size then
        drawText(ui, moodles, y, size)
    end
end

Events.OnPreUIDraw.Add(function()
    if not SnackDineGorge.showLowerMoodles() then
        position = {}
        return
    end
    for playerNum = 0, getNumActivePlayers() - 1 do drawMoodle(playerNum) end
end)
