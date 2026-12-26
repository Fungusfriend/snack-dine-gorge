-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Offline tests for Snack, Dine, Gorge: LuaJIT with stubs for the game API. Run tests/run-tests.ps1.
-- The stubs copy what the vanilla code the mod relies on does (ISContextMenu, ISBaseTimedAction, ISEatFoodAction,
-- the Eat submenu's options, onEatItems / OnNewCraft, checked against build 26486631's Lua). They show what the mod
-- does with what the game returns, not that the game returns it: TESTING.md still covers that.
--
-- Eating time in these stubs: 232 ticks per eating loop for food (171 for drinks); 1 loop under 30 hunger points
-- eaten, 2 under 80, else 3. The mod's estimate adds 50% and 48 ticks: 396, 744, or 1092 ticks for 1, 2, or 3 loops.
local root = arg[1]
local repo = (arg[0]:gsub("\\", "/"):match("^(.*)/tests/[^/]+$")) or "."
package.path = root .. "/client/?.lua;" .. root .. "/shared/?.lua;" .. package.path

local count, fails = 0, 0
local function check(name, ok)
    count = count + 1
    if ok then print("ok   " .. name) else fails = fails + 1; print("FAIL " .. name) end
end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-9 end

-- Stubs ---------------------------------------------------------------------
local usedKeys = {}
getText = function(key, ...)
    usedKeys[key] = true
    local args = { ... }
    if #args == 0 then return key end
    return key .. "|" .. table.concat(args, "|")
end
instanceof = function(o, cls) return type(o) == "table" and o.class == cls end
local client = false
isClient = function() return client end
isServer = function() return false end
CharacterStat = { HUNGER = "HUNGER" }
local handlers = {}
Events = setmetatable({}, { __index = function(t, k)
    local e = { Add = function(f) handlers[k] = f end }
    rawset(t, k, e)
    return e
end })

