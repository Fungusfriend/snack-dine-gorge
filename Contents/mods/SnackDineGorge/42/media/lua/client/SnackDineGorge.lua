--[[
    Snack, Dine, Gorge
    Replaces the vanilla Eat submenu (All / 1/2 / 1/4) with options that eat however much
    of the item a goal takes:
      Gorge - eat until Stuffed, or Full to Bursting with the GorgeTarget sandbox option
              (or the whole item, if it isn't enough)
      Dine  - eat until hunger reaches zero, which gives the Satiated moodle
      Snack - eat until the hunger moodle drops one level, at most SnackMax hunger points
              (sandbox option, default 10; 0 means no cap)
    Food you drink (canned milk, hot drinks, ...) gets the same amounts, labelled Chug,
    Gulp and Sip. When the largest option eats no more than the character's current
    hunger (the whole item fits within it), it is labelled Consume.

    The vanilla menu builder still decides whether eating is allowed at all (already
    Stuffed, nothing to eat, opening recipe unavailable, ...). We only rebuild its submenu
    afterwards, from OnFillInventoryObjectContextMenu, which vanilla fires at the end of
    ISInventoryPaneContextMenu.createMenu.

    Companion to Sip, Gulp, Chug, which does the same for the Drink submenu of fluid
    containers. Neither mod needs the other, and they touch different menus.

    How the game works (Build 42, from IsoGameCharacter.Eat and BodyDamage.JustAteFood):
      * Eat(food, p) takes p as a fraction of the WHOLE item (baseHunger) and turns it into
        a fraction of what is left: f = clamp(baseHunger * p / hungChange, 0, 1). If less
        than 1 hunger point would be left over, it eats everything.
      * Hunger drops by |getHungerChange()| * f. getHungerChange() is hungChange adjusted
        for cooked (x1.3), stale, rotten and burnt food.
      * After the hunger drop, IF hunger is at its minimum (0), the health from food timer goes up by
        |getHungerChange()| * f * 13000, twice that for cooked food. The whole bite counts,
        including the part that brought hunger down to 0.
      * Uncooked food that is dangerous uncooked resets the health from food timer to 0.
      * The health from food timer counts down by 1 per tick (48 ticks a second at normal speed).
    Moodles (Moodle.Update):
      * Hungry: hunger > 0.15 / 0.25 / 0.45 / 0.70 for levels 1-4.
      * FoodEaten: timer > 0 is Satiated (1), > S Well Fed (2), > 2S Stuffed (3),
        > 3S Full to Bursting (4), where S = getStandardHealthFromFoodTime() (1600).
        Vanilla won't let you START eating at level 3 or above, but a bite started at
        level 2 or below can push the timer past 3S. That's how Full to Bursting happens.
]]

require "ISUI/ISInventoryPaneContextMenu"
require "TimedActions/ISEatFoodAction"

SnackDineGorge = SnackDineGorge or {}

local DEFAULTS = { SnackMax = 10, GorgeTarget = 1 }

-- Hunger moodle thresholds (MoodleStat.HUNGRY). A level applies while hunger is above it.
local HUNGER_THRESHOLDS = { 0.15, 0.25, 0.45, 0.70 }

-- Health from food timer, in multiples of the standard food time, that Gorge eats past
-- (GorgeTarget sandbox option): 1 = Stuffed (> 2x), 2 = Full to Bursting (> 3x).
local GORGE_TARGET_MULTIPLE = { 2, 3 }

-- Overshoot so float rounding can't leave hunger a hair above 0 or just above a threshold.
local HUNGER_EPSILON = 0.002
-- Smallest bite, in hunger. Vanilla hides portions smaller than about 1 hunger point.
local MIN_BITE = 0.01
-- Options that eat within this fraction of each other count as the same.
local SAME_PORTION = 0.005

local function setting(name)
    local vars = SandboxVars and SandboxVars.SnackDineGorge
    local v = vars and tonumber(vars[name])
    if not v or v < 0 then v = DEFAULTS[name] end
    return v
end

local function hungerLevel(hunger)
    local level = 0
    for i, threshold in ipairs(HUNGER_THRESHOLDS) do
        if hunger > threshold then level = i end
    end
    return level
end

-- Effective hunger the item still holds (positive number).
local function hungerLeft(food)
    return math.abs(food:getHungerChange())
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

-- Rough length of the eating action, in ticks. The health from food timer keeps counting down while
-- we eat, and the bite is only applied when the action ends.
local function estimateEatTicks(playerObj, food, percentage)
    local ok, ticks = pcall(ISEatFoodAction.getDuration,
        { character = playerObj, item = food, percentage = percentage, useUtensil = false })
    if not ok or type(ticks) ~= "number" then ticks = 3 * 232 end
    -- Allow for moodle/pain/trait slowdowns that ISBaseTimedAction:create() adds later.
    return ticks * 1.5 + 48
end

-- Hunger each option should take off, or nil when the option makes no sense right now.
function SnackDineGorge.computeBites(playerObj, food)
    local hunger = playerObj:getStats():get(CharacterStat.HUNGER)
    local bodyDamage = playerObj:getBodyDamage()
    local satiated = playerObj:getMoodles():getMoodleLevel(MoodleType.FOOD_EATEN) >= 1
    local bites = { hunger = hunger }

    -- Snack: down one hunger moodle level, capped.
    local level = hungerLevel(hunger)
    if hunger > 0 then
        local target = level > 0 and HUNGER_THRESHOLDS[level] or 0
        local bite = hunger - target + HUNGER_EPSILON
        local cap = setting("SnackMax") -- 0 means no cap
        if cap > 0 then bite = math.min(bite, cap / 100) end
        bites.snack = math.max(MIN_BITE, bite)
    end

    -- Dine: hunger to zero, which is what fills the health from food timer and shows Satiated.
    if hunger > 0 then
        bites.dine = math.max(MIN_BITE, hunger + HUNGER_EPSILON)
    elseif not satiated then
        bites.dine = MIN_BITE
    end

    -- Gorge: hunger to zero and enough on top to push the health from food timer past the target
    -- moodle (Stuffed or Full to Bursting).
    -- perHunger is how many health from food timer ticks one whole unit of hunger eaten adds (13000).
    -- JustAteFood adds the bite's timer gain a second time for cooked food, so cooked
    -- food fills the timer twice as fast per unit of hunger.
    local perHunger = bodyDamage:getHealthFromFoodTimeByHunger()
    if food:isCooked() then
        perHunger = perHunger * 2
    elseif food:isbDangerousUncooked() then
        perHunger = 0 -- eating it resets the health from food timer, so it can never make you Stuffed
    end
    if perHunger <= 0 then
        bites.gorge = 1e9
    else
        local standard = bodyDamage:getStandardHealthFromFoodTime()
        local multiple = GORGE_TARGET_MULTIPLE[math.floor(setting("GorgeTarget"))] or GORGE_TARGET_MULTIPLE[1]
        local targetAt = standard * multiple + 1 -- timer is truncated to an int and must be strictly above
        local timer = bodyDamage:getHealthFromFoodTimer()
        local function gorgeBite(timerAtEnd)
            return math.max(hunger + HUNGER_EPSILON, (targetAt - timerAtEnd) / perHunger, MIN_BITE)
        end
        -- First guess ignores the countdown while eating; then correct for it.
        local guess = gorgeBite(timer)
        local ticks = estimateEatTicks(playerObj, food, eatArgument(food, fractionOfLeft(food, guess)))
        bites.gorge = gorgeBite(math.max(0, timer - ticks))
    end

    return bites
end

local function addTooltip(option, fraction)
    local tooltip = ISInventoryPaneContextMenu.addToolTip()
    if fraction >= 1 then
        tooltip.description = getText("Tooltip_SnackDineGorge_EatsAll")
    else
        tooltip.description = getText("Tooltip_SnackDineGorge_EatsPercent", tostring(math.max(1, math.floor(fraction * 100 + 0.5))))
    end
    option.toolTip = tooltip
end

-- Labels for food you eat and for food you drink (canned milk, hot drinks, ...).
-- Consume replaces the largest option's label when it eats no more hunger than the
-- character has, so nothing goes past an empty stomach. Smaller options stay listed.
local LABELS = {
    eat   = { large = "ContextMenu_SnackDineGorge_Gorge", medium = "ContextMenu_SnackDineGorge_Dine", small = "ContextMenu_SnackDineGorge_Snack" },
    drink = { large = "ContextMenu_SnackDineGorge_Chug",  medium = "ContextMenu_SnackDineGorge_Gulp", small = "ContextMenu_SnackDineGorge_Sip" },
}
local ONLY_OPTION = "ContextMenu_SnackDineGorge_Consume"

-- Food the game treats as a drink, the same test ISEatFoodAction uses for its animation.
local function isDrink(food)
    return food:getCustomMenuOption() == getText("ContextMenu_Drink")
end

function SnackDineGorge.buildSubMenu(subMenu, items, food, player, playerObj, openingRecipe)
    local bites = SnackDineGorge.computeBites(playerObj, food)
    local labels = isDrink(food) and LABELS.drink or LABELS.eat
    local onEat = ISInventoryPaneContextMenu.onEatItems

    -- Gorge/Chug: always listed; eats until the target moodle, or the whole item if that's not enough.
    -- Dine/Gulp and Snack/Sip only appear when they eat less than the option above them;
    -- otherwise they would just be another name for it.
    local entries = { { key = labels.large, fraction = fractionOfLeft(food, bites.gorge) } }
    local largest = entries[1].fraction
    if bites.dine then
        local fraction = fractionOfLeft(food, bites.dine)
        if fraction < largest - SAME_PORTION then
            table.insert(entries, { key = labels.medium, fraction = fraction })
            largest = fraction
        end
    end
    if bites.snack then
        local fraction = fractionOfLeft(food, bites.snack)
        if fraction < largest - SAME_PORTION then
            table.insert(entries, { key = labels.small, fraction = fraction })
        end
    end
    if entries[1].fraction * hungerLeft(food) <= bites.hunger then
        entries[1].key = ONLY_OPTION
    end

    subMenu:clear()
    for _, entry in ipairs(entries) do
        local percentage = eatArgument(food, entry.fraction)
        -- With an opening recipe, vanilla eats the opened item by a whole-number percentage.
        local eatPercentage = nil
        if openingRecipe then
            eatPercentage = math.max(1, math.min(100, math.ceil(percentage * 100 - 1e-6)))
        end
        local option = subMenu:addOption(getText(entry.key), items, onEat, percentage, player, openingRecipe, eatPercentage)
        addTooltip(option, entry.fraction)
    end
end

-- Find the submenu vanilla built for eating: its options call onEatItems.
local function findEatSubMenu(context)
    local onEat = ISInventoryPaneContextMenu.onEatItems
    for i = 1, context.numOptions do
        local option = context.options[i]
        if option and option.subOption then
            local subMenu = context:getSubMenu(option.subOption)
            local first = subMenu and subMenu.options and subMenu.options[1]
            if first and first.onSelect == onEat then
                return subMenu, first
            end
        end
    end
end

function SnackDineGorge.onFillInventoryObjectContextMenu(player, context, items)
    local subMenu, allOption = findEatSubMenu(context)
    if not subMenu then return end

    -- onEatItems eats the first actual item, so that's the one to measure.
    local actual = ISInventoryPane.getActualItems(allOption.target)
    local food = actual and actual[1]
    if not food or not instanceof(food, "Food") then return end

    -- Nothing to measure against (e.g. an opening recipe on food without hunger).
    if hungerLeft(food) <= 0 then return end

    local playerObj = getSpecificPlayer(player)
    if not playerObj then return end

    -- Reuse the arguments vanilla passed to onEatItems, so the opening recipe is handled
    -- exactly as vanilla decided.
    SnackDineGorge.buildSubMenu(subMenu, allOption.target, food, allOption.param2, playerObj, allOption.param3)
end

Events.OnFillInventoryObjectContextMenu.Add(SnackDineGorge.onFillInventoryObjectContextMenu)
