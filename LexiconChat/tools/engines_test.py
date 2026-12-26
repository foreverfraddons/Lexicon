import sys, lupa.lua51 as lupa
L = lupa.LuaRuntime(encoding="utf-8")
def run(path, own=None):
    code = open(path, encoding="utf8").read()
    f = L.eval("function(src, name) local f, e = loadstring(src, name) if not f then error(e) end return f end")(code, path)
    f("LexiconChat", own)
own = L.table()
base = "/home/claude/addon/LexiconChat/"
for p in ["API.lua", "Data/Detect.lua", "Data/English.lua", "Engine.lua", "Rules.lua", "Grammar.lua", "Morph.lua", "Syntax.lua", "Syntax2.lua", "Syntax3.lua", "Combine.lua"]:
    run(base + p, own)
run("/home/claude/out/LexiconChat_EN/Morph.lua")
for lang in ["ES","PT","FR","DE"]:
    for f in ["Hand","X2E","E2X","Words","Morph","Bidix"]: run(f"/home/claude/out/LexiconChat_{lang}/{f}.lua", own)
API = L.globals().LexiconChatAPI
for c in ["es","pt","fr","de"]: assert API.FinishPack(API, c)
cnt = {"grammar":0,"classic":0}
for path in sys.argv[1:]:
  for line in open(path, encoding="utf8"):
    line=line.rstrip("\n")
    if not line or line.startswith("#"): continue
    code, text = line.split(" ", 1)
    pairs = [("en",c) for c in ["es","pt","fr","de"]] if code=="en>" else [(code,"en")]
    print("   ", text)
    for f,t in pairs:
        r = API.Translate(API, text, f, t)
        st = r[1]
        eng = st.engine if st else "?"
        cnt[eng] = cnt.get(eng,0)+1
        alt = ""
        if st and st.classic and st.grammar and st.classic != st.grammar:
            other = st.classic if eng == "grammar" else st.grammar
            alt = f"   [other: {other}]"
        print(f"  {t if f=='en' else f}>{eng[0]}: {r[0]}{alt}")
print(cnt)
