import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8c_second_moves.lua', [("""            if type(chip.getName) == "function" then
""", """            if type(chip) == "table" and type(chip.getName) == "function" then
""")])
print('ok')
