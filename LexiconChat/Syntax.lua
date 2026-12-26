-- Lexicon - grammar engine ("syntax engine"), part 1: English -> Spanish / Portuguese / French / German.
-- Works next to the classic engine (Engine.lua + Rules.lua); Combine.lua runs both and keeps the better result.
-- Pipeline: words -> readings (Morph.lua) -> parts of speech in context -> phrases (noun, verb, prepositional)
--           -> clauses (subject, verb group, objects) -> target words generated from lemma + grammar tags.
local _, own = ...
local API = LexiconChatAPI
if not API then return end

local SY = {}
API.Syntax = SY
local MO = API.MorphEngine
local concat, insert, remove = table.concat, table.insert, table.remove
local function low(s) return API.Lower(s or "") end
local function set(list) local t = {}; for _, v in ipairs(list) do t[v] = true end; return t end
local function words(s) local t = {}; for w in (s or ""):gmatch("%S+") do t[#t + 1] = w end; return t end
local function capFirst(s)
  if not s or s == "" then return s end
  local b = s:byte(1)
  if b and b < 128 then return s:sub(1, 1):upper() .. s:sub(2) end
  return s
end

---------------------------------------------------------------------------
-- English: closed word classes
---------------------------------------------------------------------------
local EN_PRON = {
  i = { p = 1, n = "sg", c = "subj" }, me = { p = 1, n = "sg", c = "obj" }, you = { p = 2, n = "sg", c = "any" },
  u = { p = 2, n = "sg", c = "any" }, he = { p = 3, n = "sg", c = "subj", g = "m" }, him = { p = 3, n = "sg", c = "obj", g = "m" },
  she = { p = 3, n = "sg", c = "subj", g = "f" }, it = { p = 3, n = "sg", c = "any", g = "nt" },
  we = { p = 1, n = "pl", c = "subj" }, us = { p = 1, n = "pl", c = "obj" }, they = { p = 3, n = "pl", c = "subj" },
  them = { p = 3, n = "pl", c = "obj" }, ya = { p = 2, n = "sg", c = "any" },
}
local EN_INDEF = { someone = "someone", somebody = "someone", anyone = "anyone", anybody = "anyone", everyone = "everyone",
  everybody = "everyone", nobody = "nobody", noone = "nobody", something = "something", anything = "anything",
  nothing = "nothing", everything = "everything", who = "who", what = "what", people = nil, all = nil }
local EN_DET = {
  the = { k = "def" }, a = { k = "ind" }, an = { k = "ind" }, this = { k = "dem", near = true }, these = { k = "dem", near = true, n = "pl" },
  that = { k = "dem" }, those = { k = "dem", n = "pl" }, my = { k = "pos", p = 1, pn = "sg" }, your = { k = "pos", p = 2, pn = "sg" },
  ur = { k = "pos", p = 2, pn = "sg" }, his = { k = "pos", p = 3, pn = "sg", g = "m" }, her = { k = "pos", p = 3, pn = "sg", g = "f" },
  its = { k = "pos", p = 3, pn = "sg" }, our = { k = "pos", p = 1, pn = "pl" }, their = { k = "pos", p = 3, pn = "pl" },
  some = { k = "some" }, any = { k = "any" }, no = { k = "no" }, every = { k = "every" }, each = { k = "every" },
  all = { k = "all" }, another = { k = "another" }, many = { k = "many", n = "pl" }, few = { k = "few", n = "pl" },
  more = { k = "more" }, much = { k = "much" }, other = { k = "other" }, both = { k = "both", n = "pl" },
}
local EN_MODAL = { can = "can", could = "could", will = "will", would = "would", shall = "will", should = "should",
  may = "may", might = "might", must = "must", cannot = "can" }
local EN_BE = { am = { p = 1, n = "sg" }, is = { p = 3, n = "sg" }, are = { p = 0 }, was = { past = true, n = "sg" },
  were = { past = true }, be = { inf = true }, been = { pp = true }, being = { ger = true } }
local EN_HAVE = { have = {}, has = { p = 3 }, had = { past = true }, having = { ger = true } }
local EN_DO = { ["do"] = {}, does = { p = 3 }, did = { past = true } }
local EN_NEG = { ["not"] = true, never = "never" }
local EN_WH = { where = true, what = true, who = true, when = true, why = true, how = true, which = true, whose = true }
local EN_SUBORD = set({ "because", "if", "when", "while", "although", "since", "before", "after", "until", "unless", "once", "cuz", "cause", "coz", "bc", "whether" })
local EN_COORD = set({ "and", "or", "but", "so", "then", "nor" })
local EN_PREP = set({ "in", "on", "at", "to", "for", "with", "from", "by", "of", "about", "into", "onto", "over", "under",
  "after", "before", "without", "near", "behind", "between", "through", "across", "against", "around", "like", "inside",
  "outside", "during", "since", "until", "toward", "towards", "upon", "beside", "via", "per", "than" })
local EN_ADV_TIME = set({ "now", "today", "tonight", "tomorrow", "yesterday", "later", "soon", "again", "already", "still",
  "yet", "always", "never", "often", "sometimes", "here", "there", "too", "also", "just", "only", "really", "very",
  "maybe", "please", "pls", "plz", "first", "then", "ago", "away", "back", "anymore", "together", "almost", "even", "ever",
  "quickly", "fast", "slowly", "right", "well", "so", "rly", "srsly", "asap", "instead", "home" })
local EN_PREADV = set({ "very", "really", "so", "too", "quite", "pretty", "super", "rly", "extremely", "more", "less", "most", "least" })
local EN_INTJ = set({ "hi", "hello", "hey", "yo", "ok", "okay", "kk", "yes", "yeah", "yea", "yep", "no", "nope", "thanks", "thx",
  "ty", "lol", "lmao", "gg", "gz", "grats", "oops", "sorry", "please", "pls", "plz", "wow", "omg", "hmm", "brb", "afk", "np", "wb", "sure" })
-- verbs that take "to + verb": want to buy, need to go, try to help
local EN_CTRL = set({ "want", "need", "try", "like", "love", "hate", "start", "begin", "learn", "forget", "remember", "plan",
  "hope", "decide", "stop", "help", "go", "come", "have", "got", "prefer", "wish", "agree", "refuse", "manage", "promise" })
-- phrasal verbs: [english verb + particle] = { lang = { target verb, preposition kept (or nil), German case } }
local PHRASAL = {
  ["look for"] = { es = { "buscar" }, pt = { "procurar" }, fr = { "chercher" }, de = { "suchen" }, it = { "cercare" } },
  ["wait for"] = { es = { "esperar" }, pt = { "esperar" }, fr = { "attendre" }, de = { "warten", "auf", "acc" }, it = { "aspettare" } },
  ["ask for"] = { es = { "pedir" }, pt = { "pedir" }, fr = { "demander" }, de = { "fragen", "nach", "dat" }, it = { "chiedere" } },
  ["pay for"] = { es = { "pagar" }, pt = { "pagar" }, fr = { "payer" }, de = { "bezahlen" }, it = { "pagare" } },
  ["listen to"] = { es = { "escuchar" }, pt = { "ouvir" }, fr = { "écouter" }, de = { "zuhören" }, it = { "ascoltare" } },
  ["look at"] = { es = { "mirar" }, pt = { "olhar", "para" }, fr = { "regarder" }, de = { "ansehen" }, it = { "guardare" } },
  ["talk to"] = { es = { "hablar", "con" }, pt = { "falar", "com" }, fr = { "parler", "à" }, de = { "reden", "mit", "dat" }, it = { "parlare", "con" } },
  ["speak to"] = { es = { "hablar", "con" }, pt = { "falar", "com" }, fr = { "parler", "à" }, de = { "sprechen", "mit", "dat" }, it = { "parlare", "con" } },
  ["come back"] = { es = { "volver" }, pt = { "voltar" }, fr = { "revenir" }, de = { "zurückkommen" }, it = { "tornare" } },
  ["go back"] = { es = { "volver" }, pt = { "voltar" }, fr = { "retourner" }, de = { "zurückgehen" }, it = { "tornare" } },
  ["get back"] = { es = { "volver" }, pt = { "voltar" }, fr = { "revenir" }, de = { "zurückkommen" }, it = { "tornare" } },
  ["be back"] = { es = { "volver" }, pt = { "voltar" }, fr = { "revenir" }, de = { "zurückkommen" }, it = { "tornare" } },
  ["pick up"] = { es = { "recoger" }, pt = { "pegar" }, fr = { "ramasser" }, de = { "aufheben" }, it = { "raccogliere" } },
  ["give up"] = { es = { "rendirse" }, pt = { "desistir" }, fr = { "abandonner" }, de = { "aufgeben" }, it = { "arrendersi" } },
  ["show up"] = { es = { "aparecer" }, pt = { "aparecer" }, fr = { "arriver" }, de = { "auftauchen" }, it = { "arrivare" } },
  ["hurry up"] = { es = { "darse prisa" }, pt = { "se apressar" }, fr = { "se dépêcher" }, de = { "beeilen" }, it = { "sbrigarsi" } },
  ["find out"] = { es = { "averiguar" }, pt = { "descobrir" }, fr = { "découvrir" }, de = { "herausfinden" }, it = { "scoprire" } },
  ["log out"] = { es = { "desconectarse" }, pt = { "sair" }, fr = { "se déconnecter" }, de = { "ausloggen" }, it = { "disconnettersi" } },
  ["log in"] = { es = { "conectarse" }, pt = { "entrar" }, fr = { "se connecter" }, de = { "einloggen" }, it = { "connettersi" } },
  ["sign up"] = { es = { "apuntarse" }, pt = { "se inscrever" }, fr = { "s'inscrire" }, de = { "anmelden" }, it = { "iscriversi" } },
  ["team up"] = { es = { "agruparse" }, pt = { "se juntar" }, fr = { "se grouper" }, de = { "zusammentun" }, it = { "fare gruppo" } },
  ["group up"] = { es = { "agruparse" }, pt = { "se juntar" }, fr = { "se grouper" }, de = { "gruppieren" }, it = { "fare gruppo" } },
  ["help with"] = { es = { "ayudar", "con" }, pt = { "ajudar", "com" }, fr = { "aider", "avec" }, de = { "helfen", "bei", "dat" }, it = { "aiutare", "con" } },
}
local DE_PASS = { healer = "Heiler", healers = "Heiler", heal = "Heiler", tank = "Tank", tanks = "Tank" }
local KEEP_EN = set({ "tank", "tanks", "healer", "healers", "heal", "heals", "dps", "lf", "lfg", "lfm", "wts", "wtb", "wtt" })
local EN_CONTR = {
  ["don't"] = "do not", ["dont"] = "do not", ["doesn't"] = "does not", ["doesnt"] = "does not", ["didn't"] = "did not", ["didnt"] = "did not",
  ["can't"] = "can not", ["cant"] = "can not", ["cannot"] = "can not", ["couldn't"] = "could not", ["won't"] = "will not", ["wont"] = "will not",
  ["wouldn't"] = "would not", ["shouldn't"] = "should not", ["isn't"] = "is not", ["isnt"] = "is not", ["aren't"] = "are not",
  ["wasn't"] = "was not", ["weren't"] = "were not", ["haven't"] = "have not", ["hasn't"] = "has not", ["hadn't"] = "had not",
  ["i'm"] = "i am", ["im"] = "i am", ["you're"] = "you are", ["youre"] = "you are", ["we're"] = "we are", ["they're"] = "they are",
  ["he's"] = "he is", ["she's"] = "she is", ["it's"] = "it is", ["that's"] = "that is", ["thats"] = "that is",
  ["what's"] = "what is", ["whats"] = "what is", ["where's"] = "where is", ["wheres"] = "where is", ["who's"] = "who is",
  ["there's"] = "there is", ["theres"] = "there is", ["here's"] = "here is",
  ["i've"] = "i have", ["ive"] = "i have", ["you've"] = "you have", ["we've"] = "we have", ["they've"] = "they have",
  ["i'll"] = "i will", ["you'll"] = "you will", ["he'll"] = "he will", ["she'll"] = "she will", ["we'll"] = "we will",
  ["they'll"] = "they will", ["it'll"] = "it will", ["i'd"] = "i would", ["you'd"] = "you would", ["we'd"] = "we would",
  ["let's"] = "let us", ["lets"] = "let us", ["gonna"] = "going to", ["wanna"] = "want to", ["gotta"] = "have to",
  ["ain't"] = "is not",
}

---------------------------------------------------------------------------
-- Target languages: function words
---------------------------------------------------------------------------
local L = {}
L.es = {
  def = { m = { sg = "el", pl = "los" }, f = { sg = "la", pl = "las" } },
  ind = { m = { sg = "un", pl = "unos" }, f = { sg = "una", pl = "unas" } },
  dem = { m = { sg = "este", pl = "estos" }, f = { sg = "esta", pl = "estas" } },
  demfar = { m = { sg = "ese", pl = "esos" }, f = { sg = "esa", pl = "esas" } },
  pos = { [1] = { sg = { "mi", "mis" }, pl = { "nuestro", "nuestros", "nuestra", "nuestras" } }, [2] = { sg = { "tu", "tus" }, pl = { "vuestro", "vuestros", "vuestra", "vuestras" } }, [3] = { sg = { "su", "sus" }, pl = { "su", "sus" } } },
  qnt = { some = { "algún", "algunos", "alguna", "algunas" }, any = { "algún", "algunos", "alguna", "algunas" }, no = { "ningún", "ningunos", "ninguna", "ningunas" },
          every = { "cada", "cada", "cada", "cada" }, all = { "todo el", "todos los", "toda la", "todas las" }, another = { "otro", "otros", "otra", "otras" },
          many = { "mucho", "muchos", "mucha", "muchas" }, few = { "poco", "pocos", "poca", "pocas" }, more = { "más", "más", "más", "más" },
          much = { "mucho", "muchos", "mucha", "muchas" }, other = { "otro", "otros", "otra", "otras" }, both = { "ambos", "ambos", "ambas", "ambas" } },
  subj = { { "yo", "nosotros" }, { "tú", "ustedes" }, { "él", "ellos", f = "ella", fpl = "ellas", nt = "eso" } },
  dobj = { { "me", "nos" }, { "te", "los" }, { "lo", "los", f = "la", fpl = "las", nt = "lo" } },
  iobj = { { "me", "nos" }, { "te", "les" }, { "le", "les" } },
  stress = { { "mí", "nosotros" }, { "ti", "ustedes" }, { "él", "ellos", f = "ella", fpl = "ellas", nt = "eso" } },
  indef = { someone = "alguien", anyone = "alguien", everyone = "todos", nobody = "nadie", something = "algo", anything = "algo",
            nothing = "nada", everything = "todo", who = "quién", what = "qué" },
  neg = "no", dropSubj = { [1] = true, [2] = true, [4] = true, [5] = true },
  prep = { ["in"] = "en", on = "en", at = "en", to = "a", ["for"] = "para", with = "con", from = "de", by = "por", of = "de", about = "sobre",
           into = "en", over = "sobre", under = "debajo de", after = "después de", before = "antes de", without = "sin", near = "cerca de",
           behind = "detrás de", between = "entre", through = "por", against = "contra", around = "alrededor de", like = "como", during = "durante",
           since = "desde", ["until"] = "hasta", than = "que", inside = "dentro de", outside = "fuera de" },
  withMe = { [1] = { "conmigo", "con nosotros" }, [2] = { "contigo", "con ustedes" } },
  wh = { where = "dónde", what = "qué", who = "quién", when = "cuándo", why = "por qué", how = "cómo", which = "cuál" },
  cnj = { ["and"] = "y", ["or"] = "o", but = "pero", so = "así que", because = "porque", ["if"] = "si", when = "cuando", ["while"] = "mientras",
          although = "aunque", since = "desde que", before = "antes de que", after = "después de que", ["until"] = "hasta que", ["then"] = "luego", cuz = "porque", cause = "porque", bc = "porque", that = "que" },
  aux = { prog = "estar", perf = "haber", fut = "ir", futPrep = "a", can = "poder", must = "tener", mustPrep = "que", should = "deber", want = "querer", need = "necesitar" },
  ctrlPrep = { ir = "a", empezar = "a", comenzar = "a", aprender = "a", ayudar = "a", volver = "a", tener = "que", acabar = "de", dejar = "de", tratar = "de", olvidar = "", intentar = "" },
  thereIs = "hay", pastTense = "ifi", impfTense = "pii", presTense = "pri", condTense = "cni", subjTense = "prs",
  preAdj = set({ "bueno", "malo", "grande", "primero", "último", "otro", "mucho", "poco", "nuevo", "viejo", "mejor", "peor", "próximo", "pequeño", "mismo", "cada", "todo", "segundo", "tercero", "gran" }),
  apocope = { bueno = "buen", malo = "mal", grande = "gran", primero = "primer", tercero = "tercer", alguno = "algún", ninguno = "ningún" },
  ofNoun = "de",
}
L.pt = {
  def = { m = { sg = "o", pl = "os" }, f = { sg = "a", pl = "as" } },
  ind = { m = { sg = "um", pl = "uns" }, f = { sg = "uma", pl = "umas" } },
  dem = { m = { sg = "este", pl = "estes" }, f = { sg = "esta", pl = "estas" } },
  demfar = { m = { sg = "esse", pl = "esses" }, f = { sg = "essa", pl = "essas" } },
  pos = { [1] = { sg = { "meu", "meus", "minha", "minhas" }, pl = { "nosso", "nossos", "nossa", "nossas" } }, [2] = { sg = { "seu", "seus", "sua", "suas" }, pl = { "seu", "seus", "sua", "suas" } }, [3] = { sg = { "seu", "seus", "sua", "suas" }, pl = { "seu", "seus", "sua", "suas" } } },
  qnt = { some = { "algum", "alguns", "alguma", "algumas" }, any = { "algum", "alguns", "alguma", "algumas" }, no = { "nenhum", "nenhuns", "nenhuma", "nenhumas" },
          every = { "cada", "cada", "cada", "cada" }, all = { "todo o", "todos os", "toda a", "todas as" }, another = { "outro", "outros", "outra", "outras" },
          many = { "muito", "muitos", "muita", "muitas" }, few = { "pouco", "poucos", "pouca", "poucas" }, more = { "mais", "mais", "mais", "mais" },
          much = { "muito", "muitos", "muita", "muitas" }, other = { "outro", "outros", "outra", "outras" }, both = { "ambos", "ambos", "ambas", "ambas" } },
  subj = { { "eu", "nós" }, { "você", "vocês" }, { "ele", "eles", f = "ela", fpl = "elas", nt = "isso" } },
  dobj = { { "me", "nos" }, { "te", "vocês" }, { "o", "os", f = "a", fpl = "as", nt = "isso" } },
  iobj = { { "me", "nos" }, { "te", "vocês" }, { "lhe", "lhes" } },
  stress = { { "mim", "nós" }, { "você", "vocês" }, { "ele", "eles", f = "ela", fpl = "elas", nt = "isso" } },
  indef = { someone = "alguém", anyone = "alguém", everyone = "todo mundo", nobody = "ninguém", something = "algo", anything = "algo",
            nothing = "nada", everything = "tudo", who = "quem", what = "o que" },
  neg = "não", dropSubj = {},
  prep = { ["in"] = "em", on = "em", at = "em", to = "para", ["for"] = "para", with = "com", from = "de", by = "por", of = "de", about = "sobre",
           into = "em", over = "sobre", under = "debaixo de", after = "depois de", before = "antes de", without = "sem", near = "perto de",
           behind = "atrás de", between = "entre", through = "por", against = "contra", around = "em volta de", like = "como", during = "durante",
           since = "desde", ["until"] = "até", than = "que", inside = "dentro de", outside = "fora de" },
  withMe = { [1] = { "comigo", "com a gente" }, [2] = { "com você", "com vocês" } },
  wh = { where = "onde", what = "o que", who = "quem", when = "quando", why = "por que", how = "como", which = "qual" },
  cnj = { ["and"] = "e", ["or"] = "ou", but = "mas", so = "então", because = "porque", ["if"] = "se", when = "quando", ["while"] = "enquanto",
          although = "embora", since = "desde que", before = "antes que", after = "depois que", ["until"] = "até que", ["then"] = "depois", cuz = "porque", cause = "porque", bc = "porque", that = "que" },
  aux = { prog = "estar", perf = "ter", fut = "ir", futPrep = "", can = "poder", must = "ter", mustPrep = "que", should = "dever", want = "querer", need = "precisar" },
  ctrlPrep = { ir = "", ["começar"] = "a", aprender = "a", ajudar = "a", voltar = "a", ter = "que", acabar = "de", parar = "de", tentar = "", precisar = "" },
  thereIs = "tem", pastTense = "ifi", impfTense = "pii", presTense = "pri", condTense = "cni", subjTense = "prs",
  preAdj = set({ "ótimo", "bom", "mau", "grande", "primeiro", "último", "outro", "muito", "pouco", "novo", "velho", "melhor", "pior", "próximo", "mesmo", "cada", "todo", "segundo", "terceiro" }),
  apocope = {},
  ofNoun = "de",
}
L.it = {
  def = { m = { sg = "il", pl = "i" }, f = { sg = "la", pl = "le" } },
  ind = { m = { sg = "un", pl = "dei" }, f = { sg = "una", pl = "delle" } },
  dem = { m = { sg = "questo", pl = "questi" }, f = { sg = "questa", pl = "queste" } },
  demfar = { m = { sg = "quel", pl = "quei" }, f = { sg = "quella", pl = "quelle" } },
  pos = { [1] = { sg = { "il mio", "i miei", "la mia", "le mie" }, pl = { "il nostro", "i nostri", "la nostra", "le nostre" } },
          [2] = { sg = { "il tuo", "i tuoi", "la tua", "le tue" }, pl = { "il vostro", "i vostri", "la vostra", "le vostre" } },
          [3] = { sg = { "il suo", "i suoi", "la sua", "le sue" }, pl = { "il loro", "i loro", "la loro", "le loro" } } },
  qnt = { some = { "qualche", "alcuni", "qualche", "alcune" }, any = { "qualche", "alcuni", "qualche", "alcune" }, no = { "nessun", "nessun", "nessuna", "nessuna" },
          every = { "ogni", "ogni", "ogni", "ogni" }, all = { "tutto il", "tutti i", "tutta la", "tutte le" }, another = { "un altro", "altri", "un'altra", "altre" },
          many = { "molto", "molti", "molta", "molte" }, few = { "poco", "pochi", "poca", "poche" }, more = { "più", "più", "più", "più" },
          much = { "molto", "molti", "molta", "molte" }, other = { "altro", "altri", "altra", "altre" }, both = { "entrambi", "entrambi", "entrambe", "entrambe" } },
  subj = { { "io", "noi" }, { "tu", "voi" }, { "lui", "loro", f = "lei", fpl = "loro", nt = "questo" } },
  dobj = { { "mi", "ci" }, { "ti", "vi" }, { "lo", "li", f = "la", fpl = "le", nt = "lo" } },
  iobj = { { "mi", "ci" }, { "ti", "vi" }, { "gli", "gli" } },
  stress = { { "me", "noi" }, { "te", "voi" }, { "lui", "loro", f = "lei", fpl = "loro", nt = "questo" } },
  indef = { someone = "qualcuno", anyone = "qualcuno", everyone = "tutti", nobody = "nessuno", something = "qualcosa", anything = "qualcosa",
            nothing = "niente", everything = "tutto", who = "chi", what = "cosa" },
  neg = "non", dropSubj = { [1] = true, [2] = true, [4] = true, [5] = true },
  prep = { ["in"] = "in", on = "su", at = "a", to = "a", ["for"] = "per", with = "con", from = "da", by = "da", of = "di", about = "su",
           into = "in", over = "sopra", under = "sotto", after = "dopo", before = "prima di", without = "senza", near = "vicino a",
           behind = "dietro", between = "tra", through = "attraverso", against = "contro", around = "intorno a", like = "come", during = "durante",
           since = "da", ["until"] = "fino a", than = "di", inside = "dentro", outside = "fuori da" },
  wh = { where = "dove", what = "cosa", who = "chi", when = "quando", why = "perché", how = "come", which = "quale" },
  cnj = { ["and"] = "e", ["or"] = "o", but = "ma", so = "quindi", because = "perché", ["if"] = "se", when = "quando", ["while"] = "mentre",
          although = "anche se", since = "da quando", before = "prima che", after = "dopo che", ["until"] = "finché", ["then"] = "poi", cuz = "perché", cause = "perché", bc = "perché", that = "che" },
  aux = { prog = "stare", perf = "avere", fut = nil, futPrep = "", can = "potere", must = "dovere", mustPrep = "", should = "dovere", want = "volere", need = "avere bisogno" },
  ctrlPrep = { andare = "a", venire = "a", cominciare = "a", iniziare = "a", imparare = "a", aiutare = "a", provare = "a", riuscire = "a", continuare = "a", tornare = "a",
               finire = "di", smettere = "di", cercare = "di", dimenticare = "di", decidere = "di", ["avere bisogno"] = "di", sperare = "di", volere = "", potere = "", dovere = "", sapere = "" },
  thereIs = "c'è", pastTense = "pc", impfTense = "pii", presTense = "pri", condTense = "cni", subjTense = "prs",
  preAdj = set({ "buono", "cattivo", "grande", "primo", "ultimo", "altro", "molto", "poco", "nuovo", "vecchio", "migliore", "peggiore", "prossimo", "piccolo", "stesso", "ogni", "tutto", "secondo", "terzo", "bello", "bravo" }),
  apocope = { buono = "buon", grande = "gran", bello = "bel" },
  ofNoun = "di",
  -- verbs that take "essere" in the passato prossimo (the participle then agrees)
  etre = set({ "andare", "venire", "arrivare", "partire", "tornare", "uscire", "entrare", "morire", "nascere", "restare", "rimanere", "stare", "diventare",
               "essere", "cadere", "salire", "scendere", "riuscire", "succedere", "piacere", "servire", "sembrare" }),
}
L.fr = {
  def = { m = { sg = "le", pl = "les" }, f = { sg = "la", pl = "les" } },
  ind = { m = { sg = "un", pl = "des" }, f = { sg = "une", pl = "des" } },
  dem = { m = { sg = "ce", pl = "ces" }, f = { sg = "cette", pl = "ces" } },
  demfar = { m = { sg = "ce", pl = "ces" }, f = { sg = "cette", pl = "ces" } },
  pos = { [1] = { sg = { "mon", "mes", "ma", "mes" }, pl = { "notre", "nos", "notre", "nos" } }, [2] = { sg = { "ton", "tes", "ta", "tes" }, pl = { "votre", "vos", "votre", "vos" } }, [3] = { sg = { "son", "ses", "sa", "ses" }, pl = { "leur", "leurs", "leur", "leurs" } } },
  qnt = { some = { "du", "des", "de la", "des" }, any = { "du", "des", "de la", "des" }, no = { "aucun", "aucuns", "aucune", "aucunes" },
          every = { "chaque", "chaque", "chaque", "chaque" }, all = { "tout le", "tous les", "toute la", "toutes les" }, another = { "un autre", "d'autres", "une autre", "d'autres" },
          many = { "beaucoup de", "beaucoup de", "beaucoup de", "beaucoup de" }, few = { "peu de", "peu de", "peu de", "peu de" }, more = { "plus de", "plus de", "plus de", "plus de" },
          much = { "beaucoup de", "beaucoup de", "beaucoup de", "beaucoup de" }, other = { "autre", "autres", "autre", "autres" }, both = { "les deux", "les deux", "les deux", "les deux" } },
  subj = { { "je", "nous" }, { "tu", "vous" }, { "il", "ils", f = "elle", fpl = "elles", nt = "ça" } },
  dobj = { { "me", "nous" }, { "te", "vous" }, { "le", "les", f = "la", fpl = "les", nt = "le" } },
  iobj = { { "me", "nous" }, { "te", "vous" }, { "lui", "leur" } },
  stress = { { "moi", "nous" }, { "toi", "vous" }, { "lui", "eux", f = "elle", fpl = "elles", nt = "ça" } },
  indef = { someone = "quelqu'un", anyone = "quelqu'un", everyone = "tout le monde", nobody = "personne", something = "quelque chose",
            anything = "quelque chose", nothing = "rien", everything = "tout", who = "qui", what = "quoi" },
  neg = "ne", dropSubj = {},
  prep = { ["in"] = "dans", on = "sur", at = "à", to = "à", ["for"] = "pour", with = "avec", from = "de", by = "par", of = "de", about = "sur",
           into = "dans", over = "sur", under = "sous", after = "après", before = "avant", without = "sans", near = "près de",
           behind = "derrière", between = "entre", through = "par", against = "contre", around = "autour de", like = "comme", during = "pendant",
           since = "depuis", ["until"] = "jusqu'à", than = "que", inside = "dans", outside = "dehors" },
  withMe = {},
  wh = { where = "où", what = "quoi", who = "qui", when = "quand", why = "pourquoi", how = "comment", which = "quel" },
  cnj = { ["and"] = "et", ["or"] = "ou", but = "mais", so = "donc", because = "parce que", ["if"] = "si", when = "quand", ["while"] = "pendant que",
          although = "bien que", since = "depuis que", before = "avant que", after = "après que", ["until"] = "jusqu'à ce que", ["then"] = "puis", cuz = "parce que", cause = "parce que", bc = "parce que", that = "que" },
  aux = { prog = nil, perf = "avoir", fut = "aller", futPrep = "", can = "pouvoir", must = "devoir", mustPrep = "", should = "devoir", want = "vouloir", need = "avoir" },
  ctrlPrep = { aller = "", commencer = "à", apprendre = "à", aider = "à", essayer = "de", finir = "de", ["arrêter"] = "de", venir = "de", oublier = "de", ["décider"] = "de", vouloir = "", pouvoir = "", devoir = "", aimer = "", ["préférer"] = "" },
  thereIs = "il y a", pastTense = "pc", impfTense = "pii", presTense = "pri", condTense = "cni", subjTense = "prs",
  preAdj = set({ "bon", "mauvais", "grand", "petit", "nouveau", "vieux", "premier", "dernier", "autre", "même", "beau", "jeune", "gros", "meilleur", "prochain", "super", "vrai", "seul" }),
  apocope = {},
  etre = set({ "aller", "venir", "revenir", "devenir", "partir", "sortir", "arriver", "mourir", "rester", "tomber", "entrer", "rentrer", "naître", "monter", "descendre", "retourner" }),
  ofNoun = "de",
}
L.de = {
  def = { nom = { m = "der", f = "die", nt = "das", pl = "die" }, acc = { m = "den", f = "die", nt = "das", pl = "die" }, dat = { m = "dem", f = "der", nt = "dem", pl = "den" } },
  ind = { nom = { m = "ein", f = "eine", nt = "ein" }, acc = { m = "einen", f = "eine", nt = "ein" }, dat = { m = "einem", f = "einer", nt = "einem" } },
  kein = { nom = { m = "kein", f = "keine", nt = "kein", pl = "keine" }, acc = { m = "keinen", f = "keine", nt = "kein", pl = "keine" }, dat = { m = "keinem", f = "keiner", nt = "keinem", pl = "keinen" } },
  dem = { nom = { m = "dieser", f = "diese", nt = "dieses", pl = "diese" }, acc = { m = "diesen", f = "diese", nt = "dieses", pl = "diese" }, dat = { m = "diesem", f = "dieser", nt = "diesem", pl = "diesen" } },
  posStem = { [1] = { sg = "mein", pl = "unser" }, [2] = { sg = "dein", pl = "euer" }, [3] = { sg = "sein", f = "ihr", pl = "ihr" } },
  posEnd = { nom = { m = "", f = "e", nt = "", pl = "e" }, acc = { m = "en", f = "e", nt = "", pl = "e" }, dat = { m = "em", f = "er", nt = "em", pl = "en" } },
  pron = { [1] = { sg = { nom = "ich", acc = "mich", dat = "mir" }, pl = { nom = "wir", acc = "uns", dat = "uns" } },
           [2] = { sg = { nom = "du", acc = "dich", dat = "dir" }, pl = { nom = "ihr", acc = "euch", dat = "euch" } },
           [3] = { m = { nom = "er", acc = "ihn", dat = "ihm" }, f = { nom = "sie", acc = "sie", dat = "ihr" }, nt = { nom = "es", acc = "es", dat = "ihm" }, pl = { nom = "sie", acc = "sie", dat = "ihnen" } } },
  indef = { someone = "jemand", anyone = "jemand", everyone = "alle", nobody = "niemand", something = "etwas", anything = "etwas",
            nothing = "nichts", everything = "alles", who = "wer", what = "was" },
  prep = { ["in"] = "in", on = "auf", at = "bei", to = "zu", ["for"] = "für", with = "mit", from = "von", by = "von", of = "von", about = "über",
           into = "in", over = "über", under = "unter", after = "nach", before = "vor", without = "ohne", near = "bei", behind = "hinter",
           between = "zwischen", through = "durch", against = "gegen", around = "um", like = "wie", during = "während", since = "seit", ["until"] = "bis", than = "als", inside = "in", outside = "außerhalb" },
  prepCase = { mit = "dat", von = "dat", zu = "dat", bei = "dat", nach = "dat", aus = "dat", seit = "dat", ["gegenüber"] = "dat",
               ["für"] = "acc", durch = "acc", gegen = "acc", ohne = "acc", um = "acc", bis = "acc",
               ["in"] = "dat", auf = "dat", ["über"] = "dat", unter = "dat", vor = "dat", hinter = "dat", neben = "dat", zwischen = "dat", an = "dat", ["während"] = "dat", ["außerhalb"] = "dat", wie = "nom", als = "nom" },
  wh = { where = "wo", what = "was", who = "wer", when = "wann", why = "warum", how = "wie", which = "welche" },
  cnj = { ["and"] = "und", ["or"] = "oder", but = "aber", so = "also", because = "weil", ["if"] = "wenn", when = "wenn", ["while"] = "während",
          although = "obwohl", since = "seit", before = "bevor", after = "nachdem", ["until"] = "bis", ["then"] = "dann", cuz = "weil", cause = "weil", bc = "weil", that = "dass", whether = "ob" },
  sub = set({ "weil", "wenn", "während", "obwohl", "seit", "bevor", "nachdem", "bis", "dass", "ob" }),
  aux = { perf = "haben", fut = "werden", can = "können", must = "müssen", should = "sollen", want = "wollen", need = "müssen" },
  modal = set({ "können", "müssen", "sollen", "wollen", "dürfen", "mögen", "werden" }),
  sein = set({ "sein", "werden", "gehen", "kommen", "sterben", "fahren", "laufen", "fallen", "rennen", "bleiben", "fliegen", "reisen", "springen", "passieren", "fliehen", "wachsen", "aufstehen", "ankommen", "zurückkommen", "losgehen", "weggehen", "einsteigen", "aussteigen" }),
  datVerb = set({ "helfen", "danken", "folgen", "antworten", "gehören", "gefallen", "glauben", "gratulieren", "schaden", "vertrauen", "zuhören", "fehlen", "passen", "schmecken" }),
  ditrans = set({ "geben", "schicken", "zeigen", "sagen", "bringen", "kaufen", "verkaufen", "schenken", "leihen", "erklären", "senden", "erzählen", "schreiben", "holen", "machen" }),
  sep = { "zurück", "weiter", "zusammen", "vorbei", "heraus", "herein", "hinaus", "hinein", "an", "ab", "auf", "aus", "ein", "mit", "nach", "vor", "weg", "zu", "los", "fest", "her", "hin", "dabei", "dazu", "um", "bei" },
  thereIs = "es gibt", pastTense = "perf",
}

---------------------------------------------------------------------------
-- English analysis: readings and part of speech in context
---------------------------------------------------------------------------
local function readingsEN(k)
  local r = MO.Analyze("en", k)
  local has = {}
  for _, a in ipairs(r) do has[a.pos] = has[a.pos] or a end
  return r, has
end

-- word list from text: { s = surface, k = lowercase, sep = true for gaps }
local function enWords(text)
  local items = API.Tokens(text)
  items = API.ExpandEnglish(items)
  local out = {}
  for _, it in ipairs(items) do
    if it.sep then out[#out + 1] = { sep = true, s = it.s, hard = it.hard }
    else
      local x = EN_CONTR[it.k]
      if x then
        local first = true
        for w in x:gmatch("%S+") do
          out[#out + 1] = { s = first and it.s:sub(1, 1):match("%u") and capFirst(w) or w, k = w, contr = true }
          first = false
        end
      else
        out[#out + 1] = { s = it.s, k = it.k }
      end
    end
  end
  return out
end
SY.enWords = enWords

local function isPunct(it) return it.sep and it.s:find("[,;:%.!%?]") end

-- choose one reading per word, using the words around it
local function tagEnglish(ws, lang)
  local en = API.English()
  local wi = {}
  for i, w in ipairs(ws) do if not w.sep then wi[#wi + 1] = i end end
  local PUNCT = { cat = "punct" }
  for n, i in ipairs(wi) do
    local w = ws[i]
    local k = w.k
    local prev, nxt = ws[wi[n - 1] or 0], ws[wi[n + 1] or 0]
    if prev then
      for g = wi[n - 1] + 1, i - 1 do if ws[g].s:find("[,;:%.!%?]") then prev = PUNCT end end
    end
    if nxt then
      for g = i + 1, wi[n + 1] - 1 do if ws[g].s:find("[,;:%.!%?]") then nxt = nil end end
    end
    local r, has = readingsEN(k)
    w.readings = r
    if w.frozen and prev and (prev.cat == "det" or prev.cat == "adj" or prev.cat == "num") then
      w.cat = "n"; w.lemma = w.k; w.fixed = w.frozenOut; w.pl = (w.k or ""):find("s$") and true or false
    elseif w.frozen then
      w.cat = "frozen"
    elseif EN_PRON[k] and not (k == "her" and nxt and nxt.k and (function() local _, h2 = readingsEN(nxt.k); return (h2.n or h2.adj) and not EN_PREP[nxt.k] end)()) then
      w.cat = "pron"; w.pr = EN_PRON[k]
    elseif EN_DET[k] and not (k == "that" and (not nxt or nxt.k == nil or EN_BE[nxt.k] or EN_MODAL[nxt.k] or EN_PREP[nxt.k])) then
      w.cat = "det"; w.det = EN_DET[k]
      if (k == "that" or k == "this") and nxt then
        local _, h2 = readingsEN(nxt.k or "")
        if not (h2.n or h2.adj or h2.num) then w.cat = "pron"; w.pr = { p = 3, n = "sg", c = "any", g = "nt", dem = true } end
      end
    elseif (k == "that" or k == "this") then
      w.cat = "pron"; w.pr = { p = 3, n = "sg", c = "any", g = "nt", dem = true }
    elseif EN_INDEF[k] then
      w.cat = "indef"; w.indef = EN_INDEF[k]
    elseif EN_WH[k] then w.cat = "wh"
    elseif EN_MODAL[k] then w.cat = "modal"; w.modal = EN_MODAL[k]
    elseif EN_BE[k] then w.cat = "be"; w.be = EN_BE[k]
    elseif EN_HAVE[k] then w.cat = "have"; w.hv = EN_HAVE[k]
    elseif EN_DO[k] then w.cat = "do"; w.dv = EN_DO[k]
    elseif EN_NEG[k] then w.cat = "neg"
    elseif k == "to" then
      w.cat = "to"
      if nxt and (EN_DET[nxt.k] or EN_INDEF[nxt.k] or (nxt.k or ""):find("^%d") or (EN_PRON[nxt.k] and EN_PRON[nxt.k].c ~= "subj")) then w.cat = "prep" end
      if nxt and not EN_DET[nxt.k] then
        local _, h2 = readingsEN(nxt.k or "")
        if (h2.n or h2.np) and not h2.vblex then w.cat = "prep" end
        if #(MO.Analyze("en", nxt.k or "")) == 0 then w.cat = "prep" end
      end
    elseif EN_SUBORD[k] and not (k == "since" or k == "before" or k == "after" or k == "until") then w.cat = "sub"
    elseif EN_COORD[k] then w.cat = "coord"
    elseif k == "please" or k == "pls" or k == "plz" or k == "pl0x" then w.cat = "adv"; w.lemma = k
    elseif k:find("^lxk%d+z$") then w.cat = "name"
    elseif k:find("^%d") then w.cat = "num"
    elseif EN_INTJ[k] and k ~= "no" and k ~= "please" and k ~= "pls" and k ~= "plz" and (not prev or prev.cat == "punct" or prev.cat == "intj") then w.cat = "intj"
    elseif ({ lf = 1, lfg = 1, lfm = 1, wts = 1, wtb = 1, wtt = 1, lf1m = 1, lf2m = 1, lf3m = 1, lf4m = 1 })[k] then w.cat = "keep"
    elseif en.pass[k] and (not has.vblex or KEEP_EN[k]) then w.cat = "name"
    elseif #r == 0 and lang and API.HandLookup("en", lang, k) then
      w.cat = "n"; w.lemma = k; w.handWord = true
    else
      -- open classes: decide from context
      local pc = prev and prev.cat
      local cands = {}
      if has.n then cands.n = true end
      if has.vblex then cands.v = true end
      if has.adj then cands.adj = true end
      if has.adv or has.preadv then cands.adv = true end
      if has.pr then cands.pr = true end
      if has.num then cands.num = true end
      if has.ij then cands.ij = true end
      if has.np then cands.np = true end
      local pick
      local nk = nxt and nxt.k
      local _, nh = readingsEN(nk or "")
      local afterVerbMarker = pc == "to" or pc == "modal" or pc == "do" or (pc == "neg" and prev.afterAux)
      local clauseStart = (pc == nil or pc == "punct" or pc == "coord" or pc == "sub" or pc == "intj" or (pc == "adv" and EN_ADV_TIME[prev.k]))
      local subjBefore = (pc == "pron" and prev.pr and prev.pr.c ~= "obj") or pc == "indef" or ((pc == "n" or pc == "name") and prev.subjNP)
      local finiteForm = has.vblex and (k:find("[^s]s$") or k:find("ed$")) or false
      for _, a in ipairs(r) do if a.pos == "vblex" and (a.t.past or a.t.p3) then finiteForm = true end end
      if cands.adv and EN_ADV_TIME[k] and nh.vblex and (pc == "pron" or pc == "indef" or pc == "n" or pc == "name") then pick = "adv"
      elseif EN_PREP[k] and cands.pr then pick = "pr"
      elseif cands.num and not cands.v then pick = "num"
      elseif cands.v and afterVerbMarker then pick = "v"
      elseif cands.v and pc == "be" and k:find("ing$") then pick = "v"
      elseif cands.v and pc == "have" and (has.vblex.t.pp or finiteForm) then pick = "v"
      elseif cands.v and subjBefore and (pc ~= "n" or finiteForm) then pick = "v"
      elseif (pc == "det" or pc == "adj" or pc == "num") and (cands.n or cands.adj) then
        if cands.adj and cands.n then pick = (nh.n and not nh.vblex) and "adj" or "n"
        elseif cands.adj then pick = "adj" else pick = "n" end
      elseif cands.n and (pc == "v" or pc == "pr" or pc == "prep") then pick = (cands.adj and nh.n) and "adj" or "n"
      elseif cands.v and clauseStart and (has.vblex.t.inf or has.vblex.t.imp) and (not cands.adj or nh.pr or nh.prn) and not (nh.vblex and not nh.n and not nh.prn) then pick = "v"
      elseif cands.adj and (pc == "be" or pc == "adv" or pc == "neg") then pick = "adj"
      elseif cands.adv and not cands.n and not cands.adj then pick = "adv"
      elseif cands.adj and (nh.n or nh.adj) and not cands.v then pick = "adj"
      elseif cands.n and not cands.v then pick = cands.adj and ((nh.n) and "adj" or "n") or "n"
      elseif cands.adj then pick = "adj"
      elseif cands.v and cands.n then pick = "n"
      elseif cands.v then pick = "v"
      elseif cands.adv then pick = "adv"
      elseif cands.pr then pick = "pr"
      elseif cands.ij then pick = "ij"
      elseif cands.np then pick = "name"
      end
      if EN_INTJ[k] and (pc == nil or pc == "punct" or pc == "intj") and not pick then pick = "ij" end
      if not pick then pick = en.pass[k] and "name" or "unk" end
      if pick == "pr" then w.cat = "prep"
      elseif pick == "ij" then w.cat = "intj"
      else w.cat = pick end
      if w.cat == "v" then
        -- the reading that fits: after to / modal / do -> infinitive
        local best
        for _, a in ipairs(r) do
          if a.pos == "vblex" then
            if afterVerbMarker and a.t.inf then best = a break end
            if not best then best = a end
          end
        end
        if afterVerbMarker then w.vform = "inf"
        elseif best and (best.t.past) then w.vform = "past"
        elseif best and best.t.pp and pc == "have" then w.vform = "pp"
        elseif k:find("ing$") and has.vblex and (has.vblex.t.ger or has.vblex.t.pprs) then w.vform = "ger"
        elseif best and best.t.p3 then w.vform = "p3"
        elseif best and best.t.pp and not best.t.past then w.vform = "pp"
        else w.vform = "base" end
        for _, a in ipairs(r) do if a.pos == "vblex" then w.lemma = a.lemma break end end
        if not afterVerbMarker and pc ~= "be" then
          for _, a in ipairs(r) do if a.pos == "vblex" and a.t.past then w.vform = (pc == "have") and "pp" or "past"; w.lemma = a.lemma break end end
        end
      elseif w.cat == "n" then
        for _, a in ipairs(r) do if a.pos == "n" then w.lemma = a.lemma; w.pl = a.t.pl and true or false break end end
      elseif w.cat == "adj" then
        for _, a in ipairs(r) do if a.pos == "adj" then w.lemma = a.lemma; w.comp = a.t.comp; w.sup = a.t.sup break end end
      elseif w.cat == "adv" then
        for _, a in ipairs(r) do if a.pos == "adv" or a.pos == "preadv" then w.lemma = a.lemma break end end
      end
      w.lemma = w.lemma or k
    end
    if w.cat == "neg" and prev and (prev.cat == "do" or prev.cat == "modal" or prev.cat == "be" or prev.cat == "have") then w.afterAux = true end
    if (w.cat == "n" or w.cat == "name") and (not prev or prev.cat ~= "prep") then w.subjNP = true end
    if w.cat == "det" or w.cat == "n" or w.cat == "adj" then
      if prev and prev.cat == "det" then w.subjNP = true end
    end
  end
end

---------------------------------------------------------------------------
-- phrases and clauses
---------------------------------------------------------------------------
-- unit kinds: np, vp, pp, adv, wh, coord, sub, intj, frozen, punct, name, to
local function nextWord(ws, i)
  local j = i + 1
  while ws[j] and ws[j].sep and ws[j].s:find("^%s+$") do j = j + 1 end
  if ws[j] and not ws[j].sep then return ws[j] end
end
local function chunkEnglish(ws)
  local units = {}
  local i = 1
  local function peek(j) return ws[j] end
  while i <= #ws do
    local w = ws[i]
    if w.sep then
      units[#units + 1] = { kind = "punct", s = w.s, hard = w.hard }
      i = i + 1
    elseif w.cat == "frozen" then
      units[#units + 1] = { kind = "frozen", s = w.frozenOut, src = w.k, head = w.frozenHead, imp = w.frozenImp }
      i = i + 1
    elseif w.cat == "det" or w.cat == "adj" or w.cat == "n" or w.cat == "num" or w.cat == "name" or w.cat == "unk"
      or (w.cat == "adv" and EN_PREADV[w.k] and nextWord(ws, i) and nextWord(ws, i).cat == "adj") then
      -- noun phrase: det? (preadv? adj)* noun* | pronoun-like name
      local np = { kind = "np", adjs = {}, nouns = {}, toks = {} }
      local j = i
      while ws[j] and not ws[j].sep and (ws[j].cat == "det") do np.det = np.det or ws[j].det; np.detw = ws[j].k; j = j + 1; if ws[j] and ws[j].sep and ws[j].s == " " then j = j + 1 end end
      local function skipSp() while ws[j] and ws[j].sep and ws[j].s:find("^%s+$") do j = j + 1 end end
      skipSp()
      if ws[j] and ws[j].cat == "num" then np.num = ws[j].s; np.numk = ws[j].k; j = j + 1; skipSp() end
      while ws[j] and not ws[j].sep and (ws[j].cat == "adj" or (ws[j].cat == "adv" and EN_PREADV[ws[j].k] and nextWord(ws, j) and nextWord(ws, j).cat == "adj")) do
        if ws[j].cat == "adv" then np.adjs[#np.adjs + 1] = { adv = ws[j].k }
        else np.adjs[#np.adjs + 1] = { lemma = ws[j].lemma, comp = ws[j].comp, k = ws[j].k } end
        j = j + 1; skipSp()
      end
      while ws[j] and not ws[j].sep and (ws[j].cat == "n" or ws[j].cat == "name" or ws[j].cat == "unk") do
        np.nouns[#np.nouns + 1] = { lemma = ws[j].lemma or ws[j].k, pl = ws[j].pl, k = ws[j].k, s = ws[j].s, name = ws[j].cat ~= "n", fixed = ws[j].fixed }
        j = j + 1
        local save = j
        skipSp()
        if not (ws[j] and not ws[j].sep and (ws[j].cat == "n" or ws[j].cat == "name" or ws[j].cat == "unk")) then j = save break end
      end
      if j == i then
        units[#units + 1] = { kind = "adv", k = w.k, lemma = w.lemma }
        i = i + 1
      else
        -- trailing spaces stay outside
        if #np.nouns == 0 and #np.adjs > 0 and not np.det then
          -- predicate adjectives ("is very cheap")
          np.kind = "ap"
        end
        units[#units + 1] = np
        i = j
      end
    elseif w.cat == "pron" then
      units[#units + 1] = { kind = "np", pron = w.pr, k = w.k }
      i = i + 1
    elseif w.cat == "indef" then
      units[#units + 1] = { kind = "np", indef = w.indef, k = w.k }
      i = i + 1
    elseif w.cat == "prep" then
      units[#units + 1] = { kind = "prep", k = w.k }
      i = i + 1
    elseif w.cat == "be" or w.cat == "have" or w.cat == "do" or w.cat == "modal" or w.cat == "neg" or w.cat == "v" or w.cat == "to" then
      units[#units + 1] = { kind = "vw", w = w }
      i = i + 1
    else
      units[#units + 1] = { kind = w.cat, k = w.k, lemma = w.lemma, s = w.s }
      i = i + 1
    end
  end
  -- merge: prep + np -> pp; verb words -> verb groups
  local out = {}
  local n = 1
  local function nextReal(j)
    while units[j] and units[j].kind == "punct" and units[j].s:find("^%s+$") do j = j + 1 end
    return j
  end
  local pendingAdv
  while n <= #units do
    local u = units[n]
    if u.kind == "adv" and EN_ADV_TIME[u.k or ""] and units[nextReal(n + 1)] and units[nextReal(n + 1)].kind == "vw" and units[nextReal(n + 1)].w.cat ~= "to"
      and (function() for q = #out, 1, -1 do if out[q].kind ~= "punct" then return out[q].kind == "np" end end end)() then
      pendingAdv = pendingAdv or {}
      pendingAdv[#pendingAdv + 1] = u.k
      n = n + 1
    elseif u.kind == "prep" then
      local j = nextReal(n + 1)
      if units[j] and (units[j].kind == "np") then
        out[#out + 1] = { kind = "pp", prep = u.k, np = units[j] }
        n = j + 1
      else
        out[#out + 1] = { kind = "adv", k = u.k, prepAlone = true }
        n = n + 1
      end
    elseif u.kind == "vw" then
      local vp = { kind = "vp", words = {}, advs = pendingAdv }
      pendingAdv = nil
      local j = n
      while units[j] and (units[j].kind == "vw" or (units[j].kind == "punct" and units[j].s:find("^%s+$")) or (units[j].kind == "adv" and EN_ADV_TIME[units[j].k] and units[j + 1] and units[j + 1].kind ~= "punct" and units[nextReal(j + 1)] and units[nextReal(j + 1)].kind == "vw")) do
        if units[j].kind == "vw" then vp.words[#vp.words + 1] = units[j].w
        elseif units[j].kind == "adv" then vp.advs = vp.advs or {}; vp.advs[#vp.advs + 1] = units[j].k end
        j = j + 1
        -- "to" only continues a verb group when a verb follows
        local last = vp.words[#vp.words]
        if last and last.cat == "v" and units[nextReal(j)] and units[nextReal(j)].kind == "vw" and units[nextReal(j)].w.cat ~= "to" then break end
        if last and last.cat == "v" and not (units[nextReal(j)] and units[nextReal(j)].kind == "vw" and units[nextReal(j)].w.cat == "to") then break end
      end
      out[#out + 1] = vp
      n = j
    else
      out[#out + 1] = u
      n = n + 1
    end
  end
  return out
end

-- verb group: tense, aspect, modal, negation, main verb(s)
local function analyzeVP(vp)
  local W = vp.words
  local f = { neg = false, verbs = {} }
  local i = 1
  local function cat(j) return W[j] and W[j].cat end
  while i <= #W do
    local w = W[i]
    if w.cat == "neg" then f.neg = true; if w.k == "never" then f.never = true end
    elseif w.cat == "modal" then
      if not f.mainSet then f.modal = f.modal or w.modal; if w.k == "will" and f.modal == "will" then f.future = true end end
    elseif w.cat == "do" then
      if cat(i + 1) == "neg" or (cat(i + 1) == "v") or cat(i + 1) == nil and false then
        f.doAux = w; if w.dv.past then f.past = true end
      else
        -- "do" as the main verb
        f.verbs[#f.verbs + 1] = { lemma = "do", form = w.dv.past and "past" or (w.dv.p == 3 and "p3" or "base") }
        f.mainSet = true
      end
    elseif w.cat == "be" then
      if cat(i + 1) == "v" and W[i + 1].vform == "ger" then
        if W[i + 1].lemma == "go" and cat(i + 2) == "to" then f.future = true; i = i + 2   -- "going to" + verb
          if W[i + 1] and W[i + 1].cat == "v" then else f.verbs[#f.verbs + 1] = { lemma = "go", form = "base" }; f.mainSet = true; f.prog = true end
        else f.prog = true end
        if w.be.past then f.past = true end
      elseif cat(i + 1) == "v" and (W[i + 1].vform == "pp" or W[i + 1].vform == "past") then
        f.verbs[#f.verbs + 1] = { lemma = "be", form = w.be.past and "past" or "base", be = w.be }
        f.predPP = W[i + 1].lemma; f.predPPk = W[i + 1].k
        if w.be.past then f.past = true end
        f.mainSet = true; f.copula = true
        i = i + 1
      else
        f.verbs[#f.verbs + 1] = { lemma = "be", form = w.be.past and "past" or "base", be = w.be }
        if w.be.past then f.past = true end
        f.mainSet = true; f.copula = true
      end
      f.beInfo = w.be
    elseif w.cat == "have" then
      if cat(i + 1) == "v" and (W[i + 1].vform == "pp" or W[i + 1].vform == "past") then
        f.perfect = true; if w.hv.past then f.past = true end
      elseif cat(i + 1) == "to" then
        f.modal = f.modal or "must"; i = i + 1; if w.hv.past then f.past = true end
      elseif cat(i + 1) == "neg" and cat(i + 2) == "v" and W[i + 2].vform ~= "inf" then
        f.perfect = true
      else
        f.verbs[#f.verbs + 1] = { lemma = "have", form = w.hv.past and "past" or (w.hv.p == 3 and "p3" or "base") }
        if w.hv.past then f.past = true end
        f.mainSet = true
      end
    elseif w.cat == "to" then
      -- complement infinitive: "want to buy"
      if #f.verbs > 0 then f.verbs[#f.verbs].ctrl = true end
    elseif w.cat == "v" then
      local form = w.vform
      if form == "past" and not f.perfect and not f.passive then f.past = true end
      f.verbs[#f.verbs + 1] = { lemma = w.lemma, form = form, k = w.k, src = w }
      f.mainSet = true
    end
    i = i + 1
  end
  if #f.verbs == 0 and f.doAux then f.verbs[1] = { lemma = "do", form = f.past and "past" or "base" } end
  if f.modal == "will" then f.future = true; f.modal = nil end
  if f.modal == "would" then f.cond = true; f.modal = nil end
  -- the main verb is the first verb; later ones are infinitive complements
  f.main = f.verbs[1]
  return f
end

-- clauses: split on punctuation, coordination with a new subject, subordinators
local function clausesOf(units)
  local cls, cur = {}, { units = {} }
  local function flush() if #cur.units > 0 then cls[#cls + 1] = cur end; cur = { units = {} } end
  for idx, u in ipairs(units) do
    if u.kind == "punct" and u.s:find("[,;:%.!%?]") then
      cur.units[#cur.units + 1] = u
      cur.endP = u.s
      flush()
    elseif u.kind == "sub" then
      flush(); cur.sub = u.k; cur.units[#cur.units + 1] = u
    elseif u.kind == "wh" and cur.hadVP then
      flush(); cur.sub = u.k; cur.embedded = true; cur.units[#cur.units + 1] = u
    elseif u.kind == "coord" then
      -- a new clause when a subject + verb follows
      local nx, nx2
      for j = idx + 1, #units do if units[j].kind ~= "punct" then if not nx then nx = units[j] elseif not nx2 then nx2 = units[j] break end end end
      if nx and nx.kind == "np" and nx2 and nx2.kind == "vp" then flush(); cur.coord = u.k; cur.units[#cur.units + 1] = u
      elseif u.k == "but" or u.k == "so" then flush(); cur.coord = u.k; cur.units[#cur.units + 1] = u
      else cur.units[#cur.units + 1] = u end
    else
      -- "if you need help (,) tell me": an order after a finished if-clause starts a new clause
      local isOrder = (u.kind == "frozen" and u.imp) or (u.kind == "vp" and u.words[1] and u.words[1].cat == "v" and (u.words[1].vform == "base" or u.words[1].vform == "inf"))
      if isOrder and cur.sub and cur.hadVP then
        cur.units[#cur.units + 1] = { kind = "punct", s = ", " }
        cur.endP = ","
        flush()
      end
      if u.kind == "vp" then cur.hadVP = true end
      cur.units[#cur.units + 1] = u
    end
  end
  flush()
  return cls
end

---------------------------------------------------------------------------
-- lexical transfer (English lemma -> target lemma): hand tables first, then Apertium, then the classic dictionary
---------------------------------------------------------------------------
local function packOf(lang) return API.packs and API.packs[lang] end
local function biE2X(lang, lemma, pos)
  local P = packOf(lang)
  if not P or not P.bi_e2x then return nil end
  local v = P.bi_e2x[low(lemma) .. "|" .. pos]
  if not v then return nil end
  local lem, tg = v:match("^(.-)|(.*)$")
  return lem, tg
end
SY.biE2X = biE2X

local POSMAP = { v = "vblex", n = "n", adj = "adj", adv = "adv" }
local lexOut0
local function lexOut(lang, lemma, pos, surface)
  local r, tier, tg = lexOut0(lang, lemma, pos, surface)
  if r and not r:find(" ") and (tier == "hand" or tier == "dict") and POSMAP[pos] and not MO.IsLemma(lang, r, POSMAP[pos]) then
    if pos == "n" then
      -- nouns from the hand tables stay as written ("esposa", "Angeln")
    else
      local lm = MO.LemmaOf(lang, r, POSMAP[pos])
      if lm then r = lm end
    end
  end
  return r, tier, tg
end
function lexOut0(lang, lemma, pos, surface)
  local P = packOf(lang)
  if not P then return nil end
  local k = low(lemma)
  if pos == "v" then
    local h = P.hverb and P.hverb[k]
    if h then return h:match("^([^/]+)"), "hand" end
  elseif pos == "n" and P.hnoun and P.hnoun[k] then
    return P.hnoun[k], "hand"
  elseif pos == "n" then
    local h = P.he2x and (P.he2x[k] or P.he2x[low(surface or "")])
    if h and not h:find(" ") then return h:match("^([^/]+)"), "hand" end
    if h and h:find(" ") then return h:match("^([^/]+)"), "hand" end
  else
    local h = P.he2x and P.he2x[k]
    if h then return h:match("^([^/]+)"), "hand" end
  end
  local lem, tg = biE2X(lang, k, pos)
  if lem then return lem, "bi", tg end
  local d = P.e2x and (P.e2x[k] or P.e2x[low(surface or "")])
  if d and pos == "n" and P.e2x[k] == nil then d = nil end
  if d then
    d = d:match("^([^/]+)")
    -- the plain dictionary has no parts of speech: only take a verb for a verb, a noun for a noun
    if pos == "v" and not d:find(" ") and MO.Has(lang) and not (MO.IsLemma(lang, d, "vblex") or MO.LemmaOf(lang, d, "v")) then d = nil end
    if pos == "n" and not d:find(" ") and MO.Has(lang) and not (MO.IsLemma(lang, d, "n") or MO.LemmaOf(lang, d, "n")) and #MO.Analyze(lang, d) > 0 then d = nil end
    if d then return d, "dict" end
  end
  local h = P.he2x and P.he2x[k]
  if h then return h:match("^([^/]+)"), "hand" end
end
SY.lexOut = lexOut

---------------------------------------------------------------------------
-- target generation helpers
---------------------------------------------------------------------------
local G = {}
local function gen(lang, lemma, pos, want)
  if not lemma then return nil end
  -- multi-word lemma: inflect the first word ("avoir besoin", "tener que")
  local first, rest = lemma:match("^(%S+)(.*)$")
  local f = MO.Generate(lang, first, pos, want)
  if f then return f .. rest end
end

-- gender of a target noun: morphology first, then the classic packs' gender lists
local function genderOf(lang, noun)
  if not noun then return "m" end
  local head = noun:match("^(%S+)") or noun
  if lang == "de" then head = noun:match("(%S+)$") or noun end
  local g0 = MO.NounGender(lang, head)
  if g0 then return g0 end
  for _, a in ipairs(MO.Analyze(lang, head)) do
    if a.pos == "n" then
      if a.t.f then return "f" elseif a.t.nt then return "nt" elseif a.t.m then return "m" end
    end
  end
  local P = packOf(lang)
  local l = low(head)
  if P and P.femset and (P.femset[l]) then return "f" end
  if P and P.neutset and P.neutset[l] then return "nt" end
  return "m"
end
SY.genderOf = genderOf

-- noun form
local function nounForm(lang, lemma, pl, case)
  if not lemma then return "" end
  if lemma:find(" ") then
    -- multiword noun from the hand tables ("casa de subastas"): pluralise the first word only
    local first, rest = lemma:match("^(%S+)(.*)$")
    if pl then return (MO.Generate(lang, first, "n", { "pl" }) or first) .. rest end
    return lemma
  end
  local want = { pl and "pl" or "sg" }
  if lang == "de" then want[2] = case or "nom" end
  local g = MO.NounGender(lang, lemma)
  local f
  if g and lang ~= "de" then f = MO.Generate(lang, lemma, "n", { g, pl and "pl" or "sg" }) end
  if g and lang == "de" then f = MO.Generate(lang, lemma, "n", { g, pl and "pl" or "sg", case or "nom" }) end
  if not f then f = MO.Generate(lang, lemma, "n", want) end
  if not f and lang == "de" then f = MO.Generate(lang, lemma, "n", { pl and "pl" or "sg" }) end
  if not f and pl and lang ~= "de" then
    if lang == "it" then
      if lemma:find("[àèéìòù]$") or lemma:find("[^aeio]$") then f = lemma
      elseif lemma:find("[cg]a$") then f = lemma:sub(1, -2) .. "he"
      elseif lemma:find("io$") then f = lemma:sub(1, -2)
      elseif lemma:find("a$") and g == "f" then f = lemma:sub(1, -2) .. "e"
      else f = lemma:sub(1, -2) .. "i" end
    elseif lemma:find("[aeiouáéíóú]$") then f = lemma .. "s" else f = lemma .. (lang == "fr" and "s" or "es") end
  end
  f = f or lemma
  if lang == "de" then f = capFirst(f) end
  return f
end

-- adjective form agreeing with gender / number (and case + strength in German)
local adjForm0
local function adjForm(lang, lemma, g, pl, case, strength)
  if not lemma then return "" end
  if lemma:find(" ") then
    -- "pas cher" -> "pas chère": the last word agrees
    local a, b = lemma:match("^(.*) (%S+)$")
    if a == "pas" or a == "muy" or a == "très" then return a .. " " .. adjForm(lang, b, g, pl, case, strength) end
    return lemma
  end
  local f = adjForm0(lang, lemma, g, pl, case, strength, true)
  if not f then
    local lm = MO.LemmaOf(lang, lemma, "adj")
    if lm and lm ~= lemma then f = adjForm0(lang, lm, g, pl, case, strength, true) end
  end
  return f or adjForm0(lang, lemma, g, pl, case, strength, false)
end
function adjForm0(lang, lemma, g, pl, case, strength, genOnly)
  if not lemma then return "" end
  if lemma:find(" ") then return lemma end
  local want
  if lang == "de" then
    want = { pl and "pl" or (g == "nt" and "nt" or g), pl and "pl" or "sg", case or "nom", strength or "st", "!sup", "!comp" }
    if pl then want = { "pl", case or "nom", strength or "st", "!sup", "!comp" } end
    local f = MO.Generate(lang, lemma, "adj", want)
    if genOnly then return f end
    return f or lemma
  end
  if lemma:find(" ") then return lemma end
  local gg = (g == "f") and "f" or "m"
  want = { gg, pl and "pl" or "sg", "!sup", "!comp" }
  local f = MO.Generate(lang, lemma, "adj", want)
  if not f then f = MO.Generate(lang, lemma, "adj", { "mf", pl and "pl" or "sg", "!sup", "!comp" }) end
  if not f then f = MO.Generate(lang, lemma, "adj", { pl and "pl" or "sg", "!sup", "!comp" }) end
  if not f then f = MO.Generate(lang, lemma, "adj", {}) end
  if genOnly then return f end
  if not f then
    -- not in the dictionary: regular endings (cassé -> cassée, roto -> rota)
    f = lemma
    if g == "f" then
      if lang == "fr" and not f:find("e$") then f = f .. "e"
      elseif (lang == "es" or lang == "pt" or lang == "it") and f:find("o$") then f = f:sub(1, -2) .. "a" end
    end
    if pl then
      if lang == "fr" and not f:find("[sx]$") then f = f .. "s"
      elseif lang == "it" then
        if f:find("[cg]o$") then f = f:sub(1, -2) .. "hi" elseif f:find("[cg]a$") then f = f:sub(1, -2) .. "he"
        elseif f:find("a$") then f = f:sub(1, -2) .. "e" elseif f:find("[oe]$") then f = f:sub(1, -2) .. "i" end
      elseif (lang == "es" or lang == "pt") then f = f:find("[aeiou]$") and (f .. "s") or (f .. "es") end
    end
  end
  return f
end

---------------------------------------------------------------------------
-- English -> target: noun phrase
---------------------------------------------------------------------------
-- returns words (list of strings), gender, plural, person
local function buildNP(lang, np, case, role, ctx)
  local C = L[lang]
  local out = {}
  if np.pron then
    local p, n, g = np.pron.p, np.pron.n, np.pron.g
    local pi = (n == "pl") and 2 or 1
    if lang == "de" then
      local t = L.de.pron[p]
      local form = (p == 3) and (t[n == "pl" and "pl" or (g or "m")] or t.m) or t[n]
      return { form[case or "nom"] or form.nom }, g or "m", n == "pl", p, true
    end
    local tbl = (role == "subj") and C.subj or (role == "pobj") and C.stress or (role == "iobj") and C.iobj or C.dobj
    local row = tbl[p]
    local w = row[pi]
    if p == 3 then
      if g == "f" then w = (n == "pl") and (row.fpl or row[2]) or (row.f or row[1])
      elseif g == "nt" and n ~= "pl" then w = row.nt or row[1] end
    end
    return { w }, g or "m", n == "pl", p, true
  end
  if np.indef then
    return { (C.indef[np.indef] or np.indef) }, "m", false, 3
  end
  -- nouns: head is the last; earlier nouns modify it
  local nouns = {}
  for _, nn in ipairs(np.nouns) do
    if nn.fixed then nouns[#nouns + 1] = { lemma = nn.fixed, pl = nn.pl, asIs = true, known = true, tier = "hand" }
    elseif nn.name and lang == "de" and DE_PASS[nn.k or ""] then nouns[#nouns + 1] = { lemma = DE_PASS[nn.k], pl = nn.pl, known = true }
    elseif nn.name then nouns[#nouns + 1] = { s = nn.s, name = true }
    else
      local P = packOf(lang)
      local hp = nn.pl and P and P.he2x and P.he2x[nn.k or ""]
      if hp and not hp:find("/") and hp ~= nn.k then
        nouns[#nouns + 1] = { lemma = hp, pl = true, asIs = true, known = true, tier = "hand" }
      else
        local lem, tier = lexOut(lang, nn.lemma, "n", nn.k)
        local mass = ({ gold = 1, silver = 1, copper = 1, water = 1, food = 1, mana = 1, health = 1, xp = 1, exp = 1, rep = 1, honor = 1, loot = 1, help = 1, info = 1, money = 1 })[nn.lemma or ""]
        nouns[#nouns + 1] = { lemma = lem or nn.k, pl = nn.pl and not mass, known = lem ~= nil, tier = tier }
      end
    end
  end
  local head = nouns[#nouns]
  local pl = head and head.pl or false
  if np.det and np.det.n == "pl" then pl = true end
  local g = head and not head.name and genderOf(lang, head.lemma) or "m"
  -- determiner
  local det
  local d = np.det
  local gi = (g == "f") and 2 or 1
  if lang ~= "de" then
    if d then
      if d.k == "def" then det = C.def[g == "f" and "f" or "m"][pl and "pl" or "sg"]
      elseif d.k == "ind" then det = (not pl) and C.ind[g == "f" and "f" or "m"].sg or nil
      elseif d.k == "dem" then det = (d.near and C.dem or C.demfar)[g == "f" and "f" or "m"][pl and "pl" or "sg"]
      elseif d.k == "pos" then
        local row = C.pos[d.p][d.pn or "sg"]
        if #row == 2 then det = row[pl and 2 or 1] else det = row[(gi - 1) * 2 + (pl and 2 or 1)] end

      else
        local row = C.qnt[d.k]
        if row then
          if d.k == "some" or d.k == "any" then
            if lang == "es" then det = pl and (g == "f" and "unas" or "unos") or "algo de"
            elseif lang == "pt" then det = pl and (g == "f" and "umas" or "uns") or "um pouco de"
            elseif lang == "it" then det = pl and (g == "f" and "delle" or "dei") or "un po' di"
            elseif lang == "fr" then det = pl and "des" or (g == "f" and "de la" or "du") end
            if ctx and ctx.question and d.k == "any" and lang ~= "fr" then det = nil end
          elseif d.k == "more" and lang == "fr" then
            if ctx and ctx.neg then det = "de"; ctx.frPlus = true else det = "plus de" end
          else
            det = row[(gi - 1) * 2 + (pl and 2 or 1)]
          end
        end
      end
    end
  else
    case = case or "nom"
    local gk = pl and "pl" or g
    local strength = "st"
    if d then
      if d.k == "def" then det = L.de.def[case][gk]; strength = "sw"
      elseif d.k == "ind" then det = (not pl) and L.de.ind[case][g] or nil; strength = pl and "st" or "mix"
      elseif d.k == "no" then det = L.de.kein[case][gk]; strength = pl and "sw" or "mix"
      elseif d.k == "dem" then det = L.de.dem[case][gk]; strength = "sw"
      elseif d.k == "pos" then
        local st = L.de.posStem[d.p]
        local stem = (d.pn == "pl") and st.pl or ((d.g == "f" and st.f) or st.sg)
        det = stem .. L.de.posEnd[case][gk]
        if stem == "euer" and det ~= "euer" then det = "eur" .. det:sub(5) end
        strength = pl and "sw" or "mix"
      elseif d.k == "some" then det = pl and "ein paar" or "etwas"; strength = "st"
      elseif d.k == "all" then det = "alle"; strength = "sw"
      elseif d.k == "many" or d.k == "much" then det = pl and "viele" or "viel"; strength = "st"
      elseif d.k == "every" then det = ({ nom = { m = "jeder", f = "jede", nt = "jedes" }, acc = { m = "jeden", f = "jede", nt = "jedes" }, dat = { m = "jedem", f = "jeder", nt = "jedem" } })[case][g]; strength = "sw"
      elseif d.k == "another" then det = (L.de.ind[case][g] or "ein") .. " " .. "anderer"; strength = "mix"
      elseif d.k == "more" then
        if ctx and ctx.neg and not ctx.negUsed then det = "keine"; np._mehr = true; ctx.negUsed = true else det = "mehr" end
        strength = "st"
      elseif d.k == "other" then det = nil
      end
      if ctx and ctx.neg and d.k == "ind" and not ctx.negUsed then det = L.de.kein[case][gk]; ctx.negUsed = true end
    elseif ctx and ctx.neg and role == "obj" and not ctx.negUsed and head and not head.name then
      det = L.de.kein[case][gk]; ctx.negUsed = true; strength = pl and "sw" or "mix"
    end
    np._strength = strength
  end
  if lang == "fr" and det and d and d.k == "pos" and not pl and g == "f" then
    local nextW = (#np.adjs > 0 and np.adjs[1].lemma and lexOut("fr", np.adjs[1].lemma, "adj", np.adjs[1].k)) or (head and head.lemma) or ""
    if C.preAdj[low(nextW)] == nil and #np.adjs > 0 then nextW = (head and head.lemma) or "" end
    if nextW:find("^[aeiouhéèêàâîô]") then det = C.pos[d.p][d.pn or "sg"][1] else det = C.pos[d.p][d.pn or "sg"][3] or det end
  end
  if not det and lang == "fr" and pl and not np.num and role ~= "pobj" and head and not head.name then det = "des" end
  if lang == "it" and det and d and d.k == "pos" and not pl and #np.adjs == 0 and head then     -- "mia moglie", not "la mia moglie"
    local FAM = { wife = 1, husband = 1, mother = 1, father = 1, mom = 1, dad = 1, brother = 1, sister = 1, son = 1, daughter = 1, uncle = 1, aunt = 1,
                  cousin = 1, grandma = 1, grandpa = 1, grandmother = 1, grandfather = 1, girlfriend = nil, boyfriend = nil }
    local en0 = np.nouns[#np.nouns] and (np.nouns[#np.nouns].lemma or np.nouns[#np.nouns].k) or ""
    if FAM[en0] and not (d.p == 3 and d.pn == "pl") then det = det:gsub("^%S+ ", "") end
  end
  if det then out[#out + 1] = det end
  if np.num then
    local nw = np.num
    if np.numk and not np.numk:find("^%d") then nw = API.HandLookup("en", lang, np.numk) or select(1, API.DictLookup("en", lang, np.numk)) or np.num end
    out[#out + 1] = nw
    if np.numk ~= "one" and np.numk ~= "1" then pl = true end
  end
  -- adjectives
  local pre, post = {}, {}
  local pendingAdv
  for _, a in ipairs(np.adjs) do
    if a.adv then
      local adv = ({ es = { very = "muy", really = "muy", so = "tan", too = "demasiado", quite = "bastante", pretty = "bastante", super = "súper", more = "más", most = "más", less = "menos" },
                     pt = { very = "muito", really = "muito", so = "tão", too = "muito", quite = "bem", pretty = "bem", super = "super", more = "mais", most = "mais", less = "menos" },
                     fr = { very = "très", really = "vraiment", so = "si", too = "trop", quite = "assez", pretty = "assez", super = "super", more = "plus", most = "plus", less = "moins" },
                     de = { very = "sehr", really = "wirklich", so = "so", too = "zu", quite = "ziemlich", pretty = "ziemlich", super = "super", more = "mehr", most = "am", less = "weniger" },
                     it = { very = "molto", really = "davvero", so = "così", too = "troppo", quite = "abbastanza", pretty = "piuttosto", super = "super", more = "più", most = "più", less = "meno" } })[lang][a.adv]
      pendingAdv = adv
    else
      local lem = lexOut(lang, a.lemma, "adj", a.k)
      if a.k == "best" then lem = ({ es = "mejor", pt = "melhor", fr = "meilleur", de = "best", it = "migliore" })[lang] end
      if a.k == "worst" then lem = ({ es = "peor", pt = "pior", fr = "pire", de = "schlechtest", it = "peggiore" })[lang] end
      local form
      local comp = a.comp
      if comp and a.k ~= "better" and a.k ~= "worse" then
        if lang == "de" then
          local base = lem or a.lemma
          local want = pl and { "comp", "pl", case or "nom", np._strength or "st" } or { "comp", g, "sg", case or "nom", np._strength or "st" }
          form = MO.Generate("de", base, "adj", want) or MO.Generate("de", MO.LemmaOf("de", base, "adj") or base, "adj", want)
          if not form then
            local P = packOf("de")
            local stem = (P and P.comp and P.comp[low(base)]) or (base .. "er")
            form = stem .. (pl and "en" or (({ nom = { m = "e", f = "e", nt = "e" }, acc = { m = "en", f = "e", nt = "e" }, dat = { m = "en", f = "en", nt = "en" } })[case or "nom"][g] or "e"))
          end
        else
          local more = ({ es = "más", pt = "mais", fr = "plus", it = "più" })[lang]
          if lang == "pt" and (a.lemma == "big" or a.lemma == "large") then form = pl and "maiores" or "maior"
          elseif lang == "pt" and a.lemma == "small" then form = pl and "menores" or "menor"
          else form = more .. " " .. adjForm(lang, lem or a.lemma, g, pl) end
        end
      else
        if lang == "de" then
          form = adjForm(lang, lem or a.lemma, g, pl, case, np._strength)
        else
          form = adjForm(lang, lem or a.lemma, g, pl)
        end
      end
      if pendingAdv then form = pendingAdv .. " " .. form; pendingAdv = nil end
      local isPre = lang == "de" or (C.preAdj and lem and C.preAdj[low(lem)]) or comp == nil and false
      if lang ~= "de" and comp then
        if lang == "fr" and lem and C.preAdj[low(lem)] then pre[#pre + 1] = form else post[#post + 1] = form end
      elseif lang ~= "de" and lem and C.preAdj and C.preAdj[low(lem)] then
        if C.apocope and C.apocope[low(lem)] and not pl and (g ~= "f" or low(lem) == "grande") then form = C.apocope[low(lem)] end
        pre[#pre + 1] = form
      elseif lang == "de" then pre[#pre + 1] = form
      else post[#post + 1] = form end
    end
  end
  for _, x in ipairs(pre) do out[#out + 1] = x end
  -- nouns
  if #nouns <= 1 or lang ~= "de" then
    local headForm
    if head then
      if head.name then headForm = head.s
      elseif head.asIs then headForm = head.lemma
      else headForm = nounForm(lang, head.lemma, pl and not (np.num and ({ gold = 1, silver = 1, copper = 1 })[(np.nouns[#np.nouns] or {}).k or ""]), case) end
    end
    if headForm then out[#out + 1] = headForm end
    -- modifiers: "misión de entrenador de mago"
    for m = #nouns - 1, 1, -1 do
      local nn = nouns[m]
      out[#out + 1] = C.ofNoun
      out[#out + 1] = nn.name and nn.s or nounForm(lang, nn.lemma, false)
    end
  else
    -- German compound (Fugen-s after -ung/-heit/-keit/-schaft/-ion/-tät/-tum/-ling/-sicht, -n after feminine -e)
    local word = ""
    local forFuer
    for m = 1, #nouns - 1 do
      local p = nouns[m].name and nouns[m].s or nouns[m].lemma
      local lp = low(p)
      if lp:find("kunst$") or lp:find("kunde$") or lp:find("verarbeitung$") or lp:find("hilfe$") then forFuer = true end
      if lp:find("[^e]e[lr]n$") then p = p:sub(1, -2)
      elseif lp:find("ung$") or lp:find("heit$") or lp:find("keit$") or lp:find("schaft$") or lp:find("ion$") or lp:find("tät$") or lp:find("tum$") or lp:find("ling$") or lp:find("sicht$") then p = p .. "s"
      elseif lp:find("e$") and genderOf("de", p) == "f" then p = p .. "n" end
      word = word .. (m == 1 and p or low(p))
    end
    local hf = head.name and head.s or nounForm("de", head.lemma, pl, case)
    if forFuer then
      out[#out + 1] = hf
      out[#out + 1] = "für"
      out[#out + 1] = nouns[1].lemma
    else
      out[#out + 1] = capFirst(word) .. low(hf)
    end
  end
  for _, x in ipairs(post) do out[#out + 1] = x end
  if pendingAdv then out[#out + 1] = pendingAdv end
  if np._mehr then out[#out + 1] = "mehr" end
  local known = true
  for _, nn in ipairs(nouns) do if not nn.known and not nn.name then known = false end end
  return out, g, pl, 3, known
end
SY.buildNP = buildNP

---------------------------------------------------------------------------
-- English -> target: verbs
---------------------------------------------------------------------------
local PERSON_TAG = { { "p1", "sg" }, { "p2", "sg" }, { "p3", "sg" }, { "p1", "pl" }, { "p2", "pl" }, { "p3", "pl" } }
local REFL = { es = { "me", "te", "se", "nos", "os", "se" }, pt = { "me", "te", "se", "nos", "se", "se" }, it = { "mi", "ti", "si", "ci", "vi", "si" } }
local finite
local function finite0(lang, lemma, tense, person, extra)
  local pt = PERSON_TAG[person] or PERSON_TAG[3]
  local want = { tense, pt[1], pt[2] }
  local pos = nil
  local f = gen(lang, lemma, pos, want)
  if not f and lang == "de" and tense == "pri" then f = gen(lang, lemma, nil, { "pri", pt[1], pt[2] }) end
  if not f then
    -- the classic conjugator knows the WoW verbs (pullen, lootear) the dictionary lacks
    local classic = API.Conjugate and API.Conjugate(lang, lemma, person == 5 and 4 or person, packOf(lang))
    if tense == "pri" and classic then return classic end
  end
  return f
end
function finite(lang, lemma, tense, person, extra)
  local f = finite0(lang, lemma, tense, person, extra)
  if not f and REFL[lang] and lemma and lemma:find(lang == "it" and "rsi$" or "se$") then
    -- reflexive verb: "irse" -> "se fue", "me voy" / "sbrigarsi" -> "mi sbrigo"
    local base = lemma:sub(1, -3)
    if lang == "it" then base = base .. "e"; if base:find("rre$") then base = base end end
    local b = finite0(lang, base, tense, person, extra)
    if b then f = REFL[lang][person or 3] .. " " .. b end
  end
  return f
end
local function infinitive(lang, lemma) return lemma end
local function participle(lang, lemma, g, pl)
  if lang == "de" then return gen("de", lemma, nil, { "pp" }) or (API.DePart and API.DePart(lemma)) end
  local want = { "pp", (g == "f") and "f" or "m", pl and "pl" or "sg" }
  return gen(lang, lemma, nil, want) or gen(lang, lemma, nil, { "pp" })
end
local function gerund(lang, lemma)
  local P = packOf(lang)
  if P and P.ger and P.ger[lemma] then return P.ger[lemma] end
  return gen(lang, lemma, nil, { "ger" })
end
local function imperativeForm(lang, lemma, neg)
  local P = packOf(lang)
  local f
  if lang == "es" then
    if neg then
      f = gen("es", lemma, nil, { "prs", "p2", "sg" })
      if not f then f = (P and P.subj and P.subj[lemma]) or (lemma:find("ar$") and lemma:sub(1, -3) .. "es" or lemma:sub(1, -3) .. "as") end
    else
      f = gen("es", lemma, nil, { "imp", "p2", "sg" }) or (API.Conjugate and API.Conjugate("es", lemma, 3, P))
    end
  elseif lang == "pt" then f = gen("pt", lemma, nil, { "pri", "p3", "sg" }) or (API.Conjugate and API.Conjugate("pt", lemma, 3, P))
  elseif lang == "it" then
    if neg then f = lemma                                                   -- non pullare!
    else f = gen("it", lemma, nil, { "imp", "p2", "sg" }) or (lemma:find("are$") and lemma:sub(1, -4) .. "a") or (API.Conjugate and API.Conjugate("it", lemma, 2, P)) end
  elseif lang == "fr" then
    f = gen("fr", lemma, nil, { "imp", "p2", "sg" })
    if not f and API.Conjugate then f = API.Conjugate("fr", lemma, 2, P); if f and lemma:find("er$") then f = f:gsub("s$", "") end end
  elseif lang == "de" then
    f = gen("de", lemma, nil, { "imp", "sg" })
    if not f then local stem = lemma:gsub("e?n$", ""); f = stem end
  end
  return f
end

-- Spanish written accent when a pronoun is attached ("ayuda" + "me" -> "ayúdame")
local ACC = { a = "á", e = "é", i = "í", o = "ó", u = "ú" }
local function esAttach(verb, clit)
  local w = verb .. clit
  if verb:find("[áéíóú]") then return w end
  -- stress falls on the second-to-last syllable of the verb for -ar/-er forms ending in a vowel / n / s
  if verb:find("r$") then return w end                     -- infinitive: ayudarme
  local vowels = {}
  for pos, ch in verb:gmatch("()([aeiou])") do vowels[#vowels + 1] = pos end
  local target = #vowels >= 2 and vowels[#vowels - 1] or vowels[#vowels]
  if verb:find("ndo$") then target = vowels[#vowels - 1] end   -- gerund: llamándome
  if not target then return w end
  local ch = verb:sub(target, target)
  return verb:sub(1, target - 1) .. ACC[ch] .. verb:sub(target + 1) .. clit
end
SY.esAttach = esAttach
local IT_SHORT = { da = true, di = true, fa = true, sta = true, va = true, ["dà"] = true, ["fà"] = true }
local function itAttach(verb, clit)
  if verb:find("re$") then return verb:sub(1, -2) .. clit end
  if IT_SHORT[verb] and not clit:find("^gl") then return verb:gsub("à$", "a") .. clit:sub(1, 1) .. clit end
  return verb .. clit
end
SY.itAttach = itAttach

---------------------------------------------------------------------------
-- English -> target: one clause
---------------------------------------------------------------------------
local SER_ESTAR = set({ "here", "there", "afk", "online", "offline", "busy", "ready", "dead", "tired", "full", "broken", "home", "back",
  "away", "far", "near", "close", "done", "finished", "lost", "sick", "late", "ok", "okay", "fine", "alive", "open", "closed",
  "empty", "angry", "sad", "happy", "bored", "hungry", "drunk", "online", "outside", "inside", "oom", "out", "sure", "available" })

local function render(lang, clause, opts)
  local C = L[lang]
  local U = {}
  for _, u in ipairs(clause.units) do U[#U + 1] = u end
  -- find the verb group, subject (np before it), objects after
  local vpIdx
  for i, u in ipairs(U) do if u.kind == "vp" then vpIdx = i break end end
  local out = {}
  local stats = { words = 0, known = 0 }
  local function emit(...) for _, x in ipairs({ ... }) do if x and x ~= "" then out[#out + 1] = x end end end
  local endQ = clause.endP and clause.endP:find("%?")
  if not vpIdx then
    -- no verb: translate the pieces in order (greetings, "LF healer for ZG", "thanks for the group")
    local seenFrozen = false
    local firstNP = true
    for _, u in ipairs(U) do
      if u.kind == "np" then
        local role = (firstNP and u.pron and not seenFrozen) and "subj" or "obj"
        local case = (lang == "de") and (seenFrozen and "acc" or (role == "subj" and "nom" or "nom")) or nil
        local ws = buildNP(lang, u, case, role)
        for _, x in ipairs(ws) do emit(x) end
        firstNP = false
      elseif u.kind == "pp" then
        local p = C.prep[u.prep] or u.prep
        local case = lang == "de" and (L.de.prepCase[p] or "dat") or nil
        local ws = buildNP(lang, u.np, case, "pobj")
        emit(p); for _, x in ipairs(ws) do emit(x) end
      elseif u.kind == "frozen" then emit(u.s); seenFrozen = true
      elseif u.kind == "punct" then out[#out + 1] = { punct = u.s }
      elseif u.kind == "ap" then local ws = buildNP(lang, u, nil, "pred"); for _, x in ipairs(ws) do emit(x) end
      elseif u.kind == "keep" then emit(u.s)
      else
        local w = u.k and (API.HandLookup("en", lang, u.k) or select(1, API.DictLookup("en", lang, u.k))) or u.s
        if C.cnj[u.k or ""] then w = C.cnj[u.k] end
        if C.wh[u.k or ""] then w = C.wh[u.k] end
        emit(w or u.k)
      end
    end
    return out
  end
  local vp = U[vpIdx]
  local f = analyzeVP(vp)
  -- subject
  local subj, subjIdx
  for i = vpIdx - 1, 1, -1 do
    local u = U[i]
    if u.kind == "np" then subj = u; subjIdx = i break end
    if u.kind == "vp" or u.kind == "sub" or u.kind == "coord" then break end
  end
  -- question with the helper first: "do you want", "can you invite", "is anyone selling"
  local qSubj
  if not subj and U[vpIdx + 1] and U[vpIdx + 1].kind == "punct" and U[vpIdx + 2] and U[vpIdx + 2].kind == "np" and U[vpIdx + 3] then
    local after = U[vpIdx + 4] or U[vpIdx + 3]
  end
  if not subj then
    -- "do you want" : vp(do) np vp(want)
    local j = vpIdx + 1
    while U[j] and U[j].kind == "punct" and U[j].s:find("^%s+$") do j = j + 1 end
    local k2 = j + 1
    while U[k2] and U[k2].kind == "punct" and U[k2].s:find("^%s+$") do k2 = k2 + 1 end
    if U[j] and U[j].kind == "np" and (U[j].pron or U[j].indef or (U[j].nouns and #U[j].nouns > 0)) then
      local w1 = vp.words[1]
      local aux = w1 and (w1.cat == "do" or w1.cat == "modal" or w1.cat == "be" or w1.cat == "have")
      if aux and (endQ or (U[k2] and U[k2].kind == "vp")) then
        if U[k2] and U[k2].kind == "vp" then
          -- merge: helper words + following verb group
          local merged = { kind = "vp", words = {} }
          for _, w in ipairs(vp.words) do merged.words[#merged.words + 1] = w end
          for _, w in ipairs(U[k2].words) do merged.words[#merged.words + 1] = w end
          vp = merged
          f = analyzeVP(vp)
          subj = U[j]; subjIdx = j
          table.remove(U, k2)
          U[vpIdx] = vp
          table.remove(U, j)
          qSubj = true
        elseif endQ then
          subj = U[j]; subjIdx = j; table.remove(U, j); qSubj = true
        end
      end
    end
  end
  local question = qSubj or (endQ and true)
  -- person / number
  local person, plural = 3, false
  local subjWords, sg, spl
  local imperative = false
  if subj then
    if subj.pron then person = (subj.pron.n == "pl") and (subj.pron.p + 3) or subj.pron.p
    elseif subj.indef then person = 3
    else
      local np0 = subj
      local head = np0.nouns and np0.nouns[#np0.nouns]
      if head and head.pl then person = 6 end
      if np0.det and np0.det.n == "pl" then person = 6 end
    end
  else
    local m = f.main
    local CHAT_I = set({ "need", "want", "have", "got", "think", "hope", "know", "like", "love", "guess", "mean", "am", "see", "agree", "found", "lost", "killed", "died" })
    if m and (m.form == "base" or m.form == "inf") and not CHAT_I[m.lemma or ""] and not f.doAux or (f.doAux and f.neg and not subj and m and m.form ~= "past") then
      imperative = true
      if f.past then imperative = false end
    elseif m and CHAT_I[m.lemma or ""] then person = 1
    end
    if m and m.form == "ger" and not f.prog then imperative = false; person = 1; f.chatGer = true end
  end
  if lang == "it" and imperative then                                     -- "where is my sword": a question, not an order
    local isQ = subj ~= nil
    for i = 1, vpIdx - 1 do if U[i].kind == "wh" then isQ = true end end
    if clause.sub == "where" or clause.embedded then isQ = true end
    if isQ then imperative = false; person = 3 end
  end
  if lang == "pt" and person == 2 then person = 3 end
  if lang == "pt" and person == 5 then person = 6 end
  if lang == "es" and person == 5 then person = 6 end
  local ctx = { neg = f.neg, question = question }
  -- objects and the rest (after the verb group)
  local rest = {}
  for i = vpIdx + 1, #U do rest[#rest + 1] = U[i] end
  local before = {}
  for i = 1, vpIdx - 1 do if i ~= subjIdx then before[#before + 1] = U[i] end end

  -- main verb lemma in the target language
  local verbs = {}
  for _, v in ipairs(f.verbs) do
    local tl, tier
    if v.lemma == "be" then tl = "__be"
    elseif v.lemma == "have" then tl = lexOut(lang, "have", "v") or ({ es = "tener", pt = "ter", fr = "avoir", de = "haben", it = "avere" })[lang]
    else tl, tier = lexOut(lang, v.lemma, "v", v.k) end
    if not tl then tl = v.k or v.lemma; tier = "none" end      -- unknown verb stays in English (the classic result wins then)
    verbs[#verbs + 1] = { en = v.lemma, t = tl, tier = tier }
  end
  local main = verbs[1]
  -- phrasal verbs: "look for" -> buscar, "wait for" -> esperar / warten auf, "come back" -> volver
  local lastV = verbs[#verbs]
  local lastEn = f.verbs[#f.verbs] and f.verbs[#f.verbs].lemma
  if lastV and lastEn then
    for ri, u in ipairs(rest) do
      if u.kind ~= "punct" then
        local key = (u.kind == "pp") and (lastEn .. " " .. u.prep) or ((u.kind == "adv" or u.kind == "adj") and (lastEn .. " " .. (u.k or ""))) or nil
        local ph = key and PHRASAL[key]
        if ph and ph[lang] then
          local spec = ph[lang]
          lastV.t = spec[1]
          lastV.tier = "hand"
          if u.kind == "pp" then
            if spec[2] then u.prep = "__" .. spec[2]; u.prepCase = spec[3]
            else rest[ri] = u.np end
          else
            remove(rest, ri)
          end
        end
        break
      end
    end
  end
  -- "run Deadmines": hacer / fazer / faire / in die ... gehen
  if lastV and lastEn == "run" then
    for _, u in ipairs(rest) do
      if u.kind ~= "punct" then
        local P = packOf(lang)
        local nn = u.kind == "np" and u.nouns and u.nouns[1]
        local hv = nn and P and P.he2x and P.he2x[nn.k or ""]
        if hv and P.dungeons then
          if not P._dunset then P._dunset = {}; for _, d in ipairs(P.dungeons) do P._dunset[d] = true end end
          if P._dunset[low(hv)] then
            lastV.t = ({ es = "hacer", pt = "fazer", fr = "faire", de = "gehen", it = "fare" })[lang] or lastV.t
            if lang == "de" then u.dePlace = "in" end
          end
        end
        break
      end
    end
  end
  -- copula choice
  local function firstRestKey()
    for _, u in ipairs(rest) do
      if u.kind ~= "punct" then
        if u.kind == "ap" and u.adjs[#u.adjs] then return u.adjs[#u.adjs].k or u.adjs[#u.adjs].lemma end
        local key = u.k or (u.nouns and u.nouns[1] and u.nouns[1].k) or (u.kind == "pp" and u.prep) or u.src or u.kind
        return (key or ""):match("^(%S+)")
      end
    end
  end
  if main and main.t == "__be" then
    local nk = firstRestKey() or ""
    local estar = SER_ESTAR[nk] or (lang ~= "de" and (nk == "in" or nk == "at" or nk == "on" or nk == "with"))
    if clause.sub == "where" then estar = true end
    for _, u in ipairs(before) do if u.kind == "wh" and u.k == "where" then estar = true end end
    if lang == "es" then main.t = estar and "estar" or "ser"
    elseif lang == "pt" then main.t = estar and "estar" or "ser"
    elseif lang == "fr" then main.t = "être"
    elseif lang == "it" then main.t = "essere"
    else main.t = "sein" end
    main.copula = true
  end
  -- subject words
  local subjOut = {}
  if subj then
    local ws, g2, pl2, p2 = buildNP(lang, subj, "nom", "subj")
    subjOut = ws; sg = g2; spl = pl2
    if subj.pron and (lang == "es" or lang == "it") and C.dropSubj[person] then subjOut = {} end
    if subj.pron and (lang == "es" or lang == "it") and subj.pron.g == "nt" and subj.pron.p == 3 then subjOut = {} end
    if subj.pron and lang == "pt" and subj.pron.g == "nt" and subj.pron.p == 3 and main and main.copula then subjOut = {} end
    if subj.pron and lang == "fr" and subj.pron.g == "nt" and subj.pron.p == 3 and main and main.copula then subjOut = { "c'" }; ctx.cest = true end
    if subj.pron and lang == "de" and subj.pron.dem then subjOut = { "das" } end
    if lang == "fr" and subj.indef and (subj.indef == "nobody" or subj.indef == "nothing") then ctx.frNe = true end
  end
  -- pronoun objects become clitics (es / pt / fr) or stay after the verb (de)
  local clitics = {}
  local function isObjPron(u) return u.kind == "np" and u.pron and (u.pron.c == "obj" or u.pron.c == "any") end
  local objs = {}
  for _, u in ipairs(rest) do objs[#objs + 1] = u end
  local cl = {}
  if lang ~= "de" then
    local k = 1
    local seenNP = 0
    while k <= #objs do
      local u = objs[k]
      if isObjPron(u) and seenNP < 2 and not (lang == "pt" and u.pron.g == "nt") then
        local nextReal
        for j = k + 1, #objs do if objs[j].kind ~= "punct" or objs[j].s:find("[^%s]") then nextReal = objs[j] break end end
        local indirect = nextReal and nextReal.kind == "np" and not nextReal.pron
        local tl = main and main.t or ""
        local P = packOf(lang)
        if lang == "it" then
          if set({ "dare", "dire", "mandare", "inviare", "mostrare", "passare", "prestare", "vendere", "pagare", "portare", "chiedere", "spiegare", "regalare", "scrivere", "parlare", "rispondere" })[tl] then indirect = true end
        end
        if lang == "es" or lang == "fr" then
          local IND = (lang == "es") and set({ "dar", "decir", "enviar", "mandar", "escribir", "mostrar", "pasar", "prestar", "vender", "comprar", "pagar", "traer", "preguntar", "explicar", "regalar" })
            or set({ "donner", "dire", "envoyer", "écrire", "montrer", "passer", "prêter", "vendre", "parler", "répondre", "demander", "expliquer", "acheter", "apporter" })
          if IND[tl] then indirect = true end
        end
        local row = indirect and C.iobj or C.dobj
        local p, n, g = u.pron.p, u.pron.n, u.pron.g
        local w = row[p][(n == "pl") and 2 or 1]
        if p == 3 and not indirect then
          if g == "f" then w = (n == "pl") and (row[3].fpl or w) or (row[3].f or w)
          elseif g == "nt" then w = row[3].nt or w end
        end
        cl[#cl + 1] = { w = w, p = p, ind = indirect, stress = C.stress[p][(n == "pl") and 2 or 1] }
        table.remove(objs, k)
      else
        if u.kind == "np" or u.kind == "pp" then seenNP = seenNP + 1 end
        k = k + 1
      end
    end
  end
  -- objects / complements in order
  local objOut = {}
  local hasNP = false
  local deVerbFinal = {}
  local caseNext = "acc"
  local datFirst = false
  local placeOut = {}
  local nObj = 0
  local deProns, dePlaceOut
  for idx, u in ipairs(objs) do
    if u.kind == "np" and lang == "de" and u.pron then
      local case = "acc"
      if main and L.de.datVerb[main.t or ""] then case = "dat" end
      if main and L.de.ditrans[main.t or ""] then
        for j = idx + 1, #objs do if objs[j].kind == "np" then case = "dat" break end end
      end
      local ws = buildNP(lang, u, case, "obj", ctx)
      deProns = deProns or {}
      for _, x in ipairs(ws) do deProns[#deProns + 1] = x end
      hasNP = true
    elseif u.kind == "np" and lang == "de" and u.dePlace then
      local ws = buildNP(lang, u, "acc", "obj", ctx)
      dePlaceOut = dePlaceOut or {}
      dePlaceOut[#dePlaceOut + 1] = u.dePlace
      for _, x in ipairs(ws) do dePlaceOut[#dePlaceOut + 1] = x end
    elseif u.kind == "np" then
      local case = "acc"
      if lang == "de" then
        if main and main.copula then case = "nom"
        elseif main and L.de.datVerb[main.t or ""] then case = "dat"
        elseif u.pron and main and L.de.ditrans[main.t or ""] then
          local nx
          for j = idx + 1, #objs do if objs[j].kind == "np" then nx = objs[j] break end end
          if nx then case = "dat" end
        end
      end
      local role = (main and main.copula) and "pred" or "obj"
      local ws = buildNP(lang, u, case, role, ctx)
      local PERS = set({ "boss", "tank", "healer", "player", "friend", "guy", "girl", "man", "woman", "mage", "priest", "warrior", "hunter",
        "rogue", "druid", "paladin", "shaman", "warlock", "monk", "leader", "king", "queen", "npc", "trainer", "vendor", "wife", "husband", "brother", "sister", "guard" })
      local hn = u.nouns and u.nouns[#u.nouns]
      if lang == "es" and role == "obj" and hn and PERS[hn.k or ""] and main and not main.copula and main.t ~= "tener" and main.t ~= "necesitar" and main.t ~= "buscar" then
        objOut[#objOut + 1] = "a"
      end
      if lang == "fr" and main and main.t == "être" and u.kind == "np" and u.det and u.det.k == "ind" then end
      for _, x in ipairs(ws) do objOut[#objOut + 1] = x end
      hasNP = true; nObj = nObj + 1
    elseif u.kind == "ap" then
      -- predicate adjective agrees with the subject
      local ws = {}
      local pend
      for _, a in ipairs(u.adjs) do
        if a.adv then
          pend = ({ es = { very = "muy", really = "muy", so = "tan", too = "demasiado", quite = "bastante", pretty = "bastante", more = "más" },
                    pt = { very = "muito", really = "muito", so = "tão", too = "muito", quite = "bem", pretty = "bem", more = "mais" },
                    fr = { very = "très", really = "vraiment", so = "si", too = "trop", quite = "assez", pretty = "assez", more = "plus" },
                    de = { very = "sehr", really = "wirklich", so = "so", too = "zu", quite = "ziemlich", pretty = "ziemlich", more = "mehr" },
                    it = { very = "molto", really = "davvero", so = "così", too = "troppo", quite = "abbastanza", pretty = "piuttosto", more = "più" } })[lang][a.adv]
          if pend then ws[#ws + 1] = pend end
        else
          local lem = lexOut(lang, a.lemma, "adj", a.k)
          local form
          if lang == "de" then form = lem or a.lemma
            if a.comp then local P = packOf("de"); form = (P and P.comp and P.comp[low(form)]) or (form .. "er") end
          else
            form = adjForm(lang, lem or a.lemma, sg or "m", spl)
            if a.comp then form = (({ es = "más ", pt = "mais ", fr = "plus ", it = "più " })[lang] or "") .. form end
          end
          ws[#ws + 1] = form
        end
      end
      for _, x in ipairs(ws) do objOut[#objOut + 1] = x end
    elseif u.kind == "pp" then
      local p = C.prep[u.prep] or u.prep
      if u.prep:sub(1, 2) == "__" then p = u.prep:sub(3) end
      local ws, g2, pl2
      if lang ~= "de" and u.np.pron and C.withMe and u.prep == "with" and C.withMe[u.np.pron.p] then
        ws = { C.withMe[u.np.pron.p][u.np.pron.n == "pl" and 2 or 1] }; p = nil
      else
        local case
        if lang == "de" then
          case = u.prepCase or L.de.prepCase[p] or "dat"
          if (p == "in" or p == "auf" or p == "an" or p == "über") and main and (main.en == "go" or main.en == "come" or main.en == "run" or main.en == "put" or main.en == "get" or main.en == "walk" or main.en == "fly" or main.en == "travel") then case = "acc" end
          if u.prep == "to" and main and (main.en == "go" or main.en == "come" or main.en == "run") then p = "zu" end
        end
        -- "to" after a speaking / giving verb is the person: "say it to him" -> indirect object
        if lang ~= "de" and u.prep == "to" and lang == "fr" then p = "à" end
        if lang == "fr" and u.prep == "in" and u.np.nouns and u.np.nouns[1] then
          local P = packOf("fr")
          local hv = P and P.he2x and P.he2x[u.np.nouns[1].k or ""]
          if hv and P.proper then
            if not P._properset then P._properset = {}; for _, x in ipairs(P.proper) do P._properset[x] = true end end
            if P._properset[low(hv)] then p = "à" end
          end
        end
        ws = buildNP(lang, u.np, case, "pobj", ctx)
      end
      if p then objOut[#objOut + 1] = p end
      for _, x in ipairs(ws) do objOut[#objOut + 1] = x end
    elseif u.kind == "frozen" then objOut[#objOut + 1] = u.s
    elseif u.kind == "punct" then objOut[#objOut + 1] = { punct = u.s }
    elseif u.kind == "vp" then
      -- a second verb group in the same clause ("help me find"): infinitive
      local f2 = analyzeVP(u)
      if f2.main then
        local t2 = lexOut(lang, f2.main.lemma, "v", f2.main.k)
        objOut[#objOut + 1] = t2 or f2.main.lemma
      end
    elseif u.kind == "adv" then
      local w = (u.k and (API.HandLookup("en", lang, u.k) or select(1, API.DictLookup("en", lang, u.k)))) or u.k
      if u.k == "too" and lang == "es" then w = "también" end
      objOut[#objOut + 1] = w
    elseif u.kind == "wh" then objOut[#objOut + 1] = C.wh[u.k] or u.k
    else
      local w = u.k and ((API.HandLookup("en", lang, u.k)) or select(1, API.DictLookup("en", lang, u.k))) or u.s
      objOut[#objOut + 1] = w or u.k
    end
  end
  -- verbs that take "de" before their object: precisar de, avoir besoin de
  if main and main.t and (lang == "pt" or lang == "fr" or lang == "it") then
    local needDe = (lang == "pt" and main.t == "precisar") or (lang == "fr" and main.t:find("^avoir besoin")) or (lang == "it" and main.t:find("^avere bisogno"))
    if needDe and #verbs < 2 then
      for i, x in ipairs(objOut) do
        if type(x) == "string" then insert(objOut, i, lang == "it" and "di" or "de"); break end
      end
    end
  end
  if f.predPP and main then
    local tl = lexOut(lang, f.predPP, "v", f.predPPk)
    local pp = tl and participle(lang, tl, sg or "m", spl)
    if pp then
      if lang == "de" then
        local at = #objOut + 1
        for q = 1, #objOut do if type(objOut[q]) == "table" then at = q break end end
        insert(objOut, at, pp)
      else insert(objOut, 1, pp) end
      if (lang == "es" or lang == "pt") and main.t == "ser" then main.t = "estar" end
    end
  end
  -- trailing punctuation goes after everything (German end verbs come before it)
  local tailP = {}
  while #objOut > 0 and type(objOut[#objOut]) == "table" do insert(tailP, 1, remove(objOut)) end
  -- verbs
  local vparts = {}          -- finite part(s)
  local nonfin = {}          -- infinitives / participles (German: to the end)
  local tenseOf = function()
    if f.future then return "fut" end
    if f.cond then return "cond" end
    if f.past and f.prog then return "impf" end
    if f.past or f.perfect then return "past" end
    return "pres"
  end
  local tense = tenseOf()
  local mainT = main and main.t
  local comp = {}
  for i = 2, #verbs do comp[#comp + 1] = verbs[i] end
  local fin, nf = nil, {}
  local function ctrl(tl)
    local p = C.ctrlPrep and C.ctrlPrep[tl or ""]
    return p
  end
  if imperative and main and mainT then
    if lang == "es" then
      fin = imperativeForm("es", mainT, f.neg)
      if f.neg then vparts[#vparts + 1] = "no" end
    elseif lang == "pt" then
      fin = imperativeForm("pt", mainT); if f.neg then vparts[#vparts + 1] = "não" end
    elseif lang == "it" then
      fin = imperativeForm("it", mainT, f.neg)
      if f.neg then vparts[#vparts + 1] = "non" end
    elseif lang == "fr" then
      fin = imperativeForm("fr", mainT)
      if fin and (mainT:find("er$") or mainT == "aller") then fin = fin:gsub("s$", "") end
    else
      fin = imperativeForm("de", mainT)
      if not fin then local stem = mainT:gsub("e?n$", ""); fin = stem end
    end
    fin = fin or mainT
  elseif main and mainT then
    local modalT = f.modal and C.aux[(f.modal == "could" and "can") or (f.modal == "might" and "can") or (f.modal == "may" and "can") or f.modal]
    if f.modal == "must" and lang ~= "de" then modalT = C.aux.must end
    local lemma0 = mainT
    if f.prog and lang ~= "es" and lang ~= "pt" and lang ~= "it" then f.prog = false end
    local helper, helperTense
    if main.copula and tense == "past" and (lang == "es" or lang == "pt") and mainT == "estar" then tense = "impf" end
    local tenseTag = ({ es = { pres = "pri", past = "ifi", impf = "pii", cond = "cni" }, pt = { pres = "pri", past = "ifi", impf = "pii", cond = "cni" },
                        fr = { pres = "pri", past = "pc", impf = "pii", cond = "cni" }, de = { pres = "pri", past = "perf", impf = "pii", cond = "cni" },
                        it = { pres = "pri", past = "pc", impf = "pii", cond = "cni" } })[lang]
    if modalT then
      -- modal + infinitive
      local mt = (f.modal == "could" or f.modal == "should" or f.modal == "might") and (tenseTag.cond) or (f.past and tenseTag.past) or "pri"
      if lang == "de" and mt == "cni" then mt = "pis" end
      if (lang == "fr" or lang == "de" or lang == "it") and mt == "pc" or mt == "perf" then mt = (lang == "de") and "pii" or "pii" end
      fin = finite(lang, modalT, mt, person) or modalT
      if f.modal == "must" and C.aux.mustPrep and C.aux.mustPrep ~= "" then fin = fin .. " " .. C.aux.mustPrep end
      nf[#nf + 1] = lemma0
    elseif tense == "past" and vp.advs and (function() for _, a in ipairs(vp.advs) do if a == "just" then return true end end end)() and lang ~= "de" then
      if lang == "es" then fin = (finite("es", "acabar", "pri", person) or "acabo") .. " de"
      elseif lang == "pt" then fin = (finite("pt", "acabar", "ifi", person) or "acabei") .. " de"
      elseif lang == "it" then                                   -- "ho appena preso"
        local etre = L.it.etre[lemma0]
        fin = (finite("it", etre and "essere" or "avere", "pri", person) or "ho") .. " appena"
        lemma0 = participle("it", lemma0, etre and sg or "m", etre and person >= 4) or lemma0
      else fin = (finite("fr", "venir", "pri", person) or "viens") .. " de" end
      nf[#nf + 1] = lemma0
      vp.justDone = true
    elseif tense == "fut" then
      if lang == "de" then fin = finite("de", "werden", "pri", person) or "werde"; nf[#nf + 1] = lemma0
      elseif lang == "it" then fin = finite("it", lemma0, "fti", person) or finite("it", lemma0, "pri", person)
      else
        fin = finite(lang, C.aux.fut, "pri", person)
        if C.aux.futPrep ~= "" then fin = fin .. " " .. C.aux.futPrep end
        nf[#nf + 1] = lemma0
      end
    elseif tense == "cond" then
      if lang == "de" then fin = finite("de", "werden", "pis", person) or "würde"; nf[#nf + 1] = lemma0
      else fin = finite(lang, lemma0, "cni", person) end
    elseif f.prog and (lang == "es" or lang == "pt" or lang == "it") and main.en ~= "go" and main.en ~= "come" then
      fin = finite(lang, C.aux.prog, f.past and "pii" or "pri", person)
      nf[#nf + 1] = gerund(lang, lemma0) or lemma0
      ctx.gerund = true
    elseif tense == "past" and (lang == "fr" or lang == "de" or lang == "it") and not main.copula and not (lang == "fr" and lemma0 == "être") then
      -- passé composé / Perfekt / passato prossimo
      if lang == "it" then
        local first, restW = lemma0:match("^(%S+)(.*)$")
        local etre = L.it.etre[first]
        fin = finite("it", etre and "essere" or "avere", "pri", person)
        local pp = participle("it", first, etre and sg or "m", etre and (person >= 4 or spl))
        nf[#nf + 1] = (pp or first) .. restW
      elseif lang == "fr" then
        local etre = L.fr.etre[lemma0]
        fin = finite("fr", etre and "être" or "avoir", "pri", person)
        local pp = participle("fr", lemma0, etre and sg or "m", etre and (person >= 4))
        nf[#nf + 1] = pp or lemma0
      else
        local sein = L.de.sein[lemma0]
        fin = finite("de", sein and "sein" or "haben", "pri", person)
        nf[#nf + 1] = participle("de", lemma0) or lemma0
      end
    elseif tense == "past" and (lang == "fr" or lang == "de" or lang == "it") then
      fin = finite(lang, lemma0, "pii", person)
    else
      local tt = tenseTag[tense] or "pri"
      fin = finite(lang, lemma0, tt, person)
      if not fin and (lang == "es" or lang == "pt") and tense == "past" and API.ConjugatePast then
        fin = API.ConjugatePast(lang, lemma0, person, packOf(lang), {})
      end
    end
    fin = fin or (API.Conjugate and API.Conjugate(lang, lemma0, person, packOf(lang))) or lemma0
    -- complement verbs ("want to buy"): infinitive (+ preposition)
    for _, cv in ipairs(comp) do
      local tl = cv.t or cv.en
      if tl == "__be" then tl = ({ es = "estar", pt = "estar", fr = "être", de = "sein", it = "essere" })[lang] end
      local prev = (#nf > 0) and nf[#nf] or lemma0
      local pr = ctrl(prev)
      if pr and pr ~= "" then nf[#nf + 1] = pr end
      if lang == "de" and not (L.de.modal[prev] or #nf == 0 and L.de.modal[lemma0]) and not L.de.modal[lemma0] then nf[#nf + 1] = "zu" end
      nf[#nf + 1] = tl
    end
  end
  local function deSplitSep(v)
    -- separable German verb: "anrufen" -> "rufe ... an"
    return v
  end
  -- negation and clitics around the finite verb
  local function cliticStr(forFr)
    local t = {}
    table.sort(cl, function(a, b) return (a.ind and 1 or 0) > (b.ind and 1 or 0) and lang ~= "fr" end)
    for _, c in ipairs(cl) do t[#t + 1] = c.w end
    return concat(t, " ")
  end
  local finalVerb = {}
  -- adverbs between the subject and the verb ("I really need", "I just got")
  local advOut = {}
  for _, a in ipairs(vp.advs or {}) do
    if a == "just" and vp.justDone then
    elseif a == "just" and lang == "de" then advOut[#advOut + 1] = "gerade"
    else
      local w = API.HandLookup("en", lang, a) or select(1, API.DictLookup("en", lang, a))
      if a == "really" then w = ({ es = "realmente", pt = "realmente", fr = "vraiment", de = "wirklich", it = "davvero" })[lang] end
      if w then advOut[#advOut + 1] = w:match("^([^/]+)") end
    end
  end
  if (lang == "es" or lang == "pt") and #advOut > 0 then for _, x in ipairs(advOut) do finalVerb[#finalVerb + 1] = x end end
  if lang == "it" and #advOut > 0 and fin then fin = fin .. " " .. concat(advOut, " ") end
  if lang == "fr" and #advOut > 0 and fin then fin = fin .. " " .. concat(advOut, " ") end
  if lang == "es" or lang == "pt" or lang == "it" then
    local clitic = #cl > 0 and cliticStr() or nil
    if lang == "it" and clitic then clitic = clitic:gsub("^gli lo$", "glielo"):gsub("^mi lo$", "me lo"):gsub("^ti lo$", "te lo"):gsub("^ci lo$", "ce lo") end
    if imperative and lang == "it" and clitic then
      fin = itAttach(fin, (clitic:gsub(" ", "")))                                   -- aiutami, dammi, non aiutarmi
      clitic = nil
    end
    if imperative and not f.neg and lang == "es" and clitic then
      fin = esAttach(fin, (clitic:gsub(" ", "")))
      clitic = nil
    end
    if clitic and #nf > 0 and lang == "es" and not ctx.gerund then
      -- attach to the infinitive: "voy a ayudarte", "puedo ayudarte"
      nf[#nf] = nf[#nf] .. clitic:gsub(" ", ""); clitic = nil
    end
    if clitic and #nf > 0 and lang == "it" and not ctx.gerund and nf[#nf]:find("re$") then
      nf[#nf] = itAttach(nf[#nf], (clitic:gsub(" ", ""))); clitic = nil              -- posso aiutarti
    end
    if f.neg and not imperative then finalVerb[#finalVerb + 1] = (f.never and (lang == "es" and "nunca" or "nunca")) or C.neg end
    if f.neg and imperative and lang ~= "es" and lang ~= "pt" and lang ~= "it" then finalVerb[#finalVerb + 1] = C.neg end
    for _, x in ipairs(vparts) do finalVerb[#finalVerb + 1] = x end
    if clitic and lang == "pt" and #nf > 0 and not ctx.gerund then
      nf[1] = clitic .. " " .. nf[1]; clitic = nil
    end
    if clitic and lang == "pt" and ctx.gerund then
      finalVerb[#finalVerb + 1] = fin; finalVerb[#finalVerb + 1] = clitic; fin = nil
    elseif clitic then finalVerb[#finalVerb + 1] = clitic end
    if fin then finalVerb[#finalVerb + 1] = fin end
    for _, x in ipairs(nf) do finalVerb[#finalVerb + 1] = x end
  elseif lang == "fr" then
    local clitic = #cl > 0 and cliticStr() or nil
    if imperative and not f.neg then
      local s = fin
      for _, c in ipairs(cl) do s = s .. "-" .. (c.ind and c.w or (c.stress or c.w)) end
      finalVerb[#finalVerb + 1] = s
    else
      if f.neg or ctx.frNe then finalVerb[#finalVerb + 1] = "ne" end
      if clitic and #nf == 0 then finalVerb[#finalVerb + 1] = clitic end
      finalVerb[#finalVerb + 1] = fin
      if f.neg then finalVerb[#finalVerb + 1] = f.never and "jamais" or (ctx.frPlus and "plus" or "pas") end
      if clitic and #nf > 0 then finalVerb[#finalVerb + 1] = clitic end
      for _, x in ipairs(nf) do finalVerb[#finalVerb + 1] = x end
    end
  end
  -- assemble
  local res = {}
  local function add(x) if x and x ~= "" then res[#res + 1] = x end end
  local function addAll(t) for _, x in ipairs(t) do res[#res + 1] = x end end
  local lead = {}
  local leadIsSoft = {}
  local leadSoft
  for _, u in ipairs(before) do
    if u.kind == "intj" or (u.kind == "adv" and (u.k == "please" or u.k == "pls" or u.k == "plz")) then leadIsSoft[#lead + 1] = true end
    if u.kind == "punct" then lead[#lead + 1] = { punct = u.s }
    elseif u.kind == "sub" or u.kind == "coord" then lead[#lead + 1] = C.cnj[u.k] or u.k
    elseif u.kind == "wh" then lead[#lead + 1] = C.wh[u.k] or u.k
    elseif u.kind == "keep" then lead[#lead + 1] = u.s
    elseif u.kind == "intj" or u.kind == "adv" or u.kind == "frozen" then
      lead[#lead + 1] = (u.kind == "frozen" and u.s) or (u.k and (API.HandLookup("en", lang, u.k) or select(1, API.DictLookup("en", lang, u.k)))) or u.k
    elseif u.kind == "pp" then
      local p = C.prep[u.prep] or u.prep
      local ws = buildNP(lang, u.np, lang == "de" and (L.de.prepCase[p] or "dat") or nil, "pobj")
      lead[#lead + 1] = p; for _, x in ipairs(ws) do lead[#lead + 1] = x end
    elseif u.kind == "np" then for _, x in ipairs(buildNP(lang, u, "nom", "obj")) do lead[#lead + 1] = x end
    end
  end
  if lang ~= "de" then
    addAll(lead)
    local leadWh = false
    for _, u in ipairs(before) do if u.kind == "wh" then leadWh = true end end
    if (clause.embedded or leadWh) and subj and not subj.pron and not subj.indef and #objOut == 0 then
      addAll(finalVerb); addAll(subjOut)
    else
      addAll(subjOut)
      addAll(finalVerb)
    end
    for _, x in ipairs(objOut) do res[#res + 1] = x end
  else
    -- German: verb second (main clause), verb first (yes/no question, order), verb last (after weil / dass / wenn ...)
    local isSub = (clause.sub and L.de.sub[L.de.cnj[clause.sub] or ""]) or clause.embedded
    local finW = fin
    local partEnd = {}
    -- separable verbs: "anrufen" -> "ruf ... an"
    local mainLem = mainT or ""
    local sepPart
    if not isSub and #nf == 0 and fin then
      for _, pfx in ipairs(L.de.sep) do
        if mainLem:sub(1, #pfx) == pfx and #mainLem > #pfx + 3 and fin:sub(1, #pfx) == pfx then
          sepPart = pfx; finW = fin:sub(#pfx + 1); break
        end
      end
    end
    -- objects: pronouns first, then the rest; "nicht" before the end verbs
    local pronObj, other = {}, {}
    for _, u in ipairs(objs) do end
    -- clause pieces
    local wh, leadOther = {}, {}
    leadSoft = {}
    for li, x in ipairs(lead) do
      if type(x) == "string" and (x == L.de.wh.where or x == L.de.wh.what or x == L.de.wh.who or x == L.de.wh.when or x == L.de.wh.why or x == L.de.wh.how) then wh[#wh + 1] = x
      else leadOther[#leadOther + 1] = x; if leadIsSoft[li] then leadSoft[#leadOther] = true end end
    end
    local tail = {}
    for _, x in ipairs(nf) do tail[#tail + 1] = x end
    if sepPart then insert(tail, 1, sepPart) end
    local negW = (f.neg and not ctx.negUsed) and (f.never and "nie" or "nicht") or nil
    -- time words go right after the verb (TeKaMoLo): pull them out of the objects
    local TIME = set({ "heute", "morgen", "jetzt", "später", "gestern", "bald", "nochmal", "wieder", "schon", "noch", "gleich", "heute abend", "dann", "auch", "gerade", "immer", "oft", "nie" })
    local timeW, objW = {}, {}
    for _, x in ipairs(objOut) do
      if type(x) == "string" and TIME[low(x)] then timeW[#timeW + 1] = x else objW[#objW + 1] = x end
    end
    if dePlaceOut then for _, x in ipairs(dePlaceOut) do objW[#objW + 1] = x end end
    for ai = #advOut, 1, -1 do insert(timeW, 1, advOut[ai]) end
    local pr = deProns or {}
    -- "nicht" goes after definite objects, before indefinite / prepositional ones: keep it simple - before the end verbs
    local subjIsPron = subj and subj.pron
    local function subjAndPron()
      -- "kannst du mir", but "kann mir jemand"
      if subjIsPron then addAll(subjOut); addAll(pr) else addAll(pr); addAll(subjOut) end
    end
    if isSub then
      if clause.embedded or (clause.sub and ci and ci > 1) then end
      for _, x in ipairs(leadOther) do add(x) end
      addAll(wh)
      addAll(subjOut); addAll(pr); addAll(timeW); addAll(objW); if negW then add(negW) end; addAll(tail); add(finW)
    elseif imperative then
      addAll(leadOther); add(finW); addAll(pr); addAll(timeW); addAll(objW); if negW then add(negW) end; addAll(tail)
    elseif question and #subjOut > 0 and #wh == 0 and not (subj and subj.indef and (subj.indef == "who" or subj.indef == "what")) then
      addAll(leadOther); add(finW); subjAndPron(); addAll(timeW); addAll(objW); if negW then add(negW) end; addAll(tail)
    elseif #wh > 0 then
      addAll(wh); add(finW); subjAndPron(); addAll(timeW); addAll(objW); if negW then add(negW) end; addAll(tail)
    else
      -- leading coordinators (und / aber / also) don't take the first place
      local first = {}
      local coordLead = {}
      for li, x in ipairs(leadOther) do
        if type(x) == "string" and (x == "und" or x == "aber" or x == "oder" or x == "denn" or x == "also" or leadSoft[li]) then coordLead[#coordLead + 1] = x else first[#first + 1] = x end
      end
      addAll(coordLead)
      local realFirst = 0
      for _, x in ipairs(first) do if type(x) == "string" then realFirst = realFirst + 1 end end
      if realFirst > 0 and #subjOut > 0 then
        addAll(first); add(finW); subjAndPron()
      else
        addAll(first); addAll(subjOut); add(finW); addAll(pr)
      end
      addAll(timeW); addAll(objW); if negW then add(negW) end; addAll(tail)
    end
  end
  for _, x in ipairs(tailP) do res[#res + 1] = x end
  return res, { imperative = imperative, question = question, f = f, main = main }
end

---------------------------------------------------------------------------
-- English -> target: whole text
---------------------------------------------------------------------------
-- hand phrases (multi-word) the classic tables know: frozen units ("auction house", "thanks for the group", "by the way")
local FREEZE_BLOCK = set({ "to", "not", "want", "need", "know", "like", "go", "come", "get", "got", "make", "think", "let", "see", "look", "can", "will", "would" })
local FREEZE_IDIOM = { ["tell me"] = "imp", ["give me"] = "imp", ["let me know"] = "imp", ["follow me"] = "imp", ["wait for me"] = "imp",
  ["invite me"] = "imp", ["see you"] = true, ["see you later"] = true, ["see ya"] = true, ["i'll be back"] = true, ["i will be back"] = true,
  ["it's worth it"] = true, ["it is worth it"] = true, ["never mind"] = true, ["my bad"] = true, ["no problem"] = true, ["good luck"] = true,
  ["have fun"] = true, ["good game"] = true, ["well played"] = true, ["thank you"] = true, ["thanks for"] = true, ["no worries"] = true,
  ["i'm coming"] = true, ["on my way"] = true, ["be right back"] = true, ["i don't know"] = true, ["i dont know"] = true, ["is out of mana"] = true,
  ["let's go"] = true, ["lets go"] = true, ["in it"] = true, ["i'm coming"] = true, ["right now"] = true }
local NO_FREEZE_START = set({ "i", "you", "we", "they", "he", "she", "it", "can", "will", "do", "does", "is", "are", "am", "have", "has", "want", "need", "don't", "not", "let", "to", "the", "a", "my", "your" })
local function freezePhrases(ws, lang)
  local idx = {}
  for i, w in ipairs(ws) do if not w.sep then idx[#idx + 1] = i end end
  local out = {}
  local used = {}
  local k = 1
  local res = {}
  while k <= #idx do
    local done = false
    for len = math.min(6, #idx - k + 1), 2, -1 do
      local parts, ok = {}, true
      for m = 0, len - 1 do
        local a = idx[k + m]
        if m > 0 then
          for g = idx[k + m - 1] + 1, a - 1 do if not ws[g].s:find("^%s+$") then ok = false end end
        end
        parts[#parts + 1] = ws[a].k
      end
      local key = concat(parts, " ")
      local grammarWord = false
      for _, p in ipairs(parts) do
        if FREEZE_BLOCK[p] or EN_PRON[p] or EN_BE[p] or EN_HAVE[p] or EN_DO[p] or EN_MODAL[p] or p:find("ing$") then grammarWord = true end
      end
      local key2 = key:gsub("^it is ", "it's "):gsub("^i will ", "i'll "):gsub("^i am ", "i'm "):gsub("^do not ", "don't ")
      local idiom = FREEZE_IDIOM[key] or FREEZE_IDIOM[key2]
      if idiom then
        local pk = k > 1 and ws[idx[k - 1]].k
        if pk and (pk == "to" or EN_MODAL[pk] or EN_PRON[pk] or EN_DO[pk] or EN_INDEF[pk] or pk == "you") and not EN_PRON[parts[1]] then idiom = nil end
      end
      if ok and (idiom or not grammarWord) then
        local v = API.HandLookup("en", lang, key) or API.HandLookup("en", lang, key2)
        if v then
          local a, b = idx[k], idx[k + len - 1]
          res[#res + 1] = { a = a, b = b, v = v:match("^([^/]+)") or v, key = key, imp = (idiom == "imp") }
          k = k + len
          done = true
          break
        end
      end
    end
    if not done then k = k + 1 end
  end
  if #res == 0 then return ws end
  local new = {}
  local r = 1
  local i = 1
  while i <= #ws do
    local fr = res[r]
    if fr and i == fr.a then
      new[#new + 1] = { s = fr.key, k = fr.key, frozen = true, frozenOut = fr.v, frozenImp = fr.imp }
      i = fr.b + 1
      r = r + 1
    else
      new[#new + 1] = ws[i]
      i = i + 1
    end
  end
  return new
end

function SY.FromEnglish(text, lang)
  local analytic = SY.ANALYTIC and SY.ANALYTIC[lang]          -- Indonesian / Chinese: Syntax3.lua
  if analytic then
    if not (MO and MO.Has("en") and packOf(lang)) then return nil end
  else
    if not (MO and MO.Has("en") and MO.Has(lang) and L[lang]) then return nil end
    local P = packOf(lang)
    if not (P and P.bi_e2x) then return nil end
  end
  local ws = enWords(text)
  ws = freezePhrases(ws, lang)
  tagEnglish(ws, lang)
  local units = chunkEnglish(ws)
  local cls = clausesOf(units)
  local pieces = {}
  local info = { clauses = #cls, unknown = 0, words = 0 }
  for ci, c in ipairs(cls) do
    local res, meta
    if analytic then res = SY.RenderAnalytic(lang, c) else res, meta = render(lang, c) end
    if not res then return nil end
    if lang == "de" and ci > 1 and (c.embedded or (c.sub and L.de.sub[L.de.cnj[c.sub] or ""])) and not cls[ci - 1].endP then
      pieces[#pieces + 1] = { punct = ", " }
    end
    for _, x in ipairs(res) do
      if type(x) == "table" then pieces[#pieces + 1] = x
      else pieces[#pieces + 1] = x end
    end
    if c.endP and not (res[#res] and type(res[#res]) == "table" and res[#res].punct) then end
  end
  -- glue: words with spaces, punctuation as written
  local outS = {}
  for _, x in ipairs(pieces) do
    if type(x) == "table" then
      local p = x.punct
      if p:find("^%s+$") then
      else outS[#outS + 1] = { p = p } end
    else
      outS[#outS + 1] = x
    end
  end
  local s = ""
  for i, x in ipairs(outS) do
    if type(x) == "table" then
      local p = x.p:gsub("^%s+", ""):gsub("%s+$", "")
      s = s .. p .. " "
    else
      if s ~= "" and not s:find("%s$") and not s:find("'$") then s = s .. " " end
      s = s .. x
    end
  end
  s = s:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):gsub(" ([,%.!%?;:])", "%1")
  return s, info
end

SY.L = L
SY.tagEnglish = tagEnglish
SY.chunkEnglish = chunkEnglish
SY.clausesOf = clausesOf
SY.analyzeVP = analyzeVP
