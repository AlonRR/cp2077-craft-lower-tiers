# mod.io page draft

The text for the cross-platform edition's page on mod.io. Uploading and publishing are the user's decisions.

## Text to paste

### Title

Craft from Lower Tiers

### Summary

Short of a component tier? Craft and upgrade anyway: lower-tier components cover the gap, with the cost shown first.

### Description

Craft or upgrade when you are short of one component tier but have plenty of the tiers below. The missing components are made from the lower ones as you craft.

- **Same screen, same button.** An ingredient your lower tiers can cover turns green instead of red. The lower tiers it needs appear beside it, joined by arrows.
- **The cost is in the tiles.** Each tile shows what you have and what will be used, for example 112/75. A green number such as +15 is how many of that tier will be made.
- **The game's own rate.** A missing component costs what it costs to craft in the game: five of the tier below in the unmodded game.
- **Only what is missing.** Your own components of the right tier are used first.
- **Several tiers deep.** If Tier 4 is short too, Tier 3 can make the Tier 4 that makes the Tier 5.
- **No surprises.** Components the recipe needs itself are never used up to make another tier. If the gap can't be covered, nothing is converted and the button stays blocked.

This is the cross-platform edition. On PC there is also an edition on Nexus Mods. PC players should use only one of the two, never both.

Tested on PC only so far, not on consoles.

This is an unofficial fan-made mod. It is not made, approved or supported by CD PROJEKT RED.

The mod's code and this text were drafted with the help of an LLM agent.

### How to use

1. Open the crafting screen and pick a recipe, or an item to upgrade.
2. If a component is short but your lower tiers can cover it, its tile is green and the tiles beside it show what will be used.
3. Hold the craft or upgrade button as usual.

### Good to know

- Item, upgrade and quickhack components each convert only within their own kind, and only upwards.
- Cyberware upgrades at a ripperdoc are not covered.
- If a perk refunds a craft, the lower-tier components are still spent, and you keep the higher-tier ones made from them.
- The mod adds no items and stores no data of its own.
- MIT licence. The code is on GitHub: AlonRR/cp2077-craft-lower-tiers

### Changelog

**1.0.0**

- First release of the cross-platform edition.

## Notes

- The cover image must not be AI-generated (mod.io rules for this game, as the port session reported them on 25 Dec 2026). A screenshot from the game will do.
- It does what the Nexus edition does from 0.4.0 on: that one lost its rate setting (D16 (b), 26 Dec 2026). The page on mod.io
  still says "where you can set your own rate"; change that when 0.4.0 is released. All 7 hooks are ported.
- Don't claim a platform was tested before it was. So far it has been played on PC only.
- The refund line comes from reading the game's code; no refund has been seen in a test yet.
- The upload zip must have `info.json` at its top level, not inside a folder named after the mod. With the extra folder mod.io
  refused the first 1.0.0 upload (25 Dec 2026): REDmod compiled nothing and gave no error. `validate-mod-scripts` doesn't
  catch it; REDmod's cloud validation does.
- The title has no "(Unofficial)" (the user, 25 Dec 2026). The notice in the description stays.
