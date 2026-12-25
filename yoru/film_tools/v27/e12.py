import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('6_cloth.lua', [
('''            for _ = 1, parts do clothTick(C, S.dt / parts) end
        end
    end
    S.freshCloth = false
end
''',
'''            for _ = 1, parts do clothTick(C, S.dt / parts) end
        end
        -- (as he falls and lies there: no cloth sinks into the ground. All this is reckoned as if he still stood, see K.fallen: the ground comes at him from the front)
        if S.fell and not C.mode then
            local F, X, Y, m, x0, y0 = S.fell, C.X, C.Y, B.face / PXM, S.A.x, S.A.y
            local least = CONFIG.CLOTH_LIES
            for q = 1, C.N * C.W do
                local low = least + ((X[q] - x0) * m - F.px) * F.s - (Y[q] - y0) / PXM * F.c - F.dy
                if low > 0 then X[q], Y[q] = X[q] - low * F.s / m, Y[q] + low * F.c * PXM end
            end
        end
    end
    S.freshCloth = false
end
'''),
])
rep('1_config.lua', [
('''    HEAD_FRONT      = 8907, ''', '''    CLOTH_LIES      = 5,                -- as he lies on the ground the middle of each piece of his clothes is at least so high above it (pixels of your pictures)
    HEAD_FRONT      = 8907, '''),
])
