# Design

Redscript only. Four hooks on `CraftingSystem` and three on the crafting screen; every one calls `wrappedMethod`.

| File (`mod/r6/scripts/CraftLowerTiers/`) | Holds |
|---|---|
| `Planner.reds` | The maths: what to make, the stock changes, the largest batch, the row text. No game access. |
| `Recipe.reds` | One recipe against the inventory: reads the stock, asks the planner, swaps the components. |
| `Crafting.reds` | `HasIngredients`, `GetMaxCraftingAmount`, `CraftItem`, `UpgradeItem`. |
| `Rows.reds` | The ingredient rows: `SetupData` and both panels' `SetupIngredients`. |
| `Settings.reds` | The rate, 1 to 50, default 10. Mod Settings is optional: without it the rate is 10. |

## Decisions

- **Planned over the whole recipe, from the top tier down.** What a tier is missing is added, times the rate, to what the
  tier below must supply. A lower tier that the recipe needs itself is therefore never given away, and nothing is made
  beyond what is missing.
- **All or nothing.** If any ingredient cannot be covered, the rows stay as the game draws them and nothing is converted.
- **Convert first, then let the game spend.** The mod swaps the components just before the game's own code removes the
  cost, so perks, experience and other mods' changes to the cost keep working.
- **A refund keeps the made components.** Two perks can refund the cost by chance, inside the game's code. The lower
  components are then still spent, and the player keeps the higher ones made from them: the same value at the set rate.
- **Ammo needs `GetMaxCraftingAmount`.** The game returns 0 there when any ingredient is short, which blocks the craft. It
  also returns 0 when the stock is exactly the cost; with the mod that case gives 1, so such a craft works.

## Checks

- `uv run pytest`: `tests/reds_subset.py` turns `Planner.reds` itself into Python and runs it, with Int32 overflow raising. It
  refuses any line outside a small subset. The planner is compared with an exhaustive search over single conversions.
- `scripts/sandbox_compile.ps1`: compiles in a sandbox VM with redscript 0.5.32, the version in use, against the game's
  unmodded script bundle, with and without Mod Settings.
- 22 Dec 2026: the crafting scripts of game 2.51 were decompiled and compared with 2.5's. No line differs in
  `craftingSystem.script`, `rpgManager.script` or the crafting screen's files.
- `scripts/plan.py`: the counts a play test should end with, from the shipped planner.
- 22 Dec 2026, load test of 0.1.0 on game 2.51 with the full mod list, reported by the port session (its craft-010): all 5
  scripts compiled, with 0 errors and the same 4 warnings as without this mod. 20 of 20 menu steps worked, the crafting
  screen opened twice, and there was no crash report. Nothing was crafted and no covered row was looked at.

## Traps

- redscript 0.5.32 refuses a call's result passed straight to a `script_ref` parameter or to `ArraySize` ("this use of a
  temporary value is not allowed"). Put it in a variable first. A later compile stage can hide further errors until these go.
- It also exits 0 on some errors, so the compile script counts the log's error lines and checks that an output was written.
- A script piped from PowerShell to `ssh ... 'bash -s'` ends in CRLF, which breaks its last line. End it with a comment.

## Not known until it runs in the game

- Where the yellow line lands in the row: the row's layout file was not read.
- Whether giving the made components shows a loot message in the menu.
- How it behaves next to Auto Component Upgrade, which converts at its own stock limits.
