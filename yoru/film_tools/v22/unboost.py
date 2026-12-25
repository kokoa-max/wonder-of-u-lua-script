# (the question about the volume and the moving of the synthesizers are calls too: silent versions leave them out)
P = '/tmp/claude-0/s/411227670288/scratchpad/yoru/v22/'
for v in ('21', '22'):
    s = open(P + 'mute%s.lua' % v).read(); a = 'run("sound", updateSound)'; assert s.count(a) == 2, s.count(a); open(P + 'mute%s.lua' % v, 'w').write(s.replace(a, ''))
