# Snack, Dine, Gorge

Project Zomboid (Build 42) mod. Replaces the vanilla **Eat → All / 1/2 / 1/4** submenu with options that eat however much
of the item a goal takes:

| Option | Eats | Shown when |
|---|---|---|
| Gorge | Enough to fill the health from food timer to the middle of **Full to Bursting**, or the whole item if that isn't enough | Always |
| Dine  | Enough to bring hunger to 0, then fill the health from food timer to the middle of **Well Fed** | Dine would eat less than Gorge |
| Snack | Your hunger down to 0, at most `SnackMax` hunger (default 10) | Snack would eat less than Dine (or Gorge, if Dine is hidden) |

Dine and Snack are hidden when they would eat the same as the option above them. For example:

- Snack eats your hunger down to 0, or the Snack cap if your hunger is above it. Either way that is no more than Dine, which also
  fills the timer, so both are usually listed.
- At high hunger, the bite that reaches hunger 0 can push the timer past the middle of Well Fed on its own, because the whole
  bite counts. Dine then eats just enough to reach hunger 0 and lands higher, possibly in Stuffed. If that matches Gorge, Dine is
  hidden.
- If you are at hunger 0 and the timer is already at or past the middle of Well Fed, Dine is hidden.

**Satiated and Well Fed don't appear on screen.** The game tracks them, but its moodle display (`MoodlesUI.update()`) never draws
the food eaten moodle below Stuffed. So Dine shows no moodle. Its effect is hunger at 0 and a full health from food timer, which
keeps healing you while it drains. Only Stuffed and Full to Bursting are visible.

When the whole item fits within your hunger, Gorge is labelled **Consume** instead, since nothing is eaten past hunger 0.
Snack can still be listed below it.

When Dine is hidden, usually because the item runs out before Dine's amount, Gorge's label matches where it actually leaves
you. This applies whether or not Snack is listed below it:

- Not past hunger 0: **Consume**.
- Past hunger 0, with the health from food timer still within Well Fed (3200 or less): **Dine**.
- Into Stuffed or beyond: **Gorge**.

For food you drink, the same rule picks Consume, Gulp or Chug.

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
comes first.

Food you drink (canned milk, hot drinks and so on: items whose menu option is "Drink") gets the same amounts, labelled
**Chug / Gulp / Sip** instead of Gorge / Dine / Snack.

## Companion to Sip, Gulp, Chug

[Sip, Gulp, Chug](../sip-gulp-chug) does the same for the **Drink** submenu of fluid containers. The two mods touch different
menus and share no code. You can run either one alone, or both together.

## How the game decides (Build 42)

Taken from `IsoGameCharacter.Eat`, `BodyDamage.JustAteFood` and `Moodle.Update`:

- **Hunger:** hunger points in the UI are hunger × 100. Snack eats `min(hunger, SnackMax / 100)`, plus a hair so it reaches 0
  when within the cap. It doesn't follow hunger moodle levels, which would shrink Snack to a crumb just past each threshold.
- **Food eaten moodles** depend on the **health from food timer** (`HealthFromFoodTimer`): a value that eating fills and that
  drains at a steady rate, so it is also the number of ticks left until it empties. While it is above 0 you slowly regain
  health. Satiated means timer > 0, Well Fed > 1600, Stuffed > 3200 and Full to Bursting > 4800. Only Stuffed and Full to
  Bursting are drawn on screen. Vanilla won't let you start eating while Stuffed.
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
  - Uncooked food that is dangerous raw resets the timer, so Dine only clears your hunger and Gorge eats all of it.
- Eaten hunger is the item's effective hunger: cooked food gives ×1.3, and stale, rotten or burnt food gives less. The fraction is
  converted to the "fraction of the whole item" argument that `ISEatFoodAction` expects. If less than 1 hunger would be left, the
  game eats the rest anyway.

## Sandbox options (page "Snack, Dine, Gorge")

- `SnackDineGorge.SnackMax`: default 10 hunger points. 0 removes the cap, so Snack always eats your hunger down to 0
  (then usually matching Dine's first step; Dine is still listed because it also fills the timer)

## How it works

`media/lua/client/SnackDineGorge.lua` listens to `OnFillInventoryObjectContextMenu`. Vanilla fires it at the end of
`ISInventoryPaneContextMenu.createMenu`, after it has built the Eat submenu inline. The mod finds the submenu whose options call
`ISInventoryPaneContextMenu.onEatItems`. Vanilla still decides whether eating is allowed (Stuffed, opening recipe unavailable and
so on). The mod clears that submenu and adds Gorge/Dine/Snack, reusing vanilla's `onEatItems` arguments, so opening recipes ("Open
and Eat") still work.

## Layout

Steam Workshop layout: `Contents/mods/SnackDineGorge/{common,42}`. To install by hand, copy `Contents/mods/SnackDineGorge` into
`%UserProfile%\Zomboid\mods\`.
