import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
rep('8_moves.lua', [('S.negative and SCREEN.black or q.C', 'S.negative or q.C')])
p = S + '8c_second_moves.lua'; s = open(p, encoding='utf-8').read()
for a, b, n in (('S.negative = true\n', 'S.negative = BLACK\n', 1), ('    local function newcomers() ', '    function V.newcomers()     ', 1), ('    local function goneIn(v)\n', '    function V.goneIn(v)\n', 1), ('    local function lastCut(A)\n', '    function V.lastCut(A)\n', 1)):
    assert s.count(a) == n, (a, s.count(a)); s = s.replace(a, b)
import re
s = re.sub(r'(?<![.\w])newcomers\(\)', 'V.newcomers()', s); s = re.sub(r'(?<![.\w])goneIn\(v\)', 'V.goneIn(v)', s); s = re.sub(r'(?<![.\w])lastCut\(A\)', 'V.lastCut(A)', s)
s = s.replace('function V.V.', 'function V.')
open(p, 'w', encoding='utf-8').write(s)
