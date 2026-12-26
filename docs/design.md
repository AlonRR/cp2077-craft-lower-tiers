# Design

Redscript only. Four hooks on `CraftingSystem` and three on the crafting screen; every one calls `wrappedMethod`.

| File (`mod/r6/scripts/CraftLowerTiers/`) | Holds |
|---|---|
| `Planner.reds` | The maths: what to make, the stock changes, the largest batch, the row text. No game access. |
| `Recipe.reds` | One recipe against the inventory: reads the stock, asks the planner, swaps the components. |
| `Crafting.reds` | `HasIngredients`, `GetMaxCraftingAmount`, `CraftItem`, `UpgradeItem`. |
| `Rows.reds` | The ingredient rows: `SetupData` and both panels' `SetupIngredients`. |

## Decisions

- **The rate is the game's (0.3.0; the user, 23 Dec 2026: "The mod should set it from what the game actually sets it to").**
  The game has a crafting recipe for every component above the lowest of its family. In the 2.51 data files, base game and
  Phantom Liberty alike, each costs exactly 5 of the tier below: 4 of 4 steps for item components, 2 of 2 for upgrade
  components, 3 of 3 for quickhack components. The mod asks `GetItemCraftingCost` for it, step by step, so a perk's discount
  and other mods' changes count. No recipe, or one that asks for something else: that tier is not made. The 10 used until
  0.2.1 was Auto Component Upgrade's number, wrongly called the game's in its own comment.
- **No rate setting (0.4.0; the user, D16 (b), 26 Dec 2026).** Until 0.3.0 an "Own rate" could override the game's. It priced
  only the parts the mod makes, so the same component had two prices: 3 when made for a craft, still 5 when crafted by hand.
  The game charges a craft by the same `GetItemCraftingCost` the mod asks, so a mod that changes a recipe there
  reaches this one too (tested, below); one that edits the recipe data should as well (read from the code).
- **Tier 3 upgrade components stay the lowest of their family**, though the game can craft them from Tier 2 item components:
  kinds are never mixed (the brief).
- **Planned over the whole recipe, from the top tier down.** What a tier is missing is added, times the rate, to what the
  tier below must supply. A lower tier that the recipe needs itself is therefore never given away, and nothing is made
  beyond what is missing.
- **All or nothing.** If any ingredient cannot be covered, the rows stay as the game draws them and nothing is converted.
- **Convert first, then let the game spend.** The mod swaps the components just before the game's own code removes the
  cost, so perks, experience and other mods' changes to the cost keep working.
- **A refund keeps the made components.** Two perks can refund the cost by chance, inside the game's code. The lower
  components are then still spent, and the player keeps the higher ones made from them: the same value at the rate used.
- **Ammo needs `GetMaxCraftingAmount`.** The game returns 0 there when any ingredient is short, which blocks the craft. It
  also returns 0 when the stock is exactly the cost; with the mod that case gives 1, so such a craft works.

## Checks

- `uv run pytest`: `tests/reds_subset.py` turns `Planner.reds` itself into Python and runs it, with Int32 overflow raising. It
  refuses any line outside a small subset. The planner is compared with an exhaustive search over single conversions.
- `scripts/sandbox_compile.ps1`: compiles in a sandbox VM with redscript 0.5.32, the version in use, against the game's
  unmodded script bundle.
- 22 Dec 2026: the crafting scripts of game 2.51 were decompiled and compared with 2.5's. No line differs in
  `craftingSystem.script`, `rpgManager.script` or the crafting screen's files.
- 24 Dec 2026, asked for by a player: 0.3.0 also compiles against the unmodded script bundle of game 2.5, with 0 errors and 0
  warnings, with and without Mod Settings. It has not been run on 2.5 here. The player,
  who had asked about 2.50, then wrote that it works (24 Dec 2026).
- `scripts/plan.py`: the counts a play test should end with, from the shipped planner.
- 22 Dec 2026, load test of 0.1.0 on game 2.51 with the full mod list, reported by the port session (its craft-010): all 5
  scripts compiled, with 0 errors and the same 4 warnings as without this mod. 20 of 20 menu steps worked, the crafting
  screen opened twice, and there was no crash report. Nothing was crafted and no covered row was looked at.
- 23 Dec 2026, first crafts with 0.1.0, reported by the port session (its craft-noacu-c and craft-acu-c): a quickhack craft
  and a weapon upgrade, each one part short, went through with exactly the counts of `scripts/plan.py`; a recipe that cannot
  be covered stayed red and blocked; Auto Component Upgrade changed nothing while the menu was open; the setting is listed.
  One fault: the note was drawn over the count and past the tile's edge. 0.1.1 moves it above the tile.
