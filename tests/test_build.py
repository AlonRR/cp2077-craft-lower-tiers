import zipfile

import build_mod


def test_zip_holds_exactly_the_scripts_at_the_games_path(tmp_path):
    out = build_mod.build(tmp_path)
    names = sorted(zipfile.ZipFile(out).namelist())
    assert names == [f"r6/scripts/CraftLowerTiers/{n}.reds" for n in ("Crafting", "Planner", "Recipe", "Rows", "Settings")]
    assert build_mod.version() in out.name


def test_build_is_repeatable(tmp_path):
    a, b = build_mod.build(tmp_path / "a"), build_mod.build(tmp_path / "b")
    assert a.read_bytes() == b.read_bytes()
