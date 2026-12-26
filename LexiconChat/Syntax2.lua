-- Lexicon - grammar engine, part 2: Spanish / Portuguese / French / German -> English.
-- Readings from Morph.lua, the right reading picked in context, phrases built, then English generated
-- from English lemmas + tense / person / number (English morphology from LexiconChat_EN).
local _, own = ...
local API = LexiconChatAPI
if not API or not API.Syntax then return end

local SY = API.Syntax
local MO = API.MorphEngine
local concat, insert, remove = table.concat, table.insert, table.remove
local function low(s) return API.Lower(s or "") end
local function set(list) local t = {}; for _, v in ipairs(list) do t[v] = true end; return t end

---------------------------------------------------------------------------
-- per language: contractions, clitics, helpers
---------------------------------------------------------------------------
local X = {}
X.es = {
  contr = { del = { "de", "el" }, al = { "a", "el" } },
  clitic = set({ "me", "te", "lo", "la", "le", "nos", "os", "los", "las", "les", "se" }),
  enc = { "melo", "mela", "telo", "tela", "selo", "sela", "noslo", "me", "te", "lo", "la", "le", "nos", "los", "las", "les", "se" },
  neg = set({ "no", "nunca", "jamás", "tampoco" }), prog = "estar", perf = "haber", fut = { "ir", "a" },
  modal = { poder = "can", deber = "must", querer = "want", necesitar = "need", saber = "know how" },
  must2 = { "tener", "que" }, past = { ifi = true, pii = true }, prodrop = true,
  subjPron = set({ "yo", "tú", "tu", "él", "ella", "nosotros", "nosotras", "ellos", "ellas", "usted", "ustedes", "vos", "vosotros" }),
  qWords = { ["dónde"] = "where", donde = "where", ["qué"] = "what", que = nil, ["quién"] = "who", ["cuándo"] = "when", ["por qué"] = "why", ["cómo"] = "how", ["cuál"] = "which", ["cuánto"] = "how much", ["cuántos"] = "how many" },
}
X.pt = {
  contr = { ["do"] = { "de", "o" }, da = { "de", "a" }, dos = { "de", "os" }, das = { "de", "as" }, no = { "em", "o" }, na = { "em", "a" },
            nos = { "em", "os" }, nas = { "em", "as" }, ao = { "a", "o" }, aos = { "a", "os" }, ["à"] = { "a", "a" }, ["às"] = { "a", "as" },
            pelo = { "por", "o" }, pela = { "por", "a" }, pelos = { "por", "os" }, pelas = { "por", "as" }, num = { "em", "um" }, numa = { "em", "uma" },
            dum = { "de", "um" }, duma = { "de", "uma" }, nele = { "em", "ele" }, nela = { "em", "ela" }, dele = { "de", "ele" }, dela = { "de", "ela" } },
  clitic = set({ "me", "te", "o", "a", "lhe", "nos", "os", "as", "lhes", "se" }),
  enc = { "me", "te", "lo", "la", "lhe", "nos", "los", "las", "se" },
  neg = set({ "não", "nao", "nunca", "jamais" }), prog = "estar", perf = "ter", fut = { "ir", "" },
  modal = { poder = "can", dever = "must", querer = "want", precisar = "need", saber = "know how" },
  must2 = { "ter", "que" }, past = { ifi = true, pii = true }, prodrop = true,
  subjPron = set({ "eu", "você", "voce", "vc", "ele", "ela", "nós", "a gente", "eles", "elas", "vocês", "tu" }),
  qWords = { onde = "where", ["o que"] = "what", que = nil, quem = "who", quando = "when", ["por que"] = "why", ["porque"] = nil, como = "how", qual = "which", quanto = "how much" },
}
X.it = {
  contr = { del = { "di", "il" }, dello = { "di", "lo" }, della = { "di", "la" }, dei = { "di", "i" }, degli = { "di", "gli" }, delle = { "di", "le" },
            al = { "a", "il" }, allo = { "a", "lo" }, alla = { "a", "la" }, ai = { "a", "i" }, agli = { "a", "gli" }, alle = { "a", "le" },
            nel = { "in", "il" }, nello = { "in", "lo" }, nella = { "in", "la" }, nei = { "in", "i" }, negli = { "in", "gli" }, nelle = { "in", "le" },
            sul = { "su", "il" }, sulla = { "su", "la" }, sui = { "su", "i" }, sulle = { "su", "le" }, dal = { "da", "il" }, dalla = { "da", "la" }, dai = { "da", "i" }, dalle = { "da", "le" } },
  clitic = set({ "mi", "ti", "lo", "la", "gli", "le", "ci", "vi", "li", "si", "ne", "me", "te", "glielo", "gliela" }),
  enc = { "glielo", "gliela", "melo", "mela", "telo", "tela", "mi", "ti", "lo", "la", "gli", "le", "ci", "vi", "li", "si", "ne" },
  neg = set({ "non", "mai", "nemmeno", "neanche" }), prog = "stare", perf = "avere", fut = { "andare", "a" },
  modal = { potere = "can", dovere = "must", volere = "want", sapere = "know how", riuscire = "manage to" },
  past = { ifi = true, pii = true }, prodrop = true,
  subjPron = set({ "io", "tu", "lui", "lei", "noi", "voi", "loro", "egli", "ella" }),
  qWords = { dove = "where", ["dov'"] = "where", cosa = "what", ["che cosa"] = "what", chi = "who", quando = "when", ["perché"] = "why", perche = "why", come = "how", quale = "which", quanto = "how much", quanti = "how many" },
}
X.fr = {
  contr = { du = { "de", "le" }, des = { "de", "les" }, au = { "à", "le" }, aux = { "à", "les" } },
  clitic = set({ "me", "te", "le", "la", "les", "lui", "leur", "nous", "vous", "se", "m", "t", "l", "s", "y", "en" }),
  enc = {},
  neg = set({ "ne", "n", "pas", "jamais", "plus", "rien", "personne" }), prog = nil, perf = "avoir", fut = { "aller", "" },
  modal = { pouvoir = "can", devoir = "must", vouloir = "want", savoir = "know how" },
  past = { pii = true }, prodrop = false,
  subjPron = set({ "je", "j", "tu", "il", "elle", "on", "nous", "vous", "ils", "elles" }),
  qWords = { ["où"] = "where", ou = nil, quoi = "what", qui = "who", quand = "when", pourquoi = "why", comment = "how", quel = "which", quelle = "which", combien = "how much" },
}
X.de = {
  contr = { im = { "in", "dem" }, am = { "an", "dem" }, zum = { "zu", "dem" }, zur = { "zu", "der" }, vom = { "von", "dem" }, beim = { "bei", "dem" },
            ins = { "in", "das" }, ans = { "an", "das" }, aufs = { "auf", "das" } },
  clitic = {}, enc = {},
  neg = set({ "nicht", "nie", "niemals", "kein", "keine", "keinen", "keinem", "keiner", "keines", "net" }), perf = "haben", fut = { "werden", "" },
  modal = { ["können"] = "can", ["müssen"] = "must", sollen = "should", wollen = "want", ["dürfen"] = "may", ["möchten"] = "would like", ["mögen"] = "like" },
  past = { pii = true }, prodrop = false,
  subjPron = set({ "ich", "du", "er", "sie", "es", "wir", "ihr", "man" }),
  qWords = { wo = "where", was = "what", wer = "who", wann = "when", warum = "why", wieso = "why", wie = "how", welche = "which", welcher = "which", welches = "which", wohin = "where", woher = "where from" },
  sep = set({ "zurück", "weiter", "zusammen", "vorbei", "heraus", "herein", "hinaus", "hinein", "an", "ab", "auf", "aus", "ein", "mit", "nach", "vor", "weg", "zu", "los", "fest", "her", "hin", "dabei", "dazu", "um", "bei" }),
  sub = set({ "weil", "dass", "ob", "wenn", "obwohl", "damit", "bevor", "nachdem", "während", "falls", "sobald", "als", "da", "bis" }),
}

