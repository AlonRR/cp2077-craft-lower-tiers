# Craft from Lower Tiers

A Cyberpunk 2077 mod, in development. When a craft or gear upgrade is short of a component tier, it covers the gap with
components of lower tiers and shows what will be used, instead of blocking the craft with a red row.

Nothing is released yet, and it has not been run in the game. The goal is in [docs/brief.md](docs/brief.md), how it works in
[docs/design.md](docs/design.md).

- Ten components of one tier make one of the next (adjustable with Mod Settings, which is optional).
- Item, upgrade and quickhack components each convert only within their own kind, and only upwards.
- Covers crafting and gear upgrades at the crafting screen, not cyberware at a ripperdoc.
- Requires redscript.

Tests: `uv run pytest`. Build: `uv run scripts/build_mod.py` writes the zip to `out/`.

_Parts of this repository were drafted with the help of an LLM agent; reviewed and verified locally._
