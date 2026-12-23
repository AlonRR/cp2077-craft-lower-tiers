import zipfile

import build_mod


def test_zip_holds_exactly_the_scripts_and_the_licence_in_the_mods_folder(tmp_path):
    out = build_mod.build(tmp_path)
    names = sorted(zipfile.ZipFile(out).namelist())
    files = ["Crafting.reds", "LICENSE.txt", "Planner.reds", "Recipe.reds", "Rows.reds", "Settings.reds"]
    assert names == [f"r6/scripts/CraftLowerTiers/{n}" for n in files]
    licence = zipfile.ZipFile(out).read("r6/scripts/CraftLowerTiers/LICENSE.txt").decode("utf-8")
    assert licence == (build_mod.ROOT / "LICENSE").read_text(encoding="utf-8")
    assert build_mod.version() in out.name


def test_build_is_repeatable(tmp_path):
    a, b = build_mod.build(tmp_path / "a"), build_mod.build(tmp_path / "b")
    assert a.read_bytes() == b.read_bytes()
