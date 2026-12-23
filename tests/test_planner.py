import itertools
import random
from pathlib import Path

import pytest

from reds_subset import load, translate

SOURCE = Path(__file__).parents[1] / "mod/r6/scripts/CraftLowerTiers/Planner.reds"


@pytest.fixture(scope="module")
def planner():
    return load(SOURCE)


def craft(planner, have, need, rate=10, refunded=False):
    """What the mod does at the craft: apply the changes, then the game removes the recipe's cost (unless refunded)."""
    made = planner.Made(have, need, rate)
    if not made:
        return None
    after = [h + c for h, c in zip(have, planner.Changes(made, rate))]
    assert all(a >= n for a, n in zip(after, need)), "the game's removal must be covered"
    return after if refunded else [a - n for a, n in zip(after, need)]


def possible_by_search(have, need, rate):
    """Independent check: try every order of single conversions."""
    seen, todo = set(), [tuple(have)]
    while todo:
        s = todo.pop()
        if s in seen:
            continue
        seen.add(s)
        if all(h >= n for h, n in zip(s, need)):
            return True
        for i in range(len(s) - 1):
            if s[i] >= rate:
                t = list(s)
                t[i] -= rate
                t[i + 1] += 1
                todo.append(tuple(t))
    return False


def test_nothing_short_changes_nothing(planner):
    assert planner.Made([5, 5, 5], [5, 0, 1], 10) == [0, 0, 0]
    assert craft(planner, [5, 5, 5], [5, 0, 1]) == [0, 5, 4]


def test_one_short_tier(planner):
    assert planner.Made([0, 0, 40, 2, 0], [0, 0, 0, 5, 0], 10) == [0, 0, 0, 3, 0]
    assert craft(planner, [0, 0, 40, 2, 0], [0, 0, 0, 5, 0]) == [0, 0, 10, 0, 0]


def test_chain_through_two_tiers(planner):
    # 1 of tier 4 from tier 2 alone: 100 tier 2 -> 10 tier 3 -> 1 tier 4
    assert craft(planner, [7, 130, 0, 0, 0], [0, 0, 0, 1, 0]) == [7, 30, 0, 0, 0]


def test_recipe_needing_two_tiers_keeps_what_it_needs_itself(planner):
    # The mockup's case: tier 3 is needed by the recipe and by tier 4, so 2 more tier 3 come from tier 2.
    have, need = [0, 90, 40, 2, 0], [0, 0, 12, 5, 0]
    assert planner.Made(have, need, 10) == [0, 0, 2, 3, 0]
    assert craft(planner, have, need) == [0, 70, 0, 0, 0]


def test_not_enough_when_the_recipe_needs_the_lower_tier_itself(planner):
    # 10 tier 3 could make the missing tier 4, but the recipe needs all 10.
    assert planner.Made([0, 0, 10, 0], [0, 0, 10, 1], 10) == []


def test_not_enough_anywhere(planner):
    assert planner.Made([9, 9, 9, 0], [0, 0, 0, 1], 10) == []
    assert planner.Made([4, 100, 100], [5, 0, 0], 10) == []  # never converts downwards


def test_batch(planner):
    have, need = [0, 0, 100, 2, 0], [0, 0, 5, 1, 0]
    # n=8: tier 4 needs 8, has 2, 6 made from 60 tier 3; tier 3 needs 40 + 60 = 100. n=9 is short.
    assert planner.MaxBatch(have, need, 10, 1000) == 8
    eight = [planner.Scale(n, 8) for n in need]
    assert craft(planner, have, eight) == [0, 0, 0, 0, 0]
    assert planner.Made(have, [planner.Scale(n, 9) for n in need], 10) == []


def test_batch_limits(planner):
    assert planner.MaxBatch([50], [0], 10, 77) == 77
    assert planner.MaxBatch([50], [1], 10, 7) == 7
    assert planner.MaxBatch([4], [5], 10, 7) == 0
    assert planner.MaxBatch([5], [5], 10, 7) == 1


def test_refund_keeps_the_converted_components(planner):
    assert craft(planner, [0, 0, 40, 2, 0], [0, 0, 0, 5, 0], refunded=True) == [0, 0, 10, 5, 0]


@pytest.mark.parametrize("rate", [1, 2, 3])
def test_against_exhaustive_search(planner, rate):
    rng, seen = random.Random(1), {True: 0, False: 0}
    for _ in range(700):
        have = [rng.randint(0, 9), rng.randint(0, 5), rng.randint(0, 3), rng.randint(0, 2)]
        need = [rng.randint(0, 4), rng.randint(0, 3), rng.randint(0, 3), rng.randint(0, 2)]
        after = craft(planner, have, need, rate)
        expected = possible_by_search(have, need, rate)
        assert (after is not None) == expected, (have, need, rate)
        seen[expected] += 1
        if after is not None:
            weight = [rate**i for i in range(4)]
            assert min(after) >= 0
            assert sum(w * (h - n - a) for w, h, n, a in zip(weight, have, need, after)) == 0
    assert min(seen.values()) > 50, seen


