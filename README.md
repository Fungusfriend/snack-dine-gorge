# Snack, Dine, Gorge

Project Zomboid (Build 42) mod. Replaces the vanilla **Eat → All / 1/2 / 1/4** submenu with options that eat however much
of the item a goal takes:

| Option | Eats | Shown when |
|---|---|---|
| Gorge | Enough to fill the health from food timer to the middle of **Full to Bursting**, or the whole item if that isn't enough | Always |
| Dine  | Enough to bring hunger to 0, then fill the health from food timer to the middle of **Well Fed** | Dine would eat less than Gorge |
| Snack | Your hunger down to 0, at most the Snack limit (a mod option, default 10 hunger) | Snack would eat less than Dine (or Gorge, if Dine is hidden) |
| Taste | 1 hunger point off the item's displayed hunger, taking as long as vanilla's longest eat | Always, last |

**Taste** is for roleplay: you go through a full meal or drink (3 eating loops, about 14.5 seconds for food and 10.7 for
drinks at normal speed) while using up almost none of the item. Each Taste lowers the hunger the item shows by exactly 1. The
game stores hunger with fractions and shows it rounded down, so Taste leaves the item halfway between two shown values; the
first Taste on an item can eat up to 1.5 points to get there, then each one eats 1. It is called Taste for food you drink too. The game eats the
whole item if less than 1 hunger point would be left, so on an item with less than 2 points left, Taste finishes it and its
tooltip says "(all of it)". Its tooltip adds "A slow, savoring nibble." (or "A slow, savoring drink." for food you
drink) so the long time reads as intended. In multiplayer, Open and Eat → Taste on an unopened can uses vanilla's short eating time, because
there the server queues the eat itself.

Dine and Snack are hidden when they would eat the same as the option above them. For example:

- Snack eats your hunger down to 0, or the Snack cap if your hunger is above it. Either way that is no more than Dine, which also
  fills the timer, so both are usually listed.
- At high hunger, the bite that reaches hunger 0 can push the timer past the middle of Well Fed on its own, because the whole
  bite counts. Dine then eats just enough to reach hunger 0 and lands higher, possibly in Stuffed. If that matches Gorge, Dine is
  hidden.
- If you are at hunger 0 and the timer is already at or past the middle of Well Fed, Dine is hidden.
- The game eats the whole item when less than 1 hunger point would be left. So an option that would leave less than that
  finishes the item, and is hidden when the option above it finishes the item too.

**Satiated and Well Fed don't appear on screen by default.** The game tracks them, but its moodle display (`MoodlesUI.update()`) never draws
the food eaten moodle below Stuffed. So Dine shows no moodle. Its effect is hunger at 0 and a full health from food timer, which
keeps healing you while it drains. Only Stuffed and Full to Bursting are visible, unless you turn on
[Show Satiated and Well Fed moodles](#show-satiated-and-well-fed-moodles).

When the whole item fits within your hunger, Gorge is labelled **Consume** instead, since nothing is eaten past hunger 0.
Snack can still be listed below it.

When Dine is hidden, usually because the item runs out before Dine's amount, Gorge's label matches where it actually leaves
you. This applies whether or not Snack is listed below it:

- Not past hunger 0: **Consume**.
- Past hunger 0, with the health from food timer still within Well Fed (3200 or less): **Dine**.
- Into Stuffed or beyond: **Gorge**.

For food you drink, the same rule picks Consume, Gulp, or Chug.

When Dine is listed, the largest option stays Gorge even if it would only reach Well Fed, so the menu never shows two Dines.

### When you are already full

At hunger 0 with the health from food timer already past Dine's target (2400), Snack and Dine don't apply. That would leave
only Gorge's large portion, so a smaller option is added:

| Option | Eats |
|---|---|
| Gorge | Fills the timer to the middle of Full to Bursting, as usual |
| Light Gorge | Fills the timer to 4000, the middle of Stuffed |

For food you drink they are Chug and Light Chug. Light Gorge is hidden if it would eat the same as Gorge, as usual, and
neither is renamed to Consume or Dine. For example, just after Stuffed wears off (timer about 3200), Gorge is about 42 hunger
uncooked and Light Gorge about 9.

Each option's tooltip shows the hunger points it eats, as "Hunger: -N", the same form as the item's own tooltip. "(all of it)"
marks an option that finishes the item. This is the hunger in the food eaten. Your hunger drops by that much or to 0, whichever
comes first. The number is how far the item's own displayed hunger will drop: the game shows hunger rounded down (8.7 shows as
8) after float rounding, and the mod reproduces both, so the two match.

