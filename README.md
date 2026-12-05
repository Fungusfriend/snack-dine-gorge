# Snack, Dine, Gorge

Project Zomboid (Build 42) mod. Replaces the vanilla **Eat → All / 1/2 / 1/4** submenu with options that eat however much
of the item a goal takes:

| Option | Eats | Shown when |
|---|---|---|
| Gorge | Enough to become **Stuffed** (or **Full to Bursting**, see `GorgeTarget`), or the whole item if that isn't enough | Always |
| Dine  | Enough to bring hunger to 0, which gives **Satiated** | Dine would eat less than Gorge |
| Snack | Enough to drop the hunger moodle one level, at most `SnackMax` hunger (default 10) | Snack would eat less than Dine (or Gorge, if Dine is hidden) |

Dine and Snack are hidden when they would eat the same as the option above them. For example:

- With no hunger moodle (15 points or less), Snack aims for 0 hunger, the same as Dine. If your hunger is within the Snack cap,
  Snack is hidden. If it is above the cap (11 to 15 points with the default of 10), Snack eats the cap
  and is listed below Dine.
- If you are already Satiated with 0 hunger, only Gorge is listed.

When the whole item fits within your hunger, Gorge is labelled **Consume** instead, since nothing is eaten past an empty
stomach. Snack can still be listed below it. When you are Satiated with 0 hunger, every bite is past your hunger, so the option
stays Gorge.

Each option's tooltip says how much of what's left it eats.

Food you drink (canned milk, hot drinks and so on: items whose menu option is "Drink") gets the same amounts, labelled
**Chug / Gulp / Sip** instead of Gorge / Dine / Snack.

## Companion to Sip, Gulp, Chug

[Sip, Gulp, Chug](../sip-gulp-chug) does the same for the **Drink** submenu of fluid containers. The two mods touch different
menus and share no code. You can run either one alone, or both together.

## How the game decides (Build 42)

Taken from `IsoGameCharacter.Eat`, `BodyDamage.JustAteFood` and `Moodle.Update`:

- **Hunger moodle:** Peckish above 0.15 hunger, Hungry above 0.25, Very Hungry above 0.45, Starving above 0.70. So Snack eats
  `hunger − threshold of the current level`. Hunger points in the UI are hunger × 100.
- **Satiated / Stuffed** depend on the **health from food timer** (`HealthFromFoodTimer`): a value that eating fills and that drains at a steady
  rate, so it is also the number of ticks left until it empties. While it is above 0 you slowly regain health. Satiated means timer > 0, Well Fed > 1600, Stuffed > 3200 and Full to Bursting > 4800.
  Vanilla won't let you eat while Stuffed.
- The health from food timer only fills when a bite leaves hunger at **0**. That bite adds `hunger eaten × 13000` to the timer (×2 for cooked
  food), counting the part that brought hunger down to 0. The timer goes down 1 per tick (48 a second).
  - Dine eats your current hunger, plus a hair to make sure hunger reaches 0.
  - Gorge eats `max(hunger, (3201 − timer) / 13000)`, or `/ 26000` for cooked food. Starting from 0, that is about 25 hunger
    uncooked or 12.3 cooked. It allows for the timer counting down while you eat.
  - Uncooked food that is dangerous raw resets the timer, so Gorge eats all of it.
- Eaten hunger is the item's effective hunger: cooked food gives ×1.3, and stale, rotten or burnt food gives less. The fraction is
  converted to the "fraction of the whole item" argument that `ISEatFoodAction` expects. If less than 1 hunger would be left, the
  game eats the rest anyway.

## Sandbox options (page "Snack, Dine, Gorge")

- `SnackDineGorge.SnackMax`: default 10 hunger points. 0 removes the cap, so Snack always eats enough to drop one hunger moodle level
  (at most 30 points, from the top of Starving)
- `SnackDineGorge.GorgeTarget`: Stuffed (default) or Full to Bursting. You can't start eating once you're Stuffed, so Full
  to Bursting only happens when one bite, started at Well Fed or below, pushes the timer past 4800. With this set, Gorge eats
  `max(hunger, (4801 − timer) / 13000)`: about 37 hunger uncooked or 18.5 cooked, from an empty timer.

## How it works

`media/lua/client/SnackDineGorge.lua` listens to `OnFillInventoryObjectContextMenu`. Vanilla fires it at the end of
`ISInventoryPaneContextMenu.createMenu`, after it has built the Eat submenu inline. The mod finds the submenu whose options call
`ISInventoryPaneContextMenu.onEatItems`. Vanilla still decides whether eating is allowed (Stuffed, opening recipe unavailable and
so on). The mod clears that submenu and adds Gorge/Dine/Snack, reusing vanilla's `onEatItems` arguments, so opening recipes ("Open
and Eat") still work.

## Layout

Steam Workshop layout: `Contents/mods/SnackDineGorge/{common,42}`. To install by hand, copy `Contents/mods/SnackDineGorge` into
`%UserProfile%\Zomboid\mods\`.