def test_no_waste(planner):
    # A tier that is not short is never topped up, and a conversion only makes what is missing.
    for have in itertools.product(range(0, 25, 6), repeat=3):
        need = [2, 3, 2]
        made = planner.Made(have, need, 3)
        if made:
            for i in range(3):
                want = need[i] + (made[i + 1] * 3 if i < 2 else 0)
                assert made[i] == max(0, want - have[i])


def test_max_batch_is_the_largest_possible(planner):
    rng = random.Random(2)
    for _ in range(300):
        have = [rng.randint(0, 60) for _ in range(4)]
        need = [rng.randint(0, 3) for _ in range(4)]
        if not any(need):
            continue
        n = planner.MaxBatch(have, need, 3, 10_000)
        assert planner.Made(have, [x * n for x in need], 3)
        assert planner.Made(have, [x * (n + 1) for x in need], 3) == []


def test_huge_numbers_do_not_overflow(planner):
    big = 2**31 - 1
    assert planner.Made([big] * 5, [0, 0, 0, 0, 1_000_000_000], 50) == [0] * 5
    assert planner.Made([big, 0, 0, 0, 0], [0, 0, 0, 0, 1_000_000], 50) == []
    assert planner.Made([big] * 5, [big] * 5, 50) == []
    assert planner.MaxBatch([big] * 5, [1, 1, 1, 1, 1], 50, 10_000_000) == 10_000_000
    assert planner.Made([big], [planner.Scale(1000, big)], 10) == []


@pytest.mark.parametrize("stock,first,row,text", [
    (([0, 0, 40, 2, 0], [0, 0, 0, 5, 0]), 1, 3, "3 made from 30 Tier 3"),
    (([0, 90, 40, 2, 0], [0, 0, 12, 5, 0]), 1, 3, "3 made from 30 Tier 3"),
    (([0, 90, 40, 2, 0], [0, 0, 12, 5, 0]), 1, 2, "30 more go to Tier 4\n2 made from 20 Tier 2"),
    # Tier 3 has no row of its own here, so the row that uses it says where it came from.
    (([0, 90, 28, 2, 0], [0, 0, 0, 5, 0]), 1, 3, "3 made from 30 Tier 3 (2 of them from 20 Tier 2)"),
    (([0, 0, 40, 5, 0], [0, 0, 0, 5, 0]), 1, 3, ""),
    (([30, 0, 0], [0, 3, 0]), 3, 1, "3 made from 30 Tier 3"),
])
def test_row_note(planner, stock, first, row, text):
    have, need = stock
    assert planner.RowNote(planner.Made(have, need, 10), need, 10, first, row) == text


@pytest.mark.parametrize("line", ["for x in y {", "let x: Float;", "Foo(x);", "if a { let b: Int32 = 1; }"])
def test_the_converter_refuses_what_it_cannot_run(line):
    with pytest.raises(SyntaxError):
        translate("public abstract class X {\n" + line + "\n}")


@pytest.mark.parametrize("have,need,asked", [
    # A chain: 1 tier 5 is made from 10 tier 4, and the 5 missing tier 4 from 50 tier 3.
    ([0, 60, 5, 11], [0, 0, 0, 12], [0, 50, 10, 12]),
    # The recipe's own tier 3 also supplies tier 4: 12 for the recipe and 30 for the conversion.
    ([0, 90, 40, 2, 0], [0, 0, 12, 5, 0], [0, 20, 42, 5, 0]),
    ([0, 0, 0, 5], [0, 0, 0, 5], [0, 0, 0, 5]),
])
def test_asked_counts_what_each_tier_must_supply(planner, have, need, asked):
    assert planner.Asked(planner.Made(have, need, 10), need, 10) == asked


@pytest.mark.parametrize("asked,rising,tiers", [
    ([0, 50, 10, 12], True, [1, 2, 3]),
    ([0, 50, 10, 12], False, [3, 2, 1]),
    ([0, 20, 0, 5, 0], True, [1, 3]),   # a tier nothing asks for has no tile
    ([0, 0, 0], True, []),
])
def test_shown_lists_the_tiers_with_a_tile_in_screen_order(planner, asked, rising, tiers):
    assert planner.Shown(asked, rising) == tiers


@pytest.mark.parametrize("made,anything", [([0, 0, 5, 1], True), ([0, 1, 0], True), ([0, 0, 0], False), ([], False)])
def test_makes_anything_tells_a_plan_from_a_plain_craft(planner, made, anything):
    assert planner.MakesAnything(made) == anything