---------------------------------------------------------------------------
-- English generation
---------------------------------------------------------------------------
local EN_PRON = { { sg = { "I", "me" }, pl = { "we", "us" } }, { sg = { "you", "you" }, pl = { "you", "you" } },
  { m = { "he", "him" }, f = { "she", "her" }, nt = { "it", "it" }, pl = { "they", "them" } } }
local function enPron(p, n, g, obj)
  local row = EN_PRON[p or 3]
  local cell
  if p == 3 then cell = (n == "pl") and row.pl or row[g or "nt"] or row.nt else cell = row[n == "pl" and "pl" or "sg"] end
  return cell[obj and 2 or 1]
end
local function enGen(lemma, pos, want)
  if not lemma then return nil end
  local first, rest = lemma:match("^(%S+)(.*)$")
  local f = MO.Generate("en", first, pos, want)
  if f then return f .. rest end
end
local function enPlural(lemma)
  if lemma:find(" ") then
    local a, b = lemma:match("^(.*) (%S+)$")
    return a .. " " .. enPlural(b)
  end
  return enGen(lemma, "n", { "pl" }) or (lemma:find("[sxz]$") or lemma:find("[cs]h$")) and lemma .. "es" or (lemma:find("[^aeiou]y$") and lemma:sub(1, -2) .. "ies") or lemma .. "s"
end
local function enPast(lemma) return enGen(lemma, "vblex", { "past" }) or (API.EnPastOf and API.EnPastOf(lemma)) or lemma .. "ed" end
local function enPP(lemma) return enGen(lemma, "vblex", { "pp" }) or (API.EnPPOf and API.EnPPOf(lemma)) or enPast(lemma) end
local function enIng(lemma) return enGen(lemma, "vblex", { "ger" }) or (API.EnIng and API.EnIng(lemma)) or lemma .. "ing" end
local function en3s(lemma)
  local f = enGen(lemma, "vblex", { "pres", "p3", "sg" })
  if f then return f end
  if lemma:find("[sxz]$") or lemma:find("[cs]h$") or lemma:find("o$") then return lemma .. "es" end
  if lemma:find("[^aeiou]y$") then return lemma:sub(1, -2) .. "ies" end
  return lemma .. "s"
end
local function aAn(w) return (w or ""):lower():find("^[aeiou]") and "an" or "a" end

---------------------------------------------------------------------------
-- lexical transfer X -> English
---------------------------------------------------------------------------
local function packOf(lang) return API.packs and API.packs[lang] end
local POSG = { vblex = "v", vbser = "v", vbhaver = "v", vbmod = "v", vaux = "v", n = "n", adj = "adj", adv = "adv", preadv = "adv",
  pr = "pr", prn = "prn", det = "det", predet = "det", cnjcoo = "cnj", cnjsub = "cnj", cnjadv = "cnj", num = "num", ij = "ij" }
local function lexIn(lang, lemma, pos, surface)
  local P = packOf(lang)
  if not P then return nil end
  local g = POSG[pos] or pos
  local k = low(lemma)
  local sk = low(surface or "")
  if sk ~= "" and sk ~= k and P.hx2e and P.hx2e[sk] and g ~= "v" then return P.hx2e[sk], "hand", true end
  -- hand table on the lemma first (WoW words), then Apertium, then the classic dictionary
  local h = P.hx2e and P.hx2e[k]
  if h and not h:find(" ") and g ~= "v" then return h, "hand" end
  local v = P.bi_x2e and P.bi_x2e[k .. "|" .. g]
  if v then return (v:match("^(.-)|")), "bi" end
  if h then
    if g == "v" then h = h:gsub("^to ", "") end
    if g == "v" and h:find("^I ") then h = nil end
    if h then return h, "hand" end
  end
  local d = P.x2e and (P.x2e[k] or P.x2e[low(surface or "")])
  if d then
    if g == "v" then d = d:gsub("^to ", "") end
    return d, "dict"
  end
end
SY.lexIn = lexIn

---------------------------------------------------------------------------
-- analysis
---------------------------------------------------------------------------
local function stripAccents(s) return (API.Strip and API.Strip(s)) or s end

local function readings(lang, w)
  local r = MO.Analyze(lang, w)
  return r
end
local NUM = { uno = "one", una = "one", dos = "two", tres = "three", cuatro = "four", cinco = "five", seis = "six", siete = "seven", ocho = "eight", nueve = "nine", diez = "ten",
  um = "one", duas = "two", ["três"] = "three", quatro = "four", sete = "seven", oito = "eight", nove = "nine", dez = "ten",
  un = "one", deux = "two", trois = "three", quatre = "four", cinq = "five", sept = "seven", huit = "eight", neuf = "nine", dix = "ten",
  eins = "one", zwei = "two", drei = "three", vier = "four", ["fünf"] = "five", sechs = "six", sieben = "seven", acht = "eight", neun = "nine", zehn = "ten" }

