-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Snack, Dine, Gorge: per-player options (Options > Mods), saved on each player's machine
    in ModOptions.ini.

    Snack limit caps how much a Snack eats, in hunger points (default 10, 0 means no cap).
    Fixed Portions doesn't use it.

    Fixed Portions swaps the goal-based portions for fixed amounts of the item's hunger:
    Snack, Dine, and Gorge eat 10, 25, and 50 points by default. Taste is unchanged.
    Food that is dangerous uncooked always gets these amounts, even with Fixed Portions off.

    Show Satiated and Well Fed moodles (off by default) draws the two food moodles that the game
    tracks but never shows: see SnackDineGorgeMoodles.lua.

    Reset to defaults puts every option above back to its default on the page; like any other
    change there, it is only kept once the player applies it.
]]

SnackDineGorge = SnackDineGorge or {}

local OPTIONS_ID = "SnackDineGorge"
local FIXED_DEFAULTS = { snack = 10, dine = 25, gorge = 50 }
local SNACK_LIMIT_DEFAULT = 10
local FIXED_PORTIONS_DEFAULT = false
local MINOR_FULLNESS_DEFAULT = false
local MAX_POINTS = 100

---@type any, any, any, any, table
local options, fixedPortions, minorFullness, snackLimitSlider, sliders = nil, nil, nil, nil, {}

-- The Reset to defaults button. It moves the page's controls, not the saved values, so the page's Apply saves the
-- defaults and Cancel drops them. Moving a slider also updates its number and turns Apply on; ticking a box from Lua
-- doesn't, so the sliders are moved last. Controls only exist (option.element) while the page is built.
local function resetToDefaults()
    if fixedPortions.element then fixedPortions.element:setSelected(1, FIXED_PORTIONS_DEFAULT) end
    if minorFullness.element then minorFullness.element:setSelected(1, MINOR_FULLNESS_DEFAULT) end
    if snackLimitSlider.element then snackLimitSlider.element:setCurrentValue(SNACK_LIMIT_DEFAULT) end
    for name, slider in pairs(sliders) do
        if slider.element then slider.element:setCurrentValue(FIXED_DEFAULTS[name]) end
    end
end

-- PZAPI.ModOptions is Build 42's own options API; without it, Fixed Portions and the extra moodles stay off.
-- The options page never shows a slider's tooltip (a vanilla bug), so the sliders' help is a description line below
-- them.
if PZAPI and PZAPI.ModOptions then
    options = PZAPI.ModOptions:create(OPTIONS_ID, "UI_SnackDineGorge_Options")
    snackLimitSlider = options:addSlider("SnackLimit", "UI_SnackDineGorge_SnackLimit", 0, MAX_POINTS, 1,
        SNACK_LIMIT_DEFAULT)
    options:addDescription("UI_SnackDineGorge_SnackLimit_help")
    fixedPortions = options:addTickBox("FixedPortions", "UI_SnackDineGorge_FixedPortions", FIXED_PORTIONS_DEFAULT,
        "UI_SnackDineGorge_FixedPortions_tooltip")
    sliders.snack = options:addSlider("FixedSnack", "UI_SnackDineGorge_FixedSnack", 1, MAX_POINTS, 1,
        FIXED_DEFAULTS.snack)
    sliders.dine = options:addSlider("FixedDine", "UI_SnackDineGorge_FixedDine", 1, MAX_POINTS, 1,
        FIXED_DEFAULTS.dine)
    sliders.gorge = options:addSlider("FixedGorge", "UI_SnackDineGorge_FixedGorge", 1, MAX_POINTS, 1,
        FIXED_DEFAULTS.gorge)
    options:addDescription("UI_SnackDineGorge_FixedAmount_help")
    minorFullness = options:addTickBox("ShowMinorFullnessMoodles", "UI_SnackDineGorge_ShowMinorFullnessMoodles",
        MINOR_FULLNESS_DEFAULT, "UI_SnackDineGorge_ShowMinorFullnessMoodles_tooltip")
    options:addButton("ResetDefaults", "UI_SnackDineGorge_ResetDefaults", "UI_SnackDineGorge_ResetDefaults_tooltip",
        resetToDefaults)

    -- The game reads ModOptions.ini when it builds its Options screen. Read it again once every
    -- mod has registered its options, so saved values apply before that screen is opened.
    Events.OnGameStart.Add(function()
        pcall(PZAPI.ModOptions.load, PZAPI.ModOptions)
    end)
end

local function points(slider, default)
    local v = slider and tonumber(slider:getValue())
    if not v or v < 1 then return default end
    return math.floor(v + 0.5)
end

-- The most hunger points a Snack eats; 0 means no cap. Without the options API, the default.
function SnackDineGorge.snackLimit()
    local v = snackLimitSlider and tonumber(snackLimitSlider:getValue())
    if not v or v < 0 then return SNACK_LIMIT_DEFAULT end
    return math.floor(v + 0.5)
end

-- The sliders' amounts in displayed hunger points ({ snack, dine, gorge }), whether Fixed Portions is on or off.
-- Without the options API, the defaults.
function SnackDineGorge.portionAmounts()
    return {
        snack = points(sliders.snack, FIXED_DEFAULTS.snack),
        dine = points(sliders.dine, FIXED_DEFAULTS.dine),
        gorge = points(sliders.gorge, FIXED_DEFAULTS.gorge),
    }
end

-- Fixed Portions amounts in displayed hunger points ({ snack, dine, gorge }), or nil when it is off.
function SnackDineGorge.fixedAmounts()
    if not (fixedPortions and fixedPortions:getValue()) then return nil end
    return SnackDineGorge.portionAmounts()
end

-- Whether to draw the Satiated and Well Fed moodles. Without the options API, no.
function SnackDineGorge.showMinorFullnessMoodles()
    return minorFullness ~= nil and minorFullness:getValue() == true
end
