# Snack, Dine, Gorge

## Scope
- Main goal: help players use reasonable, realistic portion sizes and keep hunger managed.
- Dine is the everyday option. Gorge (middle of Full to Bursting) serves players who want to overeat; Snack serves eating light.
- Out of scope: nutrition tracking (calories, carbs, fat). No calorie tooltips or calorie-based caps, even though weight follows calories, not hunger. Don't propose them unless asked.
- Size portions by hunger and the health from food timer.

## Terms
- Call it the "health from food timer", matching the game's `HealthFromFoodTimer` (the in-game debugger shows it as "Eaten Food Timer").

## Dependencies on other mods
- Reishi Balm (repo `reishi-balm`), optional: `estimateEatTicks` in `SnackDineGorge.lua` calls
  `ReishiBalm.PartlyEaten.isOn()` and `ReishiBalm.PartlyEaten.percentageFor(item, percentage)`, to time an eat that
  finishes a partly eaten item on what's left. If either is renamed there, update it here: a missing one falls back to
  vanilla's timing without an error. If the fix is retired because vanilla fixed the bug, remove the check.
