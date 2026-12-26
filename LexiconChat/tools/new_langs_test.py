import sys, lupa.lua51 as lupa
L = lupa.LuaRuntime(encoding="utf-8")
def run(path, own=None):
    code = open(path, encoding="utf8").read()
    f = L.eval("function(src, name) local f, e = loadstring(src, name) if not f then error(e) end return f end")(code, path)
    f("LexiconChat", own)
own = L.table()
base = "/home/claude/addon/LexiconChat/"
OUT = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].endswith(".txt") else "/home/claude/out2"
for p in ["API.lua", "Data/English.lua", "Engine.lua", "Rules.lua", "Grammar.lua", "Morph.lua", "Syntax.lua", "Syntax2.lua"] + (["Syntax3.lua"] if __import__("os").path.exists(base + "Syntax3.lua") else []) + ["Combine.lua"]:
    run(base + p, own)
import os
run(f"{OUT}/LexiconChat/Data/Detect.lua", own)
run("/home/claude/out/LexiconChat_EN/Morph.lua")
NEW = ["IT","ID","ZH"]
for lang in NEW:
    for f in ["Hand","X2E","E2X","Words","Morph","Bidix"]:
        p = f"{OUT}/LexiconChat_{lang}/{f}.lua"
        if os.path.exists(p): run(p, own)
API = L.globals().LexiconChatAPI
for c in ["it","id","zh"]: assert API.FinishPack(API, c), c
cnt = {}
files = [a for a in sys.argv[1:] if a.endswith(".txt")] or ["samples7.txt"]
for path in files:
  for line in open(path, encoding="utf8"):
    line=line.rstrip("\n")
    if not line or line.startswith("#"): continue
    code, text = line.split(" ", 1)
    pairs = [("en",c) for c in ["it","id","zh"]] if code=="en>" else [(code,"en")]
    print("   ", text, "   [detect:", (API.Detect(API, text) or [None])[0] if code != "en>" else "", "]")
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
