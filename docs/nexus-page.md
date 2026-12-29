# Nexus page draft

The text for the mod's Nexus Mods page. Publishing was approved on 23 Dec 2026 (A9); a later upload is the user's decision, under its own ID.

## Fields

- **Name:** Craft from Lower Tiers
- **Version:** 0.4.0
- **Category:** Gameplay
- **Game version:** 2.50 and 2.51
- **Requirements:** redscript, set file to file since 27 Dec 2026. The list belongs to one file version, so every new upload starts
  with an empty list: set it again after each upload. File requirements have no "optional" mark; an optional mod goes in the
  description.
- **Permissions:** MIT (D1 (a), 23 Dec 2026): changes, reuse, modpacks and collections allowed, with the notice kept.
- **Source:** the GitHub repository `AlonRR/cp2077-craft-lower-tiers`, public (A8, 23 Dec 2026).
- **AI disclosure (Nexus asks for it):** "The code and this page's text were drafted with an LLM agent. The mod contains no
  generated art, voices or music."

## Summary (the one-line field)

Short of a component tier? Craft and upgrade anyway: lower-tier components cover the gap, with the cost shown before you confirm.

## Description (BBCode, ready to paste)

```bbcode
[b]Craft from Lower Tiers[/b] lets you craft or upgrade when you are short of one component tier but have plenty of the tiers below. The missing components are made from the lower ones as you craft.

[size=4][b]What it does[/b][/size]
[list]
[*][b]Same screen, same button.[/b] An ingredient your lower tiers can cover turns green instead of red. The lower tiers it needs appear beside it as the game's own component tiles, joined by arrows. Hold the craft or upgrade button as usual.
[*][b]The cost is in the tiles.[/b] Each tile shows what you have and what will be used, for example 112/75. A green number such as +15 is how many of that tier will be made.
[*][b]Only what is missing.[/b] Your own components of the right tier are used first, and only the shortfall is made.
[*][b]Several tiers deep.[/b] If Tier 4 is short too, Tier 3 can make the Tier 4 that makes the Tier 5.
[*][b]No surprises.[/b] Components the recipe needs itself are never used up to make another tier. If the gap can't be covered, nothing is converted and the button stays blocked, as in the unmodded game.
[*][b]Kinds stay apart.[/b] Item, upgrade and quickhack components each convert only within their own kind, and only upwards.
[/list]

[size=4][b]The rate[/b][/size]
A missing component costs what it costs to craft in the game: five of the tier below in the unmodded game. The mod reads this from the game, so perks and mods that change that recipe count too.

[size=4][b]What it doesn't do[/b][/size]
[list]
[*]Cyberware upgrades at a ripperdoc are not covered.
[*]It never breaks higher tiers down into lower ones.
[/list]

[size=4][b]Requirements[/b][/size]
[list]
[*]redscript
[/list]

[size=4][b]Install and uninstall[/b][/size]
Use a mod manager, or extract the zip into the game folder. To uninstall, remove it with the mod manager or delete [i]r6/scripts/CraftLowerTiers[/i]. The mod adds no items and stores no data of its own.

[size=4][b]Compatibility[/b][/size]
[list]
[*]Compatible with game versions 2.50 and 2.51.
[*][b]Auto Component Upgrade[/b] can be used alongside. In testing it changed nothing while the crafting screen was open.
[*]Mods that change what components cost to craft work alongside: this mod follows their costs. Tested with [b]Crafting Components Upgrade Controller[/b].
[*]If a perk refunds a craft, the lower-tier components are still spent, and you keep the higher-tier ones made from them.
[/list]

[size=4][b]If something goes wrong[/b][/size]
Post the item you were crafting, your component counts before and after, your game version and the end of [i]r6/logs/redscript_rCURRENT.log[/i].

[size=4][b]Source[/b][/size]
MIT licence. The code is on GitHub: [url=https://github.com/AlonRR/cp2077-craft-lower-tiers]AlonRR/cp2077-craft-lower-tiers[/url]
```

## Changelog (0.4.0)

- Removed the "Own rate" setting. A missing component always costs what the game's own recipe costs.
- Mod Settings is no longer used.
- Updating by hand? Delete the old r6/scripts/CraftLowerTiers folder first.

## Images wanted

From 0.3.0 in the game, cropped to the crafting screen: the tiles up close (the main image); a covered craft; a covered upgrade.

## Published

- **0.4.0 has been live since 26 Dec 2026, 15:39** (A17): the text above, its changelog, and redscript as the only
  requirement. The zip (SHA-256 `c86112ee...`, built from tag `v0.4.0`) is the main file; 0.3.0 stays under old files.
  Nexus guessed version 0.3.1 for the file, and its editor ends each list line with `[/*]`.

- **25 Dec 2026 (A13):** the compatibility line now says 2.50 and 2.51.
- **0.3.0 has been live since 23 Dec 2026, 21:30** (A9), after a clean virus scan and with the GitHub repository public (A8).
  Mod Rewards is not opted in.
- **Draft made 23 Dec 2026 (A3):** Nexus mod 42002, unpublished: https://www.nexusmods.com/cyberpunk2077/mods/42002. Saved:
  the text above, version 0.3.0, three pictures (three older ones, at the old rate, are hidden from the gallery), tags Gameplay and Quality of Life, "AI-Generated" for content and media with a note, redscript
  and Mod Settings (noted as optional) as mod-level requirements, and MIT as a custom licence. The 0.3.0 zip
  (SHA-256 `f365d9f4...`, built from tag `v0.3.0`) is its main file since 23 Dec 2026, so Nexus now allows publishing. When
  adding a file, set its version by hand: Nexus guesses "1" and copies that to the mod's version.
- MIT asks for its notice to travel with copies: the zip carries it as `LICENSE.txt` in the mod's folder (23 Dec 2026).
- The user's own try is done (T5, 23 Dec 2026, on 0.3.0). The look workshop is done (D6 (b), 23 Dec 2026).
- The refund line above comes from reading the game's code; no refund has been seen in a test yet.
- For the next release: set the version here and in `pyproject.toml`, and build from the tagged commit. GitHub description: "Cyberpunk 2077 2.51 mod: craft and upgrade using lower-tier components when a tier runs short".
