# Decisions

Why Snack, Dine, Gorge is the way it is: the reason, what was rejected, and who decided. What the mod does is in the
README. Decisions that apply to every Fungusfriend mod (licensing, layout, testing) are in
[pz-tools `DECISIONS.md`](https://github.com/Fungusfriend/pz-tools/blob/main/DECISIONS.md).

One entry per decision. Add new entries at the end. When a decision changes, add a new entry and mark the old one
superseded rather than editing it. "By" is "Fungusfriend" for Fungusfriend's own instructions, and "Claude, accepted
by Fungusfriend" when Claude Code proposed it and Fungusfriend agreed. Entries up to 2026-12-08 were backfilled from a
review of the work sessions; where the review gave no date, the range of possible dates is shown.

A superseded entry gets a strikethrough on its heading and, as its first line, a **Status:** line saying when and by
what it was superseded, with a link. Don't otherwise change the heading: GitHub builds the anchor from the heading
text, so an emoji or added word would break links to the entry.

```markdown
### ~~Old decision~~

- **Status:** ❌ Superseded 2026-12-08 by [New decision](#new-decision).
- **Date:** ...
```

---

### Companion to Sip, Gulp, Chug

- **Date:** 2026-12-05
- **Decision:** snack-dine-gorge and sip-gulp-chug work together but neither needs the other, and they share no code.
- **Reason:** They perform very similar functions and should be paired for consistency, but this allows users to choose
  one, the other, or both.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Scope: portions and hunger

- **Date:** Not recorded (2026-12-05 to 2026-12-08)
- **Decision:** The mod is about realistic portions and managing hunger. Nutrition and calorie tracking are out of
  scope.
- **Reason:** Most players are primarily concerned with how a food item affects hunger, so we target that when deciding
  on portion sizes. Nutrition tracking would be needlessly complicated.
- **Rejected:** Nutrition and calorie tracking.
- **By:** Fungusfriend

### What each option is for

- **Date:** Not recorded (2026-12-05 to 2026-12-08)
- **Decision:** Dine is the everyday option. Gorge is for players who want excess calories to gain weight. Snack keeps
  calories low.
- **Reason:** Keeps the wording consistent with its function.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Snack eats toward hunger 0, capped

- **Date:** 2026-12-05
- **Decision:** Snack eats toward hunger 0, capped by `SnackMax`. The default cap is 10; 0 means no cap.
- **Reason:** The first design, "drop one hunger moodle", gave uneven amounts because of the jump between hunger 14 and
  15.
- **Rejected:** "Drop one hunger moodle". A default cap of 15.
- **By:** Fungusfriend

### Dine targets Well Fed

- **Date:** Not recorded (2026-12-05 to 2026-12-08)
- **Decision:** Dine brings hunger to 0, then fills the health from food timer to the middle of Well Fed.
- **Reason:** The earlier target, Satiated, is a state the game never displays.
- **Rejected:** Satiated as the target.
- **By:** Fungusfriend

### Gorge targets Full to Bursting

- **Date:** Not recorded (2026-12-05 to 2026-12-08)
- **Decision:** Gorge fills to the middle of Full to Bursting. The `GorgeTarget` sandbox option was removed.
- **Reason:** This came about naturally while adding more features. Light Gorge is now the way to target the Stuffed
  moodle. The top of Full to Bursting ends up being an enormous quantity of food, so we target a middle ground below
  the cap.
- **Rejected:** A configurable Gorge target (`GorgeTarget`).
- **By:** Fungusfriend

### Split menu: Gorge and Light Gorge

- **Date:** Not recorded (2026-12-05 to 2026-12-08)
- **Decision:** At hunger 0 with the timer past Dine's target, the menu offers Gorge and Light Gorge (the middle of
  Stuffed). The split only removes duplicate options; nothing is relabelled.
- **Reason:** When you're just below Stuffed, the only available option is Gorge, which targets the middle of
  Full to Bursting and thus would eat a large quantity of food. It didn't make sense for the only option to be a huge
  amount of food when the player isn't hungry, so I added Light Gorge to fill the gap.
- **Rejected:** The names Half Gorge, Stuffed Gorge and Small Gorge.
- **By:** Fungusfriend

### Labels

- **Date:** Not recorded (2026-12-05 to 2026-12-08)
- **Decision:** Drinkable food uses Chug, Gulp and Sip, and Light Chug. When the item fits within the player's hunger,
  the largest option reads Consume. When there's only one option, it takes the label that best matches the result:
  Consume, Dine or Gorge.
- **Reason:** Sensible labels that will make sense to players.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Tooltip shows hunger points

- **Date:** Not recorded (2026-12-05 to 2026-12-08)
- **Decision:** The tooltip shows hunger points, not a percentage, rounded the way the game displays them.
- **Reason:** Hunger points are what players care about. This requires players to do the least amount of math.
- **Rejected:** A percentage.
- **By:** Fungusfriend

### Open and Eat workaround

- **Date:** 2026-12-06
- **Decision:** The mod works around a single-player vanilla bug where Open and Eat with any portion under 100% eats
  nothing. Fix option 1 of those Claude offered.
- **Reason:** Fungusfriend confirmed the bug in an unmodded game.
- **Rejected:** The other fix options Claude offered.
- **By:** Claude, accepted by Fungusfriend

### Taste

- **Date:** 2026-12-06
- **Decision:** Taste is always shown, listed last, and named "Taste" for both food and drink. It takes about 1 point
  over 3 loops. When less than 2 points are left it finishes the item, and says so.
- **Reason:** Available as an RP option, effectively enabling players to use the item as a prop.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Fixed Portions

- **Date:** 2026-12-07
- **Decision:** A per-player mod option for fixed eat amounts, defaulting to 10, 25 and 50. Labels stay Snack, Dine and
  Gorge. Duplicates collapse, and Taste stays.
- **Reason:** May be easier to understand for some players. Closer in design to Sip, Gulp, Chug, which always uses
  fixed amounts.
- **Rejected:** The name "Simple Mode".
- **By:** Fungusfriend

### Accepted niche cases

- **Date:** Not recorded (2026-12-05 to 2026-12-08)
- **Decision:** Two edge cases are left as they are. Gorge can come out about the same as Light Gorge when Gorge would
  eat the whole item. Dine is small just below 2400.
- **Reason:** Accepted as niche.
- **Rejected:** Special handling for these cases.
- **By:** Fungusfriend

### Fixed portions for dangerous uncooked food

- **Date:** 2026-12-13
- **Decision:** Food that is dangerous uncooked (and not cooked) always gets fixed portions, using the player's Fixed
  Portions slider amounts (10, 25 and 50 by default), even with Fixed Portions off. No tooltip note explains why.
- **Reason:** Dangerous uncooked items reset the health from food timer to 0, so the usual goal the options use isn't
  applicable. No tooltip is needed because uncooked dangerous food is already clearly marked in its tooltip, and eating
  it for the purposes of health gain is backwards anyway.
- **Rejected:** New sandbox options for these amounts; always using 10, 25 and 50; a tooltip note line.
- **By:** Fungusfriend
