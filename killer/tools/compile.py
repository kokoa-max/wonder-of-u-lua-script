# does the script compile in the game's Lua (5.2), how many locals still fit into its main part, and does it use anything the game does not have?   compile.py <script>
import re, sys
from lupa.lua52 import LuaRuntime
src = open(sys.argv[1], encoding='utf-8').read(); L = LuaRuntime()
print('Lua 5.2:', L.eval('function(s) local f, e = load(s); return f and "compiles" or e end')(src))
fits = L.eval('function(s) return (load(s)) ~= nil end'); room = 0
while room < 60 and fits(src + '\n' + ''.join('local zz%d = 0\n' % i for i in range(room + 1))): room += 1
print('room for', room, 'more locals (limit 200) |', src.count('\n'), 'lines,', len(src) // 1024, 'KB')
code = re.sub(r'--[^\n]*', '', re.sub(r'--\[\[.*?\]\]', '', src, flags=re.S))
for bad in ('rawget', 'rawset', 'rawlen', 'goto', 'collectgarbage', 'debug', 'table.remove', 'table.sort', '#'):
    n = len(re.findall(r'(?<![\w"\'])' + re.escape(bad) + r'(?!["\'])', code))
    if n: print('uses', bad, n)
