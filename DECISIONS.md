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
- **Rejected:** The names Half Gorge, Stuffed Gorge, and Small Gorge.
- **By:** Fungusfriend

### Labels

- **Date:** Not recorded (2026-12-05 to 2026-12-08)
- **Decision:** Drinkable food uses Chug, Gulp, and Sip, and Light Chug. When the item fits within the player's hunger,
  the largest option reads Consume. When there's only one option, it takes the label that best matches the result:
  Consume, Dine, or Gorge.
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
- **Decision:** A per-player mod option for fixed eat amounts, defaulting to 10, 25, and 50. Labels stay Snack, Dine, and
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
  Portions slider amounts (10, 25, and 50 by default), even with Fixed Portions off. No tooltip note explains why.
- **Reason:** Dangerous uncooked items reset the health from food timer to 0, so the usual goal the options use isn't
  applicable. No tooltip is needed because uncooked dangerous food is already clearly marked in its tooltip, and eating
  it for the purposes of health gain is backwards anyway.
- **Rejected:** New sandbox options for these amounts; always using 10, 25, and 50; a tooltip note line.
- **By:** Fungusfriend

### Playwrite NZ Basic for the preview image and poster

- **Date:** 2026-12-15
- **Decision:** `preview.png` and the `mod.info` poster are a text logo of the mod's name in Playwrite NZ Basic by
  TypeTogether (Veronika Burian, José Scaglione; SIL Open Font License), drawn from `art/preview.html` with pz-tools'
  `Export-PzPreview.ps1`, and credited on the Workshop page. The colors come from the mod icon's pizza.
- **Reason:** It looks like a font a diner would use for its advertisements.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### ~~Use a Flaticon pizza icon as the mod icon~~

