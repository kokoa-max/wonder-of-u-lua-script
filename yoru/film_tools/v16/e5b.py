import sys, re; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
p = S + '8b_second.lua'; L = open(p, encoding='utf-8').read().split('\n')
a = [i for i, l in enumerate(L) if l.startswith('    -- THE GOLDEN LIGHT IS ONE FLOW')]; b = [i for i, l in enumerate(L) if l.startswith('    local STEPS, LONG, NARROW = 7')]
assert len(a) == len(b) == 1 and 0 < b[0] - a[0] < 10, (a, b)
print('\n'.join(L[a[0]:b[0] + 1]))
tail = L[b[0]].replace('= 7, 1.7, 0.25', '= 6, 1.7, 0.25')
L[a[0]:b[0] + 1] = ['''    -- THE GOLDEN FIRE IS ONE FIRE. There are no flames that jump up, fade and are changed for others: tongues tear off, rise, get thinner and go out, new ones follow, without a break.
    -- tools/draw_fire.py drew six moments of it, each a little later than the one before. Here every picture RISES WITH THE FIRE (and gets narrower on its way, just like the flames in it)
    -- while it melts into the next one, so the change can't be seen. Three of them always melt together, and their shares always add up to the same: with two, the soft glow would throb.
    -- After the sixth comes the first one again, mirrored: that makes twelve steps, and then it starts again.
    -- It belongs to all of him: bright at his middle, long tongues on both sides and over his head, empty space between them. It gets lower when he kneels or sits, follows him when he bends,
    -- blows back when he is quick, breathes a little, burns quicker when he strikes, and shoots up for a moment when K.fire gives it a flare''', tail]
open(p, 'w', encoding='utf-8').write('\n'.join(L))
s = open('/tmp/claude-0/s/411227670288/scratchpad/yoru/v16/e5.py').read()
# the rest of e5: without the block that is done by hand here, and without the first one (it is already in)
i, j = s.index("rep('1_config.lua', ["), s.index("rep('8b_second.lua', ["); s = s[:i] + s[j:]
i, j = s.index(" ('''    -- THE GOLDEN LIGHT IS ONE FLOW."), s.index(" ('''    -- picture number m (0..13;"); s = s[:i] + s[j:]
open('/tmp/claude-0/s/411227670288/scratchpad/yoru/v16/e5c.py', 'w').write(s)
