"""Start a new stand from the template.
Usage:  python tools/new_stand.py "Stand Name"      -> /home/user/stands/<stand_name>/ (src, textures, tools)
Then edit src/1_config.lua (colours, BUTTON_ORDER), src/7_powers.lua (powers) and the textures,
and build it with:  python tools/build.py /home/user/stands/<stand_name>"""
import os, re, shutil, sys
name = " ".join(sys.argv[1:]).strip() or sys.exit("give the stand a name")
tpl = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
dst = os.path.join("/home/user/stands", re.sub(r"\W+", "_", name.lower()).strip("_"))
if os.path.exists(dst): sys.exit("already exists: " + dst)
shutil.copytree(tpl, dst, ignore=shutil.ignore_patterns("stand.lua", "*.melsave", "README.md", "__pycache__"))
c = os.path.join(dst, "src", "1_config.lua"); s = open(c, encoding="utf-8").read()
s = re.sub(r'NAME\s*=\s*"[^"]*"', 'NAME            = "%s"' % name.replace('"', ''), s, count=1)
open(c, "w", encoding="utf-8").write(s)
print("new stand:", dst)
