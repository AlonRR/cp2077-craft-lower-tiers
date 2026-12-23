"""Build the mod's zip, laid out from the game folder: `uv run scripts/build_mod.py` writes it to out/."""
import tomllib
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / "mod"


def version():
    return tomllib.loads((ROOT / "pyproject.toml").read_text(encoding="utf-8"))["project"]["version"]


def build(out_dir=ROOT / "out"):
    out_dir.mkdir(parents=True, exist_ok=True)
    out = out_dir / f"craft_from_lower_tiers_{version()}.zip"
    files = {f.relative_to(MOD).as_posix(): f for f in sorted(MOD.rglob("*.reds"))}
    # MIT asks for its notice to travel with copies; in the mod's own folder it can't clash with another mod's.
    files["r6/scripts/CraftLowerTiers/LICENSE.txt"] = ROOT / "LICENSE"
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for name, f in files.items():
            # A fixed date, so the same sources always give the same zip.
            z.writestr(zipfile.ZipInfo(name), f.read_text(encoding="utf-8"), zipfile.ZIP_DEFLATED)
    return out


if __name__ == "__main__":
    print(build())
