"""Run a pure redscript file under Python, so the tests exercise the code that ships and not a copy of it.

Only a small subset is accepted: one class of static functions, Int32/Bool/String/array<Int32>, let, assignment, while,
if/else, return and ArrayPush/ArrayResize. Anything else raises, so the planner cannot drift out of what is tested.
Int32 arithmetic raises on overflow, division truncates, and arrays are passed by value, as in the game.
"""
import re

INT_MAX, INT_MIN = 2**31 - 1, -(2**31)


class I32(int):
    def __new__(cls, value=0):
        if not INT_MIN <= value <= INT_MAX:
            raise OverflowError(f"Int32 overflow: {value}")
        return super().__new__(cls, value)

    def __add__(self, o): return I32(int(self) + int(o))
    def __sub__(self, o): return I32(int(self) - int(o))
    def __mul__(self, o): return I32(int(self) * int(o))
    def __neg__(self): return I32(-int(self))

    def __truediv__(self, o):
        q = abs(int(self)) // abs(int(o))
        return I32(q if (int(self) < 0) == (int(o) < 0) else -q)


class Array(list):
    def __getitem__(self, i):
        if i < 0:
            raise IndexError(i)
        return super().__getitem__(i)

    def __setitem__(self, i, v):
        if i < 0:
            raise IndexError(i)
        super().__setitem__(i, v)


def _value(v):
    if isinstance(v, (list, tuple)):
        return Array(_value(x) for x in v)
    if isinstance(v, int) and not isinstance(v, bool):
        return I32(v)
    return v


def _resize(a, n):
    del a[n:]
    a.extend(I32(0) for _ in range(n - len(a)))


DEFAULTS = {"Int32": "I32(0)", "Bool": "False", "String": "''", "array<Int32>": "Array()"}
TYPE = r"(Int32|Bool|String|array<Int32>)"


def _expr(text):
    out = []
    for part in re.split(r'("[^"]*")', text):
        if part.startswith('"'):
            out.append(part)
            continue
        part = re.sub(r"\b(\d+)\b", r"I32(\1)", part)
        part = part.replace("&&", " and ").replace("||", " or ")
        part = re.sub(r"!(?!=)", " not ", part)
        part = re.sub(r"\btrue\b", "True", part)
        part = re.sub(r"\bfalse\b", "False", part)
        out.append(part)
    return "".join(out).strip()


def _arguments(text):
    names = []
    for arg in filter(None, text.split(", ")):
        match = re.fullmatch(rf"(\w+): {TYPE}", arg)
        if not match:
            raise SyntaxError(f"argument {arg!r}")
        names.append(match[1])
    return names


# One handler per kind of line: (match, depth) -> (Python lines with their depth, the change in depth).
def _class(m, depth):
    return [(depth, f"class {m[1]}:")], 1


def _function(m, depth):
    names = _arguments(m[2])
    body = [f"{a} = _value({a})" for a in names] or ["pass"]
    head = [(depth, "@staticmethod"), (depth, f"def {m[1]}({', '.join(names)}):")]
    return head + [(depth + 1, line) for line in body], 1


def _let(m, depth):
    if depth != 2:
        raise SyntaxError("let inside a block keeps its old value in redscript; declare it at the top")
    return [(depth, f"{m[1]} = _value({_expr(m[3])})" if m[3] else f"{m[1]} = {DEFAULTS[m[2]]}")], 0


def _block(m, depth):
    return [(depth, f"{m[1]} {_expr(m[2])}:")], 1


def _else(m, depth):
    return [(depth - 1, "else:")], 0


def _end(m, depth):
    return [], -1


def _return(m, depth):
    return [(depth, f"return {_expr(m[1])}")], 0


def _array_call(m, depth):
    return [(depth, f"{m[1]}({m[2]}, {_expr(m[3])})")], 0


def _assign(m, depth):
    return [(depth, f"{_expr(m[1])} {m[2]} {_expr(m[3])}")], 0


STATEMENTS = [
    (r"public abstract class (\w+) \{", _class),
    (rf"public static func (\w+)\((.*)\) -> {TYPE} \{{", _function),
    (rf"let (\w+): {TYPE}(?: = (.+))?;", _let),
    (r"(while|if) (.+) \{", _block),
    (r"\} else \{", _else),
    (r"\};?", _end),
    (r"return (.+);", _return),
    (r"(Array(?:Push|Resize))\((\w+), (.+)\);", _array_call),
    (r"(\w+(?:\[[^\]]+\])?) (=|\+=|-=) (.+);", _assign),
]


def _statement(line, depth):
    for pattern, handler in STATEMENTS:
        if match := re.fullmatch(pattern, line):
            return handler(match, depth)
    raise SyntaxError(f"outside the tested subset: {line}")


def translate(source):
    out, depth = [], 0
    for number, raw in enumerate(source.splitlines(), 1):
        line = re.sub(r"\s*//.*$", "", raw).strip()
        if not line or line.startswith("module "):
            continue
        try:
            lines, change = _statement(line, depth)
        except SyntaxError as error:
            raise SyntaxError(f"line {number}: {error}") from None
        out += ["    " * d + text for d, text in lines]
        depth += change
    if depth != 0:
        raise SyntaxError("unbalanced braces")
    return re.search(r"class (\w+)", source)[1], "\n".join(out)


def load(path):
    name, code = translate(path.read_text(encoding="utf-8"))
    scope = {"I32": I32, "Array": Array, "_value": _value, "ArraySize": lambda a: I32(len(a)),
             "ArrayPush": lambda a, v: a.append(v), "ArrayResize": _resize, "IntToString": str, "Min": min, "Max": max,
             "NotEquals": lambda a, b: a != b}
    exec(compile(code, str(path), "exec"), scope)
    return scope[name]
