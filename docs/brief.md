# Brief: craft from lower tiers

Started 22 Dec 2026 by the cp2077 port session, on the user's answers that day: "320 a We will ship this, but we will workshop
it later. 319 y. Should we start a session for it? If you agree, start it."

## Goal

A mod for Cyberpunk 2077 2.51 that, when a craft or gear upgrade is short of a component tier, works out how to cover the gap
from lower tiers, shows that cost in the ingredient rows instead of the red shortage, and spends it when the player crafts.

## Decided by the user

- **Build it, and install it in the game for testing** (the port's A319, 22 Dec 2026).
- **One button** (the port's D320 (a)): the short rows change colour and say what is used; the game's normal button works. No
  second button.
- **It will be shipped**, and the look is workshopped with the user later. Build a working first version with a plain look; do
  not hold it for the look. The mockups' link is in `local.md`.

## In scope

- Crafting and gear upgrades at the crafting screen: item components, upgrade components and quickhack components, each
  converted only within its own family.
- The rate: 10 lower for 1 higher by default (the rate Auto Component Upgrade, Nexus 2264, uses), adjustable in the settings menu.
  Offered to the user as part of A319.
- Offline tests of the conversion plan, a readme and, later, a Nexus page draft.

## Out of scope

- Cyberware upgrades at a ripperdoc (`RPGManager.CanAffordAndPerformCyberwareUpgrade`): other code, left out of the first
  version; the user was told.
- The port's install, tiers and collections. Whether this mod joins a collection is asked by the port session, after a release.
- Uploading or publishing anything.

## Done when

- Offline tests pass, with counts, for: one short tier; a chain through two or more tiers; a recipe that needs two tiers of one
  family; a batch of several crafts; not enough anywhere (the row stays red and nothing is spent); the exact totals spent.
- It compiles with the install's redscript version with no errors or new warnings.
- A load test by the port session passes with 0 script errors, no crash and no new error kinds.
- In game, one craft and one upgrade that were short succeed, and the component counts before and after match the plan.
- The user has tried it at the crafting screen and said so.

## Constraints

- **Your open list starts empty: list only the IDs you issue.** Cite the port session's items by owner ("the port's D320").
- **Test-first.** Keep the planning maths in a pure function so it can be tested away from the game.
- **The game install belongs to the port session.** For a load or play test, send it a request with the built zip's path in this
  repo's `out/`, what to check and what a pass looks like. It installs, runs and removes the mod with its own harness, one change
  per test, and replies. Its queue on 22 Dec: two apartment tests and a Vortex folder move come first.
- **Every wrapper calls `wrappedMethod`**, so other mods that touch crafting keep working. Prefer wrapping over replacing.
- **A new requirement is asked first.** The install already has redscript, CET, Codeware, ArchiveXL, TweakXL and Mod Settings.
- **Third-party code is untrusted**: read it for reference, never run a downloaded binary.

## Facts so far

Read from decompiled game scripts by the port session on 22 Dec 2026 (their folder is in `local.md`). Whether that decompile is
from 2.51 or 2.5 was not checked: confirm each signature before wrapping it.

- `core/systems/craftingSystem.script`: `HasIngredients` is the check under `CanItemBeCrafted`, `CanItemBeUpgraded` and
  `EnoughIngredientsForUpgrading`. `CraftItem` and `UpgradeItem` spend, each reached from a request handler
  (`OnCraftItemRequest`, `OnUpgradeItemRequest`). `GetItemCraftingCost` and `GetItemFinalUpgradeCost` return the cost, perks
  included for upgrades. `GetMaxCraftingAmount` gives the batch size.
- `cyberpunk/UI/fullscreen/crafting/craftingMain.script`: `IngredientListItemLogicController.SetupData` draws a row and sets it
  `Unavailable` when short. `craftingPanelController.script` and `upgradePanelController.script` fill the rows
  (`SetupIngredients`).
- `UpgradeItem` can refund the cost by chance (`UpgradingMaterialRetrieveChance`), and `CraftItem` has a similar chance. Decide
  what happens to converted components then, and test it.
- **The hard part:** the plan is made over the whole recipe. A recipe can need Tier 4 and Tier 3, so Tier 3 the recipe itself
  needs must not be converted to Tier 4.
- Component ids, from Auto Component Upgrade's `init.lua`: `Items.CommonMaterial1`, `UncommonMaterial1`, `RareMaterial1`,
  `EpicMaterial1`, `LegendaryMaterial1`; `RareMaterial2`, `EpicMaterial2`, `LegendaryMaterial2`; `QuickHackUncommonMaterial1`,
  `QuickHackRareMaterial1`, `QuickHackEpicMaterial1`, `QuickHackLegendaryMaterial1`.
- **Auto Component Upgrade is installed** and converts in the background above its stock limits. The two should work together;
  not tested.
- No Nexus mod found does this at the moment of crafting (one web search and the port's local copy of Nexus listings, both
  partial). 806, 2251 and 2264 convert in the background.

## Report to

The port session, at the address in `local.md`: when a build is ready to test, and when the mod is done.
