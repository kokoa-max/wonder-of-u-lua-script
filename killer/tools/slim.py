"""The script as it goes into the save: exactly the same program as the long one in this repository, but shorter (the longest script that is known to run in the game has 440,000 characters).
What stays as it is: the header and the settings, with all of their comments. After them the indentation goes, and the comments between the lines, except the explanation at the head of every section.
slim(code) proves by itself that the program has stayed the same: both are cut into their words and signs, and these must be the same ones in the same order.
Usage: python slim.py <long.lua> [<short.lua>]"""
import re, sys
TOKEN = re.compile(r'--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|0[xX][0-9a-fA-F]+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?|\.\d+|[A-Za-z_]\w*|\.\.\.|\.\.|==|~=|<=|>=|[-+*/%^#<>=(){}\[\];:,.]|\s+', re.S)
def cut(text):
    """the words and signs of a piece of Lua, comments too, without the space between them"""
    at, out = 0, []
    while at < len(text):
        m = TOKEN.match(text, at); assert m, "what is this? " + repr(text[at:at + 60])
        if not m.group(0).isspace(): out.append(m.group(0))
        at = m.end()
    return out
def program(text): return [t for t in cut(text) if not t.startswith("--")]
def slim(code):
    lines = code.split("\n"); a = next(i for i, l in enumerate(lines) if l.startswith("local CONFIG")); b = next(i for i in range(a, len(lines)) if lines[i] == "}")
    out, head = lines[:b + 1], False
    assert not any("\n" in t for t in cut("\n".join(lines[b + 1:]))), "a text or a comment that goes over several lines"
    for i in range(b + 1, len(lines)):
        l = lines[i].strip()
        if re.fullmatch(r"-{20,}", l): head = not head if lines[i + 1:i + 2] and (head or lines[i + 1].lstrip().startswith("--")) else False; continue
        if not l: head = False; continue
        if l.startswith("--"):
            if head: out.append(l)
            continue
        head = False; parts = cut(l)
        if parts[-1].startswith("--"): c = parts[-1]; l = l[:len(l) - len(c)].rstrip() + " " + c
        out.append(l)
    short = "\n".join(out) + "\n"
    assert program(short) == program(code), "it is not the same program any more"
    return short
if __name__ == "__main__":
    code = open(sys.argv[1], encoding="utf-8").read(); short = slim(code); print("%d -> %d characters, %d -> %d lines, the same %d words and signs" % (len(code), len(short), code.count("\n"), short.count("\n"), len(program(code))))
    if len(sys.argv) > 2: open(sys.argv[2], "w", encoding="utf-8").write(short)
