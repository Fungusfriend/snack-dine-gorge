# Testing Snack, Dine, Gorge

The mod was written and tested in single player. The multiplayer cases below cover what multiplayer could break:
- whether each player's own options apply (the mod has no sandbox options),
- whether the server accepts non-vanilla eat fractions.

Tested together with Sip, Gulp, Chug: one server run covers both mods (see "Both mods together").

## Multiplayer setup

Follow `pz-tools\docs\MP-TEST-SETUP.md` (server choice, dedicated server, logs, relog check). For this mod:

- Deploy: `..\pz-tools\scripts\Deploy-PzMods.ps1 snack-dine-gorge` (with `sip-gulp-chug` to test both).
- Server `servertest.ini`: `Mods=SnackDineGorge` (or `Mods=SnackDineGorge;SipGulpChug`).
- Snack limit: set it to 5 on the client (Options > Mods > Snack, Dine, Gorge), so it differs from the default.

## Cases

Set Hunger to about 20 in the debugger and spawn a large uncooked item (canned food holds about 50 hunger once opened).

The debugger's Eaten Food Timer control doesn't stick in multiplayer: a changed value goes back. To get a high timer (e.g. for
the Split menu case), eat to it instead, such as with Gorge. Reading the value works.

Vanilla sound bug, not a mod bug (see `pz-tools\docs\PZ-NOTES.md`): opening a can while depressed takes longer but the
sound stays the same length. Some eating sounds, such as canned chili's, are quiet and can't be heard at low Sound
Volume: test sounds with Sound Volume above 50%.

| # | Case | Last run |
|---|---|---|
| 1 | **No errors.** Joining shows no Lua errors in either console. Search for `SnackDineGorge`, `ERROR`, and `tried to call nil`. | 2026-12-24 |
| 2 | **No sandbox page.** The Sandbox Options page, viewed from the client in admin, has no Snack, Dine, Gorge page, and the server console shows no error about one. | 2026-12-21 |
| 3 | **Snack limit.** Turn Fixed Portions off first: it ignores the Snack limit. With the Snack limit at 5, Snack's tooltip reads `Hunger: -5`, not `-10`, and Snack eats 5. Set it to 0 and apply, without restarting: at high hunger, Snack eats your hunger down to 0. | 2026-12-24 |
| 4 | **Odd fraction accepted.** Eat Dine and note its tooltip value N. Hunger drops by about N, and the item loses about N. Relog: the item still shows the reduced amount, not snapped to ¼ / ½ / all and not refilled. | 2026-12-20 |
| 5 | **Timer.** After Dine the Eaten Food Timer is about 2400 (±300) and no moodle shows. After Gorge it is about 7900 and Full to Bursting shows. Relog: the moodle and timer are still there. | 2026-12-20 |
| 6 | **Split menu.** At hunger 0 with the timer at 2400 or more, the menu shows Gorge and Light Gorge only. | 2026-12-20 |
| 7 | **Consume label.** At high hunger with a small item, the only option reads Consume and eats all of it. | 2026-12-20 |
| 8 | **Open and Eat.** On an unopened can, Open and Eat → Dine opens the can and eats Dine's amount. Relog: an opened can with the remainder is left in your inventory. | 2026-12-20 |
| 9 | **Cancel mid-bite.** On a full item (e.g. a freshly opened can), start Gorge and press Esc halfway. Relog: hunger and the item match what was eaten before the cancel. On a partly eaten item, canceling an option marked `(all of it)` can still eat all of it: that is vanilla behavior (Eat All does the same), not a mod bug, so don't test the cancel on one. | 2026-12-20 |
| 10 | **Drinkable food.** On Canned Evaporated Milk or a hot drink (an item whose option is "Drink"), the menu shows Chug / Gulp / Sip with the same amounts. | 2026-12-20 |
| 11 | **Stuffed block.** While Stuffed, vanilla still blocks eating. The menu either doesn't appear or is greyed out, the same as without the mod. | 2026-12-20 |
| 12 | **Taste.** Listed last; its tooltip reads `Hunger: -1`. It takes about 14.5 s (3 eating loops), finishes normally, and the item's shown hunger drops by 1. Relog: still 1 lower. On drinkable food it takes about 11 s. | 2026-12-20 |
| 13 | **Taste note.** Taste's tooltip has a second line under `Hunger: -1`: `A slow, savoring nibble.` on food, and `A slow, savoring drink.` on drinkable food (Canned Evaporated Milk, a hot drink). No other option shows it. | 2026-12-20 |
| 14 | **Taste with Open and Eat.** On an unopened can, Open and Eat → Taste opens the can and eats a token bite. In multiplayer the server queues this eat itself, so it takes vanilla's short eating time, not 14.5 s, and eats a whole percentage of the can (shown hunger 1 or 2 lower). Both expected. Relog: the opened can keeps the reduced amount. | 2026-12-20 |
| 15 | **"(all of it)".** On an item with less left than an option eats (e.g. a nearly finished can), that option's tooltip ends in `(all of it)` and eating it leaves nothing. Relog: the item is gone. At high hunger, on an item showing exactly the Snack limit (5 in the test setup; eat it down with Taste), the menu is Consume `(all of it)` and Taste only: Snack would leave less than 1 point, which the game eats too, so it is hidden. | 2026-12-24 |
| 26 | **Open and Drink.** On unopened Canned Evaporated Milk, the option reads Open and Drink, fits the menu, and opens a Chug / Gulp / Sip submenu that works. On Canned Chili it still reads Open and Eat. While Stuffed, the milk's option is grayed out and still reads Open and Drink. Canned Fruit Beverage has neither option until it's opened, which is vanilla. | 2026-12-24 |
| 27 | **Snack limit on canned chili.** With Fixed Portions off, the Snack limit at 10, and high hunger, a new opened Canned Chili (shows 16) lists Snack `-10`, not `-11`, and eating it leaves the item showing 6. Open and Eat → Snack on an unopened can also reads `-10` and leaves 6. Both still work with the limit at 5: `-5`, leaving 11. | 2026-12-24 |

