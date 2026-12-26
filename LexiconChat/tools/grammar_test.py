exec(open('/home/claude/lexbuild/t.py').read().split("tests = sys.argv")[0].replace('"Engine.lua"]', '"Engine.lua", "Grammar.lua"]'))
for lang, t in [("en","i dont know where teh trainer is"),("en","u should of told me, your welcome"),("en","i need a apple and a hour lol"),
  ("en","can you help me with the the quest"),("en","thats alot of gold , im gonna buy it"),("en","where is the bank|cffffffff|Hitem:1|h[Linen Cloth]|h|r ok"),
  ("es","quieres venir manana a la mazmorra?"),("pt","voce vai na dungeon?"),("fr","je sais pas ou c'est"),("de","ich brauche hilfe bei der quest")]:
    r = API.Check(API, t, lang)
    ch = [ (c['from'], c['to']) for c in r[1].values()]
    print(lang, "|", t, "\n   ->", r[0], ch)
