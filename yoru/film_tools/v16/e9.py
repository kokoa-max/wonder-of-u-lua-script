import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
rep('8c_second_moves.lua', [
 # ---- the third white cut: nobody is gone yet, it goes over into the last attack
 ('''            safeSort(V, "d")
            A.phase, A.p0 = "white", S.t
''', '''            safeSort(V, "d")
            A.phase, A.p0 = "white", S.t
            S.whites = (S.whites or 0) + 1
            A.last = C.LAST_AFTER > 0 and S.whites >= C.LAST_AFTER
'''),
 ('''            local want = floor((q - 0.10) / min(0.05, (C.WHITE_WHITE - 0.16) / max(1, V.n)))
''', '''            -- THE LAST OF THEM (LAST_AFTER): they are all still there, black in the white world. He does not stop here (39)
            if A.last then
                if q < 0.26 then return end
                log("[Yoru] the white cut, " .. S.whites .. " of " .. C.LAST_AFTER .. ": he does not stop there")
                if A.fig then A.fig.life = 0; A.fig = nil end
                S.hidden, S.body, S.shade = false, 1, 1
                K.startLast()
                return
            end
            local want = floor((q - 0.10) / min(0.05, (C.WHITE_WHITE - 0.16) / max(1, V.n)))
'''),
 ('''            S.whites = (S.whites or 0) + 1
            log("[Yoru] the white cut: " .. ((V.n == 0)''', '''            log("[Yoru] the white cut: " .. ((V.n == 0)'''),
 ('''            -- THE LAST OF THEM: he does not stop there (39)
            if C.LAST_AFTER > 0 and S.whites >= C.LAST_AFTER then K.endAct(); K.startLast(); return end
''', ''),
 # ---- the last attack takes over whoever stands in the white cut's way
 ('''-- 39. THE LAST ATTACK, right after the third WHITE CUT, by itself: the white world falls back into darkness, and he does not put the sword down. He stands in one place, low, and whatever
--     is round him cannot move any more. Then he cuts, in every direction, so quickly that only the ends of his cuts can be seen: A GREAT BALL OF WHITE CUTS opens round him, wider and wider,
--     and everything it reaches is cut to pieces and gone, livings and things. Silence. And then the whole ball at once. Nothing can hurt him meanwhile
''', '''-- 39. THE LAST ATTACK: the third WHITE CUT goes over into it by itself. The cut has gone through everything, but nobody is gone yet: the white world falls back into darkness, and he does not
--     put the sword down. He stands in one place, low, and nobody round him can move. Then he cuts, in every direction, so quickly that only the ends of his cuts can be seen: A GREAT BALL OF
--     WHITE CUTS opens round him, wider and wider, and everything it reaches is cut to pieces and gone, livings and things. Silence. And then the whole ball at once, and with it all that
--     was in the way of the white cut. Nothing can hurt him meanwhile
'''),
 ('''        V.x, V.y, V.feet, V.till, V.seen, V.n, V.pieces, V.ball = x, y + 1.0, y, S.t + all + 0.6, {}, 0, 0, C.LAST_SIZE
        V.newcomers()
        MAP.list, MAP.i = K.mapList(), 0
        A.cam = K.camTake(all + C.LAST_BACK + 1)
        S.n.lasts''', '''        -- whoever stood in the way of the white cut is still there, and still cannot move; now everything else in the ball is looked for, too
        V.x, V.y, V.feet, V.till, V.seen, V.ball = x, y + 1.0, y, S.t + all + 0.6, {}, C.LAST_SIZE
        for i = 1, V.n do
            local q = V[i]
            V.seen[q.rid] = true
            if q.R then K.hold(q.R, all + 0.6); q.x, q.y = q.R.x or q.x, q.R.y or q.y end
            q.d = sqrt((q.x - V.x) ^ 2 + (q.y - V.y) ^ 2)
        end
        V.newcomers()
        MAP.list, MAP.i = K.mapList(), 0
        A.cam = K.camTake(all + C.LAST_BACK + 1)
        S.n.lasts'''),
 ('''    -- somebody or something in the ball is gone, a white cut right through it
''', '''    -- those the white cut had made black get their colours back, a few parts in each picture
    function V.colours()
        local n = 0
        for i = 1, V.n do
            local q = V[i]
            while not q.done and (q.lit or 0) < q.k do
                if n >= CONFIG.WHITE_LOOK or over() then return end
                q.lit, n = (q.lit or 0) + 1, n + 1
                local p, j, w = q.parts[q.lit], (q.lit - 1) * 6, q.look
                if p and fin(w[j + 3]) and not S.gone[p._id] then call(p, "setColor", w[j + 3], w[j + 4], w[j + 5], fin(w[j + 6]) and w[j + 6] or 1) end
            end
        end
    end
    -- somebody or something in the ball is gone, a white cut right through it
'''),
 ('''            lookAtMap(); darken()
            if S.t > (A.newT or 0) then A.newT = S.t + 0.25; V.newcomers() end
''', '''            V.colours(); lookAtMap(); darken()
            if S.t > (A.newT or 0) then A.newT = S.t + 0.25; V.newcomers() end
'''),
])
rep('1_config.lua', [
 ('''    -- THE LAST ATTACK: he has done LAST_AFTER white cuts, and he does not stop there. By himself he goes on: he stands in one place, and a great ball of white cuts goes through everything round him
    LAST_AFTER      = 3,                -- after so many white cuts (0 = never)
''', '''    -- THE LAST ATTACK: the third WHITE CUT goes over into it by itself. He stands in one place, and a great ball of white cuts goes through everything round him; then the count begins again
    LAST_AFTER      = 3,                -- it comes with this white cut (3 = with every third one, 0 = never)
'''),
])
# he can be seen at once when the white cut goes over into the last attack: its figure and its long line are taken away
print('ok')
