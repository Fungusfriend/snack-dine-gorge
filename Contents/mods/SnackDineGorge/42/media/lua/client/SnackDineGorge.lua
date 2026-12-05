--[[
    Snack, Dine, Gorge
    Replaces the vanilla Eat submenu (All / 1/2 / 1/4) with options that eat however much
    of the item a goal takes:
      Gorge - fill the health from food timer to the middle of Full to Bursting
              (or the whole item, if it isn't enough)
      Dine  - eat until hunger reaches zero, then fill the health from food timer to the
              middle of Well Fed
      Snack - eat until the hunger moodle drops one level, at most SnackMax hunger points
              (sandbox option, default 10; 0 means no cap)
    Food you drink (canned milk, hot drinks, ...) gets the same amounts, labelled Chug,
    Gulp and Sip. When the largest option eats no more than the character's current
    hunger (the whole item fits within it), it is labelled Consume.
    At hunger 0 with the timer already past Dine's target, Dine and Snack don't apply, so
    Gorge also gets a smaller Light Gorge (middle of Stuffed); for drinks, Chug and
    Light Chug.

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
        including the part that brought hunger down to 0. The timer is capped at 11000.
      * Uncooked food that is dangerous uncooked resets the health from food timer to 0.
      * The health from food timer counts down by 1 per tick (48 ticks a second at normal speed).
    Moodles (Moodle.Update):
      * Hungry: hunger > 0.15 / 0.25 / 0.45 / 0.70 for levels 1-4.
      * FoodEaten: timer > 0 is Satiated (1), > S Well Fed (2), > 2S Stuffed (3),
        > 3S Full to Bursting (4), where S = getStandardHealthFromFoodTime() (1600).
        Vanilla won't let you START eating at level 3 or above, but a bite started at
        level 2 or below can push the timer past 3S. That's how Full to Bursting happens.
      * MoodlesUI.update() never draws FoodEaten below level 3: Satiated and Well Fed are
        tracked (getMoodleLevel returns them) but hidden. Only Stuffed and Full to
        Bursting appear on screen.
]]

require "ISUI/ISInventoryPaneContextMenu"
require "TimedActions/ISEatFoodAction"

SnackDineGorge = SnackDineGorge or {}

local DEFAULTS = { SnackMax = 10 }

-- Hunger moodle thresholds (MoodleStat.HUNGRY). A level applies while hunger is above it.
local HUNGER_THRESHOLDS = { 0.15, 0.25, 0.45, 0.70 }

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
        local ticks = estimateEatTicks(playerObj, food, eatArgument(food, fractionOfLeft(food, guess)))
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
        local ticks = estimateEatTicks(playerObj, food, eatArgument(food, fractionOfLeft(food, eaten)))
        return math.min(HEALTH_FROM_FOOD_TIMER_MAX, math.max(0, timer - ticks) + eaten * perHunger)
    end

    return bites
end

-- Tooltip shows the hunger points the option eats from the item (effective hunger x 100,
-- rounded, at least 1), in the same "Hunger: -N" form as the item's own tooltip.
local function addTooltip(option, food, fraction)
    local tooltip = ISInventoryPaneContextMenu.addToolTip()
    local points = tostring(math.max(1, math.floor(fraction * hungerLeft(food) * 100 + 0.5)))
    if fraction >= 1 then
        tooltip.description = getText("Tooltip_SnackDineGorge_HungerAll", points)
    else
        tooltip.description = getText("Tooltip_SnackDineGorge_Hunger", points)
    end
    option.toolTip = tooltip
end

-- Labels for food you eat and for food you drink (canned milk, hot drinks, ...).
-- Consume replaces the largest option's label when it eats no more hunger than the
-- character has, so nothing is eaten past hunger 0. Smaller options stay listed.
-- When Dine isn't listed (hidden because it would eat the same as the largest option),
-- the largest option takes the label that matches where it leaves you: Consume (not past
-- hunger 0), Dine (past hunger 0, within Well Fed) or Gorge (Stuffed or beyond). With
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

-- Food the game treats as a drink, the same test ISEatFoodAction uses for its animation.
local function isDrink(food)
    return food:getCustomMenuOption() == getText("ContextMenu_Drink")
end

function SnackDineGorge.buildSubMenu(subMenu, items, food, player, playerObj, openingRecipe)
    local bites = SnackDineGorge.computeBites(playerObj, food)
    local labels = isDrink(food) and LABELS.drink or LABELS.eat
    local onEat = ISInventoryPaneContextMenu.onEatItems

    -- Gorge/Chug: always listed; eats until its target, or the whole item if that's not enough.
    -- The smaller options only appear when they eat less than the option above them;
    -- otherwise they would just be another name for it.
    local candidates
    if bites.split then
        candidates = { { labels.light, bites.lightGorge } }
    else
        candidates = { { labels.medium, bites.dine }, { labels.small, bites.snack } }
    end
    local entries = { { key = labels.large, fraction = fractionOfLeft(food, bites.gorge) } }
    local largest = entries[1].fraction
    local dineListed = false
    for _, candidate in ipairs(candidates) do
        local key, bite = candidate[1], candidate[2]
        if bite then
            local fraction = fractionOfLeft(food, bite)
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

    subMenu:clear()
    for _, entry in ipairs(entries) do
        local percentage = eatArgument(food, entry.fraction)
        -- With an opening recipe, vanilla eats the opened item by a whole-number percentage.
        local eatPercentage = nil
        if openingRecipe then
            eatPercentage = math.max(1, math.min(100, math.ceil(percentage * 100 - 1e-6)))
        end
        local option = subMenu:addOption(getText(entry.key), items, onEat, percentage, player, openingRecipe, eatPercentage)
        addTooltip(option, food, entry.fraction)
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
