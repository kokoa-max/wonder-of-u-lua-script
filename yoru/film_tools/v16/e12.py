import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
rep('8c_second_moves.lua', [
 ('''            while not q.hidden and q.k < seqLen(q.parts) do
''', '''            while not q.hidden and not q.done and q.k < seqLen(q.parts) do
'''),
])
print('ok')