- 23 Dec 2026, 0.1.1, same source (its craft-011 and craft-011-acu): the same crafts pass again, and the note and the count
  are readable on both tabs. None of the 77 component recipes it looked at has more than one component tile.
  On UPGRADES the tile's top is about 100 px below the tab line and a line of the note is 24 px, so a chained note of four
  lines or more would reach the tabs (worked out from the picture, not seen). 0.1.2 puts it below the tile on that tab.
- 23 Dec 2026, 0.1.2, same source (its craft-012-chain): a craft and an upgrade that each chain through two lower tiers went
  through with exactly the counts of `scripts/plan.py`. The three-line note touches nothing on either tab. A recipe that
  cannot be covered is still blocked. None of the 77 recipes on that save costs more than one kind of component.
- 23 Dec 2026, 0.3.0, same source (its craft-030, setting at 0): `GetItemCraftingCost` gives 5 for 9 of 9 steps in the running
  game. A quickhack chain (tiers 2 to 5: 0,25,2,11, cost 12 of tier 5) ended at 0,10,0,0 and an upgrade (tiers 1 to 5:
  25,2,74,0,0, cost 75 of tier 3) at 10,0,0,0,0, both as planned. A recipe that cannot be covered stays blocked. No crash.
- 26 Dec 2026, 0.3.0 with the own rate at 3, same source (its craft-rate3), asked for by the user: is the cost shown the cost
  taken? Yes. A quickhack chain (tiers 2 to 5: 0,25,2,11, cost 12 of tier 5) ended at 0,22,0,0 and an upgrade (tiers 1 to 5:
  25,2,74,0,0, cost 75 of tier 3) at 22,0,0,0,0, as the tiles said; the game's 5 would leave 0,10,0,0 and 10,0,0,0,0.
  Crafting a tier 3 component itself still showed and took 5 of tier 2: the setting only prices missing parts, never a
  recipe's own cost. The rate set through Mod Settings' API reached the mod. Not seen: that value loading at the next start,
  and an upgrade with enough parts at this rate.
