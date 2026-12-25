"""Run the mod.io edition's planner (the game's own .script syntax) under Python, as reds_subset.py does for the .reds one.

Each line is rewritten to its .reds form, and reds_subset then translates it. Nothing is skipped: a line in neither syntax's
subset raises there, so the planner cannot drift out of what is tested.
"""
import re

import reds_subset


def _type(text):
    return re.sub(r"\s+", "", text)


def _arguments(text):
    return ", ".join(re.sub(r"^(\w+) : (.+)$", lambda m: f"{m[1]}: {_type(m[2])}", a) for a in text.split(", ") if a)


def _calls(text):
    text = re.sub(r"\b(\w+)\.Size\(\)", r"ArraySize(\1)", text)
    return re.sub(r"\b(IntToString|Min|Max|CLTPlanner\.\w+)\( ", r"\1(", text)


RULES = [
    (r"class (\w+)", lambda m: f"public abstract class {m[1]} {{"),
    (r"public static function (\w+)\((?: (.*) )?\) : (.+)",
     lambda m: f"public static func {m[1]}({_arguments(m[2] or '')}) -> {_type(m[3])} {{"),
    (r"var (\w+) : (.+);", lambda m: f"let {m[1]}: {_type(m[2])};"),
    (r"(while|if)\( (.+) \)", lambda m: f"{m[1]} {_calls(m[2])} {{"),
    (r"(\w+)\.PushBack\( (.+) \);", lambda m: f"ArrayPush({m[1]}, {_calls(m[2])});"),
    (r"(\w+)\.Resize\( (.+) \);", lambda m: f"ArrayResize({m[1]}, {_calls(m[2])});"),
]


def to_reds(source):
    out = []
    opened = False  # the last line was a head, whose brace stands on the next line
    for number, raw in enumerate(source.splitlines(), 1):
        line = re.sub(r"\s*//.*$", "", raw).strip()
        if not line:
            continue
        if opened != (line == "{"):
            raise SyntaxError(f"line {number}: a brace is missing or out of place: {line}")
        if opened:
            opened = False
            continue
        if line == "else":
            if not out or out.pop() != "}":
                raise SyntaxError(f"line {number}: else without a block")
            out.append("} else {")
            opened = True
            continue
        for pattern, rewrite in RULES:
            if match := re.fullmatch(pattern, line):
                line = rewrite(match)
                break
        else:
            line = _calls(line)
        opened = line.endswith("{")
        out.append(line)
    return "\n".join(out)


def load(path, folder):
    copy = folder / "Planner.reds"
    copy.write_text(to_reds(path.read_text(encoding="utf-8")), encoding="utf-8")
    return reds_subset.load(copy)
