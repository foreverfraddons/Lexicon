import glob, sys
import lupa.lua51 as lupa
L = lupa.LuaRuntime(encoding="utf-8")
def run(path, own=None):
    code = open(path, encoding="utf8").read()
    f = L.eval("function(src, name) local f, e = loadstring(src, name) if not f then error(e) end return f end")(code, path)
    f("LexiconChat", own)
own = L.table()
base = "/home/claude/addon/LexiconChat/"
for p in ["API.lua", "Data/Detect.lua", "Data/English.lua", "Engine.lua", "Rules.lua", "Grammar.lua"]: run(base + p, own)
for lang in ["ES","PT","FR","DE"]:
    for f in ["Hand","X2E","E2X","Words"]: run(f"/home/claude/out/LexiconChat_{lang}/{f}.lua", own)
API = L.globals().LexiconChatAPI
for c in ["es","pt","fr","de"]: assert API.FinishPack(API, c)
tests = sys.argv[1:] or []
def tr(t, f, to):
    r = API.Translate(API, t, f, to)
    return r
import json
for line in open("/home/claude/lexbuild/samples3.txt", encoding="utf8"):
    line=line.rstrip("\n")
    if not line or line.startswith("#"): continue
    code, text = line.split(" ", 1)
    d = API.Detect(API, text)
    if code == "en>":
        for c in ["es","pt","fr","de"]:
            res = API.Translate(API, text, "en", c)
            print(f"  EN>{c}: {res[0]}  {'~' if res[1].approx else ''}")
        print("   ", text); continue
    det = d[0] if isinstance(d, tuple) else d
    res = API.Translate(API, text, code, "en")
    st = res[1]
    print(f"[{code} det={det}] {text}\n    -> {res[0]}  ({st.known}/{st.total}{' ~' if st.approx else ''})")
for c, p in [("es","manan"),("es","grac"),("pt","obrig"),("pt","nao"),("fr","merc"),("de","danke"),("en","dung")]:
    print(c, p, list(API.Suggest(API, c, p, 3).values()))
for c, w in [("es","manana"),("es","gracais"),("pt","voce"),("pt","obrigadu"),("fr","francais"),("de","schwerd"),("en","teh")]:
    print("fix", c, w, API.Fix(API, c, w))
import time
t=time.time()
for i in range(200): API.Translate(API, "hola, buscamos tanque y healer para ZG, alguien tiene un grupo para la mazmorra?", "es", "en")
print("200 translations", round(time.time()-t,3), "s")
t=time.time()
for i in range(200): API.Detect(API, "hola, buscamos tanque y healer para ZG, alguien tiene un grupo para la mazmorra?")
print("200 detects", round(time.time()-t,3), "s")
print("lua mem KB", L.eval("collectgarbage('count')"))