- 26 Dec 2026, 0.4.0, same source (its craft-040-a and craft-040-b): alone, the rate is 5 for 9 of 9 steps, and the craft and
  the upgrade of craft-030 ended at the same counts. Beside Crafting Components Upgrade Controller 1.1 (Nexus 27484), set to
  3 for tier 4 and 10 for tier 5 quickhack components, the rates read 5,3,10; a craft costing 12 of tier 5 with tiers 2 to 5
  at 0,30,2,11 showed 24, 10 and 12 and ended at 0,6,0,0 (0,15,0,0 at the game's 5). 0 compile errors, no warning in this
  mod. Not seen: an upgrade beside that mod.
- Not tested in the game: refunds, holding the real button, a recipe with several component tiles (none known).

## Traps

- redscript 0.5.32 refuses a call's result passed straight to a `script_ref` parameter or to `ArraySize` ("this use of a
  temporary value is not allowed"). Put it in a variable first. A later compile stage can hide further errors until these go.
- It also exits 0 on some errors, so the compile script counts the log's error lines and checks that an output was written.
- A script piped from PowerShell to `ssh ... 'bash -s'` ends in CRLF, which breaks its last line. End it with a comment.
- An ingredient "row" is a square tile, 216 layout units wide (144 px at 2560x1440), with the count at its bottom. A whole
  sentence does not fit inside. On CRAFTING the space above is free and the button is about 20 px below; on UPGRADES the
  space below is free and the tabs are above.

## The look (D6 (b) with a "+number", 23 Dec 2026)

Decided by the user: the game's own tiles joined by arrows, each tile the plan adds to showing its gain ("+5"). Built in 0.2.1:
lowest tier first in the row on CRAFTING, highest first in the column on UPGRADES, arrows always towards the tier being made.
Values read from the screen's own layout (`crafting` library, game 2.51), so the marks match it: a tile is 216 x 194 units, its
count is Raj Medium 38, the gaps are 20 (row) and 10 (column) and are widened to 48 and 36 for the arrows; the arrow between the
two upgrade cards is `icon_compare_lower` in `atlas_common.inkatlas`, turned -90 degrees, at twice its size, `MainColors.Green`.
When a plan needs more tiles than the screen has, only the recipe's own tiles show, in green.

Checked in game 2.51 on 23 Dec 2026 (0.2.1): both chained stocks show the arrows, gains and order above and spend as planned;
no mark touches an icon or a tile. A recipe that can't be covered, and one that needs no conversion, picked right after a
converted one, look as without the mod. Three tiles are about 8 px wider than the CRAFT button on each side at 2560 x 1440.

How it was reached:

The user wants it to look like part of the game. The screen spawns `m_maxIngredientCount` ingredient tiles and hides the ones a
recipe does not use, so a mod can fill the spare ones with `SetupData`; the game hides them again before each recipe. 0.2.0, on
the branch `look-tiles`, tries this: option (a) on the board, one tile per lower tier, reading "in stock / needed". Options (b)
the same with arrows and (c) one tile with the details on hover are drawings only.

Checked in game 2.51 on 23 Dec 2026 (0.2.0, the two chained stocks of the 0.1.2 check): CRAFTING puts the tiles in one centred
row above the button, UPGRADES in one column left of the weapon card, nothing overlaps, and the amounts spent were as planned.
A recipe that can't be covered, picked right after, showed its one red tile and no leftovers. CRAFTING has 5 tile slots and
UPGRADES 8, so a chain over all five tiers just fits; a tile past the last slot would not be shown. The hidden tiles keep the
last recipe's data, which no other crafting script reads.

## Not known until it runs in the game

- The hover text of a lower tier's tile, and four or five tiles in a row on CRAFTING, wider than the button (0.2.1).
- Whether a note through three or more tiers reads well; two tiers take three lines.
- Whether giving the made components shows a loot message: none was visible about 1 s after a craft, in one picture.

## The mod.io edition (1.0.0, 25 Dec 2026)

`modio/CraftLowerTiers/` is the same mod in the game's own `.script` syntax, for mod.io's cross-platform mods: only `.script`
files, no framework. The page text is `docs/modio-page.md`.

- **No setting:** the rate is always the game's own, as in the Nexus edition from 0.4.0.
- **Ported:** all 7 hooks, the planner, the tiles, "+number" and arrows. `RowNote` stays behind: no script calls it since 0.2.1.
- **Different on purpose:** the two added widgets are weak fields (the syntax refuses a strong one), so each gets its parent
  where it is made. In a wrapper the game's code is called by the method's own name, as there is no `wrappedMethod`.
- **Checked:** `tests/test_modio.py` compares the ported planner with the `.reds` one on 1,500 cases, 300 of them near the Int32
  limit. The edition compiles with REDmod's compiler (v1.2.2) against a base built from the game's shipped script sources; a
  copy with one unknown field fails.
- **In the game (2.51 on PC, 25 Dec 2026, commit b2bb037, reported by the port session):** it compiles against the retail base and
  loads, wrappers reach the game's own code, and crafts are paid for correctly. An upgrade was not: at 112 of tier 4 and 60 of
  75 of tier 5 it went through for the 60 alone, as the game removes what is there and does not check.
- **Why:** `this.GetGameInstance()` does not work in code a mod adds to `CraftingSystem`. The wrapper ran, but found no item, so no
  cost, and converted nothing. The game's sources declare a global function of the same name and never call the method through
  `this.`; that this is the reason is inferred. Reach the game through the owner, `owner.GetGame()`, as the crafts did.
- **How it was found:** branch `modio-diag` (08a37d3, never to be merged) paid the player one decimal digit per hook. With the call
  replaced, an upgrade at 60 of 75 tier 5 and 112 tier 4 ended at 0 and 37 as planned, and all three hooks tried were reached
  (25 Dec 2026, port session). Money given through the old call never arrived either, by `GiveMoney` or by `GiveItem`.
- **Not the fix:** converting at the screen's button and the request as well (c1863d0) kept the bad call and failed the same way.
  Both extra hooks are gone again. The Nexus edition was not affected: its upgrade ended at the planned counts (0.3.0, above).
- **1.0.0 in the game (f65ccc0, 2.51 on PC, 25 Dec 2026, port session's modio-ctl-15): five of five checks right.**
  - An upgrade through three tiers: 124, 166, 37 (tiers 2 to 4) for 75 of tier 4 ended at 4, 0, 0. One from its own parts: 87 to 12.
  - A craft short of 26 of 30: 233 and 4 ended at 103 and 0. Crafts from their own parts were right too.
  - Ammo, whose limit used the same bad call: at 631 rounds 4 crafts were offered though the parts allowed 120; then it was blocked.
  - Not seen: a perk's refund, and any platform other than PC.
