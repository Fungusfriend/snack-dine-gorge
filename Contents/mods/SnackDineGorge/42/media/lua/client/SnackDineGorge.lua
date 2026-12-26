-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Snack, Dine, Gorge
    Replaces the vanilla Eat submenu (All / 1/2 / 1/4) with options that eat however much
    of the item a goal takes:
      Gorge - fill the health from food timer to the middle of Full to Bursting
              (or the whole item, if it isn't enough)
      Dine  - eat until hunger reaches zero, then fill the health from food timer to the
              middle of Well Fed
      Snack - eat toward hunger 0, at most the Snack limit in hunger points
              (each player's mod option, default 10; 0 means no cap)
    Food you drink (canned evaporated milk, hot drinks, ...) gets the same amounts, labelled Chug,
    Gulp, and Sip. When the largest option eats no more than the character's current
    hunger (the whole item fits within it), it is labelled Consume.
    At hunger 0 with the timer already past Dine's target, Dine and Snack don't apply, so
    Gorge also gets a smaller Light Gorge (middle of Stuffed); for drinks, Chug and
    Light Chug.
    Taste is always listed last: 1 displayed hunger point over a long eat (3 eating loops), for
    roleplay. Its action, SnackDineGorgeTasteAction, is in shared so a server agrees on the time.
    Fixed Portions (per-player option, SnackDineGorgeOptions.lua) replaces Gorge, Dine, and Snack with
    fixed amounts of the item's displayed hunger (50, 25, and 10 by default).
    Food that is dangerous uncooked (raw meat, fish, eggs, ...) always gets the Fixed Portions amounts:
    eating it resets the health from food timer, so there is no timer goal to size portions by.

    The vanilla menu builder still decides whether eating is allowed at all (already
    Stuffed, nothing to eat, opening recipe unavailable, ...). We only rebuild its submenu
    afterwards, from OnFillInventoryObjectContextMenu, which vanilla fires at the end of
    ISInventoryPaneContextMenu.createMenu.

    Open and Eat (unopened cans): portions are measured on the item the opening recipe
    creates. Vanilla eats that item through the recipe's OnCreate (RecipeCodeOnCreate.openAndEat),
    which in single player passes eatPercentage / 100 as a whole number, so anything under 100%
    eats nothing (vanilla's own 1/2 and 1/4 included). In single player we run the recipe with
    no eat percentage and queue the eat on the created item ourselves; in multiplayer the
    server's route divides correctly, so we keep vanilla's.

    Companion to Sip, Gulp, Chug, which does the same for the Drink submenu of fluid
    containers. Neither mod needs the other, and they touch different menus.

    How the game works (Build 42, from IsoGameCharacter.Eat and BodyDamage.JustAteFood):
      * Eat(food, p) takes p as a fraction of the WHOLE item (baseHunger) and turns it into
        a fraction of what is left: f = clamp(baseHunger * p / hungChange, 0, 1). If less
        than 1 hunger point would be left over, it eats everything.
      * Hunger drops by |getHungerChange()| * f. getHungerChange() is hungChange adjusted
        for cooked (x1.3), stale, rotten, and burnt food.
      * After the hunger drop, IF hunger is at its minimum (0), the health from food timer goes up by
        |getHungerChange()| * f * 13000, twice that for cooked food. The whole bite counts,
        including the part that brought hunger down to 0. The timer is capped at 11000.
      * Uncooked food that is dangerous uncooked resets the health from food timer to 0.
      * The health from food timer counts down by 1 per tick (48 ticks a second at normal speed).
    Moodles (Moodle.Update):
      * FoodEaten: timer > 0 is Satiated (1), > S Well Fed (2), > 2S Stuffed (3),
        > 3S Full to Bursting (4), where S = getStandardHealthFromFoodTime() (1600).
        Vanilla won't let you START eating at level 3 or above, but a bite started at
        level 2 or below can push the timer past 3S. That's how Full to Bursting happens.
      * MoodlesUI.update() never draws FoodEaten below level 3: Satiated and Well Fed are
        tracked (getMoodleLevel returns them) but hidden. Only Stuffed and Full to
        Bursting appear on screen, unless the player turns the others on (SnackDineGorgeMoodles.lua).
]]

require "ISUI/ISInventoryPaneContextMenu"
require "TimedActions/ISEatFoodAction"
require "TimedActions/SnackDineGorgeTasteAction"

SnackDineGorge = SnackDineGorge or {}

-- The Snack limit, in hunger points, when the options API isn't there (SnackDineGorgeOptions.lua has the same default).
local SNACK_LIMIT_DEFAULT = 10

-- Health from food timer gained per unit of hunger eaten. The game's getter,
-- BodyDamage.getHealthFromFoodTimeByHunger(), is private, so Lua can't call it; it returns this constant.
local HEALTH_FROM_FOOD_TIMER_PER_HUNGER = 13000

-- JustAteFood caps the health from food timer at this value.
local HEALTH_FROM_FOOD_TIMER_MAX = 11000

-- Health from food timer targets, given the standard food time S:
-- Gorge fills to the middle of Full to Bursting (3S to the cap).
local function gorgeTarget(standard) return (standard * 3 + HEALTH_FROM_FOOD_TIMER_MAX) / 2 end
-- Light Gorge (split menu) fills to the middle of Stuffed (2S to 3S).
local LIGHT_GORGE_TARGET_MULTIPLE = 2.5
-- Well Fed is timer > S, Stuffed > 2S; Dine fills to the middle of that, 1.5S.
local DINE_TARGET_MULTIPLE = 1.5
-- Stuffed starts above 2S, so Well Fed tops out there.
local WELL_FED_TOP_MULTIPLE = 2

-- Overshoot so float rounding can't leave hunger a hair above 0.
local HUNGER_EPSILON = 0.002
-- Overshoot on the Snack limit (0.001 points), for items a hair under a whole number of points.
local CAP_EPSILON = 0.00001
-- Smallest bite, in hunger. Vanilla hides portions smaller than about 1 hunger point.
local MIN_BITE = 0.01
-- Options that eat within this fraction of each other count as the same.
local SAME_PORTION = 0.005

-- The most hunger points a Snack eats, from the player's mod options (SnackDineGorgeOptions.lua). 0 means no cap.
local function snackLimit()
    local v = SnackDineGorge.snackLimit and tonumber(SnackDineGorge.snackLimit())
    if not v or v < 0 then v = SNACK_LIMIT_DEFAULT end
    return v
end

-- Effective hunger the item still holds (positive number).
local function hungerLeft(food)
    return math.abs(food:getHungerChange())
end

-- Round to the nearest 32-bit float, as Java float arithmetic does. (Lua numbers are doubles;
-- the product of a float and 100 is exact in a double, so this reproduces Java's result.)
local function toFloat(x)
    if x == 0 then return 0 end
    local a = math.abs(x)
    local e = math.floor(math.log(a) / math.log(2))
    if 2 ^ e > a then e = e - 1 elseif 2 ^ (e + 1) <= a then e = e + 1 end
    local ulp = 2 ^ (e - 23)
    -- Round half to even, like Java.
    local q = a / ulp
    local whole = math.floor(q)
    local rest = q - whole
    if rest > 0.5 or (rest == 0.5 and whole % 2 == 1) then whole = whole + 1 end
    local r = whole * ulp
    if x < 0 then return -r end
    return r
end

-- Hunger points the game shows for an item with `hunger` effective hunger left (positive):
-- Food.DoTooltip does (int)(getHungerChange() * 100) in float, which drops the fraction.
local function shownPoints(hunger)
    return math.floor(toFloat(hunger * 100))
end

-- Hunger to eat so the item shows `points` less (the whole item if it shows no more than that).
-- It leaves the item halfway between two shown values, so float rounding in the display can't
-- make it show one more or one less than asked. For 1 point that eats 0.5 to 1.5: from a fresh
-- 8.7 it eats 1.2 (8.7 -> 7.5, shown 8 -> 7), then 1 each time after. The game still eats the
-- whole item if less than 1 point would be left.
local function pointsBite(food, points)
    local left = hungerLeft(food)
    local shown = shownPoints(left)
    if points >= shown then return left end
    return math.max(0, left - (shown - points + 0.5) / 100)
end

-- Fraction of what is left that a bite of `bite` hunger takes (0..1).
local function fractionOfLeft(food, bite)
    local left = hungerLeft(food)
    if left <= 0 then return 1 end
    return math.min(1, math.max(0, bite / left))
end

-- Turn a fraction of what is left into the argument ISEatFoodAction / Eat expects,
-- which is a fraction of the whole item.
local function eatArgument(food, fraction)
    if fraction >= 1 then return 1 end
    local base = math.abs(food:getBaseHunger())
    local raw = math.abs(food:getHungChange())
    if base > 0 and raw > 0 then
        return math.min(1, fraction * raw / base)
    end
    return fraction
end

-- The percentage the eat will really be timed on. Vanilla times an eat that finishes the item (percentage 1) as if the
-- item were whole, even when part of it is gone. Reishi Balm's partly eaten fix, when that mod is loaded and the fix is
-- on, lowers the percentage to what's left. Asked each time the menu is built, so mod order and option changes don't
-- matter. Without the fix, or if it changed or fails, this returns `percentage`: vanilla's timing.
local function timedPercentage(food, percentage)
    local fix = ReishiBalm and ReishiBalm.PartlyEaten
    if not fix then return percentage end
    local ok, lowered = pcall(function()
        return fix.isOn() and fix.percentageFor(food, percentage)
    end)
    if ok and type(lowered) == "number" then return lowered end
    return percentage
end

-- Rough length of the eating action, in ticks. The health from food timer keeps counting down while
-- we eat, and the bite is only applied when the action ends.
local function estimateEatTicks(playerObj, food, percentage)
    percentage = timedPercentage(food, percentage)
    local ok, ticks = pcall(ISEatFoodAction.getDuration,
        { character = playerObj, item = food, percentage = percentage, useUtensil = false })
    if not ok or type(ticks) ~= "number" then ticks = 3 * 232 end
    -- Allow for moodle/pain/trait slowdowns that ISBaseTimedAction:create() adds later.
    return ticks * 1.5 + 48
end

-- Hunger each option should take off, or nil when the option makes no sense right now.
-- leadTicks: time spent before eating starts (opening the can), when the timer also counts down.
function SnackDineGorge.computeBites(playerObj, food, leadTicks)
    leadTicks = leadTicks or 0
    local hunger = playerObj:getStats():get(CharacterStat.HUNGER)
    local bodyDamage = playerObj:getBodyDamage()
    local bites = { hunger = hunger }

    -- Snack: toward hunger 0, capped. (Not tied to hunger moodle levels: that made Snack
    -- shrink to a crumb just past each threshold.)
    if hunger > 0 then
        local bite = math.max(MIN_BITE, hunger + HUNGER_EPSILON)
        local cap = snackLimit() -- 0 means no cap
        -- Make the item's shown hunger drop by the cap, no more and no less. pointsBite: exactly 10 off 16 points
        -- leaves 5.9999998 in float, which shows as 5. CAP_EPSILON: 53 points is 52.999996 in float and shows as 52,
        -- so exactly 1 off can leave it still showing 52.
        if cap > 0 then bite = math.min(bite, cap / 100 + CAP_EPSILON, pointsBite(food, cap)) end
        bites.snack = bite
    end

    -- perHunger is how many health from food timer ticks one whole unit of hunger eaten adds (13000).
    -- JustAteFood adds the bite's timer gain a second time for cooked food, so cooked
    -- food fills the timer twice as fast per unit of hunger.
    local perHunger = HEALTH_FROM_FOOD_TIMER_PER_HUNGER
    if food:isCooked() then
        perHunger = perHunger * 2
    elseif food:isbDangerousUncooked() then
        perHunger = 0 -- eating it resets the health from food timer to 0
    end
    local standard = bodyDamage:getStandardHealthFromFoodTime()
    local timer = bodyDamage:getHealthFromFoodTimer()
    local toZero = hunger + HUNGER_EPSILON -- the timer only fills once a bite leaves hunger at 0
    local dineTarget = standard * DINE_TARGET_MULTIPLE

    -- Timer at the end of eating a bite of `bite` hunger is roughly the timer now minus the
    -- countdown while eating (estimateEatTicks). Returns how much hunger it takes to bring
    -- the timer to `targetAt` by then, before any minimums.
    local function fillTo(targetAt)
        local function needed(timerAtEnd) return (targetAt - timerAtEnd) / perHunger end
        -- First guess ignores the countdown while eating; then correct for it.
        local guess = math.max(toZero, needed(timer), MIN_BITE)
        local ticks = leadTicks + estimateEatTicks(playerObj, food, eatArgument(food, fractionOfLeft(food, guess)))
        return needed(math.max(0, timer - ticks))
    end

    -- Dine: hunger to zero, then fill the health from food timer to the middle of Well Fed
    -- (1.5S), well clear of both Satiated and Stuffed, so estimate errors stay in Well Fed.
    -- When reaching hunger 0 alone already passes the middle (a big bite at high hunger, since
    -- the whole bite counts), Dine just eats to hunger 0 and lands higher, possibly in Stuffed.
    if perHunger <= 0 then
        if hunger > 0 then bites.dine = math.max(MIN_BITE, toZero) end
    else
        local fill = fillTo(dineTarget)
        if hunger > 0 then
            bites.dine = math.max(MIN_BITE, toZero, fill)
        elseif timer < dineTarget and fill >= MIN_BITE then
            -- Already at hunger 0: top up, judged by the timer now. Using the countdown
            -- estimate here would offer a crumb-sized Dine well above the target.
            bites.dine = fill
        end
    end

    -- Gorge: hunger to zero and enough on top to fill the health from food timer to the
    -- middle of Full to Bursting. It doesn't sit on a moodle boundary, so the countdown
    -- estimate only needs to be roughly right.
    if perHunger <= 0 then
        bites.gorge = 1e9 -- the timer resets, so it can never fill: eat it all
    else
        bites.gorge = math.max(toZero, fillTo(gorgeTarget(standard)), MIN_BITE)
    end

    -- Split menu: at hunger 0 with the timer already past Dine's target, Snack and Dine
    -- don't apply, which would leave only Gorge's large portion. Offer a smaller step:
    -- Light Gorge fills to the middle of Stuffed.
    if hunger <= 0 and perHunger > 0 and timer >= dineTarget then
        bites.split = true
        bites.lightGorge = math.max(MIN_BITE, fillTo(standard * LIGHT_GORGE_TARGET_MULTIPLE))
    end

    -- Where the health from food timer ends up after eating `eaten` hunger, using the same
    -- countdown estimate as above. Only meaningful when the bite reaches hunger 0.
    bites.wellFedTop = standard * WELL_FED_TOP_MULTIPLE
    function bites.timerAfter(eaten)
        if perHunger <= 0 then return 0 end
        local ticks = leadTicks + estimateEatTicks(playerObj, food, eatArgument(food, fractionOfLeft(food, eaten)))
        return math.min(HEALTH_FROM_FOOD_TIMER_MAX, math.max(0, timer - ticks) + eaten * perHunger)
    end

    return bites
end

-- Whether eating `fraction` of what is left finishes the item. Eat() eats the rest too when
-- less than 1 hunger point would be left: hungChange * (1 - f) > -0.01, on the raw hungChange.
local function finishesItem(food, fraction)
    if fraction >= 1 then return true end
    return math.abs(food:getHungChange()) * (1 - fraction) < 0.01
end

-- Fraction of what is left that a bite of `bite` hunger eats, as the game will eat it: 1 when it finishes the item.
-- Options are compared on this, so two that both finish the item count as the same.
local function portion(food, bite)
    local fraction = fractionOfLeft(food, bite)
    if finishesItem(food, fraction) then return 1 end
    return fraction
end

-- Tooltip shows how far the option takes the item's hunger down, as the game displays it
-- (at least 1), in the same "Hunger: -N" form as the item's own tooltip.
-- note: optional extra line (translation key).
local function addTooltip(option, food, fraction, note)
    local tooltip = ISInventoryPaneContextMenu.addToolTip()
    if finishesItem(food, fraction) then fraction = 1 end
    local left = hungerLeft(food)
    local after = 0
    if fraction < 1 then after = toFloat(left * (1 - fraction)) end
    local points = tostring(math.max(1, shownPoints(left) - shownPoints(after)))
    if fraction >= 1 then
        tooltip.description = getText("Tooltip_SnackDineGorge_HungerAll", points)
    else
        tooltip.description = getText("Tooltip_SnackDineGorge_Hunger", points)
    end
    if note then tooltip.description = tooltip.description .. " <LINE> " .. getText(note) end
    option.toolTip = tooltip
end

-- Labels for food you eat and for food you drink (canned evaporated milk, hot drinks, ...).
-- Consume replaces the largest option's label when it eats no more hunger than the
-- character has, so nothing is eaten past hunger 0. Smaller options stay listed.
-- When Dine isn't listed (hidden because it would eat the same as the largest option),
-- the largest option takes the label that matches where it leaves you: Consume (not past
-- hunger 0), Dine (past hunger 0, within Well Fed), or Gorge (Stuffed or beyond). With
-- Dine listed it stays Gorge, so the menu never shows two Dines.
-- The split menu (see computeBites) uses light and keeps its labels: no relabeling.
local LABELS = {
    eat = {
        large = "ContextMenu_SnackDineGorge_Gorge", medium = "ContextMenu_SnackDineGorge_Dine", small = "ContextMenu_SnackDineGorge_Snack",
        light = "ContextMenu_SnackDineGorge_LightGorge",
    },
    drink = {
        large = "ContextMenu_SnackDineGorge_Chug", medium = "ContextMenu_SnackDineGorge_Gulp", small = "ContextMenu_SnackDineGorge_Sip",
        light = "ContextMenu_SnackDineGorge_LightChug",
    },
}
local ONLY_OPTION = "ContextMenu_SnackDineGorge_Consume"

-- Food that resets the health from food timer when eaten: dangerous uncooked and not cooked (JustAteFood).
local function isDangerousUncooked(food)
    return not food:isCooked() and food:isbDangerousUncooked()
end

-- Food the game treats as a drink, the same test ISEatFoodAction uses for its animation.
local function isDrink(food)
    return food:getCustomMenuOption() == getText("ContextMenu_Drink")
end

-- Open and Eat ---------------------------------------------------------------------------

-- A fresh copy of the item the opening recipe would create from `food` (e.g. Canned Chili
-- -> opened Canned Chili), to measure portions on. nil if it can't be worked out.
function SnackDineGorge.openedItem(playerObj, food, recipe)
    local ok, item = pcall(function()
        local logic = HandcraftLogic.new(playerObj, nil, nil)
        logic:setContainers(ISInventoryPaneContextMenu.getContainers(playerObj))
        logic:setRecipeFromContextClick(recipe, food)
        local data = logic:getRecipeData()
        local outputs = recipe:getOutputs()
        for i = 0, outputs:size() - 1 do
            local script = outputs:get(i):getItem(data)
            if script then
                local created = instanceItem(script:getFullName())
                if created and instanceof(created, "Food") then return created end
            end
        end
    end)
    if ok then return item end
    return nil
end

-- Ticks the opening action takes (ISHandcraftAction:getDuration), during which the health
-- from food timer keeps counting down.
local function openingTicks(playerObj, recipe)
    local ok, ticks = pcall(function() return recipe:getTime(playerObj) * 5 end)
    if ok and type(ticks) == "number" and ticks > 0 then return ticks end
    return 0
end

-- Make a queued opening action eat `percentage` of the item it creates, right after it.
-- newEat builds the eat action (ISEatFoodAction.new, or Taste's while asTaste runs).
local function eatCreatedItem(action, percentage, newEat)
    local basePerformRecipe = action.performRecipe
    action.performRecipe = function(self)
        basePerformRecipe(self)
        local data = self.logic and self.logic:getRecipeData()
        local created = data and data:getAllCreatedItems()
        if not created then return end
        for i = 0, created:size() - 1 do
            local item = created:get(i)
            if instanceof(item, "Food") then
                self:addAfter(newEat(ISEatFoodAction, self.character, item, percentage))
                return
            end
        end
    end
end

-- Newest queued opening action for this player that we haven't hooked yet.
local function findOpeningAction(playerObj)
    local queue = ISTimedActionQueue.getTimedActionQueue(playerObj).queue
    for i = #queue, 1, -1 do
        local action = queue[i]
        if action.Type == "ISHandcraftAction" and not action.snackDineGorgeEat then
            return action
        end
    end
end

-- Option callback for Open and Eat. Vanilla's eatItem still does the preparation (moving the
-- item, taking off a mask, putting it back on afterwards); we only swap the recipe step.
function SnackDineGorge.onOpenAndEat(items, percentage, player, openingRecipe, eatPercentage)
    local onEat = ISInventoryPaneContextMenu.onEatItems
    if isClient() then
        -- Multiplayer: the server's openAndEat sends eatPercentage / 100.0, which works.
        return onEat(items, percentage, player, openingRecipe, eatPercentage)
    end

    local playerObj = getSpecificPlayer(player)
    local newEat = ISEatFoodAction.new -- Taste's, when called through asTaste
    local vanillaOnNewCraft = ISInventoryPaneContextMenu.OnNewCraft
    ---@diagnostic disable-next-line: duplicate-set-field
    ISInventoryPaneContextMenu.OnNewCraft = function(selectedItem, recipe, p, all, _)
        -- No eat percentage: the recipe only opens the can.
        vanillaOnNewCraft(selectedItem, recipe, p, all, nil)
        local action = playerObj and findOpeningAction(playerObj)
        if action then
            action.snackDineGorgeEat = true
            eatCreatedItem(action, percentage, newEat)
        end
    end
    local ok, err = pcall(onEat, items, percentage, player, openingRecipe, eatPercentage)
    ISInventoryPaneContextMenu.OnNewCraft = vanillaOnNewCraft
    if not ok then error(err) end
end

-- Taste ------------------------------------------------------------------------------------

-- Hunger a Taste takes: enough that the item shows 1 point less.
local function tasteBite(food)
    return pointsBite(food, 1)
end
local TASTE_LABEL = "ContextMenu_SnackDineGorge_Taste"

-- Run fn while ISEatFoodAction:new builds a Taste action (SnackDineGorgeTasteAction, in shared)
-- instead, so vanilla's eatItem queues a Taste with all its usual preparation.
local function asTaste(fn, ...)
    local vanillaNew = ISEatFoodAction.new
    ---@diagnostic disable-next-line: duplicate-set-field
    ISEatFoodAction.new = function(_, character, item, percentage)
        return SnackDineGorgeTasteAction:new(character, item, percentage)
    end
    local ok, err = pcall(fn, ...)
    ISEatFoodAction.new = vanillaNew
    if not ok then error(err) end
end

-- Option callback for Taste. With an opening recipe in multiplayer, the server queues the eat
-- itself, so that Taste gets vanilla's short eating time.
function SnackDineGorge.onTaste(items, percentage, player, openingRecipe, eatPercentage)
    local onEat = ISInventoryPaneContextMenu.onEatItems
    if openingRecipe then onEat = SnackDineGorge.onOpenAndEat end
    asTaste(onEat, items, percentage, player, openingRecipe, eatPercentage)
end

-- Menu ------------------------------------------------------------------------------------

-- Fixed Portions (per-player option): fixed amounts of the item's displayed hunger, largest first.
-- An option that would eat no more than a smaller one is left out, so when the item holds
-- less than several of them, only the smallest that finishes it is listed.
local function fixedEntries(food, labels, amounts)
    local ascending = {}
    local previous = 0
    for _, choice in ipairs({ { labels.small, amounts.snack }, { labels.medium, amounts.dine }, { labels.large, amounts.gorge } }) do
        local fraction = portion(food, pointsBite(food, choice[2]))
        if fraction > previous + SAME_PORTION then
            table.insert(ascending, { key = choice[1], fraction = fraction })
            previous = fraction
        end
        if fraction >= 1 then break end
    end
    local entries = {}
    for i = #ascending, 1, -1 do table.insert(entries, ascending[i]) end
    return entries
end

-- Goal-based portions (the default): sized to the character's hunger and health from food timer.
local function goalEntries(food, labels, playerObj, leadTicks)
    local bites = SnackDineGorge.computeBites(playerObj, food, leadTicks)

    -- Gorge/Chug: always listed; eats until its target, or the whole item if that's not enough.
    -- The smaller options only appear when they eat less than the option above them;
    -- otherwise they would just be another name for it.
    local candidates
    if bites.split then
        candidates = { { labels.light, bites.lightGorge } }
    else
        candidates = { { labels.medium, bites.dine }, { labels.small, bites.snack } }
    end
    local entries = { { key = labels.large, fraction = portion(food, bites.gorge) } }
    local largest = entries[1].fraction
    local dineListed = false
    for _, candidate in ipairs(candidates) do
        local key, bite = candidate[1], candidate[2]
        if bite then
            local fraction = portion(food, bite)
            if fraction < largest - SAME_PORTION then
                table.insert(entries, { key = key, fraction = fraction })
                largest = fraction
                if key == labels.medium then dineListed = true end
            end
        end
    end

    if not bites.split then
        local eaten = entries[1].fraction * hungerLeft(food)
        if eaten <= bites.hunger then
            entries[1].key = ONLY_OPTION
        elseif not dineListed and bites.timerAfter(eaten) <= bites.wellFedTop then
            entries[1].key = labels.medium
        end
    end
    return entries
end

-- `food` is the item eaten: for Open and Eat, the opened item (see openedItem).
-- leadTicks: opening time before eating starts (0 without an opening recipe).
function SnackDineGorge.buildSubMenu(subMenu, items, food, player, playerObj, openingRecipe, leadTicks)
    local labels = isDrink(food) and LABELS.drink or LABELS.eat
    local onEat = ISInventoryPaneContextMenu.onEatItems
    if openingRecipe then onEat = SnackDineGorge.onOpenAndEat end

    local amounts = SnackDineGorge.fixedAmounts and SnackDineGorge.fixedAmounts()
    -- Dangerous uncooked food: the sliders' amounts, even with Fixed Portions off.
    if not amounts and isDangerousUncooked(food) and SnackDineGorge.portionAmounts then
        amounts = SnackDineGorge.portionAmounts()
    end
    local entries
    if amounts then
        entries = fixedEntries(food, labels, amounts)
    else
        entries = goalEntries(food, labels, playerObj, leadTicks)
    end

    -- Taste: always listed, last, for food and drink alike. A token bite over a long eat, for
    -- roleplay. Not deduplicated against the others. The note tells players the long eat is intended.
    local tasteNote = "Tooltip_SnackDineGorge_TasteNoteEat"
    if isDrink(food) then tasteNote = "Tooltip_SnackDineGorge_TasteNoteDrink" end
    table.insert(entries, { key = TASTE_LABEL, fraction = fractionOfLeft(food, tasteBite(food)),
        onSelect = SnackDineGorge.onTaste, note = tasteNote })

    subMenu:clear()
    for _, entry in ipairs(entries) do
        local percentage = eatArgument(food, entry.fraction)
        -- With an opening recipe, vanilla eats the opened item by a whole-number percentage
        -- (multiplayer); in single player onOpenAndEat only needs it set.
        local eatPercentage = nil
        if openingRecipe then
            eatPercentage = math.max(1, math.min(100, math.ceil(percentage * 100 - 1e-6)))
        end
        local option = subMenu:addOption(getText(entry.key), items, entry.onSelect or onEat, percentage, player, openingRecipe, eatPercentage)
        addTooltip(option, food, entry.fraction, entry.note)
    end
end

-- Vanilla labels every unopened food Open and Eat. When what's inside is a drink, use the game's own (translated)
-- Open and Drink instead. openedFood: the item the opening recipe creates.
local function labelOpenAndDrink(context, option, openedFood)
    if option.name ~= getText("ContextMenu_OpenAndEat") or not isDrink(openedFood) then return end
    option.name = getText("ContextMenu_OpenAndDrink")
    -- The menu is sized to its longest option when options are added.
    context:setWidth(context:calcWidth())
end

-- When the character is too full to eat, vanilla grays out Open and Eat and builds no submenu, so there are no
-- portions to replace, only the label.
local function labelBlockedOption(player, context)
    for i = 1, context.numOptions do
        local option = context.options[i]
        if option and not option.subOption and option.name == getText("ContextMenu_OpenAndEat") then
            local actual = option.target and ISInventoryPane.getActualItems(option.target)
            local food = actual and actual[1]
            local recipeName = food and instanceof(food, "Food") and food:getOpeningRecipe()
            local recipe = recipeName and getScriptManager():getCraftRecipe(recipeName)
            local playerObj = getSpecificPlayer(player)
            local openedFood = recipe and playerObj and SnackDineGorge.openedItem(playerObj, food, recipe)
            if openedFood then labelOpenAndDrink(context, option, openedFood) end
            return
        end
    end
end

-- Find the submenu vanilla built for eating: its options call onEatItems. Also returns its first option and the
-- option that opens it.
local function findEatSubMenu(context)
    local onEat = ISInventoryPaneContextMenu.onEatItems
    for i = 1, context.numOptions do
        local option = context.options[i]
        if option and option.subOption then
            local subMenu = context:getSubMenu(option.subOption)
            local first = subMenu and subMenu.options and subMenu.options[1]
            if first and first.onSelect == onEat then
                return subMenu, first, option
            end
        end
    end
end

function SnackDineGorge.onFillInventoryObjectContextMenu(player, context, items)
    local subMenu, allOption, eatOption = findEatSubMenu(context)
    if not subMenu then return labelBlockedOption(player, context) end

    -- onEatItems eats the first actual item, so that's the one to measure.
    local actual = ISInventoryPane.getActualItems(allOption.target)
    local food = actual and actual[1]
    if not food or not instanceof(food, "Food") then return end

    local playerObj = getSpecificPlayer(player)
    if not playerObj then return end

    -- Open and Eat: what gets eaten is the opened item the recipe creates, not this one.
    local openingRecipe = allOption.param3
    local leadTicks = 0
    if openingRecipe then
        food = SnackDineGorge.openedItem(playerObj, food, openingRecipe)
        if not food then return end
        labelOpenAndDrink(context, eatOption, food)
        leadTicks = openingTicks(playerObj, openingRecipe)
    end

    -- Nothing to measure against.
    if hungerLeft(food) <= 0 then return end

    -- Reuse the arguments vanilla passed to onEatItems, so the opening recipe is handled
    -- as vanilla decided.
    SnackDineGorge.buildSubMenu(subMenu, allOption.target, food, allOption.param2, playerObj, openingRecipe, leadTicks)
end

Events.OnFillInventoryObjectContextMenu.Add(SnackDineGorge.onFillInventoryObjectContextMenu)
