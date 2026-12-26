-- Lexicon grammar rules (r3), per language:
--   going out:  past tense, adjective agreement, German cases (articles, adjective endings, pronouns) and
--               German word order (verb to the end after modals / in the perfect / in "because" clauses),
--               object pronouns where each language puts them (te ayudo, ayúdame, je t'aide, aide-moi, hilf mir),
--               imperatives (wait here -> espera aquí / attends ici / warte hier)
--   coming in:  German verb-at-the-end order put back into English order, "not" placed the English way
--               (no tengo -> I don't have, je ne sais pas -> I don't know)
local _, own = ...
local API = LexiconChatAPI
if not API then return end
local sub, byte = string.sub, string.byte

local function EN_PAST_SRC(src) return src and API.EN_PAST and API.EN_PAST[src] ~= nil end
local function set(list) local t = {}; for _, v in ipairs(list or {}) do t[v] = true end; return t end
local function low(s) return API.Lower(s or "") end
local function firstWord(s) return (s or ""):match("^(%S+)") end
local function lastWord(s) return (s or ""):match("(%S+)$") end

local function packSets(P)
  if P._rules then return P._rules end
  P._rules = { aux2 = set(P.aux2), datv = set(P.datv), indir = set(P.indir), ffem = P.ffem or {}, part = P.part or {}, past = P.past or {} }
  return P._rules
end

---------------------------------------------------------------------------
-- Past tense
---------------------------------------------------------------------------
local PAST_REG = {
  es = { ar = { "é", "aste", "ó", "amos", "asteis", "aron" }, er = { "í", "iste", "ió", "imos", "isteis", "ieron" }, ir = { "í", "iste", "ió", "imos", "isteis", "ieron" } },
  pt = { ar = { "ei", "ou", "ou", "amos", "aram", "aram" }, er = { "i", "eu", "eu", "emos", "eram", "eram" }, ir = { "i", "iu", "iu", "imos", "iram", "iram" } },
}
local function frPart(inf, R)
  if R.part[inf] then return R.part[inf] end
  if inf:find("er$") then return inf:sub(1, -3) .. "é" end
  if inf:find("ir$") then return inf:sub(1, -3) .. "i" end
  if inf:find("oir$") then return inf:sub(1, -4) .. "u" end
  if inf:find("re$") then return inf:sub(1, -3) .. "u" end
  return inf
end
local DE_NOGE = { "be", "ver", "er", "ent", "zer", "ge", "emp", "miss", "über", "unter", "hinter", "wider" }
local DE_SEP = { "zurück", "an", "auf", "aus", "ein", "mit", "weg", "zu", "los", "vor", "nach", "ab", "dazu", "her", "hin", "fest", "mit" }
local function dePart(inf, R)
  if R.part[inf] then return R.part[inf] end
  local stem = inf:find("en$") and inf:sub(1, -3) or (inf:find("[lr]n$") and inf:sub(1, -2)) or inf
  local t = stem:find("[dt]$") and "et" or "t"
  if inf:find("ieren$") then return stem .. t end
  for _, p in ipairs(DE_NOGE) do if inf:sub(1, #p) == p and #inf > #p + 3 then return stem .. t end end
  for _, p in ipairs(DE_SEP) do
    if inf:sub(1, #p) == p and #inf > #p + 3 then
      local rest = inf:sub(#p + 1)
      if R.part[rest] then return p .. R.part[rest] end
      return p .. "ge" .. stem:sub(#p + 1) .. t
    end
  end
  return "ge" .. stem .. t
end

-- infinitive -> past form for person 1..6 (es / pt simple past, fr passé composé, de Perfekt)
function API.ConjugatePast(lang, inf, person, P, o)
  P = P or API.packs[lang]
  local R = packSets(P)
  local first, rest = inf:match("^(%S+)(.*)$")
  if not first then return nil end
  local isVerb = (P.conj and P.conj[first]) or (P.verbxset and (P.verbxset[first] or P.verbxset[inf])) or R.past[first]
  if not isVerb then return nil end
  if lang == "es" or lang == "pt" then
    local f = R.past[first] and R.past[first][person]
    if not f then
      local e = PAST_REG[lang][first:sub(-2)]
      if not e then return nil end
      f = first:sub(1, -3) .. e[person]
    end
    return f .. rest
  elseif lang == "fr" then
    local aux = R.aux2[first] and "être" or "avoir"
    local a = API.Conjugate("fr", aux, person, P) or aux
    local part = frPart(first, R)
    if aux == "être" and (person == 4 or person == 6) and not part:find("[sx]$") then part = part .. "s" end
    return a .. " " .. part .. rest
  elseif lang == "de" then
    local aux = R.aux2[first] and "sein" or "haben"
    local a = API.Conjugate("de", aux, person, P) or aux
    if o then o.deMove = dePart(first, R) end          -- the participle goes to the end of the clause
    return a .. rest
  end
end

---------------------------------------------------------------------------
-- Adjective agreement (es, pt, fr)
---------------------------------------------------------------------------
local IRR_FEM = { pt = { bom = "boa", mau = "má", comum = "comum" }, es = { buen = "buena", mal = "mala", gran = "gran", primer = "primera", tercer = "tercera" } }
local function inflect(lang, adj, fem, plural, R)
  if fem and IRR_FEM[lang] and IRR_FEM[lang][adj] then adj = IRR_FEM[lang][adj]; fem = false; if not plural then return adj end end
  local a = adj
  if lang == "es" then
    if fem then
      if a:find("o$") then a = a:sub(1, -2) .. "a"
      elseif a:find("or$") then a = a .. "a"
      elseif a:find("ón$") then a = a:sub(1, -4) .. "ona" end
    end
    if plural then
      if a:find("[aeiouáéó]$") then a = a .. "s" elseif a:find("z$") then a = a:sub(1, -2) .. "ces" else a = a .. "es" end
    end
  elseif lang == "pt" then
    if fem then
      if a:find("o$") then a = a:sub(1, -2) .. "a"
      elseif a:find("or$") then a = a .. "a"
      elseif a:find("ês$") then a = a:sub(1, -4) .. "esa" end
    end
    if plural then
      if a:find("[aeiou]$") then a = a .. "s"
      elseif a:find("m$") then a = a:sub(1, -2) .. "ns"
      elseif a:find("l$") then a = a:sub(1, -2) .. "is"
      else a = a .. "es" end
    end
  elseif lang == "fr" then
    if fem then
      if R.ffem[a] then a = R.ffem[a]
      elseif a:find("e$") then -- same
      elseif a:find("eux$") then a = a:sub(1, -2) .. "se"
      elseif a:find("if$") then a = a:sub(1, -2) .. "ve"
      elseif a:find("er$") then a = a:sub(1, -3) .. "ère"
      elseif a:find("el$") or a:find("en$") or a:find("on$") or a:find("et$") then a = a .. sub(a, -1) .. "e"
      else a = a .. "e" end
    end
    if plural then
      if a:find("[sx]$") then -- same
      elseif a:find("eau$") then a = a .. "x"
      elseif a:find("al$") and not fem then a = a:sub(1, -3) .. "aux"
      else a = a .. "s" end
    end
  end
  return a
end
API.Inflect = inflect

local function nounGender(P, word)
  local w = low(firstWord(word) or "")
  local sing = w:gsub("es$", ""); local sing2 = w:gsub("s$", "")
  if P.femset[w] or P.femset[sing] or P.femset[sing2] then return "f" end
  if P.neutset and (P.neutset[w] or P.neutset[sing2]) then return "n" end
  return "m"
end
local function enPlural(src)
  local en = API.English()
  return src and #src > 3 and sub(src, -1) == "s" and sub(src, -2) ~= "ss" and not en.notpl[src]
end

---------------------------------------------------------------------------
-- German cases
---------------------------------------------------------------------------
local DE_ART = {      -- [type][case] = { m, f, n, pl }
  def = { nom = { "der", "die", "das", "die" }, acc = { "den", "die", "das", "die" }, dat = { "dem", "der", "dem", "den" } },
  ind = { nom = { "ein", "eine", "ein", "" }, acc = { "einen", "eine", "ein", "" }, dat = { "einem", "einer", "einem", "" } },
  dem = { nom = { "dieser", "diese", "dieses", "diese" }, acc = { "diesen", "diese", "dieses", "diese" }, dat = { "diesem", "dieser", "diesem", "diesen" } },
}
local DE_POSS_STEM = { my = "mein", your = "dein", his = "sein", her = "ihr", its = "sein", our = "unser", their = "ihr", no = "kein" }
local POSS_END = { nom = { "", "e", "", "e" }, acc = { "en", "e", "", "e" }, dat = { "em", "er", "em", "en" } }
local ADJ_WEAK = { nom = { "e", "e", "e", "en" }, acc = { "en", "e", "e", "en" }, dat = { "en", "en", "en", "en" } }
local ADJ_MIXED = { nom = { "er", "e", "es", "en" }, acc = { "en", "e", "es", "en" }, dat = { "en", "en", "en", "en" } }
local ADJ_STRONG = { nom = { "er", "e", "es", "e" }, acc = { "en", "e", "es", "e" }, dat = { "em", "er", "em", "en" } }
local PREP_DAT = set({ "with", "at", "from", "to", "of", "by", "after", "since", "near", "beside", "in", "on", "under", "behind", "next", "between", "inside", "out" })
local PREP_ACC = set({ "for", "through", "against", "without", "around", "into", "onto", "until" })
local MOTION = set({ "go", "goes", "going", "went", "come", "comes", "coming", "run", "walk", "fly", "travel", "move", "port", "get" })
local DE_SUBJ_OUT = set({ "ich", "du", "er", "sie", "es", "wir", "ihr", "jemand", "man", "niemand", "keiner", "das" })
local PRON_OBJ_DE = { me = { "mich", "mir" }, you = { "dich", "dir" }, him = { "ihn", "ihm" }, her = { "sie", "ihr" }, it = { "es", "ihm" },
  us = { "uns", "uns" }, them = { "sie", "ihnen" } }
local GI = { m = 1, f = 2, n = 3 }

local function deAdj(adj, case, kind, g, pl)
  local stem = adj:gsub("e$", "")
  local tbl = kind == "def" and ADJ_WEAK or (kind == "ind" and ADJ_MIXED or ADJ_STRONG)
  if kind == "dem" then tbl = ADJ_WEAK end
  local idx = pl and 4 or GI[g]
  return stem .. tbl[case][idx]
end

---------------------------------------------------------------------------
-- Object pronouns, imperatives
---------------------------------------------------------------------------
local OBJ = {
  es = { me = "me", you = "te", him = "lo", her = "la", it = "lo", us = "nos", them = "los" },
  pt = { me = "me", you = "te", us = "nos" },          -- (Brazil: ele / ela / eles stay after the verb)
  fr = { me = "me", you = "te", him = "le", her = "la", it = "le", us = "nous", them = "les" },
}
local OBJ_IND = { es = { him = "le", her = "le", them = "les" }, fr = { him = "lui", her = "lui", them = "leur" } }
local FR_STRESSED = { me = "moi", you = "toi", him = "le", her = "la", it = "le", us = "nous", them = "les" }
local ES_IMP = { venir = "ven", decir = "di", hacer = "haz", ir = "ve", poner = "pon", salir = "sal", ser = "sé", tener = "ten" }
local DE_IMP = { helfen = "hilf", geben = "gib", nehmen = "nimm", sprechen = "sprich", sehen = "sieh", lesen = "lies", essen = "iss",
  treffen = "triff", vergessen = "vergiss", sein = "sei", werden = "werde", werfen = "wirf", sterben = "stirb", laufen = "lauf" }
local SOFT = set({ "please", "pls", "plz", "just", "now", "ok", "okay", "hey", "guys", "then", "so" })

-- Spanish: put the written accent back when a pronoun is attached (ayuda + me -> ayúdame)
local ACC = { a = "á", e = "é", i = "í", o = "ó", u = "ú" }
local function esAccent(w)
  if w:find("[áéíóú]") then return w end
  -- vowel nuclei (u after g/q before e/i is silent)
  local nuclei, i, n = {}, 1, #w
  while i <= n do
    local c = sub(w, i, i)
    if c:find("[aeiou]") and not ((c == "u") and i > 1 and sub(w, i - 1, i - 1):find("[gq]") and sub(w, i + 1, i + 1):find("[ei]")) then
      local j = i
      while j + 1 <= n and sub(w, j + 1, j + 1):find("[aeiou]") and not (sub(w, j, j):find("[aeo]") and sub(w, j + 1, j + 1):find("[aeo]")) do j = j + 1 end
      nuclei[#nuclei + 1] = { i, j }
      i = j + 1
    else
      i = i + 1
    end
  end
  if #nuclei < 2 then return w end
  local nuc = nuclei[#nuclei - 1]                       -- stress of a word ending in a vowel: next to last
  local pos = nuc[1]
  for p = nuc[1], nuc[2] do if sub(w, p, p):find("[aeo]") then pos = p break end end
  if pos == nuc[1] and nuc[2] > nuc[1] and not sub(w, pos, pos):find("[aeo]") then pos = nuc[2] end
  return sub(w, 1, pos - 1) .. ACC[sub(w, pos, pos)] .. sub(w, pos + 1)
end
API.EsAccent = esAccent

local function imperative(lang, inf, P)
  local R = packSets(P)
  if lang == "es" then return ES_IMP[inf] or API.Conjugate("es", inf, 3, P)
  elseif lang == "pt" then return API.Conjugate("pt", inf, 3, P)
  elseif lang == "fr" then
    local f = API.Conjugate("fr", inf, 2, P)
    if f and (inf:find("er$") or inf == "aller") then f = f:gsub("s$", "") end
    return f
  elseif lang == "de" then
    if DE_IMP[inf] then return DE_IMP[inf] end
    local stem = inf:find("en$") and inf:sub(1, -3) or inf:sub(1, -2)
    return stem:find("[dt]$") and stem .. "e" or stem
  end
end

---------------------------------------------------------------------------
-- Going out
---------------------------------------------------------------------------
-- words that always open a new clause, and "and / or" words that do when a subject follows
local CL_ALWAYS = set({ "but", "because", "if", "when", "while", "although", "cuz", "cause", "coz", "bc",
  "pero", "porque", "cuando", "aunque", "mas", "quando", "embora", "mais", "parce", "quand", "lorsque", "si",
  "aber", "weil", "wenn", "dass", "ob", "obwohl", "als", "falls", "sondern", "denn", "sobald", "bevor", "nachdem" })
local CL_AND = set({ "and", "or", "so", "then", "y", "o", "e", "ou", "et", "und", "oder", "dann", "luego", "entonces", "então", "donc", "puis", "also" })
local SUBJ_ANY = set({ "i", "you", "he", "she", "we", "they", "it", "nobody", "someone", "somebody", "everyone", "everybody", "noone", "anyone", "this", "that",
  "yo", "tú", "tu", "él", "ella", "nosotros", "ellos", "ellas", "nadie", "alguien", "eu", "você", "voce", "vc", "ele", "ela", "nós", "eles", "elas", "ninguém", "alguém",
  "je", "j", "il", "elle", "on", "nous", "vous", "ils", "elles", "personne", "quelqu'un",
  "ich", "du", "er", "sie", "es", "wir", "ihr", "man", "jemand", "keiner", "niemand", "das" })
API.CL_ALWAYS, API.CL_AND, API.SUBJ_ANY = CL_ALWAYS, CL_AND, SUBJ_ANY
local function clauses(out, ws)
  -- clause number for each word index: a new clause after , . ! ? ; : and at "but / because / if...",
  -- or at "and / or / so" when a subject follows ("..., and I will come")
  local cl, c = {}, 1
  local last = 0
  for n, idx in ipairs(ws) do
    for j = last + 1, idx - 1 do
      local o = out[j]
      if not o.word and (o.s or ""):find("[,%.!%?;:]") then c = c + 1 end
    end
    local o = out[idx]
    local k = low(o.src or (o.psrc and o.psrc:match("^(%S+)")) or "")
    if n > 1 and cl[n - 1] == c then
      if CL_ALWAYS[k] then c = c + 1
      elseif CL_AND[k] then
        local nx = ws[n + 1] and out[ws[n + 1]]
        local nk = nx and low(nx.src or (nx.psrc and nx.psrc:match("^(%S+)")) or "")
        if nk and SUBJ_ANY[nk] then c = c + 1 end
      elseif o.clauseStart then c = c + 1 end
    end
    cl[n] = c
    last = idx
  end
  return cl
end
API.Clauses = clauses
local function isVerbWord(P, o)
  local f = firstWord(o.s)
  if not f then return false end
  f = low(f)
  return (P.conj and P.conj[f]) or (P.verbxset and P.verbxset[f]) or false
end

function API.RulesOut(out, ws, plainOut, P, lang)
  local en = API.English()
  local function datMatch(vf, inf)
    if vf == inf then return true end
    if P.conj and P.conj[inf] then for _, f in ipairs(P.conj[inf]) do if f == vf then return true end end end
    return #inf > 5 and #vf <= #inf + 1 and vf:sub(1, #inf - 2) == inf:sub(1, #inf - 2)
  end
  local R = packSets(P)
  local cl = clauses(out, ws)
  local function W(n) return ws[n] and out[ws[n]] end

  -- 1) imperatives: a clause that starts with a plain verb (after "please", "just"...) gives an order
  for n = 1, #ws do
    local o = W(n)
    local startsClause = (n == 1) or (cl[n] ~= cl[n - 1])
    if not startsClause and n > 1 and SOFT[W(n - 1).src or ""] and ((n - 1 == 1) or cl[n - 1] ~= cl[n - 2]) then startsClause = true end
    if startsClause and o.known and not o.phrase and not o.finite and o.s ~= "" and not en.dets[o.src or ""] then
      local f = firstWord(o.s)
      local rest = o.s:sub(#(f or "") + 1)
      local isV = f and ((P.conj and P.conj[f]) or (P.verbxset and P.verbxset[f])) and not EN_PAST_SRC(o.src)
      local nx = W(n + 1)
      local nxIsSubject = nx and ({ i = 1, you = 1, we = 1, they = 1, he = 1, she = 1, it = 1 })[nx.src or ""]
      if isV and not nxIsSubject then
        local imp = imperative(lang, f, P)
        if imp then o.s = imp .. rest; o.imperative = true; o.finite = true end
      end
    end
  end

  -- 1b) "don't put ..." / "never ..." at the start of a clause: a negative order
  local function esSubj(inf)
    if P.subj and P.subj[inf] then return P.subj[inf] end
    if inf:find("ar$") then return inf:sub(1, -3) .. "es" end
    return inf:sub(1, -3) .. "as"
  end
  for n = 1, #ws - 1 do
    local o, v = W(n), W(n + 1)
    local startsClause = (n == 1) or (cl[n] ~= cl[n - 1])
    if not startsClause then
      local m = n - 1
      while m >= 1 and SOFT[W(m).src or ""] and not CL_AND[W(m).src or ""] and cl[m] == cl[n] do m = m - 1 end
      if m < 1 or cl[m] ~= cl[n] or CL_AND[W(m).src or ""] or CL_ALWAYS[W(m).src or ""] then startsClause = true end
    end
    if startsClause and ({ ["don't"] = 1, dont = 1, never = 1 })[o.src or ""] and v and not v.phrase and plainOut(ws[n], ws[n + 1])
      and not ({ i = 1, you = 1, we = 1, they = 1, he = 1, she = 1, it = 1 })[v.src or ""] then
      local f = firstWord(v.s)
      local rest = v.s:sub(#(f or "") + 1)
      if f and ((P.conj and P.conj[f]) or (P.verbxset and P.verbxset[f])) then
        local more = W(n + 2) and W(n + 2).src == "more" and W(n + 2)
        local never = o.src == "never"
        if lang == "es" then v.s = (never and "nunca " or "no ") .. esSubj(f) .. rest
        elseif lang == "pt" then v.s = (never and "nunca " or "não ") .. (imperative("pt", f, P) or f) .. rest
        elseif lang == "fr" then
          local imp = imperative("fr", f, P) or f
          if more then v.s = "ne " .. imp .. " plus" .. rest; more.s = ""; more.frDe = true
          else v.s = "ne " .. imp .. (never and " jamais" or " pas") .. rest end
        elseif lang == "de" then
          local imp = imperative("de", f, P) or f
          if more and W(n + 3) then more.s = ""; local nn = W(n + 3); nn.s = "keine " .. nn.s .. " mehr"; v.s = imp .. rest
          else v.s = imp .. rest .. (never and " nie" or " nicht") end
        end
        o.s = ""; v.imperative = true; v.finite = true; v.negImp = true
      end
    end
  end
  -- fr "plus de": "plus d'objets"
  if lang == "fr" then
    for n = 1, #ws - 1 do
      local m, nn = W(n), W(n + 1)
      if (m.frDe or (m.src == "more" and m.s == "plus")) and nn and nn.known and not nn.det then
        nn.s = "de " .. nn.s
        if m.frDe then m.frDe = nil end
      end
    end
  end

  -- 2) object pronouns after a verb
  for n = 2, #ws do
    local p, v = W(n), W(n - 1)
    local key = p.src or ""
    if not p.phrase and not v.phrase and plainOut(ws[n - 1], ws[n]) and v.s ~= "" and (v.finite or isVerbWord(P, v)) then
      local inf = v.finite and nil or low(firstWord(v.s))
      local indirect = (R.indir[inf or ""] or R.indir[low(lastWord(v.s) or "")]) and OBJ_IND[lang] and OBJ_IND[lang][key]
      if lang == "de" then
        local forms = PRON_OBJ_DE[key]
        if forms then
          local vf = low(firstWord(v.s))
          local dat = R.datv[vf] or R.datv[(v.dinf or "")]
          for inf2 in pairs(R.datv) do if datMatch(vf, inf2) then dat = true end end
          local nx = W(n + 1)
          if nx and (nx.det or DE_POSS_STEM[nx.src or ""] or ({ the = 1, a = 1, an = 1, my = 1, your = 1, some = 1, this = 1, that = 1 })[nx.src or ""]) then dat = true end
          p.s = dat and forms[2] or forms[1]; p.objDone = true
        end
      elseif OBJ[lang] and (OBJ[lang][key] or indirect) then
        local pr = indirect or OBJ[lang][key]
        if v.imperative then
          if lang == "es" then
            v.s = esAccent(firstWord(v.s)) .. pr .. v.s:sub(#firstWord(v.s) + 1); p.s = ""
          elseif lang == "fr" then
            v.s = firstWord(v.s) .. "-" .. (indirect or FR_STRESSED[key]) .. v.s:sub(#firstWord(v.s) + 1); p.s = ""
          elseif lang == "pt" then
            v.s = pr .. " " .. v.s; p.s = ""
          end
        elseif v.finite and v.prog and lang == "pt" then             -- "está me chamando"
          local vf, vr = v.s:match("^(%S+)(.*)$")
          v.s = vf .. " " .. pr .. vr; p.s = ""
        elseif v.finite then
          v.s = pr .. " " .. v.s; p.s = ""
        else                                                 -- infinitive (after can / want / to)
          if lang == "es" then v.s = firstWord(v.s) .. pr .. v.s:sub(#firstWord(v.s) + 1)
          else v.s = pr .. " " .. v.s end
          p.s = ""
        end
      end
    end
  end

  -- "too fast" -> demasiado / muito / trop / zu; "for ten gold" -> por diez de oro
  local TOO = { es = "demasiado", pt = "demais", fr = "trop", de = "zu" }
  local NUMW = { one = 1, two = 1, three = 1, four = 1, five = 1, six = 1, seven = 1, eight = 1, nine = 1, ten = 1, twenty = 1, fifty = 1, hundred = 1 }
  for n = 1, #ws - 1 do
    local t, a = W(n), W(n + 1)
    if t.src == "too" and a and (a.adj or a.role == "adj" or ({ fast = 1, much = 1, many = 1, late = 1, early = 1, far = 1, slow = 1, soon = 1 })[a.src or ""]) and plainOut(ws[n], ws[n + 1]) then
      if lang == "pt" then t.s = ""; a.s = a.s .. " demais" else t.s = TOO[lang] end
    end
    if t.src == "for" and a and (NUMW[a.src or ""] or (a.s or ""):find("^%d")) and (lang == "es" or lang == "pt") then t.s = "por" end
  end

  -- 3) adjectives agree with their noun (es, pt, fr)
  if lang == "es" or lang == "pt" or lang == "fr" then
    for n = 1, #ws do
      local a = W(n)
      local ADV = { very = 1, so = 1, too = 1, really = 1, quite = 1, more = 1, less = 1, most = 1, much = 1, pretty = 1, also = 1, still = 1, just = 1, only = 1, now = 1, here = 1, there = 1 }
      local isAdj = ((a.role == "adj") or (a.adj and not a.role)) and not ADV[a.asrc or a.src or ""]
      local INVAR = { gran = 1, super = 1, cool = 1, mejor = 1, peor = 1, maior = 1, melhor = 1, pior = 1, menor = 1, genial = 1, ["ótimo"] = nil }
      if a.comp or INVAR[low(a.s or "")] then isAdj = false end
      local pasPre = lang == "fr" and a.s:match("^(pas )%S+$")
      if isAdj and a.known and not a.phrase and a.s ~= "" and (pasPre or not a.s:find(" ")) then
        local noun, nsrc
        local prev, nxt = W(n - 1), W(n + 1)
        if prev and plainOut(ws[n - 1], ws[n]) and prev.known and (prev.role == "noun" or (not prev.adj and not prev.det and en.nounb[low(prev.src or "")])) then
          noun, nsrc = prev, prev.nsrc or prev.src
        elseif nxt and plainOut(ws[n], ws[n + 1]) and nxt.known and not nxt.det and (nxt.role == "noun" or en.nounb[low(nxt.src or "")]) then
          noun, nsrc = nxt, nxt.nsrc or nxt.src
        else
          local k = n - 1
          while W(k) and ADV[W(k).src or ""] do k = k - 1 end
          local cop = W(k)
          if cop and ({ is = 1, are = 1, was = 1, were = 1, looks = 1, seems = 1, ["it's"] = 1 })[cop.src or ""] then
          for m = k - 1, math.max(1, k - 4), -1 do                       -- "the sword is broken"
            local c = W(m)
            if c and c.known and (c.role == "noun" or (not c.role and en.nounb[low(c.src or "")])) then noun, nsrc = c, c.nsrc or c.src break end
          end
          end
        end
        if noun then
          local g = nounGender(P, noun.gword or noun.s)
          if pasPre then a.s = pasPre .. inflect(lang, a.s:sub(5), g == "f", enPlural(nsrc), R)
          else a.s = inflect(lang, a.s, g == "f", enPlural(nsrc), R) end
          -- ser / estar: a state takes estar ("está rota")
          local STATE = { broken = 1, dead = 1, ready = 1, full = 1, busy = 1, afk = 1, tired = 1, ok = 1, okay = 1, fine = 1, lost = 1, done = 1, finished = 1, open = 1, closed = 1, empty = 1, alive = 1, sick = 1, late = 1, here = 1, there = 1 }
          if (lang == "es" or lang == "pt") and STATE[a.asrc or a.src or ""] then
            local k = n - 1
            while W(k) and ADV[W(k).src or ""] do k = k - 1 end
            local cop = W(k)
            local EST = lang == "es" and { es = "está", son = "están", soy = "estoy", eres = "estás", somos = "estamos", era = "estaba", eran = "estaban" }
              or { ["é"] = "está", ["são"] = "estão", sou = "estou", somos = "estamos", era = "estava", eram = "estavam" }
            if cop and EST[low(cop.s or "")] then cop.s = EST[low(cop.s)] end
          end
        end
      end
    end
  end

  if lang == "es" or lang == "pt" then
    local EST = lang == "es" and { es = "está", son = "están", soy = "estoy", eres = "estás", somos = "estamos" }
      or { ["é"] = "está", ["são"] = "estão", sou = "estou", somos = "estamos" }
    local LOC = { far = 1, here = 1, there = 1, ["in"] = 1, at = 1, near = 1, away = 1, afk = 1, online = 1, offline = 1, outside = 1, inside = 1,
      home = 1, busy = 1, ready = 1, dead = 1, back = 1, ["on"] = 1, close = 1, done = 1, finished = 1, over = 1, ok = 1, okay = 1, fine = 1 }
    for n = 1, #ws - 1 do
      local cop = W(n)
      local k = n + 1
      while W(k) and ({ very = 1, really = 1, so = 1, too = 1, still = 1, already = 1, now = 1 })[W(k).src or ""] do k = k + 1 end
      local nx = W(k)
      local nk = nx and (nx.src or (nx.psrc and nx.psrc:match("^(%S+)"))) or ""
      if EST[low(cop.s or "")] and ({ is = 1, are = 1, am = 1 })[cop.src or ""] and LOC[nk] then cop.s = EST[low(cop.s)] end
      if cop.src == "really" and nx and (nx.adj or nx.role == "adj") and n < #ws then cop.s = lang == "es" and "muy" or "muito" end
    end
  end

  if lang == "es" then                                    -- personal "a": "maté al jefe"
    local PERS = { boss = 1, tank = 1, healer = 1, player = 1, friend = 1, guy = 1, girl = 1, man = 1, woman = 1, mage = 1, priest = 1,
      warrior = 1, hunter = 1, rogue = 1, druid = 1, paladin = 1, shaman = 1, warlock = 1, monk = 1, leader = 1, king = 1, queen = 1, npc = 1, him = nil }
    for n = 2, #ws - 1 do
      local v, d, nn = W(n - 1), W(n), W(n + 1)
      local k = n + 1
      while W(k) and W(k + 1) and (W(k).adj or W(k).role == "adj") do k = k + 1 end
      nn = W(k)
      if (v.finite or v.imperative) and (d.src == "the") and nn and PERS[low(nn.nsrc or nn.src or "")] and plainOut(ws[n - 1], ws[n]) then
        if d.s == "el" then d.s = "al" elseif d.s == "la" or d.s == "los" or d.s == "las" then d.s = "a " .. d.s end
      end
    end
  end

  if lang == "fr" then                                    -- "personne n'a", "rien ne"
    for n = 1, #ws - 1 do
      local s, v = W(n), W(n + 1)
      if ({ nobody = 1, nothing = 1, ["no one"] = 1, noone = 1 })[s.src or ""] and v.finite and not (v.s or ""):find("^ne ") then v.s = "ne " .. v.s end
    end
  end

  if lang == "fr" then                                    -- "vend sacs" -> "vend des sacs"
    for n = 2, #ws do
      local p, nn = W(n - 1), W(n)
      if nn.known and not nn.det and enPlural(nn.nsrc or nn.src) and en.nounb[low(nn.nsrc or nn.src or "")] and not nn.phrase
        and (p.finite or isVerbWord(P, p)) and plainOut(ws[n - 1], ws[n]) and not (nn.s or ""):find("^de ") then
        nn.s = "des " .. nn.s
      end
    end
  end
  -- "some": unos / algo de, uns / um pouco de, des / du, ein paar / etwas
  for n = 1, #ws - 1 do
    local d, nn = W(n), W(n + 1)
    if d.src == "some" and not d.phrase and nn and nn.known and plainOut(ws[n], ws[n + 1]) then
      local pl = enPlural(nn.nsrc or nn.src)
      local g = nounGender(P, nn.gword or nn.s)
      if lang == "es" then d.s = pl and (g == "f" and "unas" or "unos") or "algo de"
      elseif lang == "pt" then d.s = pl and (g == "f" and "umas" or "uns") or "um pouco de"
      elseif lang == "fr" then d.s = pl and "des" or ((nn.s or ""):find("^[aeiouhéèê]") and "de l'" or (g == "f" and "de la" or "du"))
      elseif lang == "de" then d.s = pl and "ein paar" or "etwas" end
      d.det = false
    end
  end

  -- "run Deadmines" -> hacer / fazer / faire / in die ... gehen
  if P.dungeons then
    if not P._dunset then P._dunset = set(P.dungeons) end
    local RUNV = { correr = "hacer", courir = "faire", laufen = "gehen", rennen = "gehen" }
    if lang == "pt" then RUNV = { correr = "fazer" } end
    for n = 1, #ws - 1 do
      local v, d = W(n), W(n + 1)
      if P._dunset[low(d.s or "")] then
        local vf = low(firstWord(v.s) or "")
        if RUNV[vf] then v.s = RUNV[vf] .. v.s:sub(#vf + 1) end
        if lang == "de" and ({ run = 1, go = 1, come = 1, ["do"] = 1 })[v.src or ""] then
          d.s = "in " .. d.s:gsub("^[Dd]er ", "den "):gsub("^[Dd]ie ", "die "):gsub("^[Dd]as ", "das ")
          d.dePlace = true
        end
      end
    end
  end

  if lang == "fr" and P.proper then
    if not P._properset then P._properset = set(P.proper) end
    for n = 1, #ws - 1 do
      local p, c = W(n), W(n + 1)
      if p.src == "in" and P._properset[low(c.s or "")] then p.s = "à" end
    end
  end

  if lang == "fr" then                                    -- ma épée -> mon épée
    for n = 1, #ws - 1 do
      local d, nx = W(n), W(n + 1)
      local m = ({ ma = "mon", ta = "ton", sa = "son" })[low(d.s)]
      if m and nx and (nx.s or ""):find("^[aeiouhéèêAEIOUH]") then d.s = m end
    end
  end

  -- 4) German: cases (articles, adjective endings) and word order
  if lang == "de" then
    local function caseFor(n)
      local verbSeen = false
      for m = n - 1, math.max(1, n - 4), -1 do
        local o = W(m)
        if cl[m] ~= cl[n] then break end
        local src = o.src or ""
        if PREP_ACC[src] then return "acc" end
        if PREP_DAT[src] then
          if src == "in" or src == "on" or src == "under" or src == "behind" or src == "between" then
            for k = m - 1, math.max(1, m - 4), -1 do if MOTION[W(k).src or ""] then return "acc" end end
          end
          return "dat"
        end
        local objEnd = false
        if o.phrase then for _, p in ipairs({ "mir", "dir", "uns", "ihm", "ihr", "mich", "dich" }) do if (o.s or ""):find(" " .. p .. "$") then objEnd = true end end end
        if objEnd then return "acc" end
        local SEIN = { bin = 1, bist = 1, ist = 1, sind = 1, seid = 1, war = 1, warst = 1, waren = 1, wird = 1, werden = 1, wirst = 1, sein = 1, bleiben = 1, bleibt = 1 }
        if SEIN[low(firstWord(o.s) or "")] or SEIN[low(lastWord(o.s) or "")] then return "nom" end
        local lw = lastWord(o.s)
        if o.phrase and lw and ((P.conj and P.conj[low(lw)]) or (P.verbxset and P.verbxset[low(lw)]) or (P._vformset and P._vformset[low(lw)])) then return "acc" end
        if o.finite or isVerbWord(P, o) then
          local vf = low(firstWord(o.s) or "")
          for inf in pairs(R.datv) do if datMatch(vf, inf) then return "dat" end end
          return "acc"
        end
        if not (o.det or o.adj or o.role) then verbSeen = verbSeen end
      end
      return "nom"
    end
    for n = 1, #ws do
      local d = W(n)
      local src = d.src or ""
      local kind = (src == "the" or src == "that" or src == "those") and "def" or ((src == "a" or src == "an") and "ind")
        or ((src == "this" or src == "these") and "dem") or (DE_POSS_STEM[src] and "poss") or nil
      if kind and not d.phrase and not d.pron then
        local k, nn = n + 1, W(n + 1)
        local adjs = {}
        while nn and (nn.adj or nn.role == "adj") and W(k + 1) do adjs[#adjs + 1] = nn; k = k + 1; nn = W(k) end
        if nn and nn.known and not nn.det then
          local case = caseFor(n)
          local g = nounGender(P, nn.gword or nn.s)
          local pl = enPlural(nn.src)
          local idx = pl and 4 or GI[g]
          if kind == "poss" then
            d.s = DE_POSS_STEM[src] .. POSS_END[case][idx]
            if DE_POSS_STEM[src] == "unser" or DE_POSS_STEM[src] == "euer" then d.s = d.s:gsub("^unsere", "unsere") end
          else
            local art = DE_ART[kind][case][idx]
            if art ~= "" then d.s = art end
          end
          local akind = (kind == "poss") and "ind" or kind
          for _, a in ipairs(adjs) do if not a.s:find(" ") then a.s = deAdj(a.s, case, akind, g, pl) end end
          if pl and case == "dat" and not nn.s:find("[ns]$") then nn.s = nn.s .. "n" end
        end
      end
    end
    for n = 1, #ws - 1 do                                     -- "neue Stiefel" (no article)
      local a, nn, before = W(n), W(n + 1), W(n - 1)
      local isAdj = (a.adj or a.role == "adj") and a.known and not a.s:find(" ")
      local hasDet = before and (before.det or DE_POSS_STEM[before.src or ""] or ({ the = 1, a = 1, an = 1, this = 1, these = 1, that = 1, those = 1 })[before.src or ""])
      local en2 = API.English()
      local isNoun = (nn.role == "noun" or (not nn.role and en2.nounb[low(nn.src or "")])) and not CL_ALWAYS[nn.src or ""] and not CL_AND[nn.src or ""] and not en2.dets[nn.src or ""]
      if isAdj and not hasDet and nn.known and isNoun and not nn.det and not (nn.adj or nn.role == "adj") and plainOut(ws[n], ws[n + 1]) then
        a.s = deAdj(a.s, caseFor(n), "strong", nounGender(P, nn.gword or nn.s), enPlural(nn.src))
      end
    end
    -- verb to the end: after a modal / the perfect helper, and in "because / that / if / when" clauses
    local MODAL = set({ "kann", "kannst", "können", "könnt", "will", "willst", "wollen", "wollt", "muss", "musst", "müssen", "müsst",
      "soll", "sollst", "sollen", "sollt", "darf", "darfst", "dürfen", "dürft", "möchte", "möchtest", "möchten", "werde", "wirst", "wird", "werden", "werdet" })
    local SUBORD = set({ "because", "that", "if", "when", "while", "although", "since", "before", "after", "until" })
    local function clauseEnd(n)
      local e = n
      while W(e + 1) and cl[e + 1] == cl[n] do e = e + 1 end
      return e
    end
    local function clauseStartIdx(n)
      local b = n
      while W(b - 1) and cl[b - 1] == cl[n] do b = b - 1 end
      return b
    end
    local function hasModal(s)
      for w in (s or ""):gmatch("%S+") do if MODAL[low(w)] then return true end end
      return false
    end
    -- "ich habe kein die Quest" -> "ich habe die Quest nicht"
    for n = 1, #ws - 1 do
      local o, d = W(n), W(n + 1)
      local stem, kw = (o.s or ""):match("^(.-)%s*(keine?n?)$")
      if kw and (d.src == "the" or d.src == "this" or d.src == "that" or DE_POSS_STEM[d.src or ""]) then
        o.s = stem
        local e = clauseEnd(n)
        W(e).s = W(e).s .. " nicht"
      end
    end
    -- time before place: "will jemand heute Abend mit mir ...", "ich muss jetzt gehen"
    local TIME = { tonight = 1, today = 1, tomorrow = 1, now = 1, later = 1, soon = 1, yesterday = 1, ["later tonight"] = 1, ["right now"] = 1 }
    for n = 1, #ws do
      local t = W(n)
      local tk = t.psrc or t.src or ""
      if TIME[tk] and t.s ~= "" then
        local b = clauseStartIdx(n)
        local fv
        for m = b, n - 1 do
          local o = W(m)
          if o.finite or o.imperative or hasModal(o.s) then fv = m break end
        end
        if fv then
          local tgt = fv
          if W(fv + 1) and DE_SUBJ_OUT[low(W(fv + 1).s or "")] and fv + 1 < n then tgt = fv + 1 end
          if n > tgt + 1 then
            local ts = t.s
            t.s = ""
            W(tgt).s = W(tgt).s .. " " .. ts
          end
        end
      end
    end
    -- place last (before the verbs that go to the end): "... mit mir in die Todesminen gehen"
    for n = 1, #ws do
      local d = W(n)
      if d.dePlace then
        local e = clauseEnd(n)
        if e > n then
          local ds = d.s
          d.s = ""
          W(e).s = W(e).s .. " " .. ds
        end
        d.dePlace = nil
      end
    end
    for n = 1, #ws do
      local o = W(n)
      local modalBefore = false
      for m = clauseStartIdx(n), n - 1 do if hasModal(W(m).s) then modalBefore = true end end
      if o.phrase and (hasModal(o.s) or modalBefore) and not MODAL[low(lastWord(o.s) or "")] then
        -- a hand phrase that ends with the infinitive ("ich muss gehen", "kann mir jemand helfen"): the infinitive goes last
        local e = clauseEnd(n)
        local last = lastWord(o.s)
        local isInf = last and last:find("e[lr]?n$") and ((P.verbxset and P.verbxset[low(last)]) or (P.conj and P.conj[low(last)]))
        if isInf and e > n then
          local any = false
          for m = n + 1, e do if W(m).s ~= "" then any = true end end
          if any then
            o.s = o.s:sub(1, #o.s - #last - 1)
            W(e).s = W(e).s .. " " .. last
          end
        end
      end
    end
    for n = 1, #ws do
      local o = W(n)
      if o.deMove then                                              -- Perfekt: participle to the end
        local e = clauseEnd(n)
        local tgt = W(e)
        if e > n then tgt.s = tgt.s .. " " .. o.deMove else o.s = o.s .. " " .. o.deMove end
        o.deMove = nil
      elseif MODAL[low(firstWord(o.s) or "")] or MODAL[low(lastWord(o.s) or "")] then        -- modal + infinitive
        local e = clauseEnd(n)
        for m = n + 1, e do
          local v = W(m)
          if v.s ~= "" and not v.finite and isVerbWord(P, v) and m < e then
            local moved = v.s
            v.s = ""
            W(e).s = W(e).s .. " " .. moved
            break
          end
        end
      end
    end
    for n = 1, #ws do
      local nx = W(n + 1)
      local thatSubj = W(n).src == "that" and nx and (nx.finite or ({ was = 1, is = 1, ["'s"] = 1 })[nx.src or ""])
      if SUBORD[W(n).src or ""] and not thatSubj and not W(n).det then
        local e = clauseEnd(n)
        for m = n + 1, e - 1 do
          local v = W(m)
          local subjV = v.phrase and DE_SUBJ_OUT[low(firstWord(v.s) or "")] and (v.s or ""):match("^%S+ %S+$")
          if subjV then                                        -- "wenn du brauchst Hilfe" -> "wenn du Hilfe brauchst"
            local sj, vb = v.s:match("^(%S+) (%S+)$")
            v.s = sj
            W(e).s = W(e).s .. " " .. vb
            break
          elseif v.finite and v.s ~= "" then
            local moved = v.s
            v.s = ""
            W(e).s = W(e).s .. " " .. moved
            break
          end
        end
      end
    end
  end
end


---------------------------------------------------------------------------
-- Coming in (to English)
---------------------------------------------------------------------------
local DE_AUX_IN = set({ "kann", "kannst", "können", "könnt", "will", "willst", "wollen", "wollt", "muss", "musst", "müssen", "müsst",
  "soll", "sollst", "sollen", "sollt", "darf", "darfst", "dürfen", "dürft", "möchte", "möchtest", "möchten", "werde", "wirst", "wird",
  "werden", "werdet", "habe", "hab", "hast", "hat", "haben", "habt", "bin", "bist", "ist", "sind", "seid", "hatte", "hattest", "hatten",
  "war", "warst", "waren", "kannste", "haste", "willste", "biste" })
local DE_SUBJ_IN = set({ "ich", "du", "er", "sie", "es", "wir", "ihr", "jemand", "man", "keiner", "niemand", "wer" })
local DE_OBJ_IN = set({ "mir", "dir", "mich", "dich", "uns", "euch", "ihm", "ihn", "ihnen" })
local DE_SUB_IN = set({ "weil", "dass", "ob", "wenn", "obwohl", "damit", "bevor", "nachdem", "während", "falls", "sobald" })
local NOT_IN = set({ "no", "não", "nao", "nicht", "net" })
local BE_MODAL = set({ "am", "is", "are", "can", "will", "was", "were", "must", "should", "could", "would", "have", "has" })

function API.RulesIn(out, ws, plainOut, from, P)
  local cl = clauses(out, ws)
  local function W(n) return ws[n] and out[ws[n]] end
  local function clauseEnd(n)
    local e = n
    while W(e + 1) and cl[e + 1] == cl[n] do e = e + 1 end
    return e
  end
  local function key(o) return o.src or (o.psrc and o.psrc:match("(%S+)$")) or "" end
  if from == "es" or from == "pt" then
    local MOVE = { voy = 1, vas = 1, va = 1, vamos = 1, van = 1, ir = 1, ven = 1, vente = 1, llego = 1, llegamos = 1, llegar = 1, fui = 1, fuimos = 1 }
    for n = 2, #ws do
      local a, p = W(n), W(n - 1)
      if low(a.src or "") == "al" and (a.s == "to the" or a.s == "to") and not MOVE[low(p.src or "")] and P and P.vforms then
        if not P._vformset then P._vformset = set(P.vforms) end
        if P._vformset[low(p.src or "")] or (p.s or ""):match("^[Ww]e %a") or (p.s or ""):match("^[Ii] %a") or (p.s or ""):match("^[Tt]hey %a") then a.s = "the" end
      end
    end
    local PASTW = { ayer = 1, anoche = 1, ontem = 1, ["antes"] = 1 }
    local hasPast = {}
    local pastAll = false
    for n = 1, #ws do
      local k = low(W(n).src or "")
      if PASTW[k] then hasPast[cl[n]] = true end
      -- another verb in the message is clearly past (consiguió, pegou): "matamos" is past too
      local g = W(n).s or ""
      if (from == "es" and (k:find("[^a]ió$") or k:find("[^i]ó$") or k:find("aron$") or k:find("ieron$")))
        or (from == "pt" and (k:find("ou$") or k:find("[^m]eu$") or k:find("iu$") or k:find("aram$"))) then
        if g:find("ed$") or g:find("ed ") or (API.EN_PAST and API.EN_PAST[low(lastWord(g) or "")]) then pastAll = true end
      end
    end
    if pastAll then for n = 1, #ws do hasPast[cl[n]] = true end end
    -- "me está llamando" -> "is calling me"
    local CLI = { me = "me", te = "you", lo = "it", la = "it", nos = "us", le = "him", les = "them", los = "them", las = "them" }
    for n = 1, #ws - 2 do
      local a, b, c = W(n), W(n + 1), W(n + 2)
      if CLI[low(a.src or "")] and (low(b.src or ""):find("^est") ) and (c.s or ""):find("ing$") then
        b.s = b.s .. " " .. c.s .. " " .. CLI[low(a.src)]
        a.s = ""; c.s = ""
      end
    end
    local SP = API.EN_SPAST or {}
    local function past(b)
      if SP[b] then return SP[b] end
      if b:find("e$") then return b .. "d" end
      if b:find("[^aeiou]y$") then return b:sub(1, -2) .. "ied" end
      return b .. "ed"
    end
    for n = 1, #ws do
      local a = W(n)
      if hasPast[cl[n]] then
        local pr, vb, rest = (a.s or ""):match("^([Ww]e) (%a+)(.*)$")
        if not pr then pr, vb, rest = (a.s or ""):match("^([Tt]hey) (%a+)(.*)$") end
        if pr and vb ~= "were" and vb ~= "are" and not vb:find("ed$") then a.s = pr .. " " .. past(vb) .. rest end
      end
    end
  end
  if from == "de" and P then
    if not P._vformset then P._vformset = set(P.vforms) end
    -- "bin in zehn minuten zurück" -> "I'll be back in ten minutes"
    for n = 1, #ws do
      local a = W(n)
      if ({ bin = 1, ["bin's"] = 1 })[low(a.src or "")] then
        local e = clauseEnd(n)
        for m = n + 1, e do
          if low(W(m).src or "") == "zurück" then
            local pre = (n > 1 and low(W(n - 1).src or "") == "ich") and "" or "I"
            a.s = (pre ~= "" and (pre .. " ") or "") .. "'ll be back"
            a.s = a.s:gsub("^ '", "'"):gsub("^I 'll", "I'll"); if pre == "" then a.s = "'ll be back" end
            W(m).s = ""
            break
          end
        end
      end
    end
    -- the verb at the end of a "wenn / weil / dass" clause closes it: "wenn du hilfe brauchst sag bescheid"
    for n = 1, #ws do
      local a = W(n)
      if DE_SUB_IN[key(a)] then
        local e = clauseEnd(n)
        for m = n + 2, e - 1 do
          local v = W(m)
          if P._vformset[low(v.src or "")] and not DE_SUBJ_IN[low(v.src or "")] then
            local nx = W(m + 1)
            nx.s = ", " .. nx.s
            for k = m + 1, #ws do if cl[k] == cl[n] then cl[k] = cl[n] + 0.5 end end
            break
          end
        end
      end
    end
    -- "kann mir jemand mit der quest helfen" -> "can someone help me with the quest"
    local HABEN_SEIN = set({ "habe", "hab", "hast", "hat", "haben", "habt", "bin", "bist", "ist", "sind", "seid" })
    for n = 1, #ws do
      local a = W(n)
      local akey = key(a)
      if not DE_AUX_IN[akey] and a.psrc and DE_AUX_IN[low(a.psrc:match("^(%S+)") or "")] then akey = low(a.psrc:match("^(%S+)")) end
      if DE_AUX_IN[akey] and not DE_AUX_IN[key(a)] then
        -- a phrase like "will jemand": no verb at the end but a place -> "want to go"
        local e = clauseEnd(n)
        local v = W(e)
        local vs = v and low(v.src or "")
        local isV = v and e > n + 1 and ((P.verbxset and P.verbxset[vs]) or P._vformset[vs])
        if not isV then
          for m = n + 1, e do
            if ({ ["in"] = 1, ins = 1, nach = 1, zu = 1, zum = 1, zur = 1 })[low(W(m).src or "")] then
              a.s = a.s:gsub(" to$", "") .. " to go"
              W(m).s = "to"
              break
            end
          end
        end
      end
      if DE_AUX_IN[key(a)] then
        local e = clauseEnd(n)
        local v = W(e)
        local vs = v and low(v.src or "")
        local isV = v and e > n + 1 and v.known and ((P.verbxset and P.verbxset[vs]) or vs:find("^ge.+[tn]$") or (P.hx2e and (P.hx2e[vs] or ""):find("ed$")))
        if isV then
          local x1, x2 = W(n + 1), W(n + 2)
          if HABEN_SEIN[key(a)] and not (v.s or ""):find(" ") and not (v.s or ""):find("ed$") then
            local base = low(v.s or "")
            if API.EN_PAST and not API.EN_PAST[base] and (API.EN_SPAST and API.EN_SPAST[base] or base:find("^%l+$")) then v.s = API.EnPPOf(base) end
          end
          local moved = v.s
          v.s = ""
          if x1 and DE_OBJ_IN[x1.src or ""] and x2 and DE_SUBJ_IN[x2.src or ""] then
            -- aux obj subj ... verb -> aux subj verb obj ...
            local objS = x1.s
            x1.s = x2.s; x2.s = moved .. " " .. objS
          elseif x1 and DE_SUBJ_IN[x1.src or ""] then
            x1.s = x1.s .. " " .. moved
          else
            a.s = a.s .. " " .. moved
          end
        end
      elseif DE_SUB_IN[key(a)] then
        -- "weil ich keine Zeit habe" -> "because I have no time"
        local e = clauseEnd(n)
        local s1, v = W(n + 1), W(e)
        if s1 and DE_SUBJ_IN[s1.src or ""] and v and e > n + 2 and v.known then
          local moved = v.s
          v.s = ""
          s1.s = s1.s .. " " .. moved
        end
      end
    end
  end
  -- time words go to the end: "I got yesterday my first mount" -> "I got my first mount yesterday"
  local TIME_IN = { yesterday = 1, tonight = 1, today = 1, tomorrow = 1 }
  for n = 2, #ws - 1 do
    local t = W(n)
    if TIME_IN[low(t.s or "")] and cl[n] == cl[n - 1] then
      local e = n
      while W(e + 1) and cl[e + 1] == cl[n] do e = e + 1 end
      if e > n then
        local ts = t.s
        t.s = ""
        W(e).s = W(e).s .. " " .. ts
      end
    end
  end
  -- "not" the English way: "no tengo" (not I have) -> "I don't have"; "ich brauche nicht" -> "I don't need"
  for n = 1, #ws do
    local a = W(n)
    if NOT_IN[low(a.src or "")] and a.s == "not" then
      local b = W(n + 1)
      if b and plainOut(ws[n], ws[n + 1]) and b.s ~= "" then
        local pron, rest = b.s:match("^(I) (.+)$")
        if not pron then pron, rest = b.s:match("^(you) (.+)$") end
        if not pron then pron, rest = b.s:match("^(we) (.+)$") end
        local verb = rest or b.s
        local vfirst = firstWord(verb)
        local neg
        if vfirst == "I'm" then neg = "I'm not" .. verb:sub(4)
        elseif BE_MODAL[vfirst or ""] then neg = vfirst .. " not" .. verb:sub(#vfirst + 1)
        elseif vfirst and vfirst:find("ed$") and not rest then neg = "didn't " .. vfirst:gsub("ed$", "") .. verb:sub(#vfirst + 1)
        elseif not rest and vfirst and vfirst:find("[^s]s$") then neg = "doesn't " .. vfirst:gsub("es$", ""):gsub("s$", "") .. verb:sub(#vfirst + 1)
        else neg = "don't " .. verb end
        b.s = (pron and (pron .. " ") or "") .. neg
        a.s = ""
      end
    end
  end
  -- German "nicht": "ich brauche das nicht" -> "I don't need that"
  if from == "de" and P then
    if not P._vformset then P._vformset = set(P.vforms) end
    for n = 2, #ws do
      local a = W(n)
      if low(a.src or "") == "nicht" and a.s == "not" then
        for m = n - 1, math.max(1, n - 5), -1 do
          local v = W(m)
          if cl[m] ~= cl[n] then break end
          if P._vformset[low(key(v))] or (v.psrc and P._vformset[low(key(v))]) then
            local pron, rest = v.s:match("^([Ii]) (.+)$")
            local verb = rest or v.s
            local vf = firstWord(verb)
            local neg = BE_MODAL[vf or ""] and (vf .. " not" .. verb:sub(#vf + 1)) or ("don't " .. verb)
            v.s = (pron and (pron .. " ") or "") .. neg
            a.s = ""
            break
          end
        end
      end
    end
  end
  -- a pronoun at the end of the clause: "das" / "eso" = "that", not "the"
  for n = 1, #ws do
    local a = W(n)
    local k = n + 1
    while W(k) and W(k).s == "" and cl[k] == cl[n] do k = k + 1 end
    local nxt = W(k)
    if a.s == "the" and (not nxt or cl[k] ~= cl[n]) then a.s = "that" end
  end
  -- object pronouns before the verb (es / pt / fr): "lo compré" -> "I bought it", "te ayudo" -> "I help you"
  local CL = { es = { lo = "it", la = "it", los = "them", las = "them", le = "him", les = "them", me = "me", te = "you", nos = "us" },
               pt = { me = "me", te = "you", nos = "us", o = nil, lhe = "you" },
               fr = { le = "it", la = "it", les = "them", lui = "him", leur = "them", me = "me", m = "me", te = "you", t = "you" } }
  local cmap = CL[from]
  if cmap then
    for n = 1, #ws - 1 do
      local a, b = W(n), W(n + 1)
      local obj = cmap[low(a.src or "")]
      if obj and a.s ~= "" and plainOut(ws[n], ws[n + 1]) and b.s ~= "" and not b.phrase and not b.adj and not b.det and not b.noun then
        if P and P.conj and not P._conjforms then
          P._conjforms = {}
          for _, fl in pairs(P.conj) do for _, f in ipairs(fl) do P._conjforms[f] = true end end
          for _, fl in pairs(P.past or {}) do for _, f in ipairs(fl) do P._conjforms[f] = true end end
        end
        local isV = b.s:match("^I ") or b.s:match("^you ") or b.s:match("^we ") or (P and P._conjforms and P._conjforms[low(b.src or "")])
          or (b.s:find("ed$") and not b.s:find(" ")) or b.s:match("^have ") or b.s:match("^can ")
        if isV then b.s = b.s .. " " .. obj; a.s = "" end
      end
    end
  end
  -- French "ne ... pas": drop "ne", the verb before "pas" gets the English "not"
  if from == "fr" then
    for n = 1, #ws do
      local a = W(n)
      local s = low(a.src or "")
      if (s == "ne" or s == "n") then a.s = "" end
      if s == "pas" then
        local v = W(n - 1)
        if v and v.s ~= "" then
          local pron, rest = v.s:match("^(I) (.+)$")
          local verb = rest or v.s
          local vf = firstWord(verb)
          local neg
          if vf == "I'm" then neg = "I'm not" .. verb:sub(4)
          elseif BE_MODAL[vf or ""] then neg = vf .. " not" .. verb:sub(#vf + 1)
          else neg = "don't " .. verb end
          v.s = (pron and (pron .. " ") or "") .. neg
          a.s = ""
        end
      end
    end
  end
end