-- Spanish / Portuguese verb + attached pronoun: "dame", "ayúdame", "hacerlo"
local function splitEnclitic(lang, w)
  local C = X[lang]
  for _, e in ipairs(C.enc or {}) do
    if #w > #e + 2 and w:sub(-#e) == e then
      local base = w:sub(1, -#e - 1)
      local tries = { base, stripAccents(base) }
      if lang == "pt" and base:find("%-$") then tries = { base:sub(1, -2) } end
      if lang == "it" then                                   -- aiutar+mi -> aiutare, dam+mi -> da, dim+mi -> di
        tries = { base, base .. "e" }
        if base:find("(.)%1$") then tries[#tries + 1] = base:sub(1, -2); tries[#tries + 1] = base:sub(1, -3) end
      end
      for _, b in ipairs(tries) do
        for _, a in ipairs(readings(lang, b)) do
          if (a.pos == "vblex" or a.pos == "vbmod" or a.pos == "vbhaver" or a.pos == "vbser") and (a.t.imp or a.t.inf or a.t.ger) then
            return a, e
          end
        end
      end
    end
  end
end

local ENC_PRON = { me = { 1, "sg" }, te = { 2, "sg" }, lo = { 3, "sg", "nt" }, la = { 3, "sg", "f" }, le = { 3, "sg", "m" },
  nos = { 1, "pl" }, los = { 3, "pl" }, las = { 3, "pl" }, les = { 3, "pl" }, se = { 3, "sg" }, lhe = { 3, "sg", "m" },
  melo = { 1, "sg" }, telo = { 2, "sg" }, selo = { 3, "sg" },
  mi = { 1, "sg" }, ti = { 2, "sg" }, ci = { 1, "pl" }, vi = { 2, "pl" }, li = { 3, "pl" }, gli = { 3, "sg", "m" }, glielo = { 3, "sg", "m" }, gliela = { 3, "sg", "m" } }

-- words: { s, k, sep, readings, pick }
local function tokensX(text, lang)
  local items = API.Tokens(text)
  local P = packOf(lang)
  local out = {}
  -- multi-word hand phrases ("minas de la muerte", "ya voy") are taken as they are
  local idx = {}
  for i, it in ipairs(items) do if not it.sep then idx[#idx + 1] = i end end
  local frozen = {}
  local k = 1
  while k <= #idx do
    local done = false
    for len = math.min(6, #idx - k + 1), 2, -1 do
      local parts, ok = {}, true
      for m = 0, len - 1 do
        local a = idx[k + m]
        if m > 0 then for g = idx[k + m - 1] + 1, a - 1 do if not items[g].s:find("^%s+$") then ok = false end end end
        parts[#parts + 1] = items[a].k
      end
      if ok then
        local key = concat(parts, " ")
        local v = P and P.hx2e and P.hx2e[key]
        if v then frozen[idx[k]] = { last = idx[k + len - 1], v = v }; k = k + len; done = true; break end
      end
    end
    if not done then k = k + 1 end
  end
  local i = 1
  while i <= #items do
    local it = items[i]
    if frozen[i] then
      out[#out + 1] = { s = it.s, k = it.k, frozen = frozen[i].v }
      i = frozen[i].last + 1
    elseif it.sep then
      out[#out + 1] = { sep = true, s = it.s, hard = it.hard }
      i = i + 1
    else
      local w = it.k
      -- French elision and hyphens: l'épée, j'ai, dis-moi
      local pre, rest = w:match("^(%a+)'(.+)$")
      if lang == "fr" and pre and #pre <= 5 then
        out[#out + 1] = { s = pre .. "'", k = pre, elided = true }
        out[#out + 1] = { s = rest, k = rest }
      elseif (lang == "fr" or lang == "pt") and w:find("%-") then
        local a, b = w:match("^(.-)%-(.+)$")
        out[#out + 1] = { s = a, k = a }
        out[#out + 1] = { s = b, k = b, hyphenClitic = true }
      else
        out[#out + 1] = { s = it.s, k = w }
      end
      i = i + 1
    end
  end
  return out
end

-- pick the reading of each word
local FR_ELIDE = { l = "le", j = "je", m = "me", t = "te", s = "se", d = "de", n = "ne", c = "ce", qu = "que", jusqu = "jusque", lorsqu = "lorsque", puisqu = "puisque" }
local function tagX(ws, lang)
  local C = X[lang]
  local P = packOf(lang)
  local wi = {}
  for i, w in ipairs(ws) do if not w.sep then wi[#wi + 1] = i end end
  for n, i in ipairs(wi) do
    local w = ws[i]
    local prev = ws[wi[n - 1] or 0]
    local nxt = ws[wi[n + 1] or 0]
    if prev then for g = wi[n - 1] + 1, i - 1 do if ws[g].s:find("[,;:%.!%?]") then prev = nil end end end
    if nxt then for g = i + 1, wi[n + 1] - 1 do if ws[g].s:find("[,;:%.!%?]") then nxt = nil end end end
    local k = w.k
    if w.elided then k = FR_ELIDE[k] or k; w.k = k end
    if w.frozen then w.cat = "frozen"
    elseif k:find("^%d") then w.cat = "num"
    elseif C.contr[k] and not (lang == "pt" and (k == "a" or k == "o")) then
      w.cat = "contr"; w.prep = C.contr[k][1]; w.det = C.contr[k][2]
    elseif C.qWords[k] then w.cat = "wh"; w.en = C.qWords[k]
    elseif ({ conmigo = "with me", contigo = "with you", comigo = "with me", consigo = "with him" })[k] then
      w.cat = "frozen"; w.frozen = ({ conmigo = "with me", contigo = "with you", comigo = "with me", consigo = "with him" })[k]
    elseif P and P.hx2e and P.hx2e[k] and #readings(lang, k) == 0 then w.cat = "frozen"; w.frozen = P.hx2e[k]
    else
      local r = readings(lang, k)
      if #r == 0 and (lang == "es" or lang == "pt" or lang == "it") then
        local a, enc = splitEnclitic(lang, k)
        if a then
          w.cat = "v"; w.reading = a; w.lemma = a.lemma; w.enc = enc
        end
      end
      if not w.cat then
        local has = {}
        for _, a in ipairs(r) do has[a.pos] = has[a.pos] or a end
        local pc = prev and prev.cat
        local nk = nxt and nxt.k
        local nr = nk and readings(lang, nk) or {}
        local nh = {}
        for _, a in ipairs(nr) do nh[a.pos] = nh[a.pos] or a end
        local nextIsVerb = nh.vblex or nh.vbmod or nh.vbser or nh.vbhaver or nh.vaux
        local function first(pos, test)
          for _, a in ipairs(r) do if a.pos == pos and (not test or test(a)) then return a end end
        end
        local pick
        if has.prn and C.clitic[k] and nextIsVerb and not (has.det and (nh.n or nh.adj)) then
          pick = first("prn"); w.cat = "clitic"
        elseif has.det and (nh.n or nh.adj or nh.num or not nextIsVerb) and not (k == "a" and lang == "pt" and nextIsVerb) then
          pick = first("det"); w.cat = "det"
        elseif has.prn and (C.subjPron[k] or has.prn.t.tn or has.prn.t.subj or has.prn.t.nom) then
          pick = first("prn"); w.cat = "pron"
        elseif has.prn and C.clitic[k] then pick = first("prn"); w.cat = "clitic"
        elseif has.pr and not (has.vblex and (pc == "pron" or pc == "clitic")) then pick = first("pr"); w.cat = "prep"
        elseif (k == "keiner" or k == "niemand") and nextIsVerb then w.cat = "pron"; w.reading = { t = { p3 = true, sg = true } }
        elseif C.neg[k] and (has.adv or has.preadv or k == "pas" or k == "ne" or k == "n" or k == "nicht" or k:find("^kein")) then w.cat = "neg"
        elseif has.cnjcoo then pick = first("cnjcoo"); w.cat = "coord"
        elseif has.cnjsub or has.cnjadv then pick = first("cnjsub") or first("cnjadv"); w.cat = "sub"
        else
          local verbish = has.vblex or has.vbmod or has.vbser or has.vbhaver or has.vaux
          local afterDet = pc == "det" or pc == "adj" or pc == "num" or pc == "contr"
          if (has.n or has.adj) and afterDet then
            if has.n and (not has.adj or not (nh.n)) then pick = first("n"); w.cat = "n" else pick = first("adj"); w.cat = "adj" end
          elseif verbish and (pc == "pron" or pc == "clitic" or pc == "neg" or pc == "aux" or pc == nil or pc == "wh" or pc == "coord" or pc == "sub" or pc == "v" or pc == "adv") then
            -- verbs: prefer a finite reading, then infinitive / participle / gerund
            local best
            for _, a in ipairs(r) do
              if (a.pos == "vblex" or a.pos == "vbmod" or a.pos == "vbser" or a.pos == "vbhaver" or a.pos == "vaux") then
                local score = 0
                if a.t.pri or a.t.ifi or a.t.pii or a.t.fti or a.t.cni then score = 3 end
                if a.t.pri then score = score + 0.5 end
                if pc == "v" or pc == "aux" or (prev and prev.isMod) then if a.t.inf or a.t.pp or a.t.ger then score = 5 end end
                if a.t.prs or a.t.pis then score = score - 1 end
                if a.t.imp and (pc == nil or pc == "coord") and not a.t.p1 then score = score + 1 end
                if prev and prev.cat == "pron" and prev.reading and prev.reading.t then
                  local pt = prev.reading.t
                  if (pt.p1 and a.t.p1) or (pt.p2 and a.t.p2) or (pt.p3 and a.t.p3) then score = score + 2 end
                  if (pt.sg and a.t.sg) or (pt.pl and a.t.pl) then score = score + 1 end
                end
                if not best or score > best[2] then best = { a, score } end
              end
            end
            if best and (best[2] > 0 or not (has.n or has.adj)) then pick = best[1]; w.cat = "v"
            elseif has.n then pick = first("n"); w.cat = "n"
            elseif has.adj then pick = first("adj"); w.cat = "adj"
            elseif best then pick = best[1]; w.cat = "v" end
          elseif has.n then pick = first("n"); w.cat = "n"
          elseif has.adj then pick = first("adj"); w.cat = "adj"
          elseif verbish then
            for _, a in ipairs(r) do if a.pos == "vblex" or a.pos == "vbmod" or a.pos == "vbser" or a.pos == "vbhaver" or a.pos == "vaux" then pick = a break end end
            w.cat = "v"
          elseif has.adv or has.preadv then pick = has.adv or has.preadv; w.cat = "adv"
          elseif has.num then pick = has.num; w.cat = "num"
          elseif has.ij then pick = has.ij; w.cat = "intj"
          elseif has.prn then pick = has.prn; w.cat = "pron"
          elseif has.det then pick = has.det; w.cat = "det"
          else
            w.cat = "unk"
          end
        end
        if pick then w.reading = pick; w.lemma = pick.lemma end
        if w.cat == "v" and pick and C.modal and C.modal[pick.lemma] then w.isMod = true end
      end
    end
    -- German: separable particle at the end of the clause
    if lang == "de" and w.cat == "prep" and (not nxt) and X.de.sep[k] then w.cat = "sepPart" end
  end
end

---------------------------------------------------------------------------
-- English output for one clause
---------------------------------------------------------------------------
local DET_EN = function(lang, w, nextWord)
  local t = w.reading and w.reading.t or {}
  local lem = low(w.lemma or w.k)
  if t.def or lem == "el" or lem == "o" or lem == "le" or lem == "der" or lem == "die" or lem == "das" then return "the" end
  if t.ind or lem == "un" or lem == "um" or lem == "ein" then
    if t.pl then return "some" end
    return "a"
  end
  if t.dem then return (t.pl and "these" or "this") end
  local POS = { mi = "my", mis = "my", tu = "your", tus = "your", su = "his", sus = "his", nuestro = "our", nuestra = "our", nuestros = "our", nuestras = "our",
    meu = "my", minha = "my", meus = "my", minhas = "my", teu = "your", tua = "your", seu = "his", sua = "his", seus = "his", suas = "his", nosso = "our", nossa = "our",
    mon = "my", ma = "my", mes = "my", ton = "your", ta = "your", tes = "your", son = "his", sa = "his", ses = "his", notre = "our", nos = "our", votre = "your", vos = "your", leur = "their", leurs = "their" }
  local wk = low(w.k or "")
  if POS[wk] then return POS[wk] end
  if lem:find("^mein") then return "my" elseif lem:find("^dein") then return "your" elseif lem:find("^sein") then return "his" elseif lem:find("^unser") then return "our" elseif lem:find("^eu") and lem:find("er") then return "your" end
  if t.pos then
    local p = (t.p1 and 1) or (t.p2 and 2) or 3
    local pl = t.pl and (lem == "nuestro" or lem == "nosso" or lem == "notre" or lem == "unser" or lem == "vuestro" or lem == "votre" or lem == "euer")
    if lem == "nuestro" or lem == "nosso" or lem == "notre" or lem == "nos" or lem == "unser" then return "our" end
    if lem == "vuestro" or lem == "votre" or lem == "vos" or lem == "euer" then return "your" end
    if lem == "leur" then return "their" end
    if p == 1 then return "my" elseif p == 2 then return "your" else return "his" end
  end
  local Q = { ["algún"] = "some", alguno = "some", algum = "some", ["ningún"] = "no", ninguno = "no", nenhum = "no", aucun = "no", kein = "no",
    todo = "all", tout = "all", all = "all", mucho = "a lot of", muito = "a lot of", viel = "a lot of", poco = "few", pouco = "few",
    otro = "another", outro = "another", autre = "another", ander = "another", cada = "every", chaque = "every", jeder = "every",
    este = "this", ese = "that", aquel = "that", esse = "that", aquele = "that", ce = "this", dieser = "this", jener = "that", mismo = "same", mesmo = "same", ["même"] = "same" }
  return Q[lem] or (SY.lexIn(lang, lem, "det", w.k)) or ""
end

local function nounEN(lang, w)
  local en, tier, bySurface = lexIn(lang, w.lemma or w.k, "n", w.k)
  local pl = w.reading and w.reading.t and w.reading.t.pl
  if not en then return w.s, false end
  if pl and not en:find("s$") and not bySurface then en = enPlural(en) end
  return en, true
end

local function adjEN(lang, w)
  local en = lexIn(lang, w.lemma or w.k, "adj", w.k)
  return en or w.s, en ~= nil
end

-- English verb phrase from a tense / person / negation / question description
local function enVerbs(v)
  -- v = { lemma, tense = pres|past|fut|cond|perf, prog, person (1..6), neg, question, modal, inf (list of complement verbs), imp }
  local p = v.person or 3
  local sg3 = (p == 3)
  local lemma = v.lemma or "do"
  local out = {}
  local function be(t)
    if t == "past" then return (p == 1 or p == 3) and "was" or "were" end
    if p == 1 then return "am" elseif p == 3 then return "is" else return "are" end
  end
  if v.imp then
    if v.neg then out[#out + 1] = "don't" end
    out[#out + 1] = (lemma == "be") and "be" or lemma
    return out
  end
  if v.modal then
    local m = v.modal
    local mm = ({ can = v.tense == "past" and "could" or "can", must = "have to", should = "should", may = "may", want = "want", need = "need", ["know how"] = "know how", like = "like", ["would like"] = "would like" })[m] or m
    if m == "want" or m == "need" or m == "like" then
      local f = (v.tense == "past") and enPast(m) or (sg3 and en3s(m) or m)
      if v.neg then out[#out + 1] = (v.tense == "past") and "didn't" or (sg3 and "doesn't" or "don't"); f = m end
      out[#out + 1] = f; out[#out + 1] = "to"; out[#out + 1] = lemma
      return out, (v.question and not v.neg) and "do" or nil
    end
    if m == "must" then
      if v.neg then out[#out + 1] = sg3 and "doesn't have to" or "don't have to" else out[#out + 1] = (v.tense == "past") and "had to" or (sg3 and "has to" or "have to") end
      out[#out + 1] = lemma
      return out
    end
    out[#out + 1] = mm
    if v.neg then out[#out] = (mm == "can") and "can't" or (mm == "could") and "couldn't" or (mm .. " not") end
    out[#out + 1] = lemma
    return out, "modal"
  end
  if lemma == "be" then
    local f = be(v.tense)
    if v.tense == "fut" then out = { "will", v.neg and "not" or nil, "be" }; return out end
    if v.neg then f = f .. " not" end
    out[#out + 1] = f
    return out, "be"
  end
  if v.prog then
    local f = be(v.tense == "past" and "past" or "pres")
    if v.neg then f = f .. " not" end
    out[#out + 1] = f; out[#out + 1] = enIng(lemma)
    return out, "be"
  end
  if v.tense == "fut" then
    out[#out + 1] = v.neg and "won't" or "will"; out[#out + 1] = lemma
    return out, "modal"
  end
  if v.tense == "goingto" then
    local f = be("pres"); if v.neg then f = f .. " not" end
    out[#out + 1] = f; out[#out + 1] = "going to"; out[#out + 1] = lemma
    return out, "be"
  end
  if v.tense == "cond" then
    out[#out + 1] = v.neg and "wouldn't" or "would"; out[#out + 1] = lemma
    return out, "modal"
  end
  if v.tense == "perf" then
    out[#out + 1] = (sg3 and "has" or "have") .. (v.neg and "n't" or ""); out[#out + 1] = enPP(lemma)
    return out, "have"
  end
  if v.tense == "past" then
    if v.neg or v.question then out[#out + 1] = v.neg and "didn't" or "did"; out[#out + 1] = lemma; return out, "do" end
    out[#out + 1] = enPast(lemma)
    return out
  end
  if lemma == "have" and v.question then out[#out + 1] = sg3 and "does" or "do"; out[#out + 1] = "have"; return out, "do" end
  if v.neg or v.question then
    out[#out + 1] = sg3 and (v.neg and "doesn't" or "does") or (v.neg and "don't" or "do")
    out[#out + 1] = lemma
    return out, "do"
  end
  out[#out + 1] = sg3 and en3s(lemma) or lemma
  return out
end
SY.enVerbs = enVerbs

local function personOf(t)
  if not t then return nil end
  local p = (t.p1 and 1) or (t.p2 and 2) or (t.p3 and 3)
  if not p then return nil end
  if t.pl then p = p + 3 end
  return p
end

local TENSE = function(t)
  if not t then return "pres" end
  if t.ifi or t.pii or t.past or t.pis or t.ppii then return "past" end
  if t.fti then return "fut" end
  if t.cni then return "cond" end
  return "pres"
end

-- one clause: list of word objects (no separators, except kept punctuation at the end)
local function clauseEN(lang, ws, endP)
  local C = X[lang]
  local P = packOf(lang)
  local out = {}
  local function add(x) if x and x ~= "" then out[#out + 1] = x end end
  -- 1) find the verb group: clitics, negation, auxiliaries, verbs
  local vStart, vEnd
  local verbs, clitics, negs = {}, {}, {}
  for i, w in ipairs(ws) do
    if w.cat == "v" then verbs[#verbs + 1] = i; vStart = vStart or i; vEnd = i end
  end
  local units = {}
  -- noun phrases
  local i = 1
  local subjNP, subjPron
  local nps = {}
  local consumed = {}
  -- build NPs: det? adj* noun adj* (de N)?
  local function np(j)
    local d, adjsPre, noun, adjsPost = nil, {}, nil, {}
    local k = j
    local poss
    if ws[k] and (ws[k].cat == "det" or ws[k].cat == "contr") then d = ws[k]; k = k + 1 end
    if ws[k] and ws[k].cat == "num" then poss = ws[k]; k = k + 1 end
    while ws[k] and ws[k].cat == "adj" do adjsPre[#adjsPre + 1] = ws[k]; k = k + 1 end
    if ws[k] and (ws[k].cat == "n" or ws[k].cat == "unk" or ws[k].cat == "frozen") then noun = ws[k]; k = k + 1 end
    if not noun then
      if #adjsPre > 0 then return { adjs = adjsPre, det = d, num = poss }, k end
      return nil, j
    end
    while ws[k] and ws[k].cat == "adj" do adjsPost[#adjsPost + 1] = ws[k]; k = k + 1 end
    return { det = d, num = poss, noun = noun, adjs = adjsPre, adjsPost = adjsPost }, k
  end
  local npEN
  function npEN(x, asSubj)
    local t = {}
    local nounS, nounOk
    if x.noun then
      if x.noun.cat == "frozen" then nounS = x.noun.frozen
      elseif x.noun.cat == "unk" then nounS = x.noun.s
      else nounS = nounEN(lang, x.noun) end
    end
    local detS
    if x.det then
      if x.det.cat == "contr" then detS = "the"
      else detS = DET_EN(lang, x.det) end
      if detS == "a" then
        local nx = (#x.adjs > 0 and adjEN(lang, x.adjs[1])) or (#(x.adjsPost or {}) > 0 and adjEN(lang, x.adjsPost[1])) or nounS
        detS = aAn(nx)
      end
      if x.noun and x.noun.reading and x.noun.reading.t and x.noun.reading.t.pl and detS == "a" then detS = "some" end
    end
    if detS and detS ~= "" then t[#t + 1] = detS end
    if x.num then t[#t + 1] = NUM[low(x.num.k or "")] or x.num.s end
    for _, a in ipairs(x.adjs) do t[#t + 1] = (adjEN(lang, a)) end
    for _, a in ipairs(x.adjsPost or {}) do t[#t + 1] = (adjEN(lang, a)) end
    if x.ofNP and x.ofBare and x.ofNP.noun then t[#t + 1] = (nounEN(lang, x.ofNP.noun)) end
    if nounS then t[#t + 1] = nounS end
    if x.ofNP and not x.ofBare then
      t[#t + 1] = "of"
      for _, y in ipairs(npEN(x.ofNP)) do t[#t + 1] = y end
    end
    return t
  end
  -- 2) walk the clause
  local seq = {}
  local j = 1
  while j <= #ws do
    local w = ws[j]
    if w.cat == "det" or w.cat == "n" or w.cat == "adj" or w.cat == "unk" or (w.cat == "num") or (w.cat == "frozen" and not w.frozen:find("^I ") and not w.frozen:find("^you ") and not w.frozen:find("^we ")) then
      local x, k2 = np(j)
      if x then
        -- "misión del lobo" -> "wolf quest"; "espada del jefe" -> "the boss's sword"
        local a, b = ws[k2], ws[k2 + 1]
        if a and ((a.cat == "prep" and (low(a.lemma or a.k) == "de" or low(a.k) == "de" or low(a.k) == "von")) or (a.cat == "contr" and (a.prep == "de" or a.prep == "von"))) then
          local y, k3 = np(a.cat == "contr" and k2 + 1 or k2 + 1)
          if a.cat == "contr" then
            local yy, kk = np(k2 + 1)
            if yy then yy.det = yy.det or a; y, k3 = yy, kk end
          end
          if y and y.noun then
            x.ofNP = y; x.ofBare = not y.det and a.cat ~= "contr"
            k2 = k3
          end
        end
        seq[#seq + 1] = { kind = "np", np = x }
        j = k2
      else
        seq[#seq + 1] = { kind = "w", w = w }
        j = j + 1
      end
    elseif w.cat == "contr" then
      local x, k2 = np(j + 1)
      if x then x.det = x.det or w; seq[#seq + 1] = { kind = "pp", prep = w.prep, np = x, contr = true }; j = k2
      else seq[#seq + 1] = { kind = "w", w = w }; j = j + 1 end
    elseif w.cat == "prep" then
      local x, k2 = np(j + 1)
      if x then seq[#seq + 1] = { kind = "pp", prep = w.lemma or w.k, prepW = w, np = x }; j = k2
      elseif ws[j + 1] and (ws[j + 1].cat == "pron") then seq[#seq + 1] = { kind = "pp", prep = w.lemma or w.k, prepW = w, pron = ws[j + 1] }; j = j + 2
      else seq[#seq + 1] = { kind = "w", w = w }; j = j + 1 end
    else
      seq[#seq + 1] = { kind = "w", w = w }
      j = j + 1
    end
  end
  -- 3) verb group description
  local vdesc = { neg = false }
  local mainV, auxV, subjFromVerb
  local objPron = {}
  local hasQ = endP and endP:find("%?")
  local subjS
  local before, after = {}, {}
  local seenVerb = false
  local vtoks = {}
  for si, u in ipairs(seq) do
    local w = u.w
    if u.kind == "w" and (w.cat == "v" or w.cat == "clitic" or w.cat == "neg" or w.cat == "sepPart") and not (w.cat == "neg" and seenVerb and lang ~= "de" and lang ~= "fr") then
      vtoks[#vtoks + 1] = w
      if w.cat == "v" then seenVerb = true end
    elseif not seenVerb then before[#before + 1] = u
    else after[#after + 1] = u end
  end
  -- German: a verb-final clause / Perfekt participle at the end belongs to the verb group (already gathered)
  local finite, nonfin = nil, {}
  for _, w in ipairs(vtoks) do
    if w.cat == "neg" then vdesc.neg = true
    elseif w.cat == "clitic" then
      local t = w.reading and w.reading.t or {}
      local p = personOf(t) or 3
      local en = enPron(p > 3 and p - 3 or p, (p > 3) and "pl" or "sg", t.f and "f" or (t.m and lang ~= "es") and "m" or "nt", true)
      if low(w.k) == "se" then en = nil end
      if low(w.k) == "le" or low(w.k) == "lhe" or low(w.k) == "lui" then en = "him" end
      if low(w.k) == "les" and lang ~= "fr" then en = "them" end
      if en then objPron[#objPron + 1] = en end
    elseif w.cat == "sepPart" then vdesc.sep = w.k
    elseif w.cat == "v" then
      local t = w.reading and w.reading.t or {}
      if not finite and (t.pri or t.ifi or t.pii or t.fti or t.cni or t.prs or t.pis or t.imp or (t.past)) then finite = w
      else nonfin[#nonfin + 1] = w end
      if w.enc then
        local e = ENC_PRON[w.enc]
        if e then objPron[#objPron + 1] = enPron(e[1], e[2], e[3] or "nt", true) end
      end
    end
  end
  if not finite and #nonfin > 0 then finite = remove(nonfin, 1) end
  -- meaning of the verb group
  local mainW = finite
  local ft = finite and finite.reading and finite.reading.t or {}
  local flem = finite and low(finite.lemma or "") or ""
  vdesc.person = personOf(ft)
  vdesc.tense = TENSE(ft)
  vdesc.imp = ft.imp and true or false
  local function enLemma(w)
    if not w then return nil end
    local l = lexIn(lang, w.lemma or w.k, "v", w.k)
    if l then l = l:gsub("^to ", ""):match("^(%S+)") end
    return l
  end
  if finite and #nonfin > 0 then
    local nf1 = nonfin[1]
    local nt = nf1.reading and nf1.reading.t or {}
    if (flem == "estar" or (lang == "it" and flem == "stare")) and nt.ger then vdesc.prog = true; mainW = nf1
    elseif (flem == C.perf or flem == "haber" or flem == "ter" or flem == "avoir" or flem == "haben" or (lang == "fr" and flem == "être") or (lang == "de" and flem == "sein") or (lang == "it" and flem == "essere")) and nt.pp then
      vdesc.tense = (lang == "es" and vdesc.tense == "pres") and "perf" or "past"; mainW = nf1
    elseif lang == "de" and flem == "werden" and nt.inf then vdesc.tense = "fut"; mainW = nf1
    elseif (flem == "ir" or flem == "aller") and nt.inf then vdesc.tense = (lang == "fr") and "fut" or "goingto"; mainW = nf1
    elseif C.modal[flem] then vdesc.modal = C.modal[flem]; mainW = nf1
    elseif flem == "tener" or flem == "ter" then vdesc.modal = "must"; mainW = nf1
    elseif flem == "acabar" and nt.inf then vdesc.tense = "past"; vdesc.just = true; mainW = nf1
    else
      -- verb + infinitive: "quiero comprar" handled as modal want; others: main verb + to + verb
      vdesc.extra = nf1
    end
  end
  if finite and #nonfin == 0 and lang == "de" and C.modal[flem] then vdesc.modalAlone = C.modal[flem] end
  -- the English verb
  local mainEN = mainW and enLemma(mainW)
  if mainW and (low(mainW.lemma or "") == "ser" or low(mainW.lemma or "") == "estar" or low(mainW.lemma or "") == "être" or low(mainW.lemma or "") == "sein") then mainEN = "be" end
  if mainW and (low(mainW.lemma or "") == "haber" and ft.p3 and #nonfin == 0) then mainEN = "there be" end
  if lang == "de" and vdesc.sep and mainW then
    local full = vdesc.sep .. low(mainW.lemma or "")
    local l = lexIn(lang, full, "v", full)
    if l then mainEN = l:gsub("^to ", ""):match("^(%S+)") end
  end
  vdesc.lemma = mainEN
  -- subject: explicit (pronoun / noun phrase before the verb, or right after it in a German / question inversion)
  local subjIdx
  for bi = #before, 1, -1 do
    local u = before[bi]
    if u.kind == "np" then subjIdx = bi; subjS = npEN(u.np, true); local nt = u.np.noun and u.np.noun.reading and u.np.noun.reading.t; vdesc.person = vdesc.person or ((nt and nt.pl) and 6 or 3); if nt and nt.pl then vdesc.person = 6 end; break
    elseif u.kind == "w" and u.w.cat == "pron" then
      subjIdx = bi
      local t = u.w.reading and u.w.reading.t or {}
      local p = personOf(t) or vdesc.person or 3
      local kk = low(u.w.k)
      local fixed = ({ ["você"] = "you", voce = "you", vc = "you", usted = "you", ustedes = "you", ["vocês"] = "you", on = "we", ["a gente"] = "we", man = "you", jemand = "someone", alguien = "someone", ["alguém"] = "someone", ["quelqu'un"] = "someone", nadie = "nobody", ["ninguém"] = "nobody", personne = "nobody", niemand = "nobody", keiner = "nobody", todos = "everyone", tout = "everything", algo = "something", nada = "nothing", rien = "nothing", alles = "everything", nichts = "nothing", etwas = "something", eso = "that", esto = "this", isso = "that", isto = "this", ["ça"] = "that", ca = "that", das = "that", es = "it" })[kk]
      if fixed then
        subjS = { fixed }
        if fixed == "you" then vdesc.person = (kk == "ustedes" or kk == "vocês") and 5 or 2
        elseif fixed == "we" then vdesc.person = 4
        else vdesc.person = 3 end
      else
        local g = t.f and "f" or t.m and "m" or "m"
        if p == 3 and (kk == "sie" or kk == "ella" or kk == "ela" or kk == "elle") then g = "f" end
        if lang == "de" and kk == "sie" and vdesc.person == 6 then p = 6 end
        subjS = { enPron(p > 3 and p - 3 or p, p > 3 and "pl" or "sg", g, false) }
        vdesc.person = p
      end
      break
    elseif u.kind == "w" and (u.w.cat == "coord" or u.w.cat == "sub") then break end
  end
  -- German / question inversion: verb ... subject after it
  if not subjS then
    for ai, u in ipairs(after) do
      if u.kind == "w" and u.w.cat == "pron" then
        local t = u.w.reading and u.w.reading.t or {}
        local kk = low(u.w.k)
        local fixed = ({ jemand = "someone", alguien = "someone", ["alguém"] = "someone", ["quelqu'un"] = "someone", du = "you", tu = "you", vous = "you", ihr = "you", ["você"] = "you", vc = "you", man = "you" })[kk]
        local p = personOf(t) or vdesc.person or 3
        subjS = { fixed or enPron(p > 3 and p - 3 or p, p > 3 and "pl" or "sg", t.f and "f" or "m", false) }
        if fixed == "you" then vdesc.person = 2 elseif fixed then vdesc.person = 3 end
        remove(after, ai)
        vdesc.inverted = true
        break
      elseif u.kind == "np" and lang == "de" and ai == 1 then
        subjS = npEN(u.np, true); remove(after, ai); vdesc.inverted = true; break
      elseif u.kind ~= "w" or (u.w.cat ~= "clitic" and u.w.cat ~= "neg") then break
      end
    end
  end
  if subjIdx then remove(before, subjIdx) end
  -- pro-drop: the verb ending tells the person
  if not subjS and finite and not vdesc.imp then
    local p = personOf(ft)
    if p and p ~= 3 then subjS = { enPron(p > 3 and p - 3 or p, p > 3 and "pl" or "sg", "m", false) } end
    if p == 6 then subjS = { "they" } end
    vdesc.person = p or 3
  end
  if vdesc.imp and subjS then vdesc.imp = false end
  -- question?
  local leadWh
  for _, u in ipairs(before) do if u.kind == "w" and u.w.cat == "wh" then leadWh = u.w.en end end
  vdesc.question = hasQ and true or false
  -- output
  for _, u in ipairs(before) do
    if u.kind == "w" then
      local w = u.w
      if w.cat == "wh" then add(w.en)
      elseif w.cat == "frozen" then add(w.frozen)
      elseif w.cat == "coord" or w.cat == "sub" or w.cat == "adv" or w.cat == "intj" or w.cat == "prep" or w.cat == "unk" then
        local en = lexIn(lang, w.lemma or w.k, w.reading and w.reading.pos or "adv", w.k) or (P and P.hx2e and P.hx2e[w.k]) or w.s
        add(en)
      else add(w.s) end
    elseif u.kind == "np" then for _, x in ipairs(npEN(u.np)) do add(x) end
    elseif u.kind == "pp" then
      add(lexIn(lang, u.prep, "pr", u.prep) or u.prep)
      if u.np then for _, x in ipairs(npEN(u.np)) do add(x) end elseif u.pron then add(enPron(personOf(u.pron.reading.t) or 3, "sg", "m", true)) end
    end
  end
  local vw, auxKind = {}, nil
  if mainEN then
    if mainEN == "there be" then vw = { "there", (vdesc.tense == "past") and "was" or "is" }
    else vw, auxKind = enVerbs(vdesc) end
  end
  -- questions: helper before the subject ("do you have", "can you invite", "is it")
  if vdesc.question and subjS and #vw > 0 and (auxKind == "do" or auxKind == "modal" or auxKind == "be" or auxKind == "have") and not (subjS[1] == "someone" and not leadWh) and #vw >= 1 then
    if auxKind == "be" and #vw == 1 and not leadWh and false then end
    add(vw[1]); for _, x in ipairs(subjS) do add(x) end
    for q = 2, #vw do add(vw[q]) end
  else
    if subjS then for _, x in ipairs(subjS) do add(x) end end
    for _, x in ipairs(vw) do add(x) end
  end
  for _, x in ipairs(objPron) do add(x) end
  if vdesc.extra then
    local e = enLemma(vdesc.extra)
    if e then add("to"); add(e) end
  end
  for _, u in ipairs(after) do
    if u.kind == "w" then
      local w = u.w
      if w.cat == "frozen" then add(w.frozen)
      elseif w.cat == "pron" then
        local t = w.reading and w.reading.t or {}
        local p = personOf(t) or 3
        add(enPron(p > 3 and p - 3 or p, p > 3 and "pl" or "sg", t.f and "f" or "m", true))
      elseif w.cat == "v" then
        local e = enLemma(w)
        if e then add(e) end
      elseif w.cat == "neg" then
      elseif w.cat == "wh" then add(w.en)
      else
        local en = lexIn(lang, w.lemma or w.k, w.reading and w.reading.pos or "adv", w.k) or (P and P.hx2e and P.hx2e[w.k]) or w.s
        add(en)
      end
    elseif u.kind == "np" then for _, x in ipairs(npEN(u.np)) do add(x) end
    elseif u.kind == "pp" then
      local pe = lexIn(lang, u.prep, "pr", u.prep) or u.prep
      if u.contr and (u.prep == "a" or u.prep == "à") then pe = "to" end
      add(pe)
      if u.np then for _, x in ipairs(npEN(u.np)) do add(x) end
      elseif u.pron then local t = u.pron.reading and u.pron.reading.t or {}; add(enPron(personOf(t) and ((personOf(t) - 1) % 3 + 1) or 3, t.pl and "pl" or "sg", t.f and "f" or "m", true)) end
    end
  end
  return out
end

-- "of" noun phrases folded into npEN output: handled after (simple pass)
function SY.FromForeign(text, lang)
  if not (MO and MO.Has("en") and MO.Has(lang) and X[lang]) then return nil end
  local P = packOf(lang)
  if not (P and P.bi_x2e) then return nil end
  local ws = tokensX(text, lang)
  tagX(ws, lang)
  -- clauses on punctuation / coordinators with a verb on both sides / subordinators
  local clauses, cur = {}, {}
  local punctAfter = {}
  for _, w in ipairs(ws) do
    if w.sep then
      if w.s:find("[,;:%.!%?]") then
        clauses[#clauses + 1] = { ws = cur, endP = w.s }
        cur = {}
      end
    else
      if (w.cat == "sub" or (w.cat == "coord" and #cur > 0)) and #cur > 0 then
        local hasV = false
        for _, x in ipairs(cur) do if x.cat == "v" then hasV = true end end
        if hasV then clauses[#clauses + 1] = { ws = cur }; cur = {} end
      end
      cur[#cur + 1] = w
    end
  end
  if #cur > 0 then clauses[#clauses + 1] = { ws = cur } end
  local parts = {}
  for _, c in ipairs(clauses) do
    -- German: the verb at the end of a "weil / dass / wenn" clause comes back after the subject (handled by the walker),
    -- and a verb-final clause's verbs are already collected into the verb group
    local o = clauseEN(lang, c.ws, c.endP)
    local s = concat(o, " ")
    if c.endP then s = s .. c.endP:gsub("^%s+", ""):gsub("%s+$", "") end
    parts[#parts + 1] = s
  end
  local res = concat(parts, " "):gsub("%s+", " "):gsub(" ([,%.!%?])", "%1"):gsub("^%s+", ""):gsub("%s+$", "")
  res = res:gsub("^i ", "I "):gsub(" i ", " I ")
  return res, {}
end
