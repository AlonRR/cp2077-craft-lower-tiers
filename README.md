# Craft from Lower Tiers

A mod for Cyberpunk 2077 (PC, game versions 2.50 and 2.51). Short of a component tier for a craft or an upgrade? If your lower-tier
components can make up the difference, the craft goes ahead and uses them.

- **Same screen, same button.** An ingredient your lower tiers can cover turns green instead of red. The lower tiers it
  needs appear beside it as the game's own component tiles, joined by arrows. Hold the craft or upgrade button as usual.
- **The cost is in the tiles.** Each tile shows what you have and what will be used, for example 112/75. A green
  number such as +15 is how many of that tier will be made.
- **Only what is missing.** It uses your own components of the right tier first and makes exactly the shortfall.
- **Several tiers deep.** If Tier 4 is short too, Tier 3 can make the Tier 4 that makes the Tier 5.
- **The whole recipe is planned first.** Components the recipe needs itself are never used up to make another tier. If
  anything cannot be covered, nothing is converted and the button stays blocked, as in the unmodded game.
- **Kinds stay apart.** Item, upgrade and quickhack components each convert only within their own kind, and only upwards.

It covers crafting and gear upgrades at the crafting screen, not cyberware upgrades at a ripperdoc.

**Status:** 0.3.0, tested on game version 2.51. Download: [Nexus Mods](https://www.nexusmods.com/cyberpunk2077/mods/42002).

## Requirements

- [redscript](https://github.com/jac3km4/redscript) (built and tested with 0.5.32)
- Optional: [Mod Settings](https://github.com/jackhumbert/mod_settings), to choose your own rate in the game's menu

## Install

Install the zip with a mod manager, or extract it into the game folder (the one holding `bin` and `r6`). It adds one folder,
`r6/scripts/CraftLowerTiers/`.

**Uninstall:** remove it with the mod manager, or delete that folder. The mod adds no items and stores no data of its own.

## Setting

| Setting (with Mod Settings) | Default | Range |
|---|---|---|
| Own rate (0 = the game's rate) | 0 | 0 to 50 |

**The rate is the game's own:** a missing component costs what it costs to craft in the game, 5 of the tier below in the
unmodded game. It is read from the game each time, so perks and mods that change that recipe count too. The setting is only
for choosing a different number; without Mod Settings the game's rate always applies.

## Good to know

- **Perks that refund a craft:** the lower-tier components are still spent, and you keep the higher-tier ones made from them.
- **Auto Component Upgrade** can be used alongside: tested together, it changed nothing while the crafting screen was open.
- **Other crafting mods:** every hook calls the game's own code, so mods that change recipe costs should keep working.
- **Language:** the setting's text is in English only.

## Development

- **Tests:** `uv run pytest`. They run the shipped planner, `Planner.reds`, translated to Python, and compare it with an
  exhaustive search.
- **The zip:** `uv run scripts/build_mod.py` writes it to `out/`.
- **Compile check:** `scripts/sandbox_compile.ps1`, in a Linux VM with redscript, against your own copy of the game's script
  bundle. No game files are in this repository.
- **Expected counts for a play test:** `uv run python scripts/plan.py --help`.
- **How it works, and what was checked:** [docs/design.md](docs/design.md).

## Licence

MIT, see [LICENSE](LICENSE).

_Parts of this repository were drafted with the help of an LLM agent; reviewed and verified locally._
