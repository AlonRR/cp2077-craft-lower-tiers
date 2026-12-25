"""The mod.io edition (modio/CraftLowerTiers): the same mod in the game's own .script syntax, with no framework.

The game's compiler is not run here. These checks keep out what it refuses, and tie the edition to the Nexus one.
"""
import json
import random
import re

import pytest

import build_mod
import reds_subset
import script_subset

EDITION = build_mod.ROOT / "modio/CraftLowerTiers"
SCRIPTS = EDITION / "r6/scripts/CraftLowerTiers"
NEXUS = build_mod.ROOT / "mod/r6/scripts/CraftLowerTiers"
PAGE = build_mod.ROOT / "docs/modio-page.md"


def code_of(folder, pattern):
    files = sorted(folder.glob(pattern))
    assert files, f"no {pattern} in {folder}: a check on nothing proves nothing"
    return re.sub(r"//[^\n]*", "", "\n".join(f.read_text(encoding="utf-8") for f in files))


@pytest.fixture(scope="module")
def code():
    return code_of(SCRIPTS, "*.script")


@pytest.fixture(scope="module")
def nexus():
    return code_of(NEXUS, "*.reds")


# --- What ships -------------------------------------------------------------------------------------------------------

def test_only_info_json_and_script_files_ship():
    files = sorted(f.relative_to(EDITION).as_posix() for f in EDITION.rglob("*") if f.is_file())
    assert files == ["info.json"] + [f"r6/scripts/CraftLowerTiers/{n}.script" for n in ("Crafting", "Planner", "Recipe", "Rows")]


def test_info_json_is_the_first_release():
    info = json.loads((EDITION / "info.json").read_text(encoding="utf-8"))
    assert sorted(info) == ["description", "name", "version"]
    assert info["name"] == "CraftLowerTiers" and info["version"] == "1.0.0" and info["description"]


# --- What the game's compiler refuses ---------------------------------------------------------------------------------

FRAMEWORKS = r"\b(ModSettings\w*|Codeware|TweakXL|ArchiveXL|RED4ext|RedFileSystem|RedData|Reflection|ScriptableSystem|runtimeProperty|ModuleExists|native)\b"

REDSCRIPT_ONLY = {
    "func": r"\bfunc\b",
    "arrow": r"->",
    "handle": r"\bw?ref<|\bscript_ref\b|\bDeref\(",
    "wrapped": r"\bwrappedMethod\b",
    "module": r"^\s*(module|import)\b",
    "helper": r"\b(IsDefined|Equals|NotEquals|Cast|Array\w+)\s*[(<]",
    "literal": r"\b[nrts]\"",
    "cast": r"\bas\s+[A-Za-z]",
    "new": r"\bnew\s+\w+\s*\(",
    "loop": r"\bfor\s+\w+\s+in\b",
    "brace": r"\S[ \t]*\{[ \t]*$",
    "let": r"(?<!\)\n)^[ \t]*let\b|\blet\b[^;]*=|^[ \t]*\w+[ \t]+let\b",
}


def refused(text):
    # A parameter may be `const x : ref< T >`, as in the game's own signatures; no other ref is accepted.
    text = re.sub(r"\bconst \w+ : ref< ", "const x : ", text)
    text_hits = [name for name, pattern in REDSCRIPT_ONLY.items() if re.search(pattern, text, re.M)]
    return text_hits + (["ref"] if re.search(r"\bref<", text) and "handle" not in text_hits else [])


@pytest.mark.parametrize("snippet", [
    "public static func A() {", "public function A() -> Int32", "var x : ref< CLTTile >;", "return wrappedMethod( x );",
    "module CraftLowerTiers", "import ModSettingsModule.*", "if( IsDefined( x ) )", "ArrayPush( a, b );", "x = n\"Ammo\";",
    "x = s\"a\";", "x = y as inkText;", "x = new Vector2( 1.0, 2.0 );", "for family in this.m_families", "if( x ) {",
    "let x : Int32;", "@addField( A )\nprivate let x : Int32;", "@addField( A )\nlet x : Int32 = 1;",
])
def test_the_syntax_check_catches_each_redscript_form(snippet):
    assert refused(snippet)


