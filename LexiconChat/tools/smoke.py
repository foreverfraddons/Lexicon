import sys, re
import lupa.lua51 as lupa
ADDON = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/addon"
MODE = sys.argv[2] if len(sys.argv) > 2 else "standalone"
L = lupa.LuaRuntime(encoding="utf-8")
load = L.eval("function(src, name) local f, e = loadstring(src, '@' .. name) if not f then error(e) end return f end")
def run(path, *args):
    return load(open(path, encoding="utf8").read(), path)(*args)
run("/home/claude/lexbuild/mock.lua")
G = L.globals()
fails = []
def check(cond, what):
    print(("  ok   " if cond else "  FAIL ") + what)
    if not cond: fails.append(what)

if MODE == "cc":
    # a small fake Command Center: its S, its UI kit (the real one), RegisterTool, AddCommand
    L.execute("""
      CommandCenter = { db = { global = { theme = "horde" } }, tools = {}, commands = {}, revs = {} }
      local S = CommandCenter
      local ev = CreateFrame("Frame"); local h = {}; local bus = {}
      function S:On(e, fn) h[e] = h[e] or {}; table.insert(h[e], fn) end
      function S:Listen(m, fn) bus[m] = bus[m] or {}; table.insert(bus[m], fn) end
      function S:Fire(m, ...) for _, f in ipairs(bus[m] or {}) do f(...) end end
      function S:FireEvent(e, ...) for _, f in ipairs(h[e] or {}) do f(e, ...) end end
      function S:RegisterTool(t) table.insert(self.tools, t); return true end
      function S:AddCommand(c, a, d, fn) self.commands[c] = fn end
      function S:ModuleRev(n, r) self.revs[n] = r end
      function S:Print(m) DEFAULT_CHAT_FRAME:AddMessage("CC: " .. tostring(m)) end
      function S.Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
      function S.Copy(t) return t end
      S.report = function(e) error(e) end
    """)
    run("/mnt/user-data/uploads/AddOns/CommandCenter/UI.lua", "CommandCenter", G.CommandCenter)

own = L.table()
toc = open(f"{ADDON}/LexiconChat/LexiconChat.toc").read()
files = [l.strip().replace("\\", "/") for l in toc.splitlines() if l.strip() and not l.startswith("#")]
for f in files: run(f"{ADDON}/LexiconChat/{f}", "LexiconChat", own)
import os as _os
for code in ["ES", "PT", "FR", "DE", "IT", "ID", "ZH", "EN"]:
    def make(code=code):
        def loader():
            pown = L.table()
            ptoc = open(f"{ADDON}/LexiconChat_{code}/LexiconChat_{code}.toc", encoding="utf8").read()
            for f in [l.strip() for l in ptoc.splitlines() if l.strip().endswith(".lua")]: run(f"{ADDON}/LexiconChat_{code}/{f}", f"LexiconChat_{code}", pown)
        return loader
    G.MOCK.loadable[f"LexiconChat_{code}"] = make()

S = own.S
if MODE == "cc":
    check(own.withCC == True, "runs inside Command Center")
    G.CommandCenter.FireEvent(G.CommandCenter, "PLAYER_LOGIN")
    check(len(list(G.CommandCenter.tools.values())) == 1 and G.CommandCenter.tools[1].label == "Lexicon", "registered the Lexicon tool")
    check(G.CommandCenter.revs["Lexicon"] == 6, "module revision 6")
    check(G.CommandCenter.commands["lexicon"] is not None, "/ccenter lexicon command")
else:
    check(own.withCC is None, "runs on its own")
    S.eventFrame.Fire(S.eventFrame, "OnEvent", "ADDON_LOADED", "LexiconChat")
    S.eventFrame.Fire(S.eventFrame, "OnEvent", "PLAYER_LOGIN")
    check(G.LexiconChat_MinimapButton is not None, "minimap button made")
    check(G.LexiconChatDB["global"]["lexicon"] is not None, "settings saved in LexiconChatDB.global.lexicon")

def chat(ev, msg, who, line):
    out = None
    for fn in G.MOCK.filters[ev].values():
        r = L.eval("function(fn, ev, m, w, id) return {fn(nil, ev, m, w, '', '', '', '', 0, 0, '', 0, id, 'guid')} end")(fn, ev, msg, who, line)
        if r[2] is not None: out = r[2]
    return out