### Fixed Portions

Turn it on in Options → Mods → Snack, Dine, Gorge. It's per player, so in multiplayer each client sets it.

| # | Case | Last run |
|---|---|---|
| 16 | **Options page.** The page shows Snack limit at 10 with its help text below it, then Fixed Portions (off), three sliders at 10, 25, and 50 with their help text below them, and Reset to defaults. The help text wraps and overlaps nothing. Changes survive a game restart. Change every option and apply, then press Reset to defaults: every control and slider number goes back to its default and Apply turns on. Leave without applying: the changed values are still there. Reset again and apply: the defaults are kept after a game restart. | 2026-12-24 |
| 17 | **Fixed amounts.** On an item showing more than 50, the menu is Gorge `-50`, Dine `-25`, Snack `-10`, Taste `-1`, whatever your hunger or health from food timer. Each one lowers the item's shown hunger by exactly that much. Relog: still lower. | 2026-12-20 |
| 18 | **Collapse.** On an item showing 18: Dine `-18 (all of it)`, Snack `-10`, Taste. On one showing 8: Snack `-8 (all of it)`, Taste. | 2026-12-20 |
| 19 | **Sliders.** Set Snack to 5 and apply: Snack's tooltip reads `-5` without restarting. | 2026-12-20 |
| 20 | **Per player.** In multiplayer, one client with Fixed Portions on and one with it off each see their own menu. With Fixed Portions off on both and different Snack limits (e.g. 5 and 10), each Snack eats its own limit. | 2026-12-24 |
| 21 | **Drinkable food and Open and Eat.** Canned Evaporated Milk shows Chug / Gulp / Sip with the fixed amounts; Open and Eat on an unopened can shows them sized on the opened can. | 2026-12-20 |
| 22 | **Off again.** Turning it off brings back the goal-based menu (Consume, Light Gorge, and the Snack limit behave as before). | 2026-12-24 |
| 23 | **Dangerous uncooked.** With Fixed Portions off, raw Beef (80 hunger) shows Gorge `-50`, Dine `-25`, Snack `-10`, Taste `-1`, whatever your hunger or health from food timer: no Consume and no Light Gorge. Set the Snack slider to 5: Snack reads `-5`. Cooked Beef shows the usual goal-based menu. | 2026-12-20 |

### Both mods together

| # | Case | Last run |
|---|---|---|
| 24 | **Both menus.** Canned Evaporated Milk shows snack-dine-gorge's Chug / Gulp / Sip (drinkable food) and a Bottle of Whiskey shows sip-gulp-chug's (not a water bottle: auto-drink, on by default, drains it). Neither menu shows duplicate or vanilla options. | 2026-12-24 |

### With Reishi Balm (Vanilla Fixes)

Single player in debug mode, since the Eaten Food Timer control doesn't stick in multiplayer. Load both mods, with Reishi
Balm 0.10.0 or later. The label depends on the estimated eating time only in a narrow range, so set the values exactly:

1. Spawn a Jar of Potatoes (Open) (`Base.CannedPotato_Open`), and in Edit Item set its hunger to `-1` (100 hunger).
2. Turn on Fixed Portions with its Gorge slider at 80, eat Gorge (the jar now shows 20), then turn Fixed Portions off.
3. In the debugger, set Hunger to 0.20 and the Eaten Food Timer to 1500, then open the jar's Eat menu within 10 seconds.
   The timer drains 48 a second: set both again before each try.

| # | Case | Last run |
|---|---|---|
| 25 | **Label follows Reishi Balm's fix.** With its "Fix: eating all of a partly eaten item" option on (the default), the menu is Gorge `-20 (all of it)`, Snack, Taste. With the option off (restart the game after changing it), or without Reishi Balm, the first option reads Dine `-20 (all of it)` instead. No Lua errors in any of them. | 2026-12-24 |

## Results

| Build | Server type | Date | Pass / fail | Notes |
|---|---|---|---|---|
| 26486631 (game), 26486687 (server) | Dedicated | 2026-12-06 | Pass | Run together with sip-gulp-chug. |
| 27379912 (game), 27379959 (server) | Dedicated | 2026-12-20 | Pass | All cases. Case 20 on the non-Steam server with two clients. Case 24 with sip-gulp-chug from the Workshop (item 3860099673). Case 9 on a full item: canceling an option that finishes a partly eaten item can eat all of it, which is vanilla. |
| 27379912 (game), 27379959 (server) | Dedicated | 2026-12-24 | Pass | Cases 1, 3, 15, 16, 20, 22, and 24 to 27, on 0.4.3 or 0.4.4, which differ only in text. Case 20 on the non-Steam server with two clients. Case 25 in single player, with Reishi Balm 0.12.0. |

## If something fails

- **The Snack limit doesn't apply:** check that `Lua\ModOptions.ini` in the client's profile has the value under
  `SnackDineGorge`, and that the console shows no error from `SnackDineGorgeOptions.lua`.
- **Item snaps to a vanilla fraction, or is refilled after relog:** the server is rejecting or rounding the eat fraction.
  This would be a design problem for the mod, not a bug fix.