def test_the_edition_is_in_the_games_own_syntax(code):
    assert refused(code) == []


def test_the_edition_needs_no_framework_and_has_no_setting(code):
    assert re.findall(FRAMEWORKS, code) == []
    assert "CLTSettings" not in code and "fixedRate" not in code


def test_every_added_field_is_a_plain_let(code):
    fields = re.findall(r"^@addField\( \w+ \)\n(.*)$", code, re.M)
    assert len(fields) == 2 and all(re.fullmatch(r"let \w+ : [^;=]+;", f) for f in fields)


def test_every_new_widget_gets_a_parent_where_it_is_made(code):
    # A field may only hold a widget weakly, so one without a parent is freed when the function returns.
    made = re.findall(r"(\w+) = new ink\w+;(.*?)\n}", code, re.S)
    assert len(made) == 2 and all(f"{name}.Reparent( " in body for name, body in made)


# --- The same mod as on Nexus -----------------------------------------------------------------------------------------

def hooks(text):
    return sorted(re.findall(r"@wrapMethod\(\s*(\w+)\s*\)\n[^\n(]*?(\w+)\(", text))


# In the game (25 Dec 2026) the UpgradeItem wrapper of CraftingSystem alone left the lower tiers unspent, so the edition
# also converts on the screen's button and on the request.
UPGRADE_HOOKS = [("CraftingSystem", "OnUpgradeItemRequest"), ("UpgradingScreenController", "UpgradeItem")]


def test_every_step_of_an_upgrade_converts_before_the_games_own_code(code):
    steps = re.findall(r"^@wrapMethod\( (\w+) \)\nfunction (UpgradeItem|OnUpgradeItemRequest)\([^\n]*\n\{\n(.*?)\n\}", code, re.M | re.S)
    assert sorted(s[:2] for s in steps) == sorted(UPGRADE_HOOKS + [("CraftingSystem", "UpgradeItem")])
    for _, name, body in steps:
        assert body.count("CLTPayUpgrade( ") == 1
        assert body.index("CLTPayUpgrade( ") < body.index(f"\t{name}( ")


# In the game (25 Dec 2026) the calls seen through this.GetGameInstance() did nothing, while those through the owner worked. The
# game also has a global function of that name.
def test_the_game_is_reached_through_the_owner(code):
    assert code.count(".GetGame()") >= 5
    assert "GetGameInstance" not in code


def test_every_hook_is_ported_and_calls_the_games_own_code_once(code, nexus):
    assert len(hooks(nexus)) == 7
    assert hooks(code) == sorted(hooks(nexus) + UPGRADE_HOOKS)
    bodies = re.findall(r"^@wrapMethod\( \w+ \)\n(?:const )?function (\w+)\([^\n]*\n\{\n(.*?)\n\}", code, re.M | re.S)
    assert len(bodies) == 9
    for name, body in bodies:
        assert len(re.findall(rf"(?<![.\w]){name}\(", body)) == 1, name


def test_the_components_and_the_look_are_the_same(code, nexus):
    def items(text):
        return re.findall(r"Items\.\w+", text)

    def look(text):
        return sorted(re.findall(r"MainColors\.\w+|icon_\w+|inkEAnchor\.\w+|-?\b\d+\.\d+\b", text))

    assert items(code) == items(nexus) and len(items(code)) == 12
    assert look(code) == look(nexus) and len(look(code)) > 20


@pytest.fixture(scope="module")
def planners(tmp_path_factory):
    ported = script_subset.load(SCRIPTS / "Planner.script", tmp_path_factory.mktemp("planner"))
    return ported, reds_subset.load(NEXUS / "Planner.reds")