r = chat("CHAT_MSG_CHANNEL", "hola, alguien tiene un grupo para la mazmorra?", "Pepe-Realm", 1)
check(r is None, "no pack yet: line unchanged")
pill = G.LexiconChat_Pill
check(pill is not None and pill.IsShown(pill), "pill shown: " + (pill.text.GetText(pill.text) if pill else "-"))
pill.load.Fire(pill.load, "OnClick", "LeftButton")
G.MOCK.RunTimers()
printed = list(G.MOCK.printed.values())
check(any("Spanish loaded" in str(p) for p in printed), "pack load message")
check(any("dungeon" in str(p) for p in printed), "replayed the earlier line: " + str([p for p in printed if "dungeon" in str(p)][:1]))
r = chat("CHAT_MSG_CHANNEL", "vendo espada rota muy barata", "Pepe-Realm", 2)
check(r and "broken sword" in r, "translated in chat: " + str(r))
r2 = chat("CHAT_MSG_CHANNEL", "vendo espada rota muy barata", "Pepe-Realm", 2)
check(r2 == r, "second chat frame uses the cache")
r = chat("CHAT_MSG_WHISPER", "ok vamos", "Pepe-Realm", 3)
check(r is not None, "short line from a known Spanish player: " + str(r))
r = chat("CHAT_MSG_GUILD", "anyone up for deadmines?", "Bob", 4)
check(r is None, "English left alone")
r = chat("CHAT_MSG_SAY", "салют, кто идёт в подземелье?", "Ivan", 5)
check(r is None and "Russian" in pill.text.GetText(pill.text), "Russian recognised, no pack: " + pill.text.GetText(pill.text))
r = chat("CHAT_MSG_PARTY", "vendo |cff1eff00|Hitem:2589::::::::1:::::::|h[Linen Cloth]|h|r muy barato, alguien quiere?", "Juan", 6)
check(r is not None and "|Hitem:2589" in r and r.count("[Linen Cloth]") == 2, "item links survive: " + str(r))

# chat box integration
eb = G.ChatFrame1EditBox
M = G.MOCK
def typ(t): M.Type(eb, t)
def key(k): M.Key(eb, k)
def txt(): return eb.GetText(eb)
def box(): return own.L._boxes[eb]
def rows(): 
    b_ = box(); return [r.text.GetText(r.text) for r in b_.list.rows.values() if r.IsShown(r)] if b_.list.IsShown(b_.list) else []
