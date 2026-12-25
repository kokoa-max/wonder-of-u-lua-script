s = open('yoru/v24/t_ban.py').read(); a = '    g, bl, hi = watch(1.6, news)\n    check("new melons'
assert s.count(a) == 1
s = s.replace(a, '''    for _ in range(100):
        frame(); B = St()["ban"]; c = news["crate"]
        if _ % 4 == 0: print(_, "t %.2f" % St()["t"], "crate gone", gone(c), "del", G["__DEL"][c.entity_id], "due", B["due"][c.entity_id], "known", B["known"][c.entity_id], "pass", B["pass"], "nq", B["nq"], "q", [(B["q"][i + 1]["rid"], B["q"][i + 1]["t0"], len(list(B["q"][i + 1]["parts"].values()))) for i in range(int(B["nq"]))], "list", B["list"] is not None, "left", "col", G["__COL"][c.entity_id] and G["__COL"][c.entity_id][1], "wiped", B["wiped"])
    raise SystemExit
''' + a)
exec(compile(s, 't_ban_dbg', 'exec'))
