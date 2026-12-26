# Testing Snack, Dine, Gorge

The mod was written and tested in single player. The multiplayer cases below cover what multiplayer could break:
- whether each player's own options apply (the mod has no sandbox options),
- whether the server accepts non-vanilla eat fractions.

Tested together with Sip, Gulp, Chug: one server run covers both mods (see [Both mods together](#both-mods-together)).

## Multiplayer setup

Follow `pz-tools\docs\MP-TEST-SETUP.md` (server choice, dedicated server, logs, relog check). For this mod:

- Deploy: `..\pz-tools\scripts\Deploy-PzMods.ps1 snack-dine-gorge` (with `sip-gulp-chug` to test both).
- Server `servertest.ini`: `Mods=SnackDineGorge` (or `Mods=SnackDineGorge;SipGulpChug`).
- Snack limit: set it to 5 on the client (Options > Mods > Snack, Dine, Gorge), so it differs from the default.

## In-game cases

Set Hunger to about 20 in the debugger and spawn a large uncooked item, such as a Can of Oats (`Base.OatsRaw`, 50 hunger).
Opened canned food is smaller: 10 to 30 hunger.

The debugger's Eaten Food Timer control doesn't stick in multiplayer: a changed value goes back. To get a high timer (e.g.
for [case 6](#case-6-split-menu)), eat to it instead, such as with Gorge. Reading the value works.

Vanilla sound bug, not a mod bug (see `pz-tools\docs\PZ-NOTES.md`): opening a can while depressed takes longer but the
sound stays the same length. Some eating sounds, such as canned chili's, are quiet and can't be heard at low Sound
Volume: test sounds with Sound Volume above 50%.

| # | Case | Last run | Last result |
|---|---|---|---|
| 1 | [No errors](#case-1-no-errors) | 2026-12-24 | pass |
| 2 | [No sandbox page](#case-2-no-sandbox-page) | 2026-12-21 | pass |
| 3 | [Snack limit](#case-3-snack-limit) | 2026-12-24 | pass |
| 4 | [Odd fraction accepted](#case-4-odd-fraction-accepted) | 2026-12-20 | pass |
| 5 | [Timer](#case-5-timer) | 2026-12-20 | pass |
| 6 | [Split menu](#case-6-split-menu) | 2026-12-20 | pass |
| 7 | [Consume label](#case-7-consume-label) | 2026-12-20 | pass |
| 8 | [Open and Eat](#case-8-open-and-eat) | 2026-12-20 | pass |
| 9 | [Cancel mid-bite](#case-9-cancel-mid-bite) | 2026-12-20 | pass |
| 10 | [Drinkable food](#case-10-drinkable-food) | 2026-12-20 | pass |
| 11 | [Stuffed block](#case-11-stuffed-block) | 2026-12-20 | pass |
| 12 | [Taste](#case-12-taste) | 2026-12-20 | pass |
| 13 | [Taste note](#case-13-taste-note) | 2026-12-20 | pass |
| 14 | [Taste with Open and Eat](#case-14-taste-with-open-and-eat) | 2026-12-20 | pass |
| 15 | [All of it](#case-15-all-of-it) | 2026-12-24 | pass |
| 26 | [Open and Drink](#case-26-open-and-drink) | 2026-12-24 | pass |
| 27 | [Snack limit on canned chili](#case-27-snack-limit-on-canned-chili) | 2026-12-24 | pass |

### Case 1: No errors

1. Join the server.
2. Search both consoles for `SnackDineGorge`, `ERROR`, and `tried to call nil`.

**Pass:** joining shows no Lua errors in either console.

### Case 2: No sandbox page

1. As admin, open the Sandbox Options page on the client.
2. Check the server console.

**Pass:** the page has no Snack, Dine, Gorge page, and the server console shows no error about one.

**Results:**

- **2026-12-06 and 2026-12-20, pass** (42.22.2 and 42.23.0): before 0.3.0 the mod had sandbox options, and this case was
  "Sandbox page": the Sandbox Options page, viewed from the client in admin, shows the values set on the server.

### Case 3: Snack limit

**Setup:** Fixed Portions off (it ignores the Snack limit), and the Snack limit at 5.

1. Open the Eat menu. Snack's tooltip reads `Hunger: -5`, not `-10`.
2. Eat Snack. It eats 5.
3. Set the Snack limit to 0 and apply, without restarting.
4. At high hunger, eat Snack.

**Pass:** at 5, Snack eats 5. At 0, Snack eats your hunger down to 0.

**Results:**

- **2026-12-06 and 2026-12-20, pass** (42.22.2 and 42.23.0): before 0.3.0 the limit was the sandbox option `SnackMax`, and
  this case was "Sandbox sync": Snack's tooltip reads `Hunger: -5`, not `-10`. If it says -10, the client didn't get the
  server's SnackMax.

### Case 4: Odd fraction accepted

1. Note Dine's tooltip value N, then eat Dine. Hunger drops by about N, and the item loses about N.
2. Relog.

**Pass:** the item still shows the reduced amount, not snapped to ¼ / ½ / all and not refilled.

### Case 5: Timer

1. Eat Dine. The Eaten Food Timer is about 2400 (±300) and no moodle shows.
2. Eat Gorge. The timer is about 7900 and Full to Bursting shows.
3. Relog.

**Pass:** the moodle and timer are still there.

### Case 6: Split menu

**Setup:** hunger at 0, with the timer at 2400 or more.

1. Open the Eat menu.

**Pass:** the menu shows Gorge, Light Gorge, and Taste only.

### Case 7: Consume label

**Setup:** high hunger and a small item.

1. Open the Eat menu. It shows Consume and Taste, plus Snack if the item holds more than the Snack limit. Dine and Gorge
   aren't listed.
2. Eat Consume.

**Pass:** it eats all of the item.

### Case 8: Open and Eat

1. On an unopened can, choose Open and Eat → Dine. It opens the can and eats Dine's amount.
2. Relog.

**Pass:** an opened can with the remainder is left in your inventory.

### Case 9: Cancel mid-bite

**Setup:** a full item (e.g. a freshly opened can).

1. Start Gorge and press Esc halfway.
2. Relog.

**Pass:** hunger and the item match what was eaten before the cancel.

**Known limit:** on a partly eaten item, canceling an option marked `(all of it)` can still eat all of it. That is vanilla
behavior (Eat All does the same), not a mod bug, so don't test the cancel on one.

**Results:**

- **2026-12-20, pass** (42.23.0): on a full item: canceling an option that finishes a partly eaten item can eat all of it,
  which is vanilla.

### Case 10: Drinkable food

1. Open the menu on Canned Evaporated Milk or a hot drink (an item whose option is "Drink").

**Pass:** the menu shows Chug / Gulp / Sip with the same amounts.

### Case 11: Stuffed block

1. While Stuffed, open the menu on a food item.

**Pass:** vanilla still blocks eating. The menu either doesn't appear or is greyed out, the same as without the mod.

### Case 12: Taste

1. Open the Eat menu. Taste is listed last, and its tooltip reads `Hunger: -1`.
2. Eat Taste. It takes about 14.5 s (3 eating loops), finishes normally, and the item's shown hunger drops by 1.
3. Relog. The item's shown hunger is still 1 lower.
4. Taste a drinkable food. It takes about 11 s.

### Case 13: Taste note

1. Check Taste's tooltip on food. The second line, under `Hunger: -1`, is `A slow, savoring nibble.`
2. Check it on drinkable food (Canned Evaporated Milk, a hot drink). The second line is `A slow, savoring drink.`
3. Check the other options' tooltips.

**Pass:** only Taste has the second line.

### Case 14: Taste with Open and Eat

1. On an unopened can, choose Open and Eat → Taste. It opens the can and eats a token bite.
2. Relog.

**Pass:** the opened can keeps the reduced amount.

**Known limit:** in multiplayer the server queues this eat itself, so it takes vanilla's short eating time, not 14.5 s, and
eats a whole percentage of the can (shown hunger 1 or 2 lower). Both expected.

### Case 15: All of it

1. On an item with less left than an option eats (e.g. a nearly finished can), check that option's tooltip. It ends in
   `(all of it)`.
2. Eat it. It leaves nothing.
3. Relog. The item is gone.
4. Eat an item down with Taste until it shows exactly the Snack limit (5 in the test setup).
5. At high hunger, open its Eat menu.

**Pass:** the last menu is Consume `(all of it)` and Taste only. Snack would leave less than 1 point, which the game eats
too, so it is hidden.

### Case 26: Open and Drink

1. Check unopened Canned Evaporated Milk. The option reads Open and Drink, fits the menu, and opens a Chug / Gulp / Sip
   submenu that works.
2. Check unopened Canned Chili. The option still reads Open and Eat.
3. While Stuffed, check Canned Evaporated Milk again. The option is grayed out and still reads Open and Drink.

Canned Fruit Beverage has neither option until it's opened, which is vanilla.

### Case 27: Snack limit on canned chili

**Setup:** Fixed Portions off, the Snack limit at 10, and high hunger.

1. Open the Eat menu on a new opened Canned Chili (shows 16). Snack reads `-10`, not `-11`.
2. Eat Snack. The item shows 6.
3. On an unopened can, choose Open and Eat → Snack. It also reads `-10` and leaves 6.
4. Set the Snack limit to 5 and repeat steps 1 to 3.

**Pass:** both ways work at both limits. At 5, Snack reads `-5` and leaves 11.

## Fixed Portions

Turn it on in Options → Mods → Snack, Dine, Gorge. It's per player, so in multiplayer each client sets it.

| # | Case | Last run | Last result |
|---|---|---|---|
| 16 | [Options page](#case-16-options-page) | 2026-12-25 | pass |
| 17 | [Fixed amounts](#case-17-fixed-amounts) | 2026-12-20 | pass |
| 18 | [Collapse](#case-18-collapse) | 2026-12-20 | pass |
| 19 | [Sliders](#case-19-sliders) | 2026-12-20 | pass |
| 20 | [Per player](#case-20-per-player) | 2026-12-24 | pass |
| 21 | [Drinkable food and Open and Eat](#case-21-drinkable-food-and-open-and-eat) | 2026-12-20 | pass |
| 22 | [Off again](#case-22-off-again) | 2026-12-24 | pass |
| 23 | [Dangerous uncooked](#case-23-dangerous-uncooked) | 2026-12-20 | pass |

### Case 16: Options page

1. Open the options page. It shows, in this order:
   - Snack limit at 10, with its help text below it
   - Fixed Portions (off)
   - three sliders at 10, 25, and 50, with their help text below them
   - Show Satiated and Well Fed moodles (off)
   - Reset to defaults
2. Check the help text. It wraps and overlaps nothing.
3. Change every option and apply, then restart the game. The changes are still there.
4. Press Reset to defaults. Every control and slider number goes back to its default, and Apply turns on.
5. Leave without applying, then open the page again. The changed values are still there.
6. Press Reset to defaults again and apply, then restart the game.

**Pass:** the defaults are kept after the restart.

**Results:**

- **2026-12-20, pass** (42.23.0): before the Snack limit, the help text, and Reset to defaults were on the page. The case
  then checked Fixed Portions (off), three sliders at 10, 25, and 50, and that changes survive a game restart.
- **2026-12-25, pass** (42.23.0): on 1.1.1, the first run with Show Satiated and Well Fed moodles on the page.

### Case 17: Fixed amounts

**Setup:** an item showing more than 50.

1. Open the Eat menu. It is Gorge `-50`, Dine `-25`, Snack `-10`, Taste `-1`, whatever your hunger or health from food
   timer.
2. Eat each one. It lowers the item's shown hunger by exactly that much.
3. Relog.

**Pass:** the item's shown hunger is still lower.

### Case 18: Collapse

1. Open the Eat menu on an item showing 18. It is Dine `-18 (all of it)`, Snack `-10`, Taste.
2. Open it on an item showing 8. It is Snack `-8 (all of it)`, Taste.

### Case 19: Sliders

1. Set Snack to 5 and apply.

**Pass:** Snack's tooltip reads `-5` without restarting.

### Case 20: Per player

**Setup:** multiplayer, with two clients.

1. Turn Fixed Portions on for one client and off for the other. Each sees its own menu.
2. Turn Fixed Portions off on both, and set different Snack limits (e.g. 5 and 10).

**Pass:** each client's Snack eats its own limit.

**Results:**

- **2026-12-20, pass** (42.23.0): on the non-Steam server with two clients. The case had only step 1 then.
- **2026-12-24, pass** (42.23.0): on the non-Steam server with two clients.

### Case 21: Drinkable food and Open and Eat

1. Open the menu on Canned Evaporated Milk. It shows Chug / Gulp / Sip with the fixed amounts.
2. Open Open and Eat on an unopened can. It shows them sized on the opened can.

### Case 22: Off again

1. Turn Fixed Portions off.

**Pass:** the goal-based menu is back (Consume, Light Gorge, and the Snack limit behave as before).

### Case 23: Dangerous uncooked

**Setup:** Fixed Portions off, and raw Beef (80 hunger).

1. Open the Beef's Eat menu. It shows Gorge `-50`, Dine `-25`, Snack `-10`, Taste `-1`, whatever your hunger or health from
   food timer: no Consume and no Light Gorge.
2. Set the Snack slider to 5. Snack reads `-5`.
3. Cook the Beef and open its Eat menu.

**Pass:** cooked Beef shows the usual goal-based menu.

## Satiated and Well Fed moodles

| # | Case | Last run | Last result |
|---|---|---|---|
| 28 | [Minor fullness moodles shown](#case-28-minor-fullness-moodles-shown) | 2026-12-26 | partial pass |
| 29 | [Minor fullness moodles with other moodles](#case-29-minor-fullness-moodles-with-other-moodles) | 2026-12-25 | pass |

### Case 28: Minor fullness moodles shown

The game's own display never shows Satiated or Well Fed, so the mod draws them. The offline tests stub the drawing, so how it
looks can only be checked here.

**Setup:** god mode off, Hunger about 20, and a large uncooked item, such as a Can of Oats (`Base.OatsRaw`).

1. With Show Satiated and Well Fed moodles off, eat Dine. No food moodle appears.
2. Turn the option on and apply. The Well Fed moodle slides up into place without a restart and without wiggling, as fast as
   the game's moodles do, and it's the same size and shape.
3. Hover over it. "Well Fed" and its description appear to its left, as for the game's moodles.
4. Change the moodle size in the game's options. The moodle changes size with the others.
5. Hide the UI with the Toggle UI key (Options → Key Bindings → UI, not set by default), with no vehicle or animal nearby. Don't
   do this step as an admin: a vanilla bug turns the whole screen black instead. The moodle is hidden too. Show the UI again.
   The moodle is in its place and doesn't slide in again.
6. Open a window over the moodle. The window covers it.
7. Wait until the timer (debugger: Eaten Food Timer) is below 1600. The moodle becomes Satiated, in a grayer green,
   and wiggles from side to side for a few seconds, like the game's moodles do.
8. Eat Dine again. The moodle becomes Well Fed and wiggles.
9. Eat Gorge. The game's own Stuffed or Full to Bursting moodle slides up and replaces it: there is only one food moodle.
10. Turn the option off and apply at Satiated or Well Fed. The moodle disappears.

**Pass:** all of the above, and the console shows no error from `SnackDineGorgeMoodles.lua`.

**Known limit:** the moodle is below the game's moodles, while Stuffed and Full to Bursting can be anywhere among them. See the
README.

**Results:**

- **2026-12-25, partial pass** (42.23.0): on 1.1.1, as admin. Step 5 couldn't be run because of the vanilla bug. The moodle
  slid up slower than the game's (about 1.2 s instead of 0.3 s at 120 FPS, from the code), which 1.1.2 changes, so the case has
  to be run again. Stuffed and Full to Bursting were usually at the top of the list, and this moodle at the bottom.
- **2026-12-25, pass** (42.23.0): on 1.1.2, step 5 included.
- **2026-12-26, partial pass** (42.23.0): on 1.1.4, without Moodle Framework. Only the moodle's color and its place below the
  game's moodles were checked, since 1.1.3 and 1.1.4 changed how both are worked out. Both are right.

### Case 29: Minor fullness moodles with other moodles

**Setup:** the option on, and Satiated or Well Fed showing.

1. Use the debugger to add two other moodles, such as Panic and Tired. The food moodle moves below them, with the same gap.
2. Hover over each moodle. Each shows only its own text.
3. Remove one of the two. The food moodle moves up, and nothing stays overlapped.

**Pass:** the food moodle is always directly below the game's moodles.

**Results:**

- **2026-12-25, pass** (42.23.0): on 1.1.2.

## Both mods together

| # | Case | Last run | Last result |
|---|---|---|---|
| 24 | [Both menus](#case-24-both-menus) | 2026-12-24 | pass |

### Case 24: Both menus

**Setup:** Snack, Dine, Gorge and Sip, Gulp, Chug both loaded.

1. Open the menu on Canned Evaporated Milk. It shows snack-dine-gorge's Chug / Gulp / Sip (drinkable food).
2. Open the menu on a Bottle of Whiskey. It shows sip-gulp-chug's. (Not a water bottle: auto-drink, on by default, drains
   it.)

**Pass:** neither menu shows duplicate or vanilla options.

**Results:**

- **2026-12-20, pass** (42.23.0): with sip-gulp-chug from the Workshop (item 3860099673). The case used a water bottle
  then, as on 2026-12-06.

## With Reishi Balm (Vanilla Fixes)

| # | Case | Last run | Last result |
|---|---|---|---|
| 25 | [Label follows Reishi Balm's fix](#case-25-label-follows-reishi-balms-fix) | 2026-12-24 | pass |

### Case 25: Label follows Reishi Balm's fix

The label depends on the estimated eating time only in a narrow range, so set the values exactly.

**Setup:** single player in debug mode, since the Eaten Food Timer control doesn't stick in multiplayer. Load both mods,
with Reishi Balm 0.10.0 or later and its "Fix: eating all of a partly eaten item" option on (the default).

1. Spawn a Jar of Potatoes (Open) (`Base.CannedPotato_Open`), and in Edit Item set its hunger to `-1` (100 hunger).
2. Turn on Fixed Portions with its Gorge slider at 80, eat Gorge (the jar now shows 20), then turn Fixed Portions off.
3. In the debugger, set Hunger to 0.20 and the Eaten Food Timer to 1500, then open the jar's Eat menu within 10 seconds.
   The timer drains 48 a second: set both again before each try. The menu is Gorge `-20 (all of it)`, Snack, Taste.
4. Turn the option off and restart the game, or load the game without Reishi Balm.
5. Repeat step 3. The first option reads Dine `-20 (all of it)` instead.

**Pass:** the label changes as above, with no Lua errors in any of them.

**Results:**

- **2026-12-24, pass** (42.23.0): in single player, with Reishi Balm 0.12.0.

## With Moodle Framework

| # | Case | Last run | Last result |
|---|---|---|---|
| 30 | [Moodle Framework's moodles](#case-30-moodle-frameworks-moodles) | 2026-12-26 | pass |

### Case 30: Moodle Framework's moodles

[Moodle Framework](https://steamcommunity.com/sharedfiles/filedetails/?id=3396446795) draws other mods' moodles. It uses
the same slots below the game's moodles, so this mod counts its moodles and goes below them (checked against its 2.8). It
also changes the base color of every moodle's background, the game's own included, from gray to white by default (its option
Reference Color for Backgrounds). This mod reads the same color.

**Setup:** a client in debug mode, for the Lua console, with both mods loaded. For the non-Steam profiles:
`..\pz-tools\scripts\Link-PzWorkshopMods.ps1 3396446795`, then client A. Show Satiated and Well Fed moodles on, god mode off,
and Moodle Framework's own options at their defaults. It draws nothing by itself, so the steps make a test moodle.

1. Eat Dine. The Well Fed moodle slides into its slot.
2. Look at its background. With the default white base color, it's a light green (`#80FF80` with the default good color), not a
   medium green (`#40BF40`).
3. At Well Fed or Satiated, run this in the Lua console. It adds a moodle with a smiling face to this client until you leave
   the game:

   ```lua
   MF.ISMoodle:new("TestMoodle", getPlayer()); local m = MF.getMoodle("TestMoodle"); m:setPicture(1, 1, getTexture("media/ui/Moodles/32/Mood_Happy.png")); m:setTitle(1, 1, "Test moodle"); m:setDescription(1, 1, "From Moodle Framework"); m:setValue(0.65)
   ```

4. Look at both moodles, then hover over each. The test moodle takes the slot, and the food moodle moves below it. Each can be
   seen in full and shows only its own text. At Satiated, both have the same green, since both are level 1. At Well Fed, the
   food moodle's green is stronger.
5. Use the debugger to add another of the game's moodles, such as Panic, then remove it. Both moodles move, and stay apart.
6. Eat Gorge. The game's Stuffed or Full to Bursting moodle and the test moodle don't overlap.
7. Remove the test moodle:

   ```lua
   MF.getMoodle("TestMoodle"):setValue(0.5)
   ```

8. Wait until Satiated or Well Fed is back, then repeat step 3's command and step 7's. The food moodle moves down, then up
   again.

**Pass:** no two moodles overlap in any step, and the console shows no error from `SnackDineGorgeMoodles.lua` or
`MF_ISMoodle.lua`.

**If it fails:** look for `can't read Moodle Framework's moodles` in the client's console. It means that an update of that mod
changed its list.

**Results:**

- **2026-12-25, fail** (42.23.0): on 1.1.2, with Moodle Framework 2.8. In steps 4 and 5 both moodles were in the same slot,
  with the test moodle on top and both hover texts drawn over each other. 1.1.3 moves this mod's moodle below. The greens didn't
  match either, since this mod used a fixed gray, which 1.1.4 changes. Step 8 and the color checks in steps 2 and 4 were added
  after this run.
- **2026-12-26, pass** (42.23.0): on 1.1.4, with Moodle Framework 2.8. The moodles don't overlap, and the background follows a
  changed Reference Color for Backgrounds.

## Results

Every run, oldest first. Notes on a run are under its case. The dedicated server's own Steam build was 26486687 for 42.22.2
and 27379959 for 42.23.0. The 2026-12-06 run was together with sip-gulp-chug. The 2026-12-24 runs were on 0.4.3 or 0.4.4,
which differ only in text. The 2026-12-25 runs were on 1.1.1 (Steam) and 1.1.2 (non-Steam),
and the 2026-12-26 runs were on 1.1.4.

| Build | Server type | Date | Case | Result |
|---|---|---|---|---|
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 1 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 2 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 3 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 4 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 5 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 6 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 7 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 8 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 9 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 10 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 11 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 12 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 14 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 15 | pass |
| 42.22.2 (Steam build 26486631) | Dedicated | 2026-12-06 | 24 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 1 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 2 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 3 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 4 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 5 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 6 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 7 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 8 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 9 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 10 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 11 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 12 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 13 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 14 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 15 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 16 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 17 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 18 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 19 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated, non-Steam | 2026-12-20 | 20 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 21 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 22 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 23 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-20 | 24 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-21 | 1 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-21 | 2 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-24 | 1 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-24 | 3 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-24 | 27 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-24 | 15 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-24 | 26 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-24 | 24 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-24 | 16 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated, non-Steam | 2026-12-24 | 20 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-24 | 22 | pass |
| 42.23.0 (Steam build 27379912) | Single player | 2026-12-24 | 25 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-25 | 16 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated | 2026-12-25 | 28 | partial pass |
| 42.23.0 (Steam build 27379912) | Dedicated, non-Steam | 2026-12-25 | 28 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated, non-Steam | 2026-12-25 | 29 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated, non-Steam | 2026-12-25 | 30 | fail |
| 42.23.0 (Steam build 27379912) | Dedicated, non-Steam | 2026-12-26 | 30 | pass |
| 42.23.0 (Steam build 27379912) | Dedicated, non-Steam | 2026-12-26 | 28 | partial pass |

## If something fails

- **The Snack limit doesn't apply:** check that `Lua\ModOptions.ini` in the client's profile has the value under
  `SnackDineGorge`, and that the console shows no error from `SnackDineGorgeOptions.lua`.
- **Item snaps to a vanilla fraction, or is refilled after relog:** the server is rejecting or rounding the eat fraction.
  This would be a design problem for the mod, not a bug fix.