def strip(): b_ = box(); return b_.strip.text.GetText(b_.strip.text) if b_.strip.IsShown(b_.strip) else ""
check(box() is not None, "Lexicon attached to the chat box")
check(eb.GetTextInsets(eb)[1] > 13, "text stays clear of the buttons (right inset %s)" % eb.GetTextInsets(eb)[1])
G.SlashCmdList.LEXICONCHAT("es")
check(own.L.G()["mode"] == "to:es", "/lx es: English > Spanish")
check("ES" in box().pill.text.GetText(box().pill.text), "language button shows EN>ES: " + box().pill.text.GetText(box().pill.text))
typ("dung")
check("dungeon" in rows(), "suggestions under the box while typing: " + str(rows()))
key("DOWN")
check(txt() == "dungeon", "Down puts the first suggestion in the message: " + txt())
key("DOWN")
check(txt() == rows()[1], "Down again: second suggestion: " + txt())
key("UP"); key("UP")
check(txt() == "dung", "Up back to what I typed: " + txt())
r = G.ChatEdit_CustomTabPressed(eb)
check(r == True and txt() == "dungeon ", "Tab takes it: '" + txt() + "'")
eb.SetText(eb, "")
typ("i dont know teh ")
check(txt() == "I don't know the ", "autocorrect as I type: '" + txt() + "'")
typ("trainr ")
check(txt() == "I don't know the trainer ", "autocorrect a typo: '" + txt() + "'")
key("BACKSPACE")
check(txt() == "I don't know the trainr", "Backspace right after keeps my word: '" + txt() + "'")
eb.SetText(eb, ""); typ("can you invite me please")
check("me invitas" in strip() or "invitarme" in strip(), "preview strip above the box: " + strip())
sent = M.Send(eb)
check(sent in ("me invitas por favor", "puedes invitarme por favor"), "sent in Spanish: " + sent)
eb.SetText(eb, "u should of told me, your welcome")
box().chk.Fire(box().chk, "OnClick", "LeftButton")
check(txt() == "You should have told me, you're welcome", "check button: " + txt())
check("Fixed" in strip(), "strip says what was fixed: " + strip())
box().strip.undo.Fire(box().strip.undo, "OnClick")
check(txt() == "u should of told me, your welcome", "Undo puts it back")
own.L.SetMode("in:es"); eb.SetText(eb, ""); typ("manana ")
check(txt() == "mañana ", "writing Spanish: accent autocorrect: '" + txt() + "'")
check("tomorrow" in strip(), "means-line: " + strip())
own.L.SetMode("off"); eb.SetText(eb, ""); typ("hello there")
check(M.Send(eb) == "hello there", "off: English goes out as typed")
eb.SetAttribute(eb, "chatType", "WHISPER"); eb.SetAttribute(eb, "tellTarget", "Pepe-Realm")
eb.SetText(eb, ""); typ("thanks for the group")
check(M.Send(eb) == "gracias por el grupo", "whispering a Spanish player: Spanish automatically")
eb.SetAttribute(eb, "chatType", "SAY")
own.L.SetMode("to:es"); M.lockdown = True; eb.SetText(eb, ""); typ("thanks for the group")
check(M.Send(eb) == "thanks for the group", "chat locked: Lexicon leaves the message alone")
M.lockdown = False
eb.SetText(eb, "/w Bob hola")
check(M.Send(eb) == "/w Bob hola", "slash commands never touched")
# settings
G.SlashCmdList.LEXICONCHAT("settings")
w = G.LexiconChat_Settings
check(w is not None and w.IsShown(w), "settings window opens")
own.L.SetMode("off")
G.SlashCmdList.LEXICONCHAT("test bonjour, quelqu'un pour le donjon ?")
check(any("French" in str(p) for p in G.MOCK.printed.values()), "/lx test detects French")
check(any("for the dungeon" in str(p) for p in G.MOCK.printed.values()), "/lx test translates (loads French)")
# r6: Italian, Indonesian, Chinese
G.SlashCmdList.LEXICONCHAT("test qualcuno vuole fare le miniere della morte stasera?")
check(any("Italian" in str(p) for p in G.MOCK.printed.values()), "/lx test detects Italian")
r = chat("CHAT_MSG_CHANNEL", "有人今晚去死亡矿井吗？我们缺一个治疗和一个坦克", "Li-Realm", 20)
pill.load.Fire(pill.load, "OnClick", "LeftButton"); G.MOCK.RunTimers()
r = chat("CHAT_MSG_CHANNEL", "有人今晚去死亡矿井吗？我们缺一个治疗和一个坦克", "Li-Realm", 21)
check(r and "Deadmines" in r and "healer" in r, "Chinese line translated: " + str(r))
r = chat("CHAT_MSG_WHISPER", "ada yang mau main deadmines malam ini? kita butuh healer", "Budi-Realm", 22)
pill.load.Fire(pill.load, "OnClick", "LeftButton"); G.MOCK.RunTimers()
r = chat("CHAT_MSG_WHISPER", "ada yang mau main deadmines malam ini? kita butuh healer", "Budi-Realm", 23)
check(r and "Deadmines" in r and "tonight" in r, "Indonesian line translated: " + str(r))
eb.SetAttribute(eb, "chatType", "SAY")
G.SlashCmdList.LEXICONCHAT("zh")
eb.SetText(eb, ""); typ("thanks for the group")
sent = M.Send(eb)
check("谢谢" in sent, "sent in Chinese: " + sent)
G.SlashCmdList.LEXICONCHAT("it")
eb.SetText(eb, ""); typ("we killed the last boss")
sent = M.Send(eb)
check("abbiamo ucciso" in sent, "sent in Italian: " + sent)
own.L.SetMode("off")
G.SlashCmdList.LEXICONCHAT("help")
miss = sorted(G.MOCK.missing.keys())
print("globals not in the mock (should all be optional WoW APIs):", miss)
print("FAILS:", len(fails))
