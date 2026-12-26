# Changelog

Changes to Snack, Dine, Gorge in each release, newest first. A release is a Steam Workshop upload.

How versions work:

- The version is `MAJOR.MINOR.PATCH` in the `modversion=` line of
  [`Contents/mods/SnackDineGorge/42/mod.info`](Contents/mods/SnackDineGorge/42/mod.info).
  The game's Mods screen shows it as the mod's version.
- Every update bumps it, before 1.0.0 too: MINOR for adding, removing, or significantly changing a feature, PATCH for
  a bug fix or a change that doesn't affect mechanics (e.g. a label typo), MAJOR only for a change that can break
  things for players (saves, sandbox options, the mod id or `require=`, a removed feature, or the multiplayer setup).
  Updates between releases add no entry here.
- A release ships the version `modversion=` has by then (the first release is 1.0.0). It adds an entry here, headed
  `## X.Y.Z (Month Day, Year)`, and tags the released commit `vX.Y.Z` in Git.
  The entry covers everything since the last release, written for players, so it can be pasted into the upload's
  change notes. Its text starts with the version too (`vX.Y.Z - <summary>`), since Steam heads each change note with
  the date, not the version, and each paragraph and bullet is one unwrapped line, so it pastes without broken words.

The full rules and release steps are in pz-tools'
[PZ-NOTES.md](https://github.com/Fungusfriend/pz-tools/blob/main/docs/PZ-NOTES.md#house-rules-fungusfriend).

## 1.1.4 (December 26, 2026)

v1.1.4 - New option: see when you're Satiated or Well Fed.

- Vanilla tracks the Satiated and Well Fed moodles but never shows them. Turn on "Show Satiated and Well Fed moodles" in Options > Mods to see them below your other moodles. It's off by default because it goes beyond the main intent of the mod.
- They look and move like the game's own moodles, with the game's names and descriptions. The game still shows Stuffed and Full to Bursting itself.
- Works with Moodle Framework: the moodle goes below the ones other mods add with it, and uses its background color setting.
- Reset to defaults also resets the new option.

## 1.0.0 (December 24, 2026)

v1.0.0 - First release.

- Replaces the Eat submenu's All / 1/2 / 1/4 options with portions sized to your hunger. Gorge eats until you're Full to Bursting, Dine eats until you're no longer hungry and comfortably well fed, and Snack eats toward no longer being hungry, at most 10 hunger.
- Food you drink, such as canned evaporated milk, gets Chug, Gulp, and Sip instead.
- When the whole item fits within your hunger, the largest option is Consume.
- Taste, always listed last, eats 1 hunger over a full-length meal (about 14.5 seconds), for roleplay.
- When you're already full, Gorge comes with a smaller Light Gorge.
- Each option's tooltip shows how much hunger it takes off the item, and "(all of it)" when it finishes the item. Options that would eat the same as the one above them are hidden.
- Open and Eat on unopened cans gets the same options, and is called Open and Drink when there's a drink inside. In single player, this also fixes a vanilla bug where Open and Eat 1/2 and 1/4 eat nothing.
- Each player can change the Snack limit or turn on Fixed Portions to eat set amounts (10, 25, and 50 hunger by default) in Options > Mods. Food that's dangerous to eat uncooked always gets the fixed amounts.
