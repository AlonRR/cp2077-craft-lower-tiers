import re

import build_mod


def test_the_page_names_the_version_that_is_built():
    page = (build_mod.ROOT / "docs/nexus-page.md").read_text(encoding="utf-8")
    assert re.findall(r"^- \*\*Version:\*\* (\S+)$", page, re.M) == [build_mod.version()]


def test_the_rate_is_always_the_games_and_nothing_offers_another():
    code = "".join(p.read_text(encoding="utf-8") for p in sorted((build_mod.ROOT / "mod").rglob("*.reds")))
    assert "GameRate(" in code
    for word in ("CLTSettings", "ModSettings", "fixedRate", "FixedRate"):
        assert word not in code
    for page in ("README.md", "docs/nexus-page.md", "docs/modio-page.md"):
        text = (build_mod.ROOT / page).read_text(encoding="utf-8").split("## Changelog (")[0].split("## Notes")[0]
        assert "your own rate" not in text and "Mod Settings" not in text, page


def test_every_bbcode_tag_is_closed():
    page = (build_mod.ROOT / "docs/nexus-page.md").read_text(encoding="utf-8")
    code = page.split("```bbcode\n")[1].split("```")[0]
    for tag in ("b", "i", "size", "list", "url"):
        opened = len(re.findall(rf"\[{tag}(?:=[^\]]*)?\]", code))
        assert opened == code.count(f"[/{tag}]") > 0
