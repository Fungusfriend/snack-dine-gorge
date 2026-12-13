-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Snack, Dine, Gorge: per-player options (Options > Mods), saved on each player's machine
    in ModOptions.ini.

    Fixed Portions swaps the goal-based portions for fixed amounts of the item's hunger:
    Snack, Dine and Gorge eat 10, 25 and 50 points by default. Taste is unchanged.
    Food that is dangerous uncooked always gets these amounts, even with Fixed Portions off.
]]

SnackDineGorge = SnackDineGorge or {}

local OPTIONS_ID = "SnackDineGorge"
local FIXED_DEFAULTS = { snack = 10, dine = 25, gorge = 50 }
local MAX_POINTS = 100

local options, fixedPortions, sliders = nil, nil, {}

-- PZAPI.ModOptions is Build 42's own options API; without it, Fixed Portions stays off.
if PZAPI and PZAPI.ModOptions then
    options = PZAPI.ModOptions:create(OPTIONS_ID, "UI_SnackDineGorge_Options")
    fixedPortions = options:addTickBox("FixedPortions", "UI_SnackDineGorge_FixedPortions", false,
        "UI_SnackDineGorge_FixedPortions_tooltip")
    sliders.snack = options:addSlider("FixedSnack", "UI_SnackDineGorge_FixedSnack", 1, MAX_POINTS, 1,
        FIXED_DEFAULTS.snack, "UI_SnackDineGorge_FixedAmount_tooltip")
    sliders.dine = options:addSlider("FixedDine", "UI_SnackDineGorge_FixedDine", 1, MAX_POINTS, 1,
        FIXED_DEFAULTS.dine, "UI_SnackDineGorge_FixedAmount_tooltip")
    sliders.gorge = options:addSlider("FixedGorge", "UI_SnackDineGorge_FixedGorge", 1, MAX_POINTS, 1,
        FIXED_DEFAULTS.gorge, "UI_SnackDineGorge_FixedAmount_tooltip")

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
