import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8c_second_moves.lua', [
('''                    a, b = call(parts[i], "getSize")
                    if fin(a) and fin(b) then hw = max(abs(a), abs(b)) / 2; hh = hw end
''', '''                    a, b = call(parts[i], "getSize")
                    if fin(a) and fin(b) then
                        local t = call(parts[i], "getAngle")
                        t = fin(t) and t * D2R or 0
                        hw, hh = (abs(a * cos(t)) + abs(b * sin(t))) / 2, (abs(a * sin(t)) + abs(b * cos(t))) / 2
                    end
'''),
])