Canceling an option that finishes a partly eaten item can still eat all of it. This is vanilla behavior, and Eat All does
the same: the eat action takes its amount as a fraction of the whole item, and an option that finishes the item passes 1
(the whole item), whatever is left. A cancel eats that fraction times how far the action got, so on a can with half its
hunger left, canceling halfway eats half the whole can, which is all of it. On a full item a cancel eats part of it as
expected.

[Reishi Balm (Vanilla Fixes)](https://github.com/Fungusfriend/reishi-balm) fixes this: with it, finishing a partly eaten
item takes only as long as eating what's left, and canceling eats a share of that. Snack, Dine, Gorge doesn't need it, but
checks for it: the health from food timer counts down while you eat, so the mod estimates the eating time, and it uses the
shorter time when Reishi Balm's fix is on. Portions are the same either way. Only the largest option's label (Dine or
Gorge) can differ, when what's left of the item is barely more than your hunger.

Food you drink (canned evaporated milk, hot drinks, and so on: items whose menu option is "Drink") gets the same amounts, labelled
**Chug / Gulp / Sip** instead of Gorge / Dine / Snack.

### Open and Eat

Unopened cans get the same options under **Open and Eat**, sized on the opened can the recipe creates. They allow for the
time spent opening it, since the health from food timer keeps counting down meanwhile.

When what's inside is a drink, the option is called **Open and Drink** instead; vanilla calls it Open and Eat for every can.
Canned evaporated milk is the only vanilla can this applies to. Canned fruit beverage has neither option in vanilla, so you
have to open it first; then it gets Chug, Gulp, and Sip.

This also fixes a vanilla bug in single player: Open and Eat → 1/2 or 1/4 plays the opening and eating animations but eats
nothing. The recipe's `RecipeCodeOnCreate.openAndEat` divides the eat percentage by 100 as a whole number, so anything under
100% becomes 0. In single player the mod runs the opening recipe without a percentage and queues the eat on the created can
itself. In multiplayer the server's route divides correctly, so the mod keeps vanilla's.

### Fixed Portions

**Options → Mods → Snack, Dine, Gorge → Fixed Portions** (off by default) makes the options eat fixed amounts of the item's
displayed hunger instead of portions sized to your hunger and health from food timer:

| Option | Eats (default) |
|---|---|
| Gorge | 50 hunger points |
| Dine  | 25 hunger points |
| Snack | 10 hunger points |
| Taste | 1 hunger point, as usual |

The three amounts are sliders on the same page (1 to 100). Like Taste, each lands the item halfway between two shown values,
so its shown hunger drops by exactly that many points. An option that would eat no more than a smaller one is hidden, so when
the item holds less, only the smallest option that finishes it is listed, marked "(all of it)". For example, an item showing 18
lists Dine (-18, all of it), Snack (-10), and Taste. Keep Snack below Dine below Gorge, or the one out of order is hidden. Fixed Portions ignores the Snack limit, and has no Consume or Light Gorge labels. Food you
drink still says Chug, Gulp, and Sip.

Fixed Portions is a per-player setting: it is saved on each player's machine (`ModOptions.ini`), so in multiplayer each player
chooses for themselves, and the server needs no change.

### Food that's dangerous uncooked

Raw meat, fish, eggs, and other food that's dangerous to eat uncooked always get fixed portions, even with Fixed Portions off:
Gorge, Dine, and Snack eat the amounts set on the Fixed Portions sliders (50, 25, and 10 by default) and work as they do in Fixed
Portions. Eating such food uncooked resets the health from food timer to 0, so there is no timer goal to size Dine or Gorge by.
Once it's cooked, it gets the usual portions.

### Show Satiated and Well Fed moodles

**Options → Mods → Snack, Dine, Gorge → Show Satiated and Well Fed moodles** (off by default) shows the two minor fullness
moodles, so you can see when the health from food timer is running and when Dine has left you Well Fed. They use the game's own
icon, color, name, and description, at your moodle size, and sit below your other moodles. They slide in when they
appear and wiggle when the level changes, as the game's do. From Stuffed on, the game shows the moodle itself. This only changes
what's on screen, not eating or healing.

Known limits:

- From Well Fed to Stuffed, the moodle disappears and the game's own slides up from below, since the game treats Stuffed as a
  new moodle. Going back down, the game's disappears and this one slides up.
- They're usually not in the same place as Stuffed and Full to Bursting. The game keeps its moodles in a `HashMap`, so their
  order is arbitrary and can differ between game launches. Lua can't read that order or make room between the game's moodles, so
  this one always goes below them.
- The moodle is hidden behind the black screen while you sleep.
- With [Moodle Framework](https://steamcommunity.com/sharedfiles/filedetails/?id=3396446795), this one goes below the moodles
  that other mods add with it, and follows its Reference Color for Backgrounds option, as the game's moodles do. If an update of
  it changes how it stores its moodles, they can overlap this one again.

## Companion to Sip, Gulp, Chug

[Sip, Gulp, Chug](https://github.com/Fungusfriend/sip-gulp-chug) does the same for the **Drink** submenu of fluid containers. The two mods touch different
menus and share no code. You can run either one alone, or both together.

## How the game decides (Build 42)

Taken from `IsoGameCharacter.Eat`, `BodyDamage.JustAteFood`, and `Moodle.Update`:

- **Hunger:** hunger points in the UI are hunger × 100. Snack eats your hunger plus a hair, so it reaches 0, or
  the Snack limit if that's less. At the limit it eats up to half a point less when needed, so rounding can't make the
  item's shown hunger drop by more than the limit. It doesn't follow hunger moodle levels, which would shrink Snack to a
  crumb just past each threshold.
- **Food eaten moodles** depend on the **health from food timer** (`HealthFromFoodTimer`): a value that eating fills and that
  drains at a steady rate, so it is also the number of ticks left until it empties. While it is above 0 you slowly regain
  health. Satiated means timer > 0, Well Fed > 1600, Stuffed > 3200, and Full to Bursting > 4800. Only Stuffed and Full to
  Bursting are drawn on screen by the game. Vanilla won't let you start eating while Stuffed.
- The health from food timer only fills when a bite leaves hunger at **0**. That bite adds `hunger eaten × 13000` to the timer
  (×2 for cooked food), counting the part that brought hunger down to 0, up to a cap of 11000. The timer goes down 1 per tick (48
  a second).
  - Dine eats `max(hunger, (2400 − timer) / 13000)`, or `/ 26000` for cooked food, plus a hair over your hunger so it reaches 0.
    Starting from 0, that is about 18.5 hunger uncooked or 9.2 cooked. Well Fed spans 1600 timer, so landing a bit off the middle
    still leaves you Well Fed.
  - Gorge eats `max(hunger, (7900 − timer) / 13000)`, or `/ 26000` for cooked food, filling the timer to 7900, the middle of
    Full to Bursting (4800 to the cap of 11000). Starting from 0, that is about 61 hunger uncooked or 30 cooked, more than many
    items hold, in which case Gorge eats the whole item.
  - Light Gorge (split menu only) fills to 4000 the same way.
  - All of them allow for the timer counting down while you eat, so they eat a few points more than these figures.
  - Uncooked food that is dangerous raw resets the timer, so these goals don't apply: it gets fixed portions instead (see
    [Food that's dangerous uncooked](#food-thats-dangerous-uncooked)).
- Eaten hunger is the item's effective hunger: cooked food gives ×1.3, and stale, rotten, or burnt food gives less. The fraction is
  converted to the "fraction of the whole item" argument that `ISEatFoodAction` expects. If less than 1 hunger would be left, the
  game eats the rest anyway.

## Mod options (Options → Mods, per player)

The mod has no sandbox options: everything is set by each player.

- **Snack limit (hunger points)**: the most a Snack eats, default 10. 0 removes the cap, so Snack always eats your hunger
  down to 0 (then usually matching Dine's first step; Dine is still listed because it also fills the timer). Not used in
  Fixed Portions.
- **Fixed Portions**: off by default. See [Fixed Portions](#fixed-portions).
- **Fixed Portions: Snack / Dine / Gorge**: the fixed amounts, in hunger points. Defaults 10, 25, and 50. Also used for food
  that's dangerous uncooked, even with Fixed Portions off.
- **Show Satiated and Well Fed moodles**: off by default. See
  [Show Satiated and Well Fed moodles](#show-satiated-and-well-fed-moodles).
- **Reset to defaults**: a button that sets all of the options above back to their defaults on the page. Press Apply to
  save them.

The help for the sliders is a line of text below them, because the game never shows a slider's tooltip.

## How it works

`media/lua/client/SnackDineGorge.lua` listens to `OnFillInventoryObjectContextMenu`. Vanilla fires it at the end of
`ISInventoryPaneContextMenu.createMenu`, after it has built the Eat submenu inline. The mod finds the submenu whose options call
`ISInventoryPaneContextMenu.onEatItems`. Vanilla still decides whether eating is allowed (Stuffed, opening recipe unavailable, and
so on). The mod clears that submenu and adds Gorge/Dine/Snack, reusing vanilla's `onEatItems` arguments, so opening recipes ("Open
and Eat") still go through vanilla's checks. For Open and Eat, portions are measured on a fresh copy of the opened item (the
recipe's output for this input), and in single player the option temporarily wraps `ISInventoryPaneContextMenu.OnNewCraft`
so the opening action is queued without an eat percentage, then adds the eat on the created item right after it.
The Open and Drink label is vanilla's own text (`ContextMenu_OpenAndDrink`, used for bottles), so it's translated.

Taste's action, `SnackDineGorgeTasteAction` in `media/lua/shared/TimedActions/`, derives from `ISEatFoodAction` and only
changes `getDuration`. It is shared because a multiplayer server rebuilds a timed action from its type and constructor
arguments and asks it for its duration, so both sides agree on the time. The Taste option runs vanilla's eat code with
`ISEatFoodAction.new` briefly redirected to it, so the usual preparation (moving the item, masks) still happens.

The Satiated and Well Fed moodles are drawn by `media/lua/client/SnackDineGorgeMoodles.lua`. The game's moodle display skips the
food eaten moodle below Stuffed in Java, where Lua can't change it, and gives it no slot. So on `OnPreUIDraw` the mod counts the
moodles the game shows and draws this one in the next slot, through the display's own drawing methods. The wiggle and slide-in
belong to the game's display too, so the mod animates its own with the same distances and timing. When
Moodle Framework is loaded, the mod also counts the moodles in its list (`MF.MoodlesStorage`) and goes below them. No vanilla
function is replaced.

The per-player options are in `media/lua/client/SnackDineGorgeOptions.lua`, built with Build 42's `PZAPI.ModOptions`. The game
reads `ModOptions.ini` when it builds its Options screen; the mod reads it again at `OnGameStart`, so saved values apply before
that screen is opened.

## Layout

Steam Workshop layout: `Contents/mods/SnackDineGorge/{common,42}`. To install by hand, copy `Contents/mods/SnackDineGorge` into
`%UserProfile%\Zomboid\mods\`.

## Versions

The Workshop item changes only when a version is released. Each release is tagged `vX.Y.Z` and listed under
[Releases](https://github.com/Fungusfriend/snack-dine-gorge/releases), with its notes in [CHANGELOG.md](CHANGELOG.md).
`main` can have changes that aren't released yet.

## Testing

See [TESTING.md](TESTING.md) for the multiplayer test cases and results. Offline tests: `.\tests\run-tests.ps1` (needs
LuaJIT): the portion math and the moodle drawing with the game stubbed, the translations, and `mod.info`, `workshop.txt`, and the images against
pz-tools' Workshop page guide.

## Contributing

Bug reports, fixes, and translations are welcome: see the shared
[contributing guide](https://github.com/Fungusfriend/.github/blob/main/CONTRIBUTING.md).

## License

Copyright (C) 2026 Fungusfriend. Licensed under the GNU General Public License v3.0 or later (GPL-3.0-or-later):
see [LICENSE](LICENSE). A copy ships with the mod in `Contents/mods/SnackDineGorge/LICENSE`.

### Exception: the mod icon

`Contents/mods/SnackDineGorge/common/snackdinegorge_icon.png` is a pixel-art pizza icon from
[Smash Icons](https://smashicons.com), at 32×32. It's used under the Smash Icons Free Licence, credited on the Workshop
page, and is not licensed under the GPL.