-- ISContextMenu: options[1..numOptions-1], submenus found by subOption.
local subMenus = {}
local Menu = {}
Menu.__index = Menu
local function newMenu()
    local m = setmetatable({ options = {}, numOptions = 1 }, Menu)
    subMenus[#subMenus + 1] = m
    m.subOptionNums = #subMenus
    return m
end
function Menu:addOption(name, target, onSelect, p1, p2, p3, p4)
    local o = { name = name, target = target, onSelect = onSelect, param1 = p1, param2 = p2, param3 = p3, param4 = p4 }
    self.options[self.numOptions] = o
    self.numOptions = self.numOptions + 1
    return o
end
function Menu:addSubMenu(option, menu) option.subOption = menu.subOptionNums end
function Menu:getSubMenu(num) return subMenus[num] end
function Menu:clear() self.options = {}; self.numOptions = 1 end
function Menu:calcWidth()
    local width = 0
    for i = 1, self.numOptions - 1 do width = math.max(width, #self.options[i].name) end
    return width
end
function Menu:setWidth(w) self.width = w end

ISBaseTimedAction = { Type = "ISBaseTimedAction" }
ISBaseTimedAction.__index = ISBaseTimedAction
function ISBaseTimedAction:derive(type)
    local o = {}
    setmetatable(o, self)
    self.__index = self
    o.Type = type
    return o
end
function ISBaseTimedAction:new(character)
    local o = {}
    setmetatable(o, self)
    self.__index = self
    o.character = character
    return o
end

-- ISEatFoodAction, cut down to its timing (see the top of this file).
local durationFails = false
package.preload["TimedActions/ISEatFoodAction"] = function()
    ISEatFoodAction = ISBaseTimedAction:derive("ISEatFoodAction")
    function ISEatFoodAction:getDuration()
        if durationFails then error("no duration") end
        if self.character:isTimedActionInstant() then return 1 end
        local drink = self.item:getCustomMenuOption() == getText("ContextMenu_Drink")
        local eaten = math.abs((drink and self.item:getThirstChange() or self.item:getBaseHunger()) * self.percentage * 100)
        local limits = drink and { 3, 6 } or { 30, 80 }
        local loops = 1
        if eaten >= limits[1] then loops = 2 end
        if eaten >= limits[2] then loops = 3 end
        return (drink and 171 or 232) * loops
    end
    function ISEatFoodAction:new(character, item, percentage)
        local o = ISBaseTimedAction.new(self, character)
        o.item = item
        o.percentage = percentage
        if not o.percentage then o.percentage = 1 end
        o.maxTime = ISEatFoodAction.getDuration(o)
        return o
    end
    return true
end

-- Vanilla's menu pieces the mod calls or replaces.
local queued, newCrafts = {}, {}
local failEat = false
ISTimedActionQueue = { queues = {} }
function ISTimedActionQueue.getTimedActionQueue(playerObj)
    ISTimedActionQueue.queues[playerObj] = ISTimedActionQueue.queues[playerObj] or { queue = {} }
    return ISTimedActionQueue.queues[playerObj]
end
ISInventoryPane = { getActualItems = function(items) return items end }
local currentPlayer
getSpecificPlayer = function(n) if n == 0 then return currentPlayer end end
package.preload["ISUI/ISInventoryPaneContextMenu"] = function()
    ISInventoryPaneContextMenu = {}
    ISInventoryPaneContextMenu.addToolTip = function() return {} end
    ISInventoryPaneContextMenu.getContainers = function(character) return "containers" end
    ISInventoryPaneContextMenu.eatItem = function(item, percentage, player, openingRecipe, eatPercentage)
        if failEat then error("vanilla broke") end
        local playerObj = getSpecificPlayer(player)
        if openingRecipe then
            ISInventoryPaneContextMenu.OnNewCraft(item, openingRecipe, player, false, eatPercentage)
        else
            queued[#queued + 1] = ISEatFoodAction:new(playerObj, item, percentage)
        end
    end
    ISInventoryPaneContextMenu.onEatItems = function(items, percentage, player, openingRecipe, eatPercentage)
        items = ISInventoryPane.getActualItems(items)
        ISInventoryPaneContextMenu.eatItem(items[1], percentage, player, openingRecipe, eatPercentage)
    end
    -- Queues the opening recipe; with an eat percentage the recipe's OnCreate would eat the created item.
    ISInventoryPaneContextMenu.OnNewCraft = function(selectedItem, recipe, player, all, eatPercentage)
        local playerObj = getSpecificPlayer(player)
        local action = { Type = "ISHandcraftAction", character = playerObj, recipe = recipe }
        action.logic = { getRecipeData = function() return {
            getAllCreatedItems = function()
                local created = recipe.created or {}
                return { size = function() return #created end, get = function(_, i) return created[i + 1] end }
            end } end }
        function action:performRecipe() self.performed = true end
        function action:addAfter(a) self.after = a end
        newCrafts[#newCrafts + 1] = { action = action, eatPercentage = eatPercentage }
        local q = ISTimedActionQueue.getTimedActionQueue(playerObj).queue
        q[#q + 1] = action
    end
    return true
end

-- Opening recipes: HandcraftLogic works out the created item's script; instanceItem makes it.
local scripts = {}
instanceItem = function(name) return scripts[name] and scripts[name]() end
HandcraftLogic = { new = function(player, craftBench, isoObject)
    local logic = { recipe = nil }
    function logic:setContainers(containersToUse) end
    function logic:setRecipeFromContextClick(recipe, inventoryItem) self.recipe = recipe end
    function logic:getRecipeData() if self.recipe.broken then error("no recipe data") end return {} end
    return logic
end }
local function recipe(outputName, ticks)
    local r = { ticks = ticks }
    function r:getTime() return self.ticks end
    function r:getOutputs()
        return { size = function() return 1 end, get = function()
            return { getItem = function() return { getFullName = function() return outputName end } end }
        end }
    end
    return r
end

-- A food item. hunger: effective hunger left (getHungerChange), in hunger units (0.5 = 50 points).
-- raw: hungChange (what's left before cooked/stale adjustments), base: baseHunger (the whole item).
local function food(hunger, opts)
    opts = opts or {}
    local f = { class = "Food", hunger = hunger, raw = opts.raw or hunger, base = opts.base or opts.raw or hunger,
        cooked = opts.cooked or false, dangerous = opts.dangerous or false, menu = opts.drink and "ContextMenu_Drink" or nil,
        thirst = opts.thirst or 0 }
    function f:getHungerChange() return -self.hunger end
    function f:getHungChange() return -self.raw end
    function f:getBaseHunger() return -self.base end
    function f:isCooked() return self.cooked end
    function f:isbDangerousUncooked() return self.dangerous end
    function f:getCustomMenuOption() return self.menu end
    function f:getThirstChange() return -self.thirst end
    return f
end

-- A player at `hunger` (0..1) with the health from food timer at `timer`. S = 1600.
local function player(hunger, timer)
    local p = { hunger = hunger, timer = timer or 0, instant = false }
    function p:getStats() return { get = function(_, stat) if stat == CharacterStat.HUNGER then return p.hunger end end } end
    function p:getBodyDamage()
        return { getStandardHealthFromFoodTime = function() return 1600 end,
                 getHealthFromFoodTimer = function() return p.timer end }
    end
    function p:isTimedActionInstant() return self.instant end
    return p
end

-- Load, in the game's order: shared before client, each folder sorted by path.
require "TimedActions/SnackDineGorgeTasteAction"
require "SnackDineGorge"
PZAPI = nil
require "SnackDineGorgeOptions"
local S = SnackDineGorge
local onFill = handlers.OnFillInventoryObjectContextMenu

-- Opens the item's context menu as vanilla builds it (Eat submenu with All / 1/2 / 1/4) and returns the submenu.
local function eatMenu(playerObj, item, openingRecipe)
    currentPlayer = playerObj
    local context = newMenu()
    context:addOption("Something before", nil, nil)
    local eat = context:addOption("ContextMenu_Eat", { item }, nil)
    local sub = newMenu()
    context:addSubMenu(eat, sub)
    local onEat = ISInventoryPaneContextMenu.onEatItems
    sub:addOption("Vanilla All", { item }, onEat, 1, 0, openingRecipe, 100)
    sub:addOption("Vanilla Half", { item }, onEat, 0.5, 0, openingRecipe, 50)
    onFill(0, context, { item })
    return sub
end
local function short(key) return (key:gsub("^ContextMenu_SnackDineGorge_", "")) end
local function names(menu)
    local t = {}
    for i = 1, menu.numOptions - 1 do t[i] = short(menu.options[i].name) end
    return table.concat(t, ",")
end
local function tip(option) return option.toolTip and option.toolTip.description end

-- computeBites --------------------------------------------------------------
-- Targets with S = 1600: Dine 2400, Well Fed top 3200, Light Gorge 4000, Gorge (4800 + 11000) / 2 = 7900.
-- Uncooked food adds 13000 timer per hunger unit eaten.
local b = S.computeBites(player(0.3, 0), food(0.5))
check("hungry: Snack capped at the default Snack limit, 10 shown points (50 -> 40.5)", near(b.snack, 0.095))
check("hungry: Dine eats to hunger 0 (+epsilon)", near(b.dine, 0.302))
check("hungry: Gorge fills the timer to 7900", near(b.gorge, 7900 / 13000))
check("hungry: no split menu", b.split == nil)
check("hungry: hunger reported", b.hunger == 0.3)

-- The Snack limit comes from SnackDineGorge.snackLimit (the options file, loaded further down); stand-ins here.
---@type any
local standInLimit = 0
---@diagnostic disable-next-line: duplicate-set-field
S.snackLimit = function() return standInLimit end
b = S.computeBites(player(0.3, 0), food(0.5))
check("Snack limit 0: no cap, Snack eats to hunger 0", near(b.snack, 0.302))
standInLimit = 5
b = S.computeBites(player(0.3, 0), food(0.5))
check("Snack limit 5: 5 shown points (50 -> 45.5)", near(b.snack, 0.045))
standInLimit = -3
b = S.computeBites(player(0.3, 0), food(0.5))
check("negative Snack limit falls back to 10", near(b.snack, 0.095))
standInLimit = "x"
b = S.computeBites(player(0.3, 0), food(0.5))
check("non-number Snack limit falls back to 10", near(b.snack, 0.095))
S.snackLimit = nil
b = S.computeBites(player(0.001, 0), food(0.5))
check("nearly full: Snack is at least the smallest bite (1 point)", near(b.snack, 0.01))

-- At hunger 0, the timer counts down while eating: Dine at timer 2000 first guesses 400/13000 (3 points, 1 loop,
-- 396 ticks), then aims from 2000 - 396.
b = S.computeBites(player(0, 2000), food(0.5))
check("hunger 0: no Snack", b.snack == nil)
check("hunger 0: Dine tops up to 2400, allowing for the countdown", near(b.dine, (2400 - (2000 - 396)) / 13000))
-- Gorge first guesses 5900/13000 (45 points, 2 loops, 744 ticks).
check("hunger 0: Gorge allows for the countdown", near(b.gorge, (7900 - (2000 - 744)) / 13000))
b = S.computeBites(player(0, 2000), food(0.5), 100)
check("lead ticks (opening the can) count down too", near(b.dine, (2400 - (2000 - 100 - 396)) / 13000))
b = S.computeBites(player(0, 2399.99), food(0.5))
check("hunger 0, timer just under Dine's target: still a Dine", b.dine ~= nil and b.split == nil)

-- Split menu: hunger 0 and the timer at or past Dine's target.
b = S.computeBites(player(0, 3000), food(0.5))
check("split: flagged", b.split == true)
check("split: no Dine", b.dine == nil)
check("split: Light Gorge fills to 4000 (1 loop)", near(b.lightGorge, (4000 - (3000 - 396)) / 13000))
check("split: Gorge (2 loops)", near(b.gorge, (7900 - (3000 - 744)) / 13000))
b = S.computeBites(player(0, 2400), food(0.5))
check("split starts at Dine's target", b.split == true)

-- Cooked food fills the timer twice as fast.
b = S.computeBites(player(0, 0), food(0.52, { raw = 0.4, cooked = true }))
check("cooked: Gorge needs half the hunger", near(b.gorge, 7900 / 26000))
-- Food that's dangerous uncooked resets the timer: nothing to fill.
b = S.computeBites(player(0.3, 5000), food(0.5, { dangerous = true }))
check("dangerous uncooked: Dine eats to hunger 0 only", near(b.dine, 0.302))
check("dangerous uncooked: Gorge eats it all", b.gorge >= 1e9)
check("dangerous uncooked: timer after is 0", b.timerAfter(0.5) == 0)
b = S.computeBites(player(0, 5000), food(0.5, { dangerous = true }))
check("dangerous uncooked at hunger 0: no Dine, no split", b.dine == nil and b.split == nil)
b = S.computeBites(player(0, 0), food(0.5, { cooked = true, dangerous = true }))
check("cooked beats dangerous uncooked", near(b.gorge, 7900 / 26000))

-- timerAfter: timer minus the countdown, plus what the bite adds, capped at 11000.
b = S.computeBites(player(0.1, 1000), food(0.5))
check("timerAfter: 0.15 eaten (1 loop)", near(b.timerAfter(0.15), (1000 - 396) + 0.15 * 13000))
check("timerAfter: capped at 11000", b.timerAfter(1) == 11000)
check("wellFedTop is 2S", b.wellFedTop == 3200)
b = S.computeBites(player(0.1, 100), food(0.5))
check("timerAfter: countdown can't take the timer below 0", near(b.timerAfter(0.15), 0.15 * 13000))

-- When ISEatFoodAction.getDuration fails, the estimate assumes 3 loops: 1092 ticks.
durationFails = true
b = S.computeBites(player(0, 2000), food(0.5))
durationFails = false
check("duration failure: falls back to 3 loops", near(b.dine, (2400 - (2000 - 1092)) / 13000))

-- Goal-based menu ------------------------------------------------------------
local item = food(0.5)
local menu = eatMenu(player(0.3, 0), item)
check("hungry: Gorge, Dine, Snack, Taste", names(menu) == "Gorge,Dine,Snack,Taste")
check("hungry: Gorge eats it all (its bite is bigger than the item)", menu.options[1].param1 == 1)
check("hungry: Dine 0.302 of 0.5", near(menu.options[2].param1, 0.302 / 0.5))
check("hungry: Snack 0.095 of 0.5", near(menu.options[3].param1, 0.19))
check("hungry: Taste 1 point (0.5 of 50 -> 49.5)", near(menu.options[4].param1, 0.01))
check("hungry: Gorge tooltip", tip(menu.options[1]) == "Tooltip_SnackDineGorge_HungerAll|50")
check("hungry: Dine tooltip rounds as the game shows it (50 -> 19.8 shows 31)",
    tip(menu.options[2]) == "Tooltip_SnackDineGorge_Hunger|31")
check("hungry: Snack tooltip", tip(menu.options[3]) == "Tooltip_SnackDineGorge_Hunger|10")
check("hungry: Taste tooltip with the eating note",
    tip(menu.options[4]) == "Tooltip_SnackDineGorge_Hunger|1 <LINE> Tooltip_SnackDineGorge_TasteNoteEat")
check("options call onEatItems with the items and player",
    menu.options[1].onSelect == ISInventoryPaneContextMenu.onEatItems and menu.options[1].target[1] == item
    and menu.options[1].param2 == 0)
check("no opening recipe: no eat percentage", menu.options[1].param3 == nil and menu.options[1].param4 == nil)
check("Taste calls onTaste", menu.options[4].onSelect == S.onTaste)

menu = eatMenu(player(0.8, 0), food(0.2))
check("item within hunger: Consume, Snack, Taste (Dine would eat the same)", names(menu) == "Consume,Snack,Taste")
menu = eatMenu(player(0.1, 0), food(0.15))
check("Dine hidden, the whole item stays within Well Fed: labelled Dine", names(menu) == "Dine,Snack,Taste")
menu = eatMenu(player(0.5, 0), food(0.503))
check("Dine hidden, the whole item goes past Well Fed: stays Gorge", names(menu) == "Gorge,Snack,Taste")
menu = eatMenu(player(0.5, 0), food(0.52))
check("Dine at 0.502 of 0.52 leaves 1.8 points: listed", names(menu) == "Gorge,Dine,Snack,Taste")

menu = eatMenu(player(0.3, 0), food(0.5, { drink = true }))
check("drink: Chug, Gulp, Sip, Taste", names(menu) == "Chug,Gulp,Sip,Taste")
check("drink: Taste has the drinking note",
    tip(menu.options[4]) == "Tooltip_SnackDineGorge_Hunger|1 <LINE> Tooltip_SnackDineGorge_TasteNoteDrink")
menu = eatMenu(player(0.8, 0), food(0.2, { drink = true }))
check("drink within hunger: Consume, Sip, Taste", names(menu) == "Consume,Sip,Taste")

menu = eatMenu(player(0, 3000), food(0.5))
check("split: Gorge, Light Gorge, Taste", names(menu) == "Gorge,LightGorge,Taste")
check("split: Gorge eats part", near(menu.options[1].param1, (7900 - 2256) / 13000 / 0.5))
check("split: Light Gorge eats less", near(menu.options[2].param1, 1396 / 13000 / 0.5))
menu = eatMenu(player(0, 3000), food(0.5, { drink = true }))
check("split, drink: Chug, Light Chug, Taste", names(menu) == "Chug,LightChug,Taste")
menu = eatMenu(player(0, 3000), food(0.05))
check("split, small item: Light Gorge as big as Gorge is hidden, no relabel", names(menu) == "Gorge,Taste")

-- The game's display: (int)(hungerChange * 100) in float. 0.29 * 100 is 28.999... in double, 29 in float.
menu = eatMenu(player(0.8, 0), food(0.29))
check("display rounding: a 29-point item shows 29", tip(menu.options[1]) == "Tooltip_SnackDineGorge_HungerAll|29")
-- Taste from 8.7 points eats to 7.5, so the item shows 8 -> 7.
item = food(0.087)
menu = eatMenu(player(0.8, 0), item)
local taste = menu.options[menu.numOptions - 1]
check("Taste from 8.7 points eats 1.2", near(taste.param1, 0.012 / 0.087))
check("Taste from 8.7 points shows -1",
    tip(taste) == "Tooltip_SnackDineGorge_Hunger|1 <LINE> Tooltip_SnackDineGorge_TasteNoteEat")
menu = eatMenu(player(0.8, 0), food(0.015))
check("Taste on a 1-point item eats it all", tip(menu.options[menu.numOptions - 1]) ==
    "Tooltip_SnackDineGorge_HungerAll|1 <LINE> Tooltip_SnackDineGorge_TasteNoteEat")
-- Eat() eats the rest when less than 1 point would be left, so such an option finishes the item: it eats the same
-- as an option above it that finishes it too, and is hidden.
menu = eatMenu(player(0.8, 0), food(0.104))
check("Snack leaving under 1 point eats the same as Consume: hidden", names(menu) == "Consume,Taste"
    and tip(menu.options[1]) == "Tooltip_SnackDineGorge_HungerAll|10")
menu = eatMenu(player(0.8, 0), food(0.111))
check("Snack leaving 1.1 points is still listed", names(menu) == "Consume,Snack,Taste"
    and tip(menu.options[2]) == "Tooltip_SnackDineGorge_Hunger|10")
menu = eatMenu(player(0.3, 0), food(0.612))
check("Gorge leaving under 1 point eats it all", names(menu) == "Gorge,Dine,Snack,Taste"
    and menu.options[1].param1 == 1 and tip(menu.options[1]) == "Tooltip_SnackDineGorge_HungerAll|61")
menu = eatMenu(player(0, 3000), food(0.115))
check("split: Light Gorge leaving under 1 point eats the same as Gorge: hidden", names(menu) == "Gorge,Taste")
menu = eatMenu(player(0.1, 0), food(0.108))
check("Dine and Snack both finishing the item: one option, relabelled Dine", names(menu) == "Dine,Taste")

-- The percentage is a fraction of the whole item: half of a 50-point item is left (raw 0.25 of base 0.5).
menu = eatMenu(player(0.1, 0), food(0.25, { raw = 0.25, base = 0.5 }))
check("partly eaten item: Snack's percentage is of the whole item", near(menu.options[3].param1, 0.095 / 0.5))

-- Reishi Balm's partly eaten fix: an eat that finishes a partly eaten item is timed on what's left, not on the whole
-- item. The estimate follows it when it's loaded and on. The item here has 20.5 of its 100 points left: finishing it is
-- 1092 ticks in vanilla (3 loops), 396 with the fix (1 loop). TESTING.md case 25 uses the same numbers. The stand-in
-- copies the fix's two functions the mod calls.
local function reishiBalm(on)
    return { PartlyEaten = {
        isOn = function() return on end,
        percentageFor = function(item, percentage)
            return math.min(percentage, item:getHungChange() / item:getBaseHunger())
        end,
    } }
end
local function partlyEaten() return food(0.205, { raw = 0.205, base = 1 }) end
-- Timer after finishing that item from 1500, then the menu at hunger 20 (0.5 points under what's left).
local function withFix(fix)
    ReishiBalm = fix
    local after = S.computeBites(player(0.2, 1500), partlyEaten()).timerAfter(0.205)
    local m = eatMenu(player(0.2, 1500), partlyEaten())
    ReishiBalm = nil
    return after, names(m), m
end
local vanillaAfter, fixedAfter = (1500 - 1092) + 0.205 * 13000, (1500 - 396) + 0.205 * 13000
local after, listed, vanillaMenu = withFix(nil)
check("no Reishi Balm: finishing a partly eaten item is timed as the whole item", near(after, vanillaAfter))
check("no Reishi Balm: estimate within Well Fed, labelled Dine", listed == "Dine,Snack,Taste")
local fixedMenu
after, listed, fixedMenu = withFix(reishiBalm(true))
check("partly eaten fix on: timed on what's left", near(after, fixedAfter))
check("partly eaten fix on: estimate past Well Fed, labelled Gorge", listed == "Gorge,Snack,Taste")
check("partly eaten fix on: the option still passes 1 to the eat action",
    fixedMenu.options[1].param1 == 1 and vanillaMenu.options[1].param1 == 1)
after, listed = withFix(reishiBalm(false))
check("partly eaten fix off: vanilla's timing", near(after, vanillaAfter) and listed == "Dine,Snack,Taste")

-- Anything unexpected falls back to vanilla's timing without an error.
local function broken(change)
    local fix = reishiBalm(true)
    change(fix.PartlyEaten)
    return fix
end
for _, case in ipairs({
    { "another version without the fix", {} },
    { "isOn missing", broken(function(f) f.isOn = nil end) },
    { "percentageFor missing", broken(function(f) f.percentageFor = nil end) },
    { "isOn errors", broken(function(f) f.isOn = function() error("broken") end end) },
    { "percentageFor errors", broken(function(f) f.percentageFor = function() error("broken") end end) },
    { "percentageFor returns nothing", broken(function(f) f.percentageFor = function() end end) },
}) do
    local ok, result, labels = pcall(withFix, case[2])
    ReishiBalm = nil
    check("Reishi Balm, " .. case[1] .. ": vanilla's timing",
        ok and near(result, vanillaAfter) and labels == "Dine,Snack,Taste")
end

-- A full item, and an option that eats less than what's left, are timed the same with the fix.
ReishiBalm = reishiBalm(true)
b = S.computeBites(player(0.1, 1000), food(0.5))
check("partly eaten fix on, full item: same estimate", near(b.timerAfter(0.5), (1000 - 744) + 0.5 * 13000))
b = S.computeBites(player(0.1, 1000), food(0.35, { raw = 0.35, base = 1 }))
check("partly eaten fix on, eating less than what's left: same estimate",
    near(b.timerAfter(0.31), (1000 - 744) + 0.31 * 13000))
ReishiBalm = nil

-- Dangerous uncooked food: the Fixed Portions amounts (here the defaults, 50 / 25 / 10: no options API), even with
-- Fixed Portions off, whatever the character's hunger or timer.
local function params(m)
    local t = {}
    for i = 1, m.numOptions - 1 do t[i] = short(m.options[i].name) .. "=" .. tostring(m.options[i].param1) .. tip(m.options[i]) end
    return table.concat(t, ";")
end
menu = eatMenu(player(0.3, 0), food(0.5, { dangerous = true }))
check("dangerous uncooked: fixed amounts with Fixed Portions off", names(menu) == "Gorge,Dine,Snack,Taste"
    and menu.options[1].param1 == 1 and tip(menu.options[2]) == "Tooltip_SnackDineGorge_Hunger|25"
    and tip(menu.options[3]) == "Tooltip_SnackDineGorge_Hunger|10")
check("dangerous uncooked: Dine leaves 25.5 (shown 25)", near(menu.options[2].param1, 0.245 / 0.5))
local hungry = params(menu)
check("dangerous uncooked: same menu at hunger 0 and a high timer (no split, no Consume)",
    params(eatMenu(player(0, 5000), food(0.5, { dangerous = true }))) == hungry)
check("dangerous uncooked: same menu at high hunger (no Consume)",
    params(eatMenu(player(0.9, 0), food(0.5, { dangerous = true }))) == hungry)
menu = eatMenu(player(0.3, 0), food(0.2, { dangerous = true }))
check("dangerous uncooked, 20-point item: collapses as Fixed Portions does", names(menu) == "Dine,Snack,Taste")
menu = eatMenu(player(0.3, 0), food(0.5, { dangerous = true, drink = true }))
check("dangerous uncooked drink: Chug, Gulp, Sip with fixed amounts", names(menu) == "Chug,Gulp,Sip,Taste"
    and tip(menu.options[2]) == "Tooltip_SnackDineGorge_Hunger|25")
check("dangerous uncooked but cooked: goal-based, as for any cooked food",
    params(eatMenu(player(0.1, 0), food(0.52, { raw = 0.4, cooked = true, dangerous = true })))
    == params(eatMenu(player(0.1, 0), food(0.52, { raw = 0.4, cooked = true }))))
check("not dangerous: goal-based", params(eatMenu(player(0.3, 0), food(0.5))) ~= hungry)
local portionAmounts = S.portionAmounts
S.portionAmounts = nil
menu = eatMenu(player(0.3, 0), food(0.5, { dangerous = true }))
S.portionAmounts = portionAmounts
check("dangerous uncooked without the options file: goal-based", names(menu) == "Gorge,Dine,Snack,Taste"
    and near(menu.options[2].param1, 0.604))
local rawCan = food(0)
scripts["Base.RawOpened"] = function() return food(0.5, { dangerous = true }) end
menu = eatMenu(player(0.3, 0), rawCan, recipe("Base.RawOpened", 50))
check("Open and Eat: judged on the opened item (dangerous uncooked: fixed)", params(menu):gsub(";Taste.*", "")
    == hungry:gsub(";Taste.*", "") and tip(menu.options[2]) == "Tooltip_SnackDineGorge_Hunger|25"
    and menu.options[1].param4 == 100)

-- Left alone.
local function vanillaKept(m) return m.numOptions == 3 and m.options[1].name == "Vanilla All" end
check("item with no hunger (cigarettes): vanilla's submenu kept", vanillaKept(eatMenu(player(0.3, 0), food(0))))
item = food(0.5)
item.class = "Clothing"
check("not food: vanilla's submenu kept", vanillaKept(eatMenu(player(0.3, 0), item)))
currentPlayer = nil
local context = newMenu()
local eat = context:addOption("ContextMenu_Eat", { food(0.5) }, nil)
local sub = newMenu()
context:addSubMenu(eat, sub)
sub:addOption("Vanilla All", { food(0.5) }, ISInventoryPaneContextMenu.onEatItems, 1, 0)
onFill(0, context, {})
check("no player: vanilla's submenu kept", sub.options[1].name == "Vanilla All")
context = newMenu()
eat = context:addOption("Other", nil, nil)
sub = newMenu()
context:addSubMenu(eat, sub)
sub:addOption("Other sub", nil, function() end)
onFill(0, context, {})
check("a submenu that doesn't eat is left alone", sub.options[1].name == "Other sub")
check("no submenu at all: no error", pcall(onFill, 0, newMenu(), {}))

-- Taste action -------------------------------------------------------------
local p = player(0.3, 0)
local a = SnackDineGorgeTasteAction:new(p, food(0.5), 0.01)
check("taste: 3 food loops (696)", a.maxTime == 696)
check("taste: Type is its class name (server rebuilds it)", a.Type == "SnackDineGorgeTasteAction")
check("taste: is an eat action", getmetatable(SnackDineGorgeTasteAction) == ISEatFoodAction)
check("taste: keeps the percentage", a.percentage == 0.01)
a = SnackDineGorgeTasteAction:new(p, food(0.5, { drink = true }), 0.01)
check("taste: 3 drink loops (513)", a.maxTime == 513)
p.instant = true
a = SnackDineGorgeTasteAction:new(p, food(0.5), 0.01)
check("taste: instant timed actions take 1 tick", a.maxTime == 1)
p.instant = false

-- onTaste without an opening recipe.
local eatNew = ISEatFoodAction.new
item = food(0.5)
currentPlayer = p
queued = {}
S.onTaste({ item }, 0.01, 0, nil, nil)
check("onTaste queues a Taste action", #queued == 1 and queued[1].Type == "SnackDineGorgeTasteAction")
check("onTaste: Taste's duration", queued[1].maxTime == 696)
check("onTaste restores ISEatFoodAction.new", ISEatFoodAction.new == eatNew)
failEat = true
local ok, err = pcall(S.onTaste, { item }, 0.01, 0, nil, nil)
failEat = false
check("onTaste passes an error on", not ok and tostring(err):find("vanilla broke") ~= nil)
check("onTaste restores ISEatFoodAction.new after an error", ISEatFoodAction.new == eatNew)

-- Open and Eat --------------------------------------------------------------
local can = food(0) -- the unopened can holds no hunger of its own: portions must come from the opened item
local opened
scripts["Base.OpenedChili"] = function() opened = food(0.5); return opened end
local openRecipe = recipe("Base.OpenedChili", 50) -- 50 * 5 = 250 ticks to open
menu = eatMenu(player(0, 2000), can, openRecipe)
check("open and eat: measured on the opened item", names(menu) == "Gorge,Dine,Taste")
local dineBite = (2400 - (2000 - 250 - 396)) / 13000
check("open and eat: opening time counts down too", near(menu.options[2].param1, dineBite / 0.5))
check("open and eat: options call onOpenAndEat", menu.options[1].onSelect == S.onOpenAndEat
    and menu.options[4] == nil)
check("open and eat: Taste still calls onTaste", menu.options[3].onSelect == S.onTaste)
check("open and eat: recipe passed on", menu.options[2].param3 == openRecipe)
check("open and eat: whole-number eat percentage, rounded up",
    menu.options[1].param4 == 100 and menu.options[2].param4 == math.ceil(dineBite / 0.5 * 100))
check("open and eat: Taste's eat percentage is at least 1", menu.options[3].param4 == 1)
local broken = recipe("Base.OpenedChili", 50)
broken.broken = true
check("open and eat: no opened item -> vanilla's submenu kept", vanillaKept(eatMenu(player(0, 2000), can, broken)))
check("open and eat: opened item not food -> vanilla's submenu kept",
    vanillaKept(eatMenu(player(0, 2000), can, recipe("Base.Missing", 50))))
local slow = recipe("Base.OpenedChili", 50)
function slow:getTime() error("no time") end
menu = eatMenu(player(0, 2000), can, slow)
check("open and eat: opening time unknown counts as 0",
    near(menu.options[2].param1, (2400 - (2000 - 396)) / 13000 / 0.5))

-- Snack limit against the shown hunger. An opened Canned Chili holds 16 points: exactly 10 off leaves 5.9999998 in
-- float, shown as 5, so Snack read -11.
local function asFloat(x) return tonumber(require("ffi").new("float[1]", x)[0]) end
local function shownHunger(h) return math.floor(asFloat(h * 100)) end
local function snackOption(m)
    for i = 1, m.numOptions - 1 do
        if short(m.options[i].name) == "Snack" then return m.options[i] end
    end
end
local wrongDrop, overLimit = {}, {}
S.snackLimit = function() return standInLimit end
for limit = 1, 20 do
    standInLimit = limit
    for tenths = (limit + 2) * 10, 1000 do
        local left = asFloat(tenths / 1000)
        local option = snackOption(eatMenu(player(0.9, 0), food(left)))
        local eaten = option and option.param1 * left or 0
        local drop = shownHunger(left) - shownHunger(asFloat(left - eaten))
        if drop ~= limit or not option or tip(option) ~= "Tooltip_SnackDineGorge_Hunger|" .. limit then
            wrongDrop[#wrongDrop + 1] = limit .. " of " .. tenths / 10
        end
        if eaten > limit / 100 + 0.000011 then overLimit[#overLimit + 1] = limit .. " of " .. tenths / 10 end
    end
end
check("Snack limits 1-20, items to 100 points: tooltip and shown drop are the limit " .. (wrongDrop[1] or ""),
    #wrongDrop == 0)
check("Snack never eats more than the limit (plus 0.001 points) " .. (overLimit[1] or ""), #overLimit == 0)
standInLimit = 10
scripts["Base.OpenedSmallChili"] = function() return food(asFloat(0.16)) end
local chiliSnack = snackOption(eatMenu(player(0.9, 0), can, recipe("Base.OpenedSmallChili", 50)))
check("open and eat, 16-point chili: multiplayer's whole percentage still takes 10 shown points",
    chiliSnack ~= nil and 16 - shownHunger(asFloat(0.16 * (1 - chiliSnack.param4 / 100))) == 10)
S.snackLimit = nil

-- Open and Drink: the label when the opened item is a drink.
scripts["Base.OpenedMilk"] = function() return food(0.3, { drink = true }) end
local milkRecipe = recipe("Base.OpenedMilk", 50)
getScriptManager = function()
    return { getCraftRecipe = function(_, name) return name == "OpenMilk" and milkRecipe or name == "OpenChili" and openRecipe or nil end }
end
-- The context menu vanilla builds for an unopened can; blocked: too full to eat, so grayed out with no submenu.
local function openMenu(recipeName, label, blocked)
    local unopened = food(0)
    function unopened:getOpeningRecipe() return recipeName end
    currentPlayer = player(0.3, 0)
    local context = newMenu()
    local option = context:addOption(label, { unopened }, nil)
    context:setWidth(context:calcWidth())
    if blocked then
        option.notAvailable = true
    else
        local submenu = newMenu()
        context:addSubMenu(option, submenu)
        submenu:addOption("Vanilla All", { unopened }, ISInventoryPaneContextMenu.onEatItems, 1, 0,
            getScriptManager():getCraftRecipe(recipeName), 100)
    end
    onFill(0, context, { unopened })
    return option.name, context, option
end
local EAT, DRINK = "ContextMenu_OpenAndEat", "ContextMenu_OpenAndDrink"
local label, context2, option2 = openMenu("OpenMilk", EAT, false)
check("open and drink: a drink inside is Open and Drink", label == DRINK)
check("open and drink: the menu is wide enough for it", context2.width == #DRINK)
check("open and drink: the submenu has the drink labels",
    context2:getSubMenu(option2.subOption).options[1].name:find("Chug") ~= nil
    or context2:getSubMenu(option2.subOption).options[1].name:find("Consume") ~= nil)
check("open and drink: food inside stays Open and Eat", (openMenu("OpenChili", EAT, false)) == EAT)
check("open and drink: a label another mod changed is left alone", (openMenu("OpenMilk", "Other label", false)) == "Other label")
label, context2, option2 = openMenu("OpenMilk", EAT, true)
check("open and drink: also when too full to eat", label == DRINK and context2.width == #DRINK)
check("open and drink: too full to eat, still grayed out", option2.notAvailable == true and option2.subOption == nil)
check("open and drink: too full to eat, food stays Open and Eat", (openMenu("OpenChili", EAT, true)) == EAT)
check("open and drink: too full to eat, unknown recipe: no error", (openMenu("OpenNothing", EAT, true)) == EAT)

-- Single player: the recipe only opens the can, then the mod eats `percentage` of the created item.
local created = food(0.5)
openRecipe.created = { { class = "InventoryItem" }, created }
p = player(0.3, 0)
currentPlayer = p
newCrafts = {}
ISTimedActionQueue.queues = {}
local onNewCraft = ISInventoryPaneContextMenu.OnNewCraft
S.onOpenAndEat({ can }, 0.4, 0, openRecipe, 40)
check("SP open and eat: recipe queued without an eat percentage", #newCrafts == 1 and newCrafts[1].eatPercentage == nil)
check("SP open and eat: OnNewCraft restored", ISInventoryPaneContextMenu.OnNewCraft == onNewCraft)
local opening = newCrafts[1].action
check("SP open and eat: opening action marked", opening.snackDineGorgeEat == true)
opening:performRecipe()
check("SP open and eat: vanilla's performRecipe still runs", opening.performed == true)
check("SP open and eat: eats the created food item after opening", opening.after ~= nil
    and opening.after.Type == "ISEatFoodAction" and opening.after.item == created and opening.after.percentage == 0.4)
-- A second Open and Eat hooks its own action, not the first one again.
S.onOpenAndEat({ can }, 0.2, 0, openRecipe, 20)
local second = newCrafts[2].action
check("SP open and eat: a second one hooks the new action", second.snackDineGorgeEat == true and second ~= opening)
-- Nothing created that's food: no eat queued.
local emptyRecipe = recipe("Base.OpenedChili", 50)
emptyRecipe.created = { { class = "InventoryItem" } }
S.onOpenAndEat({ can }, 0.2, 0, emptyRecipe, 20)
newCrafts[3].action:performRecipe()
check("SP open and eat: no food created, nothing queued", newCrafts[3].action.after == nil)
-- Taste through Open and Eat: the eat queued after opening is a Taste.
S.onTaste({ can }, 0.01, 0, openRecipe, 1)
newCrafts[4].action:performRecipe()
check("SP open and eat: Taste queues a Taste after opening", newCrafts[4].action.after.Type == "SnackDineGorgeTasteAction")
check("SP open and eat: ISEatFoodAction.new restored after Taste", ISEatFoodAction.new == eatNew)
failEat = true
ok = pcall(S.onOpenAndEat, { can }, 0.2, 0, openRecipe, 20)
failEat = false
check("SP open and eat: OnNewCraft restored after an error", not ok and ISInventoryPaneContextMenu.OnNewCraft == onNewCraft)

-- Multiplayer: vanilla's route, eat percentage and all.
client = true
newCrafts = {}
S.onOpenAndEat({ can }, 0.4, 0, openRecipe, 40)
client = false
check("MP open and eat: vanilla's OnNewCraft with the eat percentage", #newCrafts == 1 and newCrafts[1].eatPercentage == 40
    and newCrafts[1].action.snackDineGorgeEat == nil)

-- Fixed Portions --------------------------------------------------------------
check("without PZAPI, Fixed Portions is off", S.fixedAmounts() == nil)
check("without PZAPI, the minor fullness moodles are off", S.showMinorFullnessMoodles() == false)

-- PZAPI.ModOptions stub: the controls keep their values. page lists what the options page shows, in order.
local controls, loaded, page, resetButton = {}, 0, {}, {}
local function control(id, value) local c = { value = value }; function c:getValue() return self.value end; controls[id] = c; page[#page + 1] = id; return c end
PZAPI = { ModOptions = {
    create = function(_, id)
        local o = { id = id }
        function o:addTickBox(cid, _, default) return control(cid, default) end
        function o:addSlider(cid, _, min, max, step, default, tooltip)
            local c = control(cid, default)
            c.tooltip = tooltip
            return c
        end
        function o:addDescription(text) page[#page + 1] = text end
        function o:addButton(cid, _, tooltip, onclick)
            page[#page + 1] = cid
            resetButton = { tooltip = tooltip, onclick = onclick }
        end
        return o
    end,
    load = function() loaded = loaded + 1 end,
} }
dofile(root .. "/client/SnackDineGorgeOptions.lua")
check("options registered", controls.SnackLimit ~= nil and controls.FixedPortions ~= nil and controls.FixedSnack ~= nil
    and controls.FixedDine ~= nil and controls.FixedGorge ~= nil and controls.ShowMinorFullnessMoodles ~= nil)
check("options page: help under the Snack limit and the amounts, then the moodles and the reset button", table.concat(page, ",") ==
    "SnackLimit,UI_SnackDineGorge_SnackLimit_help,FixedPortions,FixedSnack,FixedDine,FixedGorge,"
    .. "UI_SnackDineGorge_FixedAmount_help,ShowMinorFullnessMoodles,ResetDefaults")
check("sliders: no tooltip, which the game never shows", controls.SnackLimit.tooltip == nil
    and controls.FixedSnack.tooltip == nil and controls.FixedDine.tooltip == nil and controls.FixedGorge.tooltip == nil)

-- Reset to defaults. The page's controls (option.element) as ISSliderPanel and ISTickBox: moving a slider without its
-- ignore flag tells the page something changed, which turns Apply on; setSelected doesn't.
check("reset with the page not built: no error", pcall(resetButton.onclick, nil, {}))
local pageChanged = false
for _, id in ipairs({ "SnackLimit", "FixedSnack", "FixedDine", "FixedGorge" }) do
    controls[id].value = 77
    controls[id].element = { currentValue = 77, setCurrentValue = function(self, v, ignoreOnChange)
        self.currentValue = v
        if not ignoreOnChange then pageChanged = true end
    end }
end
controls.FixedPortions.value = true
controls.FixedPortions.element = { selected = { true }, setSelected = function(self, i, v) self.selected[i] = v end }
controls.ShowMinorFullnessMoodles.value = true
controls.ShowMinorFullnessMoodles.element = { selected = { true }, setSelected = controls.FixedPortions.element.setSelected }
resetButton.onclick(nil, {}) -- ISButton calls onclick(target, button, ...); the mod sets no target
check("reset: every control back to its default", controls.SnackLimit.element.currentValue == 10
    and controls.FixedSnack.element.currentValue == 10 and controls.FixedDine.element.currentValue == 25
    and controls.FixedGorge.element.currentValue == 50 and controls.FixedPortions.element.selected[1] == false
    and controls.ShowMinorFullnessMoodles.element.selected[1] == false)
check("reset: Apply turned on", pageChanged)
check("reset: saved values unchanged until applied", controls.SnackLimit.value == 77 and controls.FixedSnack.value == 77
    and controls.FixedDine.value == 77 and controls.FixedGorge.value == 77 and controls.FixedPortions.value == true
    and controls.ShowMinorFullnessMoodles.value == true)
check("minor fullness moodles: on when ticked", S.showMinorFullnessMoodles() == true)
controls.ShowMinorFullnessMoodles.value = false
check("minor fullness moodles: off when not ticked", S.showMinorFullnessMoodles() == false)
controls.SnackLimit.value, controls.FixedPortions.value = 10, false
controls.FixedSnack.value, controls.FixedDine.value, controls.FixedGorge.value = 10, 25, 50

check("Snack limit: 10 by default", S.snackLimit() == 10 and near(S.computeBites(player(0.3, 0), food(0.5)).snack, 0.095))
controls.SnackLimit.value = 5
check("Snack limit slider at 5: Snack eats 5 points", near(S.computeBites(player(0.3, 0), food(0.5)).snack, 0.045))
controls.SnackLimit.value = 0
check("Snack limit slider at 0: no cap", near(S.computeBites(player(0.3, 0), food(0.5)).snack, 0.302))
controls.SnackLimit.value = 7.6
check("Snack limit slider rounds to whole points", S.snackLimit() == 8)
controls.SnackLimit.value = 10
check("Fixed Portions off by default", S.fixedAmounts() == nil)
local sliderAmounts = S.portionAmounts()
check("portionAmounts: the sliders' defaults while Fixed Portions is off",
    sliderAmounts.snack == 10 and sliderAmounts.dine == 25 and sliderAmounts.gorge == 50)
controls.FixedSnack.value, controls.FixedDine.value, controls.FixedGorge.value = 5, 20, 40
menu = eatMenu(player(0.3, 0), food(0.5, { dangerous = true }))
check("dangerous uncooked, Fixed Portions off: the player's sliders (40, 20, 5)",
    tip(menu.options[1]) == "Tooltip_SnackDineGorge_Hunger|40" and tip(menu.options[2]) == "Tooltip_SnackDineGorge_Hunger|20"
    and tip(menu.options[3]) == "Tooltip_SnackDineGorge_Hunger|5")
check("Fixed Portions off: other food still goal-based", names(eatMenu(player(0.8, 0), food(0.2))) == "Consume,Snack,Taste")
controls.FixedSnack.value, controls.FixedDine.value, controls.FixedGorge.value = 10, 25, 50
handlers.OnGameStart()
check("saved options reloaded at game start", loaded == 1)
controls.FixedPortions.value = true
local amounts = S.fixedAmounts() or {}
check("defaults 10, 25, 50", amounts.snack == 10 and amounts.dine == 25 and amounts.gorge == 50)
controls.FixedSnack.value, controls.FixedDine.value, controls.FixedGorge.value = 0, 12.6, "x"
amounts = S.fixedAmounts() or {}
check("bad slider values: default; fractions rounded", amounts.snack == 10 and amounts.dine == 13 and amounts.gorge == 50)
controls.FixedSnack.value, controls.FixedDine.value, controls.FixedGorge.value = 10, 25, 50

-- Fixed amounts of the item's displayed hunger, whatever the character's hunger.
menu = eatMenu(player(0, 9000), food(0.5))
check("fixed: Gorge, Dine, Snack, Taste (no split, no relabel)", names(menu) == "Gorge,Dine,Snack,Taste")
check("fixed: Gorge 50 points of 50 eats it all", menu.options[1].param1 == 1)
check("fixed: Dine shows -25", tip(menu.options[2]) == "Tooltip_SnackDineGorge_Hunger|25")
check("fixed: Snack shows -10", tip(menu.options[3]) == "Tooltip_SnackDineGorge_Hunger|10")
check("fixed: Dine leaves the item halfway between shown values (24.5)", near(menu.options[2].param1, 0.245 / 0.5))
menu = eatMenu(player(0, 0), food(0.2))
check("fixed, 20-point item: Dine finishes it, Gorge not listed", names(menu) == "Dine,Snack,Taste"
    and menu.options[1].param1 == 1)
menu = eatMenu(player(0, 0), food(0.05))
check("fixed, 5-point item: only Snack", names(menu) == "Snack,Taste")
menu = eatMenu(player(0, 0), food(0.5, { drink = true }))
check("fixed, drink: Chug, Gulp, Sip, Taste", names(menu) == "Chug,Gulp,Sip,Taste")
controls.FixedDine.value = 10
menu = eatMenu(player(0, 0), food(0.5))
check("fixed: Dine equal to Snack is left out", names(menu) == "Gorge,Snack,Taste")
controls.FixedDine.value = 5
menu = eatMenu(player(0, 0), food(0.5))
check("fixed: Dine below Snack is left out", names(menu) == "Gorge,Snack,Taste")
controls.FixedDine.value = 25
menu = eatMenu(player(0, 0), food(0.25, { raw = 0.25, base = 0.5 }))
check("fixed, partly eaten (25 points): Dine finishes it", names(menu) == "Dine,Snack,Taste")
check("fixed, partly eaten: Snack's percentage is of the whole item", near(menu.options[2].param1, 0.095 / 0.25 * 0.25 / 0.5))
controls.FixedPortions.value = false
menu = eatMenu(player(0.3, 0), food(0.5))
check("Fixed Portions off again: goal-based", names(menu) == "Gorge,Dine,Snack,Taste" and near(menu.options[2].param1, 0.604))

-- Mod files -----------------------------------------------------------------
local function readFile(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local text = f:read("*a")
    f:close()
    return text
end
local media = repo .. "/Contents/mods/SnackDineGorge/42/media"
local translations = {}
for _, file in ipairs({ "ContextMenu", "Tooltip", "UI" }) do
    local text = readFile(media .. "/lua/shared/Translate/EN/" .. file .. ".json")
    check("Translate/EN/" .. file .. ".json found", text ~= nil)
    for key in (text or ""):gmatch('"([^"]+)"%s*:') do translations[key] = true end
end
-- Every label the menu can show, and the options' texts (read from the source: the stub ignores them).
for _, key in ipairs({ "Gorge", "Dine", "Snack", "LightGorge", "Chug", "Gulp", "Sip", "LightChug", "Consume", "Taste" }) do
    usedKeys["ContextMenu_SnackDineGorge_" .. key] = true
end
local optionsSource = readFile(root .. "/client/SnackDineGorgeOptions.lua") or ""
for key in optionsSource:gmatch('"(UI_SnackDineGorge_[%w_]+)"') do usedKeys[key] = true end
local missing = {}
for key in pairs(usedKeys) do
    if key:find("SnackDineGorge", 1, true) and not translations[key] then missing[#missing + 1] = key end
end
check("every text the mod uses is translated (missing: " .. table.concat(missing, ", ") .. ")", #missing == 0)

-- The Snack limit is a mod option now: no sandbox options are left, and both files agree on the default.
check("no sandbox-options.txt", readFile(media .. "/sandbox-options.txt") == nil)
check("no Translate/EN/Sandbox.json", readFile(media .. "/lua/shared/Translate/EN/Sandbox.json") == nil)
local mainSource = readFile(root .. "/client/SnackDineGorge.lua") or ""
check("Snack limit default is the same in both files",
    mainSource:match("SNACK_LIMIT_DEFAULT = (%d+)") ~= nil
    and mainSource:match("SNACK_LIMIT_DEFAULT = (%d+)") == optionsSource:match("SNACK_LIMIT_DEFAULT = (%d+)"))

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