def answers(p, have, need, rates, limit):
    made = p.Made(have, need, rates)
    asked = p.Asked(made, need, rates) if made else []
    return [made, p.Changes(made, rates) if made else [], asked, p.HasAny(made), p.Shown(asked, True), p.Shown(asked, False),
            p.MaxBatch(have, need, rates, limit), p.Scale(need[0], limit), p.Cap()]


def test_converting_twice_is_the_same_as_once(planners):
    # Every step of an upgrade converts, so a later step must find nothing left to make.
    ported, _ = planners
    pick = random.Random(75)
    cases = [([0, 0, 0, 112, 60], [0, 0, 0, 0, 75], [0, 5, 5, 5, 5])]  # the upgrade of the 25 Dec 2026 game run
    for _ in range(1000):
        tiers = pick.randint(2, 5)
        lower = tiers - 1
        cases.append(([pick.randint(0, 200) for _ in range(lower)] + [pick.randint(0, 3)],
                      [pick.choice([0, 0, 1]) * pick.randint(1, 20) for _ in range(lower)] + [pick.randint(1, 20)],
                      [0] + [pick.randint(1, 6) for _ in range(lower)]))
    converted = 0
    for have, need, rates in cases:
        made = ported.Made(have, need, rates)
        if made:
            after = [h + c for h, c in zip(have, ported.Changes(made, rates), strict=True)]
            assert ported.Made(after, need, rates) == [0] * len(need), (have, need, rates)
            converted += any(made)
        if have == cases[0][0]:
            assert after == [0, 0, 0, 37, 75]
    assert converted > 200, "too few cases convert anything"


def test_the_ported_planner_gives_the_same_answers(planners):
    ported, original = planners
    pick = random.Random(2077)
    big = [0, 1, 999999999, 1000000000, 1000000001, 2147483647]
    covered = 0
    for case in range(1500):
        tiers = pick.randint(2, 5)
        extreme = case % 5 == 0
        have = [pick.choice(big) if extreme else pick.choice([0, 1, 2, 3]) * pick.randint(5, 40) for _ in range(tiers - 1)] + [pick.randint(0, 3)]
        need = [pick.choice(big) if extreme else pick.choice([0, 0, 1]) * pick.randint(1, 6) for _ in range(tiers - 1)] + [pick.randint(1, 6)]
        rates = [0] + [pick.choice([0, 1, 2, 3, 5, 5, 5, 10]) for _ in range(tiers - 1)]
        limit = pick.choice([0, 1, 7, 500, 10000000])
        got = answers(ported, have, need, rates, limit)
        assert got == answers(original, have, need, rates, limit), (have, need, rates, limit)
        covered += got[3] is True
    assert covered > 250, "too few cases convert anything"


def test_the_reader_refuses_what_it_does_not_know():
    head = "class P\n{\n\tpublic static function F( a : Int32 ) : Int32\n\t{\n"
    with pytest.raises(SyntaxError):
        reds_subset.translate(script_subset.to_reds(head + "\t\tGameInstance.Get( a );\n\t}\n}"))
    with pytest.raises(SyntaxError):
        script_subset.to_reds(head + "\t\tif( a > 0 )\n\t\t\treturn a;\n\t}\n}")


# --- The page ---------------------------------------------------------------------------------------------------------

def test_the_page_says_what_mod_io_and_players_need():
    page = PAGE.read_text(encoding="utf-8")
    text = page.split("## Text to paste\n")[1].split("\n## Notes")[0]
    for heading in ("Title", "Summary", "Description", "How to use", "Good to know", "Changelog"):
        assert f"### {heading}\n" in text
    assert re.search(r"unofficial", text, re.I) and "CD PROJEKT RED" in text
    assert "cross-platform edition" in text and "use only one of the two" in text
    assert re.search(r"### Changelog\n+\*\*1\.0\.0\*\*", text)
    assert "Mod Settings" not in text and "redscript" not in text
    assert re.search(r"cover image must not be AI-generated", page)