- **Status:** ❌ Superseded 2026-12-16 by [Use a Smash Icons pizza icon as the mod icon](#use-a-smash-icons-pizza-icon-as-the-mod-icon)
- **Date:** 2026-12-15
- **Decision:** The mod's `icon=` is Magnific's pizza icon from Flaticon, credited on the Workshop page with
  Flaticon's attribution ("Pizza icons created by Magnific - Flaticon", linking
  https://www.flaticon.com/free-icons/pizza). The icon isn't covered by the GPL; the README says so. It ships as
  `common/snackdinegorge_icon.png`, 32×32.
- **Reason:** Found in a search for food icons. The colors of pizza fit nicely with the colors I'm using for
  sip-gulp-chug, which are amber shades matching its beer icon.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Use a Smash Icons pizza icon as the mod icon

- **Date:** 2026-12-16
- **Decision:** The mod's `icon=` is a pixel-art pizza icon from Smash Icons, shrunk losslessly from its 512×512
  download (32×32 pixel art drawn 16 times larger) to `common/snackdinegorge_icon.png`, 32×32. Its license doesn't
  require attribution, but the Modding Policy does, so the Workshop page credits it with the wording the license
  suggests ("Icons by Smash Icons", linking https://smashicons.com). The icon isn't covered by the GPL; the README
  says so. The preview image and poster colors come from this icon.
- **Reason:** The previous icon was from Magnific, which is known to distribute AI-generated art.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Companion links: GitHub in the README, Workshop on the Workshop page

- **Date:** 2026-12-20
- **Decision:** Links to Sip, Gulp, Chug point to its GitHub repo in the README and to its Workshop page
  (https://steamcommunity.com/sharedfiles/filedetails/?id=3860099673) in `workshop.txt`.
- **Reason:** People reading the README are probably on GitHub already, so that's where its link should point.
- **Rejected:** The Workshop page in the README too (offered by Claude).
- **By:** Fungusfriend

### Canceling an option that finishes a partly eaten item: left as vanilla

- **Date:** 2026-12-20
- **Decision:** An option that finishes the item keeps passing `1` (the whole item) to the eat action, as vanilla's Eat
  All does. So canceling it on a partly eaten item can still eat all of it. The README, the Workshop page's known issues,
  and `TESTING.md` case 9 record this as vanilla behavior. The fix goes in Reishi Balm (Vanilla Fixes) instead.
- **Reason:** Not recorded.
- **Rejected:** Fixing it in Snack, Dine, Gorge by passing what's left as a fraction of the whole item, which would also
  shorten the eat to match the amount eaten (offered by Claude).
- **By:** Fungusfriend

### Snack limit: a per-player mod option instead of a sandbox option

- **Date:** 2026-12-20
- **Decision:** The Snack limit (most hunger a Snack eats, default 10, 0 for no limit) is a slider in Options > Mods,
  set by each player, instead of the `SnackMax` sandbox option set by the server or host. The mod has no sandbox
  options left: `sandbox-options.txt` and `Sandbox.json` are removed.
- **Reason:** Not recorded.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Eating time estimate follows Reishi Balm's partly eaten fix

- **Date:** 2026-12-21
- **Decision:** When the menu is built, the eating time estimate checks for Reishi Balm's partly eaten fix by name
  (`ReishiBalm.PartlyEaten.isOn` and `percentageFor`). When it's on, an option that finishes a partly eaten item is
  timed on what's left. Otherwise, or if the check fails, it's timed as vanilla does, on the whole item.
- **Reason:** So the estimate is correct with or without the fix. It only affects the largest option's label (Dine or
  Gorge), when what's left is barely more than the character's hunger; portions don't change.
- **Rejected:** Building a throwaway `ISEatFoodAction` and reading its `maxTime`. It would follow any mod that changes
  eating times, but it runs vanilla's constructor and every mod's wrapper of it several times per menu, and would also
  change the estimate for utensils.
- **By:** Fungusfriend (follow the fix, the named check); Claude (the approaches)

### Mod options: visible help text for the sliders, and one reset button

- **Date:** 2026-12-21
- **Decision:** The sliders' help is always-visible text below them (`addDescription`), shorter than the tooltips it
  replaces. One "Reset to defaults" button sets all of the mod's options back to their defaults on the page; the player
  still has to apply.
- **Reason:** The game never shows a slider's tooltip (a vanilla bug, seen in build 27379912), so players couldn't see
  the help.
- **Rejected:** Patching the options screen to attach the tooltips: it changes a vanilla function, so a game update or
  another mod could break it. A reset button for each option: each takes a row of its own on the page.
- **By:** Fungusfriend (proposed by Claude)

### No sandbox options for eating time

- **Date:** 2026-12-22
- **Decision:** The mod doesn't get sandbox options to change how long eating takes, such as the drinking speed and
  minimum drinking time that Sip, Gulp, Chug has. They were considered for consistency between the two mods.
- **Reason:** Vanilla already handles eating time well: it scales with the amount eaten, in steps, with a minimum of one
  eating loop, and a fork or spoon shortens longer meals (`ISEatFoodAction:getDuration`, build 27379912).
- **Rejected:** An eating speed and a minimum eating time, to match Sip, Gulp, Chug; a single "percent of vanilla"
  eating time option (offered by Claude).
- **By:** Fungusfriend

### Open and Drink for drinks

- **Date:** 2026-12-22
- **Decision:** When the opened item is a drink (canned evaporated milk), the option on the unopened can reads
  Open and Drink instead of vanilla's Open and Eat, also when it's grayed out because you're too full. It uses the game's
  own text, `ContextMenu_OpenAndDrink`.
- **Reason:** Not recorded. The game's text is already translated.
- **Rejected:** None recorded.
- **By:** Fungusfriend (the label); Claude (the game's text, the grayed-out option)

### Snack limit: stop half a point clear of the rounding boundary

- **Date:** 2026-12-24
- **Decision:** When the Snack limit applies, Snack eats up to half a point less than the limit if needed, so the item's
  shown hunger drops by exactly the limit. It never eats more than the limit, apart from 0.001 points for rounding.
- **Reason:** Exactly 10 off a 16-point Canned Chili leaves 5.9999998 after float rounding, which shows as 5, so Snack
  read -11. Half a point also absorbs the whole percentage that Open and Eat rounds up to in multiplayer.
- **Rejected:** Stopping just short of the boundary (about 9.95 for a limit of 10): multiplayer's Open and Eat would
  still take 11 off the chili. The cost of half a point is that Snack can leave a sliver of hunger when your hunger is
  just under the limit.
- **By:** Fungusfriend (found the bug and its cause, accepted the fix); Claude (the approach)

### Workshop page: no line about laggy connections

- **Date:** 2026-12-24
- **Decision:** The Workshop page's known issues no longer say that the mod is untested with several players at once or over
  a laggy connection.
- **Reason:** Mentioning how the mod might misbehave under a laggy connection is too much information, and might lead
  readers to think the mod has a fault it doesn't have.
- **Rejected:** Rewording it to say the mod was tested with two players, but not with more or over a laggy connection
  (offered by Claude).
- **By:** Fungusfriend

### Workshop page: Consume bullet directly above its image

- **Date:** 2026-12-24
- **Decision:** On the Workshop page, the Consume bullet comes after Open and Eat, directly above the image that shows
  both.
- **Reason:** The image came right after the Open and Eat bullet, which read a little confusing: it shows both, but
  Consume is at its center.
- **Rejected:** Not recorded
- **By:** Fungusfriend

### Workshop page: companion link says "Workshop page"

- **Date:** 2026-12-24
- **Decision:** The companion line names Sip, Gulp, Chug as plain text, followed by a link with the text "Workshop page".
- **Reason:** Steam showed the full URL instead of the name when "Sip, Gulp, Chug" was the text of a link to a Steam page.
  Tests on the live page showed that the text triggers it, not the page it links to.
- **Rejected:** The name without its commas as the link text (gets the mod's name wrong).
- **By:** Fungusfriend (wording suggested by Claude)

### Option to show the Satiated and Well Fed moodles

- **Date:** 2026-12-25
- **Decision:** A per-player mod option, off by default, shows the Satiated and Well Fed moodles, which the game tracks but
  never displays. The mod draws them in the first free slot below the game's moodles, with the game's icon, color, and text.
- **Reason:** The moodles can help demonstrate what the mod does, and they also provide useful information to players.
  Off by default because it goes beyond the main intent of the mod. The mod draws them itself because the game skips
  them in Java (`MoodlesUI.update`, build 27379912), where Lua can't change it.
- **Rejected:** None recorded.
- **By:** Fungusfriend (the option); Claude (off by default, how it's drawn)

### Call Satiated and Well Fed the minor fullness moodles

- **Date:** 2026-12-25
- **Decision:** The code and docs call these two levels the minor fullness moodles, not the lower moodles. The option's label
  keeps the names the game shows.
- **Reason:** It's clearer.
- **Rejected:** Lower moodles.
- **By:** Fungusfriend (the name); Claude (the label unchanged)

### The minor fullness moodles wiggle and slide in

- **Date:** 2026-12-25
- **Decision:** The mod animates them itself: a wiggle between Satiated and Well Fed, and a slide-in when the moodle appears,
  with values matching the game's (`MoodlesUI`, build 27379912). The change of moodle at Stuffed stays a known limit.
- **Reason:** To match the game's moodles. Its animation is part of its Java display, which skips these two levels.
- **Rejected:** None recorded.
- **By:** Fungusfriend (suggested by Claude)

### The minor fullness moodle goes below Moodle Framework's

- **Date:** 2026-12-25
- **Decision:** When Moodle Framework is loaded, the mod counts the moodles it shows, from its own list, and draws below them.
  If the list can't be read, the moodle goes right below the game's, as without that mod.
- **Reason:** Both mods used the same slot, so the moodles and their hover text overlapped (`TESTING.md` case 30).
- **Rejected:** Leaving the overlap as a known limit, which avoids depending on that mod's internals.
- **By:** Claude (after Fungusfriend's test)
