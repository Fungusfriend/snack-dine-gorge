-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Snack, Dine, Gorge: Taste
    An eat action for a token bite (1 hunger point) that lasts as long as vanilla's longest eat:
    3 eating loops (232 ticks each for food, 171 for drinks, the same per-loop times as
    ISEatFoodAction:getDuration). Lets players roleplay a meal or a drink without using up the item.

    Shared, so a multiplayer server rebuilds the same action (from its Type and its constructor
    arguments) and agrees on the duration.
]]

require "TimedActions/ISEatFoodAction"

local TASTE_LOOPS = 3
local TICKS_PER_LOOP_FOOD = 232
local TICKS_PER_LOOP_DRINK = 171

-- Taken at load, so the client can redirect ISEatFoodAction.new to this class while vanilla
-- queues an eat (see SnackDineGorge.lua) without this calling back into the redirect.
local eatNew = ISEatFoodAction.new

SnackDineGorgeTasteAction = ISEatFoodAction:derive("SnackDineGorgeTasteAction")

function SnackDineGorgeTasteAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    local perLoop = TICKS_PER_LOOP_FOOD
    if self.item:getCustomMenuOption() == getText("ContextMenu_Drink") then
        perLoop = TICKS_PER_LOOP_DRINK
    end
    return perLoop * TASTE_LOOPS
end

function SnackDineGorgeTasteAction:new(character, item, percentage)
    local o = eatNew(self, character, item, percentage)
    -- ISEatFoodAction.new sets maxTime with ISEatFoodAction.getDuration, not ours.
    o.maxTime = o:getDuration()
    return o
end
