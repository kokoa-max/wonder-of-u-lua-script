// Runs a chip on the real LuaCSharp engine with a small fake world and counts the bytes allocated per tick.
using System.Globalization; using System.Text.RegularExpressions;
using Lua; using Lua.Standard;
class Ent { public int id, root, ord = 5; public string name = "Wooden Box"; public double x, y, vx, vy, ang, sx = 1, sy = 1, w = 0.3, h = 0.3, hp = 100; public bool valid = true, vis = true, dyn, victim; public List<int> kids = new(); }
static class Bench {
  static Dictionary<int, Ent> W = new(); static int next = 1; static double T = 7.3137, DT = 1.0 / 40, FPS = 60, PHYS = 40, TPS = 70, tk = 0, q0 = 0; static int frame = 0, pic = 0, kstep = -1; static bool newPic;
  static Queue<(int, int)> spawned = new(); static int req = 0; static HashSet<string> down = new(); static double jx = 0, jy = 0; static double camx = 0, camy = 2, camz = 2.75;
  static List<string> logs = new(); static LuaState st; static LuaTable env; static Ent walker;
  static Dictionary<string, long> sys = new(); static Dictionary<string, Dictionary<string, long>> sysP = new(); static Dictionary<string, long> tickSys = new(); static Dictionary<string, (long, string)> peak = new(); static Dictionary<string, List<long>> phase = new(); static Dictionary<string, List<double>> phaseT = new(), phaseC = new(); static string cur = "load"; static int calls = 0; static List<long> callsT = new();
#if V042
  static LuaFunction Fn(string n, Func<LuaFunctionExecutionContext, Memory<LuaValue>, int> f) => new LuaFunction(n, (c, b, ct) => new ValueTask<int>(f(c, b)));
  static int R(LuaFunctionExecutionContext c, Memory<LuaValue> b) => 0;
  static int R(LuaFunctionExecutionContext c, Memory<LuaValue> b, LuaValue a) { b.Span[0] = a; return 1; }
  static int R(LuaFunctionExecutionContext c, Memory<LuaValue> b, LuaValue a, LuaValue a2) { b.Span[0] = a; b.Span[1] = a2; return 2; }
  static int R(LuaFunctionExecutionContext c, Memory<LuaValue> b, LuaValue a, LuaValue a2, LuaValue a3) { b.Span[0] = a; b.Span[1] = a2; b.Span[2] = a3; return 3; }
#else
  static LuaFunction Fn(string n, Func<LuaFunctionExecutionContext, object, int> f) => new LuaFunction(n, (c, ct) => { if (n[0] != '_') calls++; return new ValueTask<int>(f(c, null)); });
  static int R(LuaFunctionExecutionContext c, object b) => c.Return();
  static int R(LuaFunctionExecutionContext c, object b, LuaValue a) => c.Return(a);
  static int R(LuaFunctionExecutionContext c, object b, LuaValue a, LuaValue a2) => c.Return(a, a2);
  static int R(LuaFunctionExecutionContext c, object b, LuaValue a, LuaValue a2, LuaValue a3) => c.Return(a, a2, a3);
#endif
  static double N(LuaFunctionExecutionContext c, int i) { if (!c.HasArgument(i)) return 0; var v = c.GetArgument(i); if (v.TryRead<double>(out var d)) return d; if (v.TryRead<bool>(out var bb)) return bb ? 1 : 0; return 0; }
  static string Str(LuaFunctionExecutionContext c, int i) { var v = c.GetArgument(i); return v.TryRead<string>(out var s) ? s : v.ToString(); }
  static Ent E(LuaFunctionExecutionContext c) { return W.TryGetValue((int)N(c, 0), out var e) && e.valid ? e : null; }
  static Ent Add(string name, double x, double y, int ord = 5, int root = 0) { var e = new Ent { id = next++, name = name, x = x, y = y, ord = ord }; e.root = root == 0 ? e.id : root; if (root != 0) W[root].kids.Add(e.id); W[e.id] = e; return e; }
  static readonly (string, double, double)[] REST = { ("Head", .03, .20), ("MiddleBody", 0, -.176), ("LowerBody", 0, -.352), ("ArmF", 0, -.08), ("HandF", .01, -.338), ("ArmB", 0, -.08), ("HandB", .01, -.338), ("LegF", 0, -.554), ("LowerLegF", 0, -.814), ("FootF", .03, -.974), ("LegB", 0, -.554), ("LowerLegB", 0, -.814), ("FootB", .03, -.974) };
  static List<int> living = new();
  static void Victim(double x) { var r = Add(cur == "white cut" ? "UpperBody" : "UpperBodyP", x, 1.1); r.victim = true; living.Add(r.id); foreach (var (n, dx, dy) in REST) { var p = Add(n, x + dx, 1.1 + dy, 5, r.id); p.victim = true; living.Add(p.id); } }
  static void ClearVictims() { foreach (var i in living) W[i].valid = false; living.Clear(); }
  static LuaTable raw = new();
  static void Reg(string n, Func<LuaFunctionExecutionContext, Ent, (int, LuaValue, LuaValue, LuaValue)> f) {
    raw[n] = Fn(n, (c, b) => { var e = E(c); if (e == null) return R(c, b, 0d); var (k, v0, v1, v2) = f(c, e); return k == 0 ? R(c, b) : k == 1 ? R(c, b, v0) : k == 2 ? R(c, b, v0, v1) : R(c, b, v0, v1, v2); });
  }
  static bool countOn = false;
  static LuaValue Nil => LuaValue.Nil;
  static void Setup() {
    Reg("getPosition", (c, e) => (2, e.x, e.y, Nil)); Reg("setPosition", (c, e) => { e.x = N(c, 1); e.y = N(c, 2); return (0, Nil, Nil, Nil); });
    Reg("getVelocity", (c, e) => (2, e.vx, e.vy, Nil)); Reg("setVelocity", (c, e) => { e.vx = N(c, 1); e.vy = N(c, 2); return (0, Nil, Nil, Nil); });
    Reg("getAngle", (c, e) => (1, e.ang, Nil, Nil)); Reg("setAngle", (c, e) => { e.ang = N(c, 1); return (0, Nil, Nil, Nil); });
    Reg("getScale", (c, e) => (2, e.sx, e.sy, Nil)); Reg("setScale", (c, e) => { e.sx = N(c, 1); e.sy = N(c, 2); return (0, Nil, Nil, Nil); });
    Reg("getSize", (c, e) => (2, e.w * Math.Abs(e.sx), e.h * Math.Abs(e.sy), Nil)); Reg("getHealth", (c, e) => (1, e.hp, Nil, Nil)); Reg("setHealth", (c, e) => { e.hp = N(c, 1); return (0, Nil, Nil, Nil); });
    Reg("getName", (c, e) => (1, e.name, Nil, Nil)); Reg("getRoot", (c, e) => (1, (double)e.root, Nil, Nil)); Reg("getSortingLayer", (c, e) => (2, "Default", (double)e.ord, Nil));
    Reg("setSortingLayer", (c, e) => { if (c.HasArgument(2)) e.ord = (int)N(c, 2); return (0, Nil, Nil, Nil); }); Reg("isVisible", (c, e) => (1, e.vis ? 1d : 0d, Nil, Nil)); Reg("isValid", (c, e) => (1, 1d, Nil, Nil)); Reg("getId", (c, e) => (1, (double)e.id, Nil, Nil)); Reg("getColor", (c, e) => (3, 1d, 1d, 1d));
    Reg("getChildren", (c, e) => { var t = new LuaTable(e.kids.Count, 0); for (int i = 0; i < e.kids.Count; i++) t[i + 1] = (double)e.kids[i]; return (1, t, Nil, Nil); });
    Reg("delete", (c, e) => { e.valid = false; return (0, Nil, Nil, Nil); }); Reg("setVisible", (c, e) => { e.vis = N(c, 1) != 0; return (0, Nil, Nil, Nil); });
    foreach (var n in new[] { "setColor", "setDraggable", "freeze", "freezeRotation", "setGravityScale", "setCollisionEnabled", "ignite", "activate", "extinguish", "setTemperature", "addForce" }) Reg(n, (c, e) => (0, Nil, Nil, Nil));
    raw["all_id"] = Fn("all_id", (c, b) => { var t = new LuaTable(W.Count, 0); int i = 1; foreach (var e in W.Values) if (e.valid) t[i++] = (double)e.id; return R(c, b, t); });
    raw["findAll"] = Fn("findAll", (c, b) => { string a = c.HasArgument(0) && c.GetArgument(0).TryRead<string>(out var q) ? q : null; var l = W.Values.Where(e => e.valid && e.root == e.id && (a == null || a == "living_melon" && (e.name == "UpperBody" || e.name == "Head"))).ToList(); var t = new LuaTable(l.Count, 0); int i = 1; foreach (var e in l) t[i++] = (double)e.id; return R(c, b, t); });
    env["__entity_raw"] = raw;
    if (Environment.GetEnvironmentVariable("COUNT") == "1") countOn = true;
    env["print"] = Fn("print", (c, b) => { logs.Add(string.Join(" ", Enumerable.Range(0, c.ArgumentCount).Select(i => c.GetArgument(i).ToString()))); return R(c, b); });
    var et = new LuaTable(); et["time"] = Fn("time", (c, b) => R(c, b, T)); et["deltaTime"] = Fn("deltaTime", (c, b) => R(c, b, 1 / FPS)); et["fixedDeltaTime"] = Fn("fixedDeltaTime", (c, b) => R(c, b, 1 / PHYS)); if (countOn) et["entityCount"] = Fn("entityCount", (c, b) => { int k = 0; foreach (var e in W.Values) if (e.valid) k++; return R(c, b, (double)k); }); et["frameCount"] = Fn("frameCount", (c, b) => R(c, b, (double)pic)); et["timeScale"] = Fn("timeScale", (c, b) => R(c, b, 1d)); env["env"] = et;
    var cam = new LuaTable(); cam["getPosition"] = Fn("getPosition", (c, b) => R(c, b, camx, camy)); cam["setPosition"] = Fn("setPosition", (c, b) => { camx = N(c, 0); camy = N(c, 1); return R(c, b); }); cam["getZoom"] = Fn("getZoom", (c, b) => R(c, b, camz)); cam["setZoom"] = Fn("setZoom", (c, b) => { camz = N(c, 0); return R(c, b); }); cam["isFollowing"] = Fn("isFollowing", (c, b) => R(c, b, 0d)); cam["follow"] = Fn("follow", (c, b) => R(c, b)); cam["unfollow"] = Fn("unfollow", (c, b) => R(c, b)); env["camera"] = cam;
    var sp = new LuaTable(); sp["create"] = Fn("create", (c, b) => { var e = Add("Energy Saber", N(c, 1), N(c, 2)); spawned.Enqueue((++req, e.id)); return R(c, b, (double)req); }); sp["clone"] = Fn("clone", (c, b) => { var e = Add("Wooden Box", N(c, 1), N(c, 2)); spawned.Enqueue((++req, e.id)); return R(c, b, (double)req); }); env["spawn"] = sp;
    var ui = new LuaTable(); 
    ui["getElements"] = Fn("getElements", (c, b) => { var t = new LuaTable(); for (int i = 0; i < els.Length; i++) t[i + 1] = els[i]; return R(c, b, t); });
    ui["getValue"] = Fn("getValue", (c, b) => { var el = Str(c, 1); if (el == "joy1") return R(c, b, jx, jy); return R(c, b, down.Contains(el) ? 1d : 0d); }); env["uicontrol"] = ui;
    var me = new LuaTable(); foreach (var n in new[] { "setValue", "setActivation" }) me[n] = Fn(n, (c, b) => R(c, b)); me["getValue"] = Fn("getValue", (c, b) => R(c, b, 1d)); env["mechanic"] = me;
    env["__alloc"] = Fn("__alloc", (c, b) => R(c, b, (double)GC.GetAllocatedBytesForCurrentThread()));
    env["__rec"] = Fn("__rec", (c, b) => { var k = Str(c, 0); sys.TryGetValue(k, out var v); sys[k] = v + (long)N(c, 1); if (!sysP.TryGetValue(cur, out var q)) sysP[cur] = q = new(); q.TryGetValue(k, out var v2); q[k] = v2 + (long)N(c, 1); tickSys.TryGetValue(k, out var v3); tickSys[k] = v3 + (long)N(c, 1); return R(c, b); });
    env["__posttime"] = Fn("__posttime", (c, b) => { if (!phaseT.TryGetValue(cur, out var l)) phaseT[cur] = l = new(); l.Add(N(c, 0) / 1e6); if (!phaseC.TryGetValue(cur, out var q)) phaseC[cur] = q = new(); q.Add(calls); return R(c, b); });
    env["__post"] = Fn("__post", (c, b) => { { long m9 = (long)N(c, 0); if (!peak.TryGetValue(cur, out var pk) || m9 > pk.Item1) peak[cur] = (m9, frame + ": " + string.Join(", ", tickSys.Where(z => z.Value > 300).OrderByDescending(z => z.Value).Take(5).Select(z => $"{z.Key} {z.Value}"))); tickSys.Clear(); } if (!phase.TryGetValue(cur, out var l)) phase[cur] = l = new(); l.Add((long)N(c, 0)); callsT.Add(calls); return R(c, b); });
    env["__nextspawn"] = Fn("__nextspawn", (c, b) => { if (spawned.Count == 0) return R(c, b, Nil); var (r, i) = spawned.Dequeue(); return R(c, b, (double)r, (double)i); });
    env["__pre"] = Fn("__pre", (c, b) => { Pre(); return R(c, b); });
  }
  static LuaTable entIn = new(); static string[] els = { "MOVE|22|joy1" }, arrIn = { };
  static void Inputs() {
    var inp = new LuaTable(); inp["num"] = new LuaTable(); inp["entity"] = entIn; var arr = new LuaTable();
    foreach (var an in arrIn) { var t = new LuaTable(living.Count, 0); for (int i = 0; i < living.Count; i++) t[i + 1] = (double)living[i]; arr[an] = t; }
    inp["array_entity"] = arr; env["inputs"] = inp; env["outputs"] = new LuaTable();
  }
  static List<(int, string, Action)> plan = new();
  static void Press(string b) { down.Add(b); }
  static string[] plan2 = { "load", "stand", "walk", "run", "stand", "slash", "stand", "dash", "stand", "draw", "stand", "storm", "stand", "jump", "stand", "auto" };
  static int pi = -1, left = 0; static Dictionary<string, List<(double ns, double by, long calls, bool first)>> res = new(); static double secs = 4;
  static void Front(params double[] d) { ClearVictims(); foreach (var q in d) Victim(walker.x + q); }
  static bool Pre() {
    frame++; tk += FPS / TPS; newPic = false; while (tk >= 1) { tk -= 1; pic++; newPic = true; T += 1 / FPS; }
    if (newPic) {
      down.Clear();
      if (left == 0) { pi++; if (pi == plan2.Length) return false; cur = plan2[pi]; left = (int)(FPS * (cur == "load" ? 5 : secs)); q0 = T; jx = cur == "walk" ? .5 : cur == "run" ? 1 : 0; if (cur == "auto") { Front(3, 5, 8, 11); down.Add(btn["AUTO"]); } if (cur == "stand") Front(6, 8); }
      double q = T - q0; string C = cur.ToUpper();
      if (btn.TryGetValue(C, out var bb) && C != "AUTO") { double e = C == "SLASH" ? 1.3 : C == "DASH" ? 1.2 : C == "JUMP" ? 1.8 : C == "WHITE CUT" ? 4.2 : C == "AIR CUTS" ? 6.4 : 3.4; double m = q % e; if (m < 1.5 / FPS) { if (C != "JUMP") Front(3, 4.5, 6); down.Add(bb); } }
      left--;
      int k = (int)(T * PHYS + 1e-7); if (kstep < 0) kstep = k - 1;
      while (kstep < k) { kstep++; walker.vy -= 9.8 * DT; walker.x += walker.vx * DT; walker.y += walker.vy * DT; if (walker.y < .14) { walker.y = .14; walker.vy = 0; }
        foreach (var e in W.Values) if (e.victim && e.valid) { e.x += e.vx * DT; e.y = Math.Max(.1, e.y + e.vy * DT); e.vx *= .85; e.vy = e.vy * .85 - .25; } }
      foreach (var i in living) W[i].hp = 100;
    }
    calls = 0; Inputs(); return true;
  }
  static Dictionary<string, string> btn = new();
  static async Task Main(string[] a) {
    CultureInfo.CurrentCulture = CultureInfo.InvariantCulture; string preamble = File.ReadAllText(a[0]), chip = File.ReadAllText(a[1]); TPS = double.Parse(a[3]); FPS = double.Parse(a[4]);
    var cfgL = File.ReadAllLines(a[2]); els = cfgL[3].Split(';', StringSplitOptions.RemoveEmptyEntries); foreach (var e0 in els) { var q = e0.Split('|'); btn[q[0]] = q[2]; }
    var pl = Environment.GetEnvironmentVariable("PLAN"); if (!string.IsNullOrEmpty(pl)) plan2 = pl.Split(','); var se = Environment.GetEnvironmentVariable("SECS"); if (!string.IsNullOrEmpty(se)) secs = double.Parse(se);
    st = LuaState.Create(); st.OpenStandardLibraries(); env = st.Environment; Setup();
    foreach (var o in cfgL[0].Split(' ', StringSplitOptions.RemoveEmptyEntries)) Add("Head", -30, 60, int.Parse(o));
    walker = Add("Plastic Plate", 0, .3); int hbi = 0;
    foreach (var d in cfgL[1].Split(' ', StringSplitOptions.RemoveEmptyEntries)) entIn[d] = (double)(d == "walker" ? walker : Add(d.StartsWith("hb") ? "Plastic Plate" : d, d.StartsWith("hb") ? -3 + hbi++ : 0, 3)).id;
    arrIn = cfgL[2].Split(' ', StringSplitOptions.RemoveEmptyEntries);
    env["__clock"] = Fn("__clock", (c, b) => R(c, b, (double)System.Diagnostics.Stopwatch.GetTimestamp() / System.Diagnostics.Stopwatch.Frequency * 1e9));
    env["__pre"] = Fn("__pre", (c, b) => R(c, b, Pre()));
    env["__done"] = Fn("__done", (c, b) => { if (!res.TryGetValue(cur, out var l)) res[cur] = l = new(); l.Add((N(c, 0), N(c, 1), calls, newPic)); return R(c, b); });
    bool by = a.Length > 5 && a[5] == "sys"; if (by) chip = Regex.Replace(chip, @"    local ok, err = pcall\(f, a\)\r?\n", "    local m0 = __clock()\n    local ok, err = pcall(f, a)\n    __rec(name, __clock() - m0)\n");
    await st.DoStringAsync(preamble, "@preamble"); if (a.Length > 5 && a[5] == "raw") { } else env["__entity_raw"] = LuaValue.Nil;
    if (Environment.GetEnvironmentVariable("LIST") == "objects") { env["__fa"] = raw["findAll"]; await st.DoStringAsync("do local f = __fa; __fa = nil; entity.findAll = function(a) local t = f(a); for i = 1, #t do t[i] = Entity(t[i]) end return t end end", "@list"); }
    await st.DoStringAsync(chip, "@chip");
    await st.DoStringAsync(@"if OnInit then OnInit() end
      while __pre() do while true do local rq, id = __nextspawn(); if not rq then break end; __dispatch_spawn(rq, { id }) end
        local m = __alloc(); local c0 = __clock(); OnTick(); local c1 = __clock(); m = __alloc() - m; __done(c1 - c0, m) end", "@bench");
    Console.WriteLine($"{Path.GetFileName(a[1])}: {TPS} ticks, {FPS} pictures a second | errors {logs.Count(l => l.Contains("error"))} " + string.Join(" / ", logs.Where(l => l.Contains("error")).Take(2)));
    foreach (var (p, l) in res) { double s1 = l.Count / TPS; var o = l.Select(q => q.ns / 1e6).OrderBy(q => q).ToList(); var cl = l.Where(q => q.first).Select(q => q.calls).OrderBy(q => q).ToList();
      Console.WriteLine($"   {p,-6} chip time a second {l.Sum(q => q.ns) / 1e6 / s1,6:F1} ms | memory a second {l.Sum(q => q.by) / 1024 / s1,6:F0} KB | game calls a second {l.Sum(q => q.calls) / s1,6:F0} | a tick: middle {o[o.Count / 2]:F2}, 99% under {o[(int)(o.Count * .99)]:F2}, slowest {o[^1]:F2} ms | most calls in a picture {cl[^1]}"); }
    if (by) foreach (var ph in new[] { "stand", "run", "storm", "auto" }) if (sysP.TryGetValue(ph, out var d)) Console.WriteLine($"   {ph}: " + string.Join(", ", d.OrderByDescending(q => q.Value).Take(12).Select(q => $"{q.Key} {q.Value / 1e6 / (res[ph].Count / TPS):F1}")));
  }
}
