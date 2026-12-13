# Testing Snack, Dine, Gorge

The mod was written and tested in single player. The multiplayer cases below cover what multiplayer could break:
- whether the client reads the server's sandbox settings,
- whether the server accepts non-vanilla eat fractions.

Tested together with Sip, Gulp, Chug: one server run covers both mods (see "Both mods together").

## Multiplayer setup

Follow `pz-tools\docs\MP-TEST-SETUP.md` (server choice, dedicated server, logs, relog check). For this mod:

- Deploy: `..\pz-tools\scripts\Deploy-PzMods.ps1 snack-dine-gorge` (with `sip-gulp-chug` to test both).
- Server `servertest.ini`: `Mods=SnackDineGorge` (or `Mods=SnackDineGorge;SipGulpChug`).
- Sandbox value, set on the server so it differs from the default (`servertest_SandboxVars.lua`):
  ```lua
  SnackDineGorge = {
      SnackMax = 5,
  },
  ```

## Cases

Set Hunger to about 20 in the debugger and spawn a large uncooked item (canned food holds about 50 hunger once opened).

The debugger's Eaten Food Timer control doesn't stick in multiplayer: a changed value goes back. To get a high timer (e.g. for
the Split menu case), eat to it instead, such as with Gorge. Reading the value works.

Vanilla sound bug, not a mod bug (see `pz-tools\docs\PZ-NOTES.md`): opening a can while depressed takes longer but the
sound stays the same length. Some eating sounds, such as canned chili's, are quiet and can't be heard at low Sound
Volume: test sounds with Sound Volume above 50%.

| # | Case | Last run |
|---|---|---|
| 1 | **No errors.** Joining shows no Lua errors in either console. Search for `SnackDineGorge`, `ERROR` and `tried to call nil`. | 2026-12-06 |
| 2 | **Sandbox page.** The Sandbox Options page, viewed from the client in admin, shows the values set on the server. | 2026-12-06 |
| 3 | **Sandbox sync.** Snack's tooltip reads `Hunger: -5`, not `-10`. If it says -10, the client didn't get the server's SnackMax. | 2026-12-06 |
| 4 | **Odd fraction accepted.** Eat Dine and note its tooltip value N. Hunger drops by about N, and the item loses about N. Relog: the item still shows the reduced amount, not snapped to ¼ / ½ / all and not refilled. | 2026-12-06 |
| 5 | **Timer.** After Dine the Eaten Food Timer is about 2400 (±300) and no moodle shows. After Gorge it is about 7900 and Full to Bursting shows. Relog: the moodle and timer are still there. | 2026-12-06 |
| 6 | **Split menu.** At hunger 0 with the timer at 2400 or more, the menu shows Gorge and Light Gorge only. | 2026-12-06 |
| 7 | **Consume label.** At high hunger with a small item, the only option reads Consume and eats all of it. | 2026-12-06 |
| 8 | **Open and Eat.** On an unopened can, Open and Eat → Dine opens the can and eats Dine's amount. Relog: an opened can with the remainder is left in your inventory. | 2026-12-06 |
| 9 | **Cancel mid-bite.** Start Gorge and press Esc halfway. Relog: hunger and the item match what was eaten before the cancel. | 2026-12-06 |
| 10 | **Drinkable food.** On canned milk or a hot drink (an item whose option is "Drink"), the menu shows Chug / Gulp / Sip with the same amounts. | 2026-12-06 |
| 11 | **Stuffed block.** While Stuffed, vanilla still blocks eating. The menu either doesn't appear or is greyed out, the same as without the mod. | 2026-12-06 |
| 12 | **Taste.** Listed last; its tooltip reads `Hunger: -1`. It takes about 14.5 s (3 eating loops), finishes normally, and the item's shown hunger drops by 1. Relog: still 1 lower. On drinkable food it takes about 11 s. | 2026-12-06 |
| 13 | **Taste note.** Taste's tooltip has a second line under `Hunger: -1`: `A slow, savoring nibble.` on food, and `A slow, savoring drink.` on drinkable food (canned milk, a hot drink). No other option shows it. | |
| 14 | **Taste with Open and Eat.** On an unopened can, Open and Eat → Taste opens the can and eats a token bite. In multiplayer the server queues this eat itself, so it takes vanilla's short eating time, not 14.5 s, and eats a whole percentage of the can (shown hunger 1 or 2 lower). Both expected. Relog: the opened can keeps the reduced amount. | 2026-12-06 |
| 15 | **"(all of it)".** On an item with less left than an option eats (e.g. a nearly finished can), that option's tooltip ends in `(all of it)` and eating it leaves nothing. Relog: the item is gone. At high hunger, on an item showing exactly the Snack cap (5 with the test sandbox value; eat it down with Taste), the menu is Consume `(all of it)` and Taste only: Snack would leave less than 1 point, which the game eats too, so it is hidden. | |

### Fixed Portions

Turn it on in Options → Mods → Snack, Dine, Gorge. It's per player, so in multiplayer each client sets it.

| # | Case | Last run |
|---|---|---|
| 16 | **Options page.** The page shows Fixed Portions (off) and three sliders at 10, 25 and 50. Changes survive a game restart. | |
| 17 | **Fixed amounts.** On an item showing more than 50, the menu is Gorge `-50`, Dine `-25`, Snack `-10`, Taste `-1`, whatever your hunger or health from food timer. Each one lowers the item's shown hunger by exactly that much. Relog: still lower. | |
| 18 | **Collapse.** On an item showing 18: Dine `-18 (all of it)`, Snack `-10`, Taste. On one showing 8: Snack `-8 (all of it)`, Taste. | |
| 19 | **Sliders.** Set Snack to 5 and apply: Snack's tooltip reads `-5` without restarting. | |
| 20 | **Per player.** In multiplayer, one client with Fixed Portions on and one with it off each see their own menu. | |
| 21 | **Drinkable food and Open and Eat.** Canned milk shows Chug / Gulp / Sip with the fixed amounts; Open and Eat on an unopened can shows them sized on the opened can. | |
| 22 | **Off again.** Turning it off brings back the goal-based menu (Consume, Light Gorge and SnackMax behave as before). | |
| 23 | **Dangerous uncooked.** With Fixed Portions off, raw Beef (80 hunger) shows Gorge `-50`, Dine `-25`, Snack `-10`, Taste `-1`, whatever your hunger or health from food timer: no Consume and no Light Gorge. Set the Snack slider to 5: Snack reads `-5`. Cooked Beef shows the usual goal-based menu. | |

### Both mods together

| # | Case | Last run |
|---|---|---|
| 24 | **Both menus.** Canned milk shows snack-dine-gorge's Chug / Gulp / Sip (drinkable food) and a water bottle shows sip-gulp-chug's. Neither menu shows duplicate or vanilla options. | 2026-12-06 |

## Results

| Build | Server type | Date | Pass / fail | Notes |
|---|---|---|---|---|
| 26486631 (game), 26486687 (server) | Dedicated | 2026-12-06 | Pass | Run together with sip-gulp-chug. |

## If something fails

- **Sandbox value is the default on the client:** the client isn't seeing `SandboxVars.SnackDineGorge` from the server.
  Check that `sandbox-options.txt` loaded on the server (its console lists sandbox options at startup).
- **Item snaps to a vanilla fraction, or is refilled after relog:** the server is rejecting or rounding the eat fraction.
  This would be a design problem for the mod, not a bug fix.
