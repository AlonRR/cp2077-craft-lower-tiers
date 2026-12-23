"""Print what the mod should do for one recipe, by running the shipped planner. For checking a play test's counts.

    uv run python scripts/plan.py --kind item --have 0,90,40,2,0 --need 0,0,12,5,0 [--amount 1] [--rate 5]

Counts are lowest tier first: item tiers 1 to 5, upgrade tiers 3 to 5, quickhack tiers 2 to 5. --need is the cost of one
craft as the crafting screen shows it.
"""
import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tests"))
from reds_subset import load  # noqa: E402

FIRST_TIER = {"item": 1, "upgrade": 3, "quickhack": 2}
TIERS = {"item": 5, "upgrade": 3, "quickhack": 4}


def counts(text):
    return [int(x) for x in text.split(",")]


def show(values):
    return ",".join(str(int(v)) for v in values)


def main(argv=None):
    p = argparse.ArgumentParser(description="Expected counts for one recipe")
    p.add_argument("--kind", choices=FIRST_TIER, required=True)
    p.add_argument("--have", type=counts, required=True)
    p.add_argument("--need", type=counts, required=True)
    p.add_argument("--amount", type=int, default=1)
    p.add_argument("--rate", type=int, default=5, help="how many make 1 of the next tier (the game's own recipes: 5)")
    a = p.parse_args(argv)
    if not len(a.have) == len(a.need) == TIERS[a.kind]:
        p.error(f"{a.kind} components have {TIERS[a.kind]} tiers")
    planner = load(ROOT / "mod/r6/scripts/CraftLowerTiers/Planner.reds")
    rates = [0] + [a.rate] * (len(a.have) - 1)
    need = [n * a.amount for n in a.need]
    made = planner.Made(a.have, need, rates)
    if not made:
        print("NOT COVERED: the row stays red, the button stays blocked, no count changes")
        return
    refunded = [h + c for h, c in zip(a.have, planner.Changes(made, rates))]
    print(f"after a normal craft:    {show(r - n for r, n in zip(refunded, need))}")
    print(f"after a refunded craft:  {show(refunded)}")
    for row in (i for i, n in enumerate(need) if n):
        note = planner.RowNote(made, need, rates, FIRST_TIER[a.kind], row)
        print(f"Tier {FIRST_TIER[a.kind] + row} row: {note.replace(chr(10), '; ') or 'as the game draws it'}")


if __name__ == "__main__":
    main()
