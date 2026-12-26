-- Lexicon engine: language detection, translation (both ways, through English), word suggestions
-- and spelling fixes. Plain Lua - no frames - so it is easy to test outside the game.
local _, own = ...
local API = LexiconChatAPI
if not API then return end

local sub, byte, find, gsub, lower, upper = string.sub, string.byte, string.find, string.gsub, string.lower, string.upper
local concat, insert = table.concat, table.insert

---------------------------------------------------------------------------
-- Text helpers (UTF-8 aware for the Latin letters the packs use)
---------------------------------------------------------------------------
local LOWERMAP = {}
for c = 128, 158 do if c ~= 151 then LOWERMAP["\195" .. string.char(c)] = "\195" .. string.char(c + 32) end end
LOWERMAP["\197\146"] = "\197\147"   -- Œ -> œ
function API.Lower(s) return (gsub(lower(s or ""), "\195[\128-\158]", LOWERMAP):gsub("\197\146", "\197\147")) end

local STRIPMAP = {}
local function addStrip(chars, to) for ch in chars:gmatch("[\192-\255][\128-\191]*") do STRIPMAP[ch] = to end end
addStrip("àáâãäåÀÁÂÃÄÅ", "a"); addStrip("çÇ", "c"); addStrip("èéêëÈÉÊË", "e"); addStrip("ìíîïÌÍÎÏ", "i")
addStrip("ñÑ", "n"); addStrip("òóôõöÒÓÔÕÖ", "o"); addStrip("ùúûüÙÚÛÜ", "u"); addStrip("ýÿÝ", "y")
STRIPMAP["ß"] = "ss"; STRIPMAP["œ"] = "oe"; STRIPMAP["Œ"] = "oe"; STRIPMAP["æ"] = "ae"; STRIPMAP["Æ"] = "ae"
function API.Strip(s) return (gsub(s or "", "[\195\197][\128-\191]", STRIPMAP)) end

local function isUpperStart(s)
  local b = byte(s, 1)
  if not b then return false end
  if b >= 65 and b <= 90 then return true end
  if b == 195 then local c = byte(s, 2); return c and c >= 128 and c <= 158 and c ~= 151 end
  return false
end
local function capFirst(s)
  local b = byte(s, 1)
  if b and b >= 97 and b <= 122 then return upper(sub(s, 1, 1)) .. sub(s, 2) end
  if b == 195 then local c = byte(s, 2); if c and c >= 160 and c <= 190 and c ~= 183 then return "\195" .. string.char(c - 32) .. sub(s, 3) end end
  return s
end
API.CapFirst = capFirst

local function set(list) local t = {}; for _, v in ipairs(list or {}) do t[v] = true end; return t end

---------------------------------------------------------------------------
-- Tokens: words (with their lower-case key) and everything between them. Links, colour codes,
-- textures and {raid markers} are kept untouched.
---------------------------------------------------------------------------
local PROTECT = { "^|H.-|h.-|h", "^|c%x%x%x%x%x%x%x%x", "^|r", "^|T.-|t", "^|A.-|a", "^|K.-|k", "^{.-}", "^https?://%S+", "^www%.%S+" }
function API.Tokens(text)
  local items, pos, n = {}, 1, #text
  while pos <= n do
    local s, e
    for i = 1, #PROTECT do
      s, e = find(text, PROTECT[i], pos)
      if s then break end
    end
    if s then
      items[#items + 1] = { sep = true, s = sub(text, s, e), hard = true }
      pos = e + 1
    else
      s, e = find(text, "^[%w\128-\255'%-]+", pos)
      if s then
        local w = sub(text, s, e)
        -- quotes / dashes at the edges belong to the gap, not the word
        local lead, core, trail = w:match("^(['%-]*)(.-)(['%-]*)$")
        if lead ~= "" then items[#items + 1] = { sep = true, s = lead } end
        if core ~= "" then items[#items + 1] = { s = core, k = API.Lower(core) } end
        if trail ~= "" then items[#items + 1] = { sep = true, s = trail } end
        pos = e + 1
      else
        s, e = find(text, "^[^%w\128-\255'%-|{]+", pos)
        if not s then s, e = pos, pos end
        items[#items + 1] = { sep = true, s = sub(text, s, e) }
        pos = e + 1
      end
    end
  end
  return items
end

---------------------------------------------------------------------------
-- Packs: finish one after its files ran (sets for fast look-ups, suggestion lists)
---------------------------------------------------------------------------
function API:FinishPack(code)
  local P = self.packs[code]
  if not P or P.ready then return P and P.ready end
  if not (P.hx2e and P.x2e and P.e2x and P.words) then return false end
  P.detset, P.adjset, P.preset, P.nounset = set(P.dets), set(P.adj), set(P.pre), set(P.nouns)
  P.femset, P.neutset = set(P.fem), set(P.neut)
  P.verbxset, P.capnset, P.conj = set(P.verbx), set(P.capn), P.conj or {}
  P.dout = P.dout or {}
  P.wset, P.wstrip = {}, {}
  for i, w in ipairs(P.words) do P.wset[w] = true; P.wstrip[i] = API.Strip(w) end
  P.strip = P.strip or {}
  P.ready = true
  return true
end

local EN
local function english()
  if EN then return EN end
  EN = { pass = set(API.PASSTHRU), adj = set(API.EN_ADJ), pre = set(API.EN_PRE), dets = set(API.EN_DETS), notpl = set(API.EN_NOTPL),
         nouns = set(API.EN_NOUNS), nounb = set(API.EN_NOUNB),
         words = API.EN_WORDS or {}, wset = {}, wstrip = {} }
  for i, w in ipairs(EN.words) do EN.wset[w] = true; EN.wstrip[i] = w end
  for w in pairs(EN.nouns) do EN.nounb[w] = true end
  return EN
end
API.English = english

---------------------------------------------------------------------------
-- Detection
---------------------------------------------------------------------------
local SPECIAL = {
  { "ñ", "es", 3 }, { "¿", "es", 4 }, { "¡", "es", 4 },
  { "ã", "pt", 3 }, { "õ", "pt", 3 }, { "ção", "pt", 3 }, { "ç", "pt", 1 }, { "ç", "fr", 1 },
  { "ß", "de", 4 }, { "ä", "de", 2 }, { "ö", "de", 2 }, { "ü", "de", 2 },
  { "kkk", "pt", 3 }, { "você", "pt", 3 }, { "não", "pt", 3 }, { "cadê", "pt", 3 }, { "vlw", "pt", 3 }, { " vc ", "pt", 2 },
  { "jaja", "es", 3 }, { "jeje", "es", 2 }, { "gracias", "es", 2 },
  { "mdr", "fr", 3 }, { "ptdr", "fr", 3 }, { "c'est", "fr", 3 }, { "j'ai", "fr", 3 }, { "qu'", "fr", 2 }, { "l'", "fr", 1 }, { "d'", "fr", 1 },
  { "perché", "it", 3 }, { "però", "it", 3 }, { "più", "it", 2 }, { "c'è", "it", 3 }, { " gli ", "it", 2 }, { " sono ", "it", 1 }, { "ahah", "it", 1.5 },
  { "wkwk", "id", 4 }, { "nggak", "id", 3 }, { " gak ", "id", 2 }, { " yg ", "id", 2 }, { " aja", "id", 2 }, { "banget", "id", 3 }, { " udah", "id", 2 }, { " dong", "id", 2 }, { "kalian", "id", 2 },
  { "è", "fr", 1.5 }, { "ê", "fr", 1 }, { "à", "fr", 1 }, { "ù", "fr", 2 }, { "œ", "fr", 3 }, { "â", "fr", 0.5 }, { "î", "fr", 1.5 },
}
local CANDS = { "es", "pt", "fr", "de", "it", "id" }
local FLOOR = 0.8

-- returns code, confidence (0..1) or nil
function API:Detect(text)
  if type(text) ~= "string" or text == "" then return nil end
  -- other alphabets first: count leading bytes of each character
  local cyr, hang, cjk, kana, latin = 0, 0, 0, 0, 0
  for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    local b = byte(ch)
    if b == 208 or b == 209 then cyr = cyr + 1
    elseif b >= 234 and b <= 237 then hang = hang + 1
    elseif b == 227 then kana = kana + 1
    elseif b >= 228 and b <= 233 then cjk = cjk + 1
    elseif (b >= 65 and b <= 90) or (b >= 97 and b <= 122) or b == 195 then latin = latin + 1 end
  end
  local other = cyr + hang + cjk + kana
  if other >= 2 and other >= latin * 0.5 then
    if cyr >= hang and cyr >= cjk + kana then return "ru", 1 end
    if hang >= cjk + kana then return "ko", 1 end
    if kana > 0 then return "ja", 1 end
    return "zh", 1
  end
  local F = API.FREQ
  if not F then return nil end
  if not API.SLANGSET and API.SLANGFP then
    API.SLANGSET = {}
    for lang, list in pairs(API.SLANGFP) do API.SLANGSET[lang] = set(list) end
  end
  local SL = API.SLANGSET or {}
  local en = english()
  local low = API.Lower(text)
  local score = { en = 0, es = 0, pt = 0, fr = 0, de = 0, it = 0, id = 0 }
  local words, known = 0, 0
  for _, it in ipairs(API.Tokens(low)) do
    local k = it.k
    if k and not en.pass[k] and not k:find("^%d") then
      words = words + 1
      local any = false
      for lang, tbl in pairs(F) do
        local z = tbl[k]
        if SL[lang] and SL[lang][k] then z = math.max(z or 0, 5.5) end
        if z then any = true end
        score[lang] = score[lang] + (z or FLOOR)
      end
      if any then known = known + 1 end
    end
  end
  for _, sp in ipairs(SPECIAL) do
    if find(low, sp[1], 1, true) then score[sp[2]] = score[sp[2]] + sp[3]; known = known + 0.5 end
  end
  if words == 0 or known < 2 then return nil end
  local best, bestS, second = nil, -1, -1
  for _, c in ipairs(CANDS) do
    local s = score[c]
    if s > bestS then second = bestS; best, bestS = c, s elseif s > second then second = s end
  end
  local margin = bestS - score.en
  if margin < 2.5 or bestS - second < 1.2 then return nil end
  local conf = math.min(1, (margin / words) / 3)
  return best, conf
end

---------------------------------------------------------------------------
-- Chinese has no spaces: words are found by longest match against everything the pack knows
---------------------------------------------------------------------------
local function zhKnown(P)
  if P._zhset then return P._zhset, P._zhmax end
  local t, mx = {}, 1
  local function add(k)
    if k and k ~= "" and not k:find("[%a%s]") then t[k] = true; local n = #k / 3; if n > mx then mx = n end end
  end
  for k in pairs(P.hx2e or {}) do add(k) end
  for k in pairs(P.x2e or {}) do add(k) end
  for _, k in ipairs(P.words or {}) do add(k) end
  P._zhset, P._zhmax = t, math.min(mx, 8)
  return t, P._zhmax
end
API.ZHKnown = zhKnown
function API.SegmentZH(text, P)
  P = P or API.packs.zh
  if not P then return text end
  if P.t2s then text = text:gsub("[\228-\233][\128-\191][\128-\191]", P.t2s) end
  -- Chinese punctuation -> plain punctuation
  text = text:gsub("\239\188\140", ", "):gsub("\227\128\130", ". "):gsub("\239\188\159", "? "):gsub("\239\188\129", "! "):gsub("\239\188\154", ": ")
    :gsub("\227\128\129", ", "):gsub("\239\189\158", "~")
  local set, mx = zhKnown(P)
  local out = {}
  local pos, n = 1, #text
  local prevCJK = false
  while pos <= n do
    local b = text:byte(pos)
    if b >= 228 and b <= 233 then
      local take = 3
      for len = mx, 2, -1 do
        local piece = text:sub(pos, pos + len * 3 - 1)
        if #piece == len * 3 and not piece:find("[%z\1-\127]") and set[piece] then take = len * 3 break end
      end
      if prevCJK then out[#out + 1] = " " end
      out[#out + 1] = text:sub(pos, pos + take - 1)
      pos = pos + take
      prevCJK = true
    else
      local s, e = text:find("^[^\228-\233]+", pos)
      local chunk = text:sub(s, e)
      if prevCJK and chunk:find("^[%w]") then out[#out + 1] = " " end
      out[#out + 1] = chunk
      pos = e + 1
      prevCJK = false
      if chunk:find("[%w]$") and text:byte(pos) and text:byte(pos) >= 228 and text:byte(pos) <= 233 then out[#out + 1] = " " end
    end
  end
  return (table.concat(out):gsub("  +", " "))
end
-- the other way: spaces between Chinese characters go, punctuation becomes full-width
local CJK = "[\228-\233][\128-\191][\128-\191]"
function API.JoinZH(text)
  for _ = 1, 2 do
    text = text:gsub("(" .. CJK .. ") +(" .. CJK .. ")", "%1%2")
  end
  text = text:gsub("(" .. CJK .. ") *, *", "%1\239\188\140"):gsub("(" .. CJK .. ") *%?", "%1\239\188\159"):gsub("(" .. CJK .. ") *!", "%1\239\188\129")
    :gsub("(" .. CJK .. ") *%.", "%1\227\128\130")
  text = text:gsub("(\239\188[\140\159\129]) +", "%1"):gsub("(\227\128\130) +", "%1")
  text = text:gsub("(" .. CJK .. ") +(%w)", "%1%2"):gsub("(%w) +(" .. CJK .. ")", "%1%2")
  return text
end

---------------------------------------------------------------------------
-- Translation
---------------------------------------------------------------------------
local ELIDE = { l = "the", d = "of", j = "I", n = "", c = "it", qu = "that", s = "", m = "me", t = "you", jusqu = "until", lorsqu = "when", puisqu = "since" }
local EN_CONTRACT = {
  ["don't"] = "not", ["doesn't"] = "not", ["didn't"] = "not", ["won't"] = "not", ["isn't"] = "is not", ["aren't"] = "are not",
  ["wasn't"] = "was not", ["can't"] = "can not", ["couldn't"] = "can not", ["it's"] = "it is", ["that's"] = "that is",
  ["i'm"] = "i am", ["you're"] = "you are", ["we're"] = "we are", ["they're"] = "they are", ["let's"] = "let's go",
  ["i'll"] = "i will", ["you'll"] = "you will", ["we'll"] = "we will", ["they'll"] = "they will", ["he'll"] = "he will", ["i've"] = "i have", ["what's"] = "what is", ["where's"] = "where is", ["there's"] = "there is",
}
local MAXPHRASE = 6
-- r4: words after which a noun-or-verb word is the noun ("a great run", "the fight")
local NOUN_CTX = { a = true, an = true, the = true, my = true, your = true, his = true, her = true, our = true, their = true, this = true,
  that = true, great = true, good = true, nice = true, first = true, last = true, new = true, bad = true, quick = true, fast = true,
  long = true, short = true, another = true, next = true, ["one"] = true, epic = true, smooth = true, clean = true, awesome = true, fun = true }
local NOT_NOUN = {}
for w in ([[for with in on at to from by of about into over after before but and or so than then if when because while like as up down out off
  one two three four five six seven eight nine ten eleven twelve twenty thirty hundred thousand first second third last next
  here there now today tonight tomorrow yesterday later soon again too also just only very really still even already back away
  please pls plz thanks thx sorry yes no ok okay lol im ill ive youre hes shes its were theyre dont cant wont isnt arent wasnt
  everyone everybody someone somebody anyone anybody nobody noone something anything nothing everything all some any more most each every]]):gmatch("%S+") do NOT_NOUN[w] = true end
local SOFT_START = { lf = true, wts = true, wtb = true, ["and"] = true, also = true, still = true, im = true }
local COMP_EN = { bigger = "big", better = "good", worse = "bad", larger = "large", smaller = "small" }
local DE_PASS = { healer = "Heiler", healers = "Heiler", heal = "Heiler", tank = "Tank", tanks = "Tanks" }
-- r4: Spanish / Portuguese verb endings for words the dictionary doesn't list (matamos, consiguió, pegou...)
local GUESS = {
  es = { { "amos", "ar", "we %s" }, { "emos", "er", "we %s" }, { "imos", "ir", "we %s" }, { "aron", "ar", "they %p" }, { "ieron", "er", "they %p" },
    { "ieron", "ir", "they %p" }, { "aste", "ar", "you %p" }, { "iste", "er", "you %p" }, { "iste", "ir", "you %p" }, { "ió", "er", "%p" }, { "ió", "ir", "%p" },
    { "ó", "ar", "%p" }, { "é", "ar", "I %p" }, { "í", "er", "I %p" }, { "í", "ir", "I %p" }, { "ando", "ar", "%g" }, { "iendo", "er", "%g" }, { "iendo", "ir", "%g" },
    { "ado", "ar", "%P" }, { "ido", "er", "%P" }, { "ido", "ir", "%P" }, { "as", "ar", "you %s" }, { "es", "er", "you %s" }, { "es", "ir", "you %s" },
    { "an", "ar", "they %s" }, { "en", "er", "they %s" }, { "en", "ir", "they %s" }, { "o", "ar", "I %s" }, { "o", "er", "I %s" }, { "o", "ir", "I %s" } },
  pt = { { "amos", "ar", "we %s" }, { "emos", "er", "we %s" }, { "imos", "ir", "we %s" }, { "aram", "ar", "they %p" }, { "eram", "er", "they %p" },
    { "iram", "ir", "they %p" }, { "ou", "ar", "%p" }, { "eu", "er", "%p" }, { "iu", "ir", "%p" }, { "ei", "ar", "I %p" }, { "i", "er", "I %p" }, { "i", "ir", "I %p" },
    { "ando", "ar", "%g" }, { "endo", "er", "%g" }, { "indo", "ir", "%g" }, { "ado", "ar", "%P" }, { "ido", "er", "%P" }, { "ido", "ir", "%P" },
    { "am", "ar", "they %s" }, { "em", "er", "they %s" }, { "o", "ar", "I %s" }, { "o", "er", "I %s" }, { "o", "ir", "I %s" } },
}
local function enIng(v)
  if v:find("ie$") then return v:sub(1, -3) .. "ying" end
  if v:find("[^e]e$") and #v > 2 then return v:sub(1, -2) .. "ing" end
  if #v >= 3 and #v <= 4 and v:find("[^aeiou][aeiou][^aeiouwxy]$") then return v .. v:sub(-1) .. "ing" end
  return v .. "ing"
end
local function enPastOf(v)
  local sp = API.EN_SPAST and API.EN_SPAST[v]
  if sp then return sp end
  if v:find("e$") then return v .. "d" end
  if v:find("[^aeiou]y$") then return v:sub(1, -2) .. "ied" end
  if #v >= 3 and #v <= 4 and v:find("[^aeiou][aeiou][^aeiouwxy]$") then return v .. v:sub(-1) .. "ed" end
  return v .. "ed"
end
local function enPPOf(v) return (API.EN_PPOF and API.EN_PPOF[v]) or enPastOf(v) end
API.EnIng, API.EnPastOf, API.EnPPOf = enIng, enPastOf, enPPOf
local function EN_PASTMAP() return API.EN_PAST or {} end
-- English words after which a noun-or-verb word is the verb ("I help", "can help", "to help", "please help")
local VERB_CTX = { i = true, you = true, we = true, they = true, he = true, she = true, it = true, to = true, can = true, could = true,
  will = true, would = true, must = true, should = true, please = true, pls = true, plz = true, ["let's"] = true, ["don't"] = true,
  ["didn't"] = true, ["can't"] = true, ["won't"] = true, cannot = true, ["i'll"] = true, gonna = true, wanna = true, lets = true, ["not"] = true }
local DO_AUX = { ["do"] = true, does = true, did = true }
local SUBJ = { you = true, u = true, he = true, she = true, it = true, we = true, they = true, anyone = true, someone = true,
  anybody = true, somebody = true, everyone = true, i = true, ya = true }

-- one word or phrase key -> translation, tier ("hand" / "dict"), or nil
local function lookup(tab, key)
  local v = tab.H[key]
  if v then return v, "hand" end
  v = tab.D[key]
  if v then return v, "dict" end
  if tab.S then
    local c = tab.S[key] or tab.S[API.Strip(key)]
    if c then
      v = tab.H[c]; if v then return v, "hand" end
      v = tab.D[c]; if v then return v, "dict" end
    end
  end
end

local function tablesFor(from, to)
  if to == "en" then
    local P = API.packs[from]
    if not (P and P.ready) then return nil end
    return { H = P.hx2e, D = P.x2e, S = P.strip, P = P, fromEN = false, dets = P.detset, adj = P.adjset, nouns = P.nounset, swapX = from ~= "de" and not P.adjfirst }
  elseif from == "en" then
    local P = API.packs[to]
    if not (P and P.ready) then return nil end
    local e = english()
    return { H = P.he2x, D = P.e2x, P = P, fromEN = true, dets = e.dets, adj = e.adj, pre = e.pre, swapE = to ~= "de" and not P.adjfirst }
  end
end

-- English shorthand ("u", "pls", "idk") becomes full words before translating out
local function expandEnglish(items)
  local short = API.EN_SHORT or {}
  local out = {}
  for _, it in ipairs(items) do
    local x = (not it.sep) and short[it.k]
    if x then
      local first = true
      for w in x:gmatch("%S+") do
        if not first then out[#out + 1] = { sep = true, s = " " } end
        out[#out + 1] = { s = w, k = w }
        first = false
      end
    else
      out[#out + 1] = it
    end
  end
  return out
end

-- final touches shared by both engines: proper names, contractions, German noun capitals, Spanish marks, English fixes
function API.PostProcess(res, from, to, T)
  T = T or tablesFor(from, to)
  if not T then return res end
  if T.fromEN and T.P.proper then                         -- Ventormenta, Hurlevent, Cima del Trueno
    local SMALL = { de = 1, del = 1, la = 1, las = 1, los = 1, el = 1, ["do"] = 1, da = 1, les = 1, le = 1 }
    for _, name in ipairs(T.P.proper) do
      local pat = name:gsub("[%-%.%(%)%%%+%*%?%[%]%^%$]", "%%%0")
      local cap = name:gsub("[^%s%-]+", function(w) if SMALL[w] then return w end return capFirst(w) end)
      cap = capFirst(cap)
      res = (" " .. res .. " "):gsub("([%s%p])" .. pat .. "([%s%p])", "%1" .. cap:gsub("%%", "%%%%") .. "%2"):sub(2, -2)
    end
  end
  if to == "en" then                                   -- "where it's" / "where is" at the end of a sentence
    res = res:gsub("([Ii]t)'s([%.!%?]*)$", "%1 is%2"):gsub("([Ww]here) is([%.!%?]*)$", "%1 it is%2")
    for _, c in ipairs(API.EN_CITIES or {}) do
      res = res:gsub("%f[%a]" .. c:lower():gsub("%p", "%%%0") .. "%f[%A]", c)
    end
    res = res:gsub("([Ww]hat %a+) you are%?", "%1 are you?"):gsub("([Nn]eed) of ", "%1 ")
    res = res:gsub("([Ww]ait%a*) to the ", "%1 for the "):gsub("([Ww]ait%a*) the ", "%1 for the "):gsub("([Ww]ait%a*) to (%a)", "%1 for %2")
    res = res:gsub("^I wait ", "I'm waiting "):gsub("([%.!%?,] )I wait ", "%1I'm waiting "):gsub("I am to (%u)", "I'm in %1"):gsub("I am in (%u)", "I'm in %1")
    if res:find("[Nn]eed ") then res = res:gsub(" and of (%a)", " and %1") end
    for _, d in ipairs(API.DUNGEON_EN or {}) do                 -- "make the Deadmines" -> "run Deadmines"
      local pd = d:gsub("%p", "%%%0")
      res = res:gsub("[Mm]ake the " .. pd, "run " .. d):gsub("[Mm]ake " .. pd, "run " .. d)
    end
    if from == "fr" or from == "de" or from == "it" then        -- spoken passé composé / Perfekt / passato prossimo = English simple past
      res = res:gsub("(%a+) ha[sv]e? (%a+)", function(p, w)
        local pl = p:lower()
        if pl == "to" or pl == "will" or pl == "would" or pl == "i'll" then return nil end
        if w == "had" or w == "got" or w == "gotten" then return p .. " got" end
        local b = API.EN_PAST and API.EN_PAST[w:lower()]
        if not b or w:lower() == b then return nil end
        return p .. " " .. ((API.EN_SPAST and API.EN_SPAST[b]) or w)
      end)
    end
    local low = res:lower()
    if low:find("yesterday") or low:find("last night") or low:find("earlier") then  -- "I have killed ... yesterday" -> "I killed"
      res = res:gsub("(%a+) ha[sv]e? (%a+)", function(p, w)
        local b = API.EN_PAST and API.EN_PAST[w:lower()]
        if not b or p:lower() == "to" then return nil end
        local sp = API.EN_SPAST and API.EN_SPAST[b]
        if not sp then sp = w end
        return p .. " " .. sp
      end)
    end
  elseif to == "de" then                               -- "nicht die Quest" -> "die Quest nicht"
    res = res:gsub("bin gleich zurück (in %S+ %S+)", "bin %1 zurück"):gsub("([Nn])icht noch", function(n) return (n == "N" and "Noch" or "noch") .. " nicht" end)
    for _, d in ipairs({ "der", "die", "das", "den", "dem", "mein", "meine", "meinen", "dein", "deine", "deinen", "sein", "seine", "seinen" }) do
      res = res:gsub("nicht (" .. d .. " %S+)", "%1 nicht")
    end
    res = API.Contract(res, to)
    if T.P.capnset then res = API.CapNouns(res, T.P) end
  else
    res = API.Contract(res, to)
    if T.P.capnset then res = API.CapNouns(res, T.P) end
    if to == "es" then res = API.SpanishMarks(res) end
    if to == "zh" or (T.P and T.P.nospace) then res = API.JoinZH(res) end
    if to == "fr" then res = res:gsub("très (pas ch%S*)", "vraiment %1") end
  end
  return res
end

local function translateOne(text, from, to)
  local T = tablesFor(from, to)
  if not T then return nil end
  local en = english()
  if from == "zh" then text = API.SegmentZH(text, T.P) end
  local items = API.Tokens(text)
  if T.fromEN then items = expandEnglish(items) end
  -- index of words, and whether the gap before each word is only spaces (phrases can't cross punctuation)
  local W = {}
  for i, it in ipairs(items) do if not it.sep then W[#W + 1] = i end end
  local function plainGap(a, b)       -- items strictly between item a and item b are just spaces
    for j = a + 1, b - 1 do
      local it = items[j]
      if not it.sep or it.hard or it.s:find("[^ ]") then return false end
    end
    return true
  end
  local out = {}                        -- { s = text, word = true, src = key, adj = bool, det = bool, known = bool }
  local stats = { total = 0, known = 0, approx = false, changed = false }
  local wi = 1
  local lastItem = 0
  local sentStart = true
  local subOpen = false                  -- inside an "if / when / because" clause with no comma yet
  local function flushSeps(upto)
    for j = lastItem + 1, upto do
      out[#out + 1] = { s = items[j].s }
      if items[j].s:find("[%.!%?]") then sentStart = true end
      if items[j].s:find("[,;:%.!%?]") then subOpen = false end
    end
    lastItem = upto
  end
  local SUBW = { ["if"] = true, when = true, because = true, ["while"] = true, once = true, ["as soon as"] = true }
  local IMP_PH = { ["tell me"] = true, ["give me"] = true, ["help me"] = true, ["let me know"] = true, ["follow me"] = true,
    ["invite me"] = true, ["wait for me"] = true, ["send me"] = true, ["show me"] = true, ["call me"] = true, ["whisper me"] = true }
  while wi <= #W do
    local i = W[wi]
    flushSeps(i - 1)
    local it = items[i]
    local k = it.k
    local done = false
    -- longest phrase first
    for len = math.min(MAXPHRASE, #W - wi + 1), 2, -1 do
      local ok, parts = true, { k }
      for m = 1, len - 1 do
        if not plainGap(W[wi + m - 1], W[wi + m]) then ok = false break end
        parts[#parts + 1] = items[W[wi + m]].k
      end
      if ok and T.fromEN then
        local lastK = parts[#parts]
        local nx = W[wi + len] and items[W[wi + len]]
        if (lastK == "have" or lastK == "has" or lastK == "had") and nx and EN_PASTMAP()[nx.k] then ok = false end
        if ok and parts[1] == "see" and parts[2] == "you" and wi > 1 and SUBJ[items[W[wi - 1]].k] then ok = false end
        if ok and len == 2 and IMP_PH[concat(parts, " ")] and wi > 1 and (VERB_CTX[items[W[wi - 1]].k] or SUBJ[items[W[wi - 1]].k]) then ok = false end
        if ok and lastK == "to" and parts[#parts - 1] == "going" and nx and (en.dets[nx.k] or nx.k == "the") then ok = false end
      end
      if ok then
        local v, tier = lookup(T, concat(parts, " "))
        if v then
          local ps = concat(parts, " ")
          if T.fromEN and subOpen and IMP_PH[ps] and wi > 1 and not SUBJ[items[W[wi - 1]].k] then
            out[#out + 1] = { s = ", " }; subOpen = false        -- "si necesitas ayuda, dime"
          end
          out[#out + 1] = { s = v, word = true, phrase = true, known = true, cap = sentStart and isUpperStart(it.s), psrc = ps }
          sentStart = false
          stats.total = stats.total + len; stats.known = stats.known + len; stats.changed = true
          if tier == "dict" then stats.approx = true end
          lastItem = W[wi + len - 1]
          wi = wi + len
          done = true
          break
        end
      end
    end
    if not done then
      if SUBW[k] then subOpen = true end
      local o = { word = true, src = k, cap = sentStart and isUpperStart(it.s), pastQ = it.pastQ, question = it.question }
      sentStart = false
      if T.fromEN and to == "de" and DE_PASS[k] then
        o.s, o.known, o.noun = DE_PASS[k], true, true
        stats.total = stats.total + 1; stats.known = stats.known + 1
      elseif T.fromEN and to == "zh" and en.pass[k] and T.H[k] then
        o.s, o.known = T.H[k], true                  -- Chinese players say 坦克 / 治疗, not "tank" / "healer"
        stats.total = stats.total + 1; stats.known = stats.known + 1
      elseif en.pass[k] or k:find("^%d") or (it.s:find("^%u%l") and wi > 1 and not T.fromEN and not T.H[k] and not T.D[k]) then
        o.s, o.keep = it.s, true                     -- WoW shorthand, numbers, Names Mid-Sentence
      else
        stats.total = stats.total + 1
        local v, tier
        if T.fromEN and T.P.hverb and T.P.hverb[k] then
          local prevK = wi > 1 and items[W[wi - 1]].k or nil
          local prevPhrase = out[#out] and out[#out].psrc
          local lastOfPhrase = prevPhrase and prevPhrase:match("(%S+)$")
          local clauseStart = (wi == 1) or (not plainGap(W[wi - 1], i))
          if (prevK and VERB_CTX[prevK]) or (lastOfPhrase and VERB_CTX[lastOfPhrase]) or clauseStart
            or (prevPhrase and (prevPhrase:find(" can$") or prevPhrase:find(" want$") or prevPhrase:find("want to$") or prevPhrase:find("^can ") or prevPhrase:find("need to$"))) then
            v, tier = T.P.hverb[k], "hand"
          end
        end
        if T.fromEN and (k == "selling" or k == "buying") and wi > 1 and plainGap(W[wi - 1], i) and not SOFT_START[items[W[wi - 1]].k] then
          v, tier = "", nil                                   -- "is anyone selling" -> the verb, not "vendo"
          v = nil
          o.noHand = true
        end
        if not v and T.fromEN and T.P.hnoun and T.P.hnoun[k] then
          local prevK = wi > 1 and items[W[wi - 1]].k or nil
          if prevK and NOUN_CTX[prevK] and plainGap(W[wi - 1], i) then v, tier = T.P.hnoun[k], "hand"; o.noun = true end
        end
        if not v and not o.noHand then v, tier = lookup(T, k) end
        if o.noHand then v, tier = k, "keep" end
        if not v and T.fromEN and EN_PASTMAP()[k] then v, tier = lookup(T, EN_PASTMAP()[k]) end
        if T.fromEN then                                  -- comparatives: bigger -> más grande / maior / plus grand / größer
          local base = COMP_EN[k]
          if not base and not v and #k > 4 and k:find("er$") then
            local b = k:sub(1, -3)
            for _, c in ipairs({ b, b:sub(1, -2), b .. "e", (b:gsub("i$", "y")) }) do
              if en.adj[c] then base = c break end
            end
          end
          if base then
            if not v then v, tier = lookup(T, base) end
            if v then o.comp = base; o.compHand = COMP_EN[k] ~= nil end
          end
        end
        if not v and not T.fromEN and GUESS[from] then         -- an unlisted verb form: matamos -> we kill
          for _, g in ipairs(GUESS[from]) do
            local suf, ending, pat = g[1], g[2], g[3]
            if #k > #suf + 1 and k:sub(-#suf) == suf then
              local inf = k:sub(1, -#suf - 1) .. ending
              local gl = lookup(T, inf)
              if gl and not gl:find(" ") then
                v = pat:gsub("%%s", gl):gsub("%%p", enPastOf(gl)):gsub("%%P", enPPOf(gl)):gsub("%%g", enIng(gl))
                tier = "dict"
                break
              end
            end
          end
        end
        if not v and not T.fromEN and from == "id" then
          for _, sx in ipairs({ { "nya", "the " }, { "ku", "my " }, { "mu", "your " } }) do
            if #k > #sx[1] + 2 and k:sub(-#sx[1]) == sx[1] then
              local bv, bt = lookup(T, k:sub(1, -#sx[1] - 1))
              local PRONS = { I = 1, you = 1, he = 1, she = 1, we = 1, they = 1, me = 1 }
              if bv and not PRONS[bv] then v, tier = sx[2] .. bv, bt; break end
            end
          end
        end
        if not v and not T.fromEN then
          local pre, rest = k:match("^(%a+)'(.+)$")         -- French l'instance, j'ai, d'or
          if pre and ELIDE[pre] then
            local rv, rt = lookup(T, rest)
            local OBJ_EL = { m = "me", t = "you", l = "it" }
            if not T.P._vformset and T.P.vforms then T.P._vformset = {}; for _, f in ipairs(T.P.vforms) do T.P._vformset[f] = true end end
            if rv and OBJ_EL[pre] and T.P._vformset and T.P._vformset[rest] and from == "fr" then
              v, tier = rv .. " " .. OBJ_EL[pre], rt                                     -- m'appelle -> calls me
            elseif rv then v, tier = ((ELIDE[pre] ~= "" and (ELIDE[pre] .. " ") or "") .. rv), rt end
          end
        end
        if T.fromEN and DO_AUX[k] then
          local nx = W[wi + 1] and items[W[wi + 1]]
          if nx and SUBJ[nx.k] and plainGap(i, W[wi + 1]) then
            v, tier, o.drop = "", "hand", true
            if k == "did" then nx.pastQ = true end
            nx.question = true
          end
        end
        if not v and T.fromEN and EN_CONTRACT[k] then
          local parts = {}
          for w in EN_CONTRACT[k]:gmatch("%S+") do parts[#parts + 1] = (lookup(T, w)) or w end
          v, tier = concat(parts, " "), "hand"
        end
        if v == "" and not o.drop then o.drop = true end
        if o.drop then
          o.s, o.known = "", true
          stats.total = stats.total - 1
        elseif v then
          o.s, o.known = v, true
          stats.known = stats.known + 1
          if v ~= k then stats.changed = true end
          if tier == "dict" then stats.approx = true end
        else
          o.s = it.s
        end
        o.det = T.dets and T.dets[k] or false
        o.adj = (T.adj and T.adj[k]) or (o.comp ~= nil) or false
        o.pre = T.pre and T.pre[k] or false
        o.noun = o.noun or (T.nouns and T.nouns[k]) or false
      end
      out[#out + 1] = o
      lastItem = i
      wi = wi + 1
    end
  end
  flushSeps(#items)
  local ws = {}
  for idx, o in ipairs(out) do if o.word and not o.drop then ws[#ws + 1] = idx end end
  local function plainOut(a, b)        -- only spaces between out[a] and out[b]
    for j = a + 1, b - 1 do
      local o = out[j]
      if not o.word and (o.s or ""):find("[^ ]") then return false end
    end
    return true
  end
  -- noun + noun: "the mage trainer quest" -> "la misión de entrenador de mago" / "die Magierlehrer-Quest"
  if T.fromEN then
    local function nounish(o)
      if not o or not o.known or o.phrase or o.det or o.keep or o.drop or (o.s or "") == "" then return false end
      local k = o.src or ""
      if o.comp or (o.adj and not o.noun) then return false end
      if en.dets[k] or SUBJ[k] or API.EN_PAST[k] or NOT_NOUN[k] or k:find("^%d") then return false end
      return en.nouns[k] or o.noun or (en.nounb[k] and not en.adj[k]) or (k:find("ing$") and T.H[k] and not T.P.hverb[k]) or false
    end
    local n = 1
    while n < #ws do
      local e = n
      while ws[e + 1] and nounish(out[ws[e]]) and nounish(out[ws[e + 1]]) and plainOut(ws[e], ws[e + 1]) and not out[ws[e]].s:find(" ")
        and not out[ws[e + 1]].s:find(" ") do e = e + 1 end
      local prev = out[ws[n - 1] or 0]
      local prevOk = (n == 1) or not prev or prev.det or prev.adj or not plainOut(ws[n - 1], ws[n]) or en.dets[prev.src or ""] or (prev.src == "for" or prev.src == "the" or prev.src == "in" or prev.src == "to" or prev.src == "with" or prev.src == "of")
      if e > n and prevOk then
        local parts, srcs = {}, {}
        for m = n, e do parts[#parts + 1] = out[ws[m]].s; srcs[#srcs + 1] = out[ws[m]].src end
        local head = out[ws[e]]
        local first = out[ws[n]]
        if to == "de" then
          local function nounGen(w)
            local l = API.Lower(w)
            if T.P.femset[l] then return "f" end
            return "m"
          end
          local word = ""
          for m = 1, #parts do
            local p = API.Lower(parts[m])
            if m < #parts then
              if p:find("kunst$") or p:find("kunde$") or p:find("verarbeitung$") or p:find("hilfe$") then word = nil break end
              if p:find("[^e]e[lr]n$") then p = p:sub(1, -2)                                   -- Angeln -> Angel-
              elseif T.P.verbxset[p] and p:find("en$") then p = p:sub(1, -3)                   -- Kochen -> Koch-
              elseif p:find("ung$") or p:find("heit$") or p:find("keit$") or p:find("schaft$") or p:find("ion$") or p:find("tät$")
                or p:find("tum$") or p:find("ling$") or p:find("sicht$") then p = p .. "s"
              elseif p:find("e$") and nounGen(p) == "f" then p = p .. "n" end
            end
            word = word .. p
          end
          if word then
            first.s = word:sub(1, 1):upper() .. word:sub(2)
            first.s = first.s:gsub("^(%l)", string.upper)
            if first.s:sub(1, 1) == API.Lower(first.s:sub(1, 1)) then first.s = capFirst(first.s) end
            first.gword, first.nsrc, first.src = API.Lower(parts[#parts]), head.src, head.src
            first.noun = true; first.compound = true
            for m = n + 1, e do out[ws[m]].s = ""; out[ws[m]].drop = true end
          else                                            -- "Lehrer für Kochkunst"
            first.s = parts[#parts] .. " für " .. concat(parts, " ", 1, #parts - 1)
            first.gword, first.nsrc, first.src = API.Lower(parts[#parts]), head.src, head.src
            for m = n + 1, e do out[ws[m]].s = ""; out[ws[m]].drop = true end
          end
        elseif T.swapE then
          local rev = {}
          for m = #parts, 1, -1 do rev[#rev + 1] = parts[m] end
          first.s = concat(rev, (to == "it" and " di ") or (to == "id" and " ") or " de ")
          first.src, first.nsrc = head.src, head.src
          first.gword = API.Lower(parts[#parts])
          first.swapped = true
          for m = n + 1, e do out[ws[m]].s = ""; out[ws[m]].drop = true; out[ws[m]].swapped = true end
        end
        n = e + 1
      else
        n = n + 1
      end
    end
    local ws2 = {}
    for _, idx in ipairs(ws) do if not out[idx].drop then ws2[#ws2 + 1] = idx end end
    ws = ws2
  end
  -- articles going out follow the noun: "the sword" -> "la espada", "the players" -> "los jugadores"
  if T.fromEN then
    local P = T.P
    for n = 1, #ws - 1 do
      local d = out[ws[n]]
      local spec = (not d.phrase) and d.src and P.dout[d.src]
      if spec then
        local nn = out[ws[n + 1]]
        if nn and nn.adj and out[ws[n + 2]] and out[ws[n + 2]].known then nn = out[ws[n + 2]] end
        if nn and nn.known and not nn.det then
          local w = nn.gword or API.Lower((nn.s or ""):match("^(%S+)") or "")
          local sing = w:gsub("es$", ""); local sing2 = w:gsub("s$", "")
          local fem = P.femset[w] or P.femset[sing] or P.femset[sing2]
          local g = fem and 2 or ((P.neutset[w] or P.neutset[sing2]) and 3 or 1)
          local src = nn.src or ""
          if #src > 3 and sub(src, -1) == "s" and sub(src, -2) ~= "ss" and not en.notpl[src] then g = g + 3 end
          local pick = spec[g]
          if not pick or pick == "-" then pick = spec[g > 3 and 4 or 1] end
          if pick and pick ~= "-" then d.s = pick end
        end
      end
    end
  end
  -- word order: "la espada rota" -> "the broken sword", "the broken sword" -> "la espada rota"
  for n = 1, #ws - 1 do
    local a, b, c = out[ws[n - 1]], out[ws[n]], out[ws[n + 1]]
    if a and not plainOut(ws[n - 1], ws[n]) then a = nil end
    if not b.phrase and not c.phrase and b.known and c.known and not b.keep and not c.keep and plainOut(ws[n], ws[n + 1]) then
      if T.swapX and c.adj and not b.adj and not b.det and ((a and a.det) or b.noun) then
        b.s, c.s = c.s, b.s; b.swapped = true; c.swapped = true
      elseif T.swapE and a and a.det and not a.phrase and b.adj and not b.pre and not c.adj and not c.det and not b.swapped then
        b.s, c.s = c.s, b.s; b.swapped = true; c.swapped = true
        b.role, b.nsrc, c.role, c.asrc = "noun", c.src, "adj", b.src
      end
    end
  end
  if T.fromEN and T.P.postdet and #T.P.postdet > 0 then   -- Indonesian: "my new sword" -> "pedang baru saya"
    if not T.P._postdetset then T.P._postdetset = set(T.P.postdet) end
    local n = 1
    while n < #ws do
      local d = out[ws[n]]
      if d.src and T.P._postdetset[d.src] and not d.phrase and (d.s or "") ~= "" then
        local e = n
        while e < #ws and e - n < 3 do
          local nx = out[ws[e + 1]]
          if not (nx and nx.known and not nx.phrase and not nx.det and not nx.keep and plainOut(ws[e], ws[e + 1]) and (nx.noun or nx.adj or nx.swapped or en.nounb[nx.src or ""])) then break end
          e = e + 1
        end
        if e > n then
          local ds = d.s
          for m = n, e - 1 do out[ws[m]].s = out[ws[m + 1]].s end
          out[ws[e]].s = ds
          n = e + 1
        else n = n + 1 end
      else n = n + 1 end
    end
  end
  if not T.fromEN and from == "id" then
    local POST = { ini = "this", itu = "that", aku = "my", saya = "my", gw = "my", kamu = "your", lu = "your", dia = "his", kita = "our", kami = "our", mereka = "their" }
    for n = 1, #ws - 1 do
      local b, c = out[ws[n]], out[ws[n + 1]]
      local pw = c.src and POST[c.src]
      if pw and b.known and not b.phrase and not b.keep and plainOut(ws[n], ws[n + 1]) and (b.noun or (T.nouns and T.nouns[b.src or ""]) or en.nouns[API.Lower(b.s or "")] or en.nounb[API.Lower(b.s or "")])
        and not (en.adj[API.Lower(b.s or "")]) then
        local nx = out[ws[n + 2]]
        local verbAfter = nx and nx.known and ({ is = 1, are = 1 })[nx.s or ""]
        if not verbAfter then b.s, c.s = pw, b.s end
      end
    end
  end
  if T.fromEN then API.ConjugateOut(out, ws, plainOut, T.P, to)
  else API.PolishIn(out, ws, plainOut); if API.RulesIn then API.RulesIn(out, ws, plainOut, from, T.P) end end
  -- capitals: first word keeps its capital, English "I" is always a capital
  for _, idx in ipairs(ws) do
    local o = out[idx]
    if o.cap and not o.keep then o.s = capFirst(o.s) end
    if to == "en" then o.s = o.s:gsub("^i$", "I"):gsub("^i ", "I "):gsub(" i$", " I"):gsub(" i ", " I "):gsub("^i'", "I'") end
  end
  local parts = {}
  for _, o in ipairs(out) do parts[#parts + 1] = o.s end
  local res = concat(parts):gsub("  +", " "):gsub("^ ", ""):gsub(" ([,%.!%?])", "%1"):gsub(" +$", ""):gsub(",,", ",")
  res = API.PostProcess(res, from, to, T)
  return res, stats
end

-- a el -> al, de o -> do, de le -> du, la épée -> l'épée ...
local CONTRACT = {
  es = { { "a el", "al" }, { "de el", "del" } },
  pt = { { "de o", "do" }, { "de a", "da" }, { "de os", "dos" }, { "de as", "das" }, { "em o", "no" }, { "em a", "na" },
         { "em os", "nos" }, { "em as", "nas" }, { "por o", "pelo" }, { "por a", "pela" }, { "a o", "ao" } },
  fr = { { "de le", "du" }, { "de les", "des" }, { "à le", "au" }, { "à les", "aux" } },
  de = { { "in dem", "im" }, { "an dem", "am" }, { "zu dem", "zum" }, { "zu der", "zur" }, { "von dem", "vom" }, { "bei dem", "beim" }, { "in das", "ins" } },
  it = { { "di il", "del" }, { "di lo", "dello" }, { "di la", "della" }, { "di i", "dei" }, { "di gli", "degli" }, { "di le", "delle" },
         { "a il", "al" }, { "a lo", "allo" }, { "a la", "alla" }, { "a i", "ai" }, { "a gli", "agli" }, { "a le", "alle" },
         { "in il", "nel" }, { "in lo", "nello" }, { "in la", "nella" }, { "in i", "nei" }, { "in gli", "negli" }, { "in le", "nelle" },
         { "su il", "sul" }, { "su la", "sulla" }, { "su i", "sui" }, { "su le", "sulle" }, { "da il", "dal" }, { "da la", "dalla" }, { "da i", "dai" }, { "da le", "dalle" },
         { "di l'", "dell'" }, { "a l'", "all'" }, { "in l'", "nell'" }, { "su l'", "sull'" }, { "da l'", "dall'" },
         { "dove è", "dov'è" }, { "e era", "ed era" }, { "e è", "ed è" }, { "come è", "com'è" }, { "cosa è", "cos'è" } },
}
-- il -> lo / i -> gli before s+consonant, z, gn, ps; lo / la -> l', una -> un' before a vowel
local function itArticles(p)
  p = p:gsub("([%s%p])([Ii]l) ([sS][^aeiou\195%s][^%s]*)", function(a, w, nx) return a .. (w == "Il" and "Lo" or "lo") .. " " .. nx end)
  p = p:gsub("([%s%p])([Ii]l) ([zZ][^%s]*)", function(a, w, nx) return a .. (w == "Il" and "Lo" or "lo") .. " " .. nx end)
  p = p:gsub("([%s%p])([Ii]l) ([aeiouAEIOU][^%s]*)", function(a, w, nx) return a .. (w == "Il" and "L'" or "l'") .. nx end)
  p = p:gsub("([%s%p])([Ii]) ([sS][^aeiou\195%s][^%s]*)", function(a, w, nx) return a .. (w == "I" and "Gli" or "gli") .. " " .. nx end)
  p = p:gsub("([%s%p])([Ii]) ([zZaeiouAEIOU][^%s]*)", function(a, w, nx) return a .. (w == "I" and "Gli" or "gli") .. " " .. nx end)
  p = p:gsub("([%s%p])([Uu]n) ([sS][^aeiou\195%s][^%s]*)", "%1%2o %3"):gsub("([%s%p])([Uu]n) ([zZ][^%s]*)", "%1%2o %3")
  p = p:gsub("([%s%p])([Ll][oa]) ([aeiouAEIOU][^%s]*)", function(a, w, nx) return a .. w:sub(1, 1) .. "'" .. nx end)
  p = p:gsub("([%s%p])([Uu]n)a ([aeiouAEIOU][^%s]*)", "%1%2'%3")
  return p
end
local ELIDABLE = { le = true, la = true, de = true, je = true, ne = true, me = true, te = true, se = true, que = true, ce = true }
function API.Contract(text, lang)
  local padded = " " .. text .. " "
  if lang == "fr" then padded = padded:gsub("([%s%p][ldjmtsnc]') +", "%1") end
  local function frElide(p)
    local H_MUET = { heure = 1, heures = 1, homme = 1, hommes = 1, histoire = 1, herbe = 1, herbes = 1, hiver = 1, huile = 1, habitude = 1, ["hôtel"] = 1 }
    return (p:gsub("([%s%p])(%a+) ([aeiouhAEIOUH\195][^%s]*)", function(pre, w, nx)
      if not ELIDABLE[w:lower()] then return nil end
      if nx:find("^[hH]") and not H_MUET[nx:lower()] and not nx:find("[\128-\255]") then return nil end   -- le healer, le heal
      return pre .. w:sub(1, -2) .. "'" .. nx
    end))
  end
  if lang == "fr" then padded = frElide(padded) end
  if lang == "it" then padded = itArticles(padded) end
  for _, c in ipairs(CONTRACT[lang] or {}) do
    padded = padded:gsub("([%s%p])" .. c[1]:gsub("%-", "%%-") .. "([%s%p])", "%1" .. c[2] .. "%2")
    local cap = c[1]:sub(1, 1):upper() .. c[1]:sub(2)
    padded = padded:gsub("([%s%p])" .. cap .. "([%s%p])", "%1" .. c[2]:sub(1, 1):upper() .. c[2]:sub(2) .. "%2")
  end
  if lang == "fr" then
    local H_MUET = { heure = 1, heures = 1, homme = 1, hommes = 1, histoire = 1, herbe = 1, herbes = 1, hiver = 1, huile = 1, habitude = 1, horde = nil }
    padded = padded:gsub("([%s%p])(%a+) ([aeiouhAEIOUH\195][^%s]*)", function(pre, w, nx)
      if not ELIDABLE[w:lower()] then return nil end
      if nx:find("^[hH]") and not H_MUET[nx:lower()] and not nx:find("[\128-\255]") then return nil end   -- le healer, le heal
      return pre .. w:sub(1, -2) .. "'" .. nx
    end)
  end
  return (padded:sub(2, -2))
end


---------------------------------------------------------------------------
-- Grammar going out: verbs follow the subject ("I need" -> "necesito", "we need" -> "necesitamos"),
-- "not" sits where each language wants it (je n'ai pas, ich brauche nicht)
---------------------------------------------------------------------------
local PERSON = { i = 1, you = 2, u = 2, ya = 2, he = 3, she = 3, it = 3, we = 4, they = 6, someone = 3, anyone = 3, who = 3,
  everyone = 3, somebody = 3, anybody = 3, nobody = 3, everybody = 3 }
local NEG = { ["not"] = true, ["don't"] = true, ["doesn't"] = true, ["didn't"] = true, ["won't"] = true }
local REG = {
  es = { ar = { "o", "as", "a", "amos", "áis", "an" }, er = { "o", "es", "e", "emos", "éis", "en" }, ir = { "o", "es", "e", "imos", "ís", "en" } },
  pt = { ar = { "o", "a", "a", "amos", "am", "am" }, er = { "o", "e", "e", "emos", "em", "em" }, ir = { "o", "e", "e", "imos", "em", "em" } },
  fr = { er = { "e", "es", "e", "ons", "ez", "ent" }, ir = { "is", "is", "it", "issons", "issez", "issent" }, re = { "s", "s", "", "ons", "ez", "ent" } },
  it = { are = { "o", "i", "a", "iamo", "ate", "ano" }, ere = { "o", "i", "e", "iamo", "ete", "ono" }, ire = { "o", "i", "e", "iamo", "ite", "ono" } },
}
-- infinitive (first word of a translation) -> the form for person 1..6, or nil
function API.Conjugate(lang, inf, person, P)
  P = P or API.packs[lang]
  if not P then return nil end
  local first, rest = inf:match("^(%S+)(.*)$")
  if not first then return nil end
  local forms = P.conj and P.conj[first]
  local f
  if forms then f = forms[person]
  elseif P.verbxset and (P.verbxset[inf] or P.verbxset[first]) then
    if lang == "de" then
      local stem, e
      if first:find("en$") then
        stem = first:sub(1, -3)
        e = stem:find("[dt]$") and { "e", "est", "et", "en", "et", "en" } or { "e", "st", "t", "en", "t", "en" }
      elseif first:find("[lr]n$") then
        stem = first:sub(1, -2); e = { "e", "st", "t", "n", "t", "n" }
      end
      if stem then f = stem .. e[person] end
    else
      local tbl = REG[lang]
      local stem, ending = first:sub(1, -3), first:sub(-2)
      if lang == "it" then
        stem, ending = first:sub(1, -4), first:sub(-3)
        local e = tbl[ending]
        if e then
          local x = e[person]
          if stem:find("[cg]$") and x:find("^[ie]") then stem = stem .. "h" end          -- giocare -> giochi, pagare -> paghiamo
          if stem:find("i$") and x:find("^i") then x = x:sub(2) end                     -- mangiare -> mangi, mangiamo
          f = stem .. x
        end
        if f then return f .. rest end
        return nil
      end
      if lang == "es" and ending == "ír" then ending = "ir" end
      local e = tbl and tbl[ending]
      if e then f = stem .. e[person] end
    end
  end
  if not f then return nil end
  return f .. rest
end

-- pt "preciso de", fr "besoin de" before a noun (also after a phrase like "I need")
local function needDe(out, ws, P, lang)
  if lang ~= "pt" and lang ~= "fr" then return end
  for n = 1, #ws - 1 do
    local v, nx = out[ws[n]], out[ws[n + 1]]
    local last = API.Lower((v.s or ""):match("(%S+)$") or "")
    local nxs = API.Lower(nx.s or "")
    local wants = (lang == "pt" and (last == "preciso" or last == "precisa" or last == "precisamos" or last == "precisam" or last == "precisar"))
      or (lang == "fr" and last == "besoin")
    if wants and nx.known and nxs ~= "" and not nxs:find("^de") and not nxs:find("^d'") and not P.verbxset[nxs:match("^(%S+)") or ""] then
      v.s = v.s .. " de"
    end
  end
end
local EN_PAST_T
local function EN_PAST() EN_PAST_T = EN_PAST_T or API.EN_PAST or {}; return EN_PAST_T end
local WH = { where = true, what = true, who = true, how = true, when = true, which = true, why = true }
local COPULA = { is = true, are = true }
local function nextWord(out, ws, n) return ws[n + 1] and out[ws[n + 1]] end
function API.ConjugateOut(out, ws, plainOut, P, lang)
  for n = 1, #ws - 1 do
    local t, v = out[ws[n]], out[ws[n + 1]]
    if t.src == "to" and not t.phrase and v.known and not v.phrase and plainOut(ws[n], ws[n + 1]) then
      local first = (v.s or ""):match("^(%S+)") or ""
      if (P.conj and P.conj[first]) or (P.verbxset and P.verbxset[first]) then t.s = ""; t.drop = true end
    end
  end
  -- "where the trainer is?" -> "where is the trainer?"
  for n = 1, #ws do
    local c = out[ws[n]]
    if COPULA[c.src or ""] and not c.phrase and n >= 3 then
      local nextIdx = ws[n] + 1
      local after = out[nextIdx]
      local atEnd = (not after) or (not after.word and (after.s or ""):find("[%?%.!,]"))
      if atEnd then
        for m = n - 2, math.max(1, n - 6), -1 do
          local w = out[ws[m]]
          if not plainOut(ws[m], ws[m + 1]) then break end
          if WH[w.src or ""] and not w.phrase then
            if lang == "de" and m > 1 and plainOut(ws[m - 1], ws[m]) then break end   -- "weiß jemand, wo der Lehrer ist"
            local pair = (P.he2x[w.src .. " " .. c.src]) or (w.s .. " " .. c.s)
            w.s = pair; c.s = ""; c.drop = true
            break
          end
        end
      end
    end
  end
  local ADV_MID = { just = "", already = "", also = "", really = "", still = "", never = "", always = "", finally = "", only = "",
    usually = "", often = "", actually = "", even = "", ["finally"] = "" }
  local STATE_WAS = { afk = 1, here = 1, there = 1, ["in"] = 1, at = 1, on = 1, with = 1, away = 1, busy = 1, tired = 1, ready = 1, dead = 1,
    online = 1, offline = 1, home = 1, back = 1, lost = 1, broken = 1, full = 1, sick = 1, late = 1, outside = 1, inside = 1, near = 1, far = 1, ok = 1, fine = 1 }
  local BE_NOW = { is = 1, are = 1, am = 1 }
  local function ingBase(w)
    if not w or not w:find("ing$") or #w < 5 then return nil end
    local b = w:sub(1, -4)
    local cands = { b, b .. "e" }
    if #b > 2 and b:sub(-1) == b:sub(-2, -2) then cands[#cands + 1] = b:sub(1, -2) end
    if b:find("y$") then cands[#cands + 1] = b:sub(1, -2) .. "ie" end
    for _, c in ipairs(cands) do
      local x = (P.hverb and P.hverb[c]) or P.he2x[c] or P.e2x[c]
      if x then x = x:match("^([^/]+)") or x end
      if x and not x:find(" ") and ((P.conj and P.conj[x]) or (P.verbxset and P.verbxset[x])) then return c, x end
    end
  end
  local function gerund(inf)
    if P.ger and P.ger[inf] then return P.ger[inf] end
    if lang == "es" then
      if inf:find("ar$") then return inf:sub(1, -3) .. "ando" end
      local st = inf:sub(1, -3)
      if st:find("[aeiou]$") then return st .. "yendo" end
      return st .. "iendo"
    elseif lang == "pt" then
      if inf:find("ar$") then return inf:sub(1, -3) .. "ando" elseif inf:find("er$") then return inf:sub(1, -3) .. "endo" end
      return inf:sub(1, -3) .. "indo"
    end
  end
  for n = 1, #ws - 1 do
    local s = out[ws[n]]
    local person = (not s.phrase) and PERSON[s.src or ""]
    local nxt0 = out[ws[n + 1]]
    if not person and (s.src == "that" or s.src == "this") and not s.phrase and nxt0 and ({ was = 1, is = 1 })[nxt0.src or ""] then person = 3 end
    if person and plainOut(ws[n], ws[n + 1]) then
      if lang == "pt" and person == 2 then person = 3 end       -- você takes the 3rd person
      local j, ng = n + 1, nil
      if NEG[out[ws[j]].src or ""] and ws[j + 1] and plainOut(ws[j], ws[j + 1]) then ng = out[ws[j]]; j = j + 1 end
      local advs = {}
      while ws[j + 1] and ADV_MID[out[ws[j]].src or ""] and plainOut(ws[j], ws[j + 1]) do advs[#advs + 1] = out[ws[j]]; j = j + 1 end
      local v = out[ws[j]]
      local isPast = s.pastQ or (ng and ng.src == "didn't")
      local itSubj = (s.src == "it" or s.src == "that" or s.src == "this")
      -- "I have killed" / "we had died": the helper goes, the verb takes the past
      local HAVE = { have = true, has = true, had = true, ["i've"] = true, ["we've"] = true, ["you've"] = true }
      if v and HAVE[v.src or ""] and ws[j + 1] and EN_PAST()[out[ws[j + 1]].src or ""] and plainOut(ws[j], ws[j + 1]) then
        v.s = ""; v.drop = true; j = j + 1; v = out[ws[j]]; isPast = true
      end
      -- "my wife is calling me": be + -ing
      local ing = v and BE_NOW[v.src or ""] and ws[j + 1] and out[ws[j + 1]]
      local ingSrc, ingInf
      if ing and plainOut(ws[j], ws[j + 1]) then ingSrc, ingInf = ingBase(ing.src) end
      if ingInf then
        -- handled by ProgressiveOut (it also knows "I'm going to the bank" and noun subjects)
      elseif false then
        local f
        if lang == "es" or lang == "pt" then
          local g = gerund(ingInf)
          f = g and ((API.Conjugate(lang, "estar", person, P) or "está") .. " " .. g)
        else
          f = API.Conjugate(lang, ingInf, person, P)
        end
        if f then
          v.s = ""; v.drop = true
          ing.s, ing.finite, ing.person, ing.prog = f, true, person, true
          if lang == "es" and (person == 1 or person == 2 or person == 4) then s.s = ""; s.drop = true end
          if (lang == "es" or lang == "pt") and itSubj then s.s = ""; s.drop = true end
        end
      elseif v and v.known and not v.phrase and not v.keep and v.s ~= "" then
        local f
        local src = v.src or ""
        if (src == "was" or src == "were") and P.was then
          local k2 = j + 1
          while out[ws[k2] or 0] and ADV_MID[out[ws[k2]].src or ""] do k2 = k2 + 1 end
          local after = ws[k2] and out[ws[k2]]
          local afterSrc = after and (after.src or (after.psrc and after.psrc:match("^(%S+)"))) or ""
          local estar = STATE_WAS[afterSrc] or afterSrc:find("ing$")
          if (lang == "es" or lang == "pt") and not estar and P.ser and P.ser[person] then
            f = (itSubj and P.serit ~= "" and person == 3) and P.serit or P.ser[person]
          else
            f = P.was[person]
          end
        else
          local base = EN_PAST()[src]
          local inf = v.s
          if base then
            isPast = true
            inf = (P.hverb and P.hverb[base]) or P.he2x[base] or P.e2x[base] or v.s
            inf = inf:match("^([^/]+)") or inf
          end
          local just = false
          for _, a in ipairs(advs) do if a.src == "just" then just = true end end
          if just and isPast and lang ~= "de" then              -- "I just got" -> acabo de conseguir / acabei de pegar / je viens d'obtenir
            local aux = (lang == "es" and API.Conjugate("es", "acabar", person, P)) or (lang == "pt" and API.ConjugatePast("pt", "acabar", person, P, {}))
              or (lang == "fr" and API.Conjugate("fr", "venir", person, P))
            if aux then
              f = aux .. " de " .. inf
              for _, a in ipairs(advs) do if a.src == "just" then a.s = "" end end
            end
          end
          if not f then
            if isPast then f = API.ConjugatePast(lang, inf, person, P, v) else f = API.Conjugate(lang, inf, person, P) end
          end
          if just and lang == "de" then for _, a in ipairs(advs) do if a.src == "just" then a.s = "gerade" end end end
        end
        if f then
          v.finite, v.person, v.isPast = true, person, isPast
          if ng and (lang == "fr" or lang == "de") then
            local first, rest = f:match("^(%S+)(.*)$")
            if lang == "fr" then ng.s = "ne"; f = first .. " pas" .. rest
            else ng.s = ""; f = first .. " nicht" .. rest end
          end
          v.s = f
          if lang == "es" and (person == 1 or person == 2 or person == 4) then s.s = ""; s.drop = true end
          if (lang == "es" or lang == "pt") and itSubj then s.s = ""; s.drop = true end
          if itSubj then s.pron = true end
          if lang == "fr" and itSubj and (src == "was" or src == "is") then s.s = "ce" end
          if lang == "de" and (s.src == "that" or s.src == "this") then s.s = "das" end
          if lang == "de" and s.src == "it" then s.s = "es" end
          -- German / French: adverbs come after the finite verb ("ich habe gerade", "j'ai déjà")
          if (lang == "de" or lang == "fr") and #advs > 0 then
            local vf, vr = v.s:match("^(%S+)(.*)$")
            local mid = {}
            for _, a in ipairs(advs) do if a.s ~= "" then mid[#mid + 1] = a.s; a.s = "" end end
            if #mid > 0 then v.s = vf .. " " .. concat(mid, " ") .. vr end
          end
          if lang == "de" and s.question and s.s ~= "" then                -- "du hast ... gefunden?" -> "hast du ... gefunden?"
            local vf, vr = v.s:match("^(%S+)(.*)$")
            v.s, s.s = s.s .. vr, vf
            s.finite, v.finite = true, false
            s.deMove, v.deMove = v.deMove, nil
          end
        end
      end
    end
  end
end

function API.ProgressiveOut(out, ws, plainOut, P, lang)
  local BE = { is = 3, are = 6, am = 1, ["i'm"] = 1, ["you're"] = 2, ["we're"] = 4, ["they're"] = 6, ["he's"] = 3, ["she's"] = 3, ["it's"] = 3, im = 1 }
  local PRON = { fr = { "je", "tu", "il", "nous", "vous", "ils" }, de = { "ich", "du", "er", "wir", "ihr", "sie" },
                 pt = { "eu", "você", "ele", "nós", "vocês", "eles" } }
  local MOVE_V = { go = true, come = true }
  for j = 1, #ws - 1 do
    local v, ing = out[ws[j]], out[ws[j + 1]]
    local person = BE[v.src or ""] or ({ ["we are"] = 4, ["you are"] = 2, ["they are"] = 6, ["i am"] = 1, ["he is"] = 3, ["she is"] = 3, ["it is"] = 3 })[v.psrc or ""]
    if person and not v.drop and v.s ~= "" and not v.finite and not ing.finite and (ing.src or ""):find("ing$") and plainOut(ws[j], ws[j + 1]) then
      local prev = out[ws[j - 1] or 0]
      local PH_BE = { ["we are"] = 4, ["you are"] = 2, ["they are"] = 6, ["i am"] = 1, ["he is"] = 3, ["she is"] = 3, ["it is"] = 3, ["we're"] = 4 }
      local merged = (v.src or ""):find("'") or v.src == "im" or (v.psrc and PH_BE[v.psrc])
      if prev and PERSON[prev.src or ""] and not merged then person = PERSON[prev.src] end
      local subjPrev = prev and PERSON[prev.src or ""] and not merged and plainOut(ws[j - 1], ws[j]) and prev
      local w = ing.src
      local b = w:sub(1, -4)
      local inf, enb
      for _, c in ipairs({ b, b .. "e", (#b > 2 and b:sub(-1) == b:sub(-2, -2)) and b:sub(1, -2) or b }) do
        local x = (P.hverb and P.hverb[c]) or P.he2x[c] or P.e2x[c]
        if x then x = x:match("^([^/]+)") or x end
        if x and not x:find(" ") and ((P.conj and P.conj[x]) or (P.verbxset and P.verbxset[x])) then inf = x; enb = c break end
      end
      if inf then
        local f
        if MOVE_V[enb] then                                   -- "I'm going to the bank" -> voy / vou / je vais / ich gehe
          f = API.Conjugate(lang, inf, person, P)
        elseif lang == "es" or lang == "pt" then
          local g = P.ger and P.ger[inf]
          if not g then
            if inf:find("ar$") then g = inf:sub(1, -3) .. "ando"
            elseif lang == "pt" then g = inf:sub(1, -3) .. (inf:find("er$") and "endo" or "indo")
            else local st = inf:sub(1, -3); g = st .. (st:find("[aeiou]$") and "yendo" or "iendo") end
          end
          f = (API.Conjugate(lang, "estar", person, P) or "está") .. " " .. g
        else
          f = API.Conjugate(lang, inf, person, P)
        end
        if f then
          if merged and PRON[lang] then f = PRON[lang][person] .. " " .. f end
          if subjPrev and lang == "es" and (person == 1 or person == 2 or person == 4) then subjPrev.s = ""; subjPrev.drop = true end
          if subjPrev and (lang == "es" or lang == "pt") and subjPrev.src == "it" then subjPrev.s = "" end
          v.s = ""; v.drop = true
          ing.s, ing.finite, ing.person, ing.prog = f, true, person, not MOVE_V[enb]
          if merged and v.cap then ing.cap = true end
        end
      end
    end
  end
end

function API.ProgQuestionOut(out, ws, plainOut, P, lang)
  local BEQ = { is = true, are = true }
  for j = 1, #ws - 2 do
    local v, sj, ing = out[ws[j]], out[ws[j + 1]], out[ws[j + 2]]
    if BEQ[v.src or ""] and not v.finite and PERSON[sj.src or ""] and (ing.src or ""):find("ing$") and plainOut(ws[j], ws[j + 1]) then
      local b = ing.src:sub(1, -4)
      local inf
      for _, c in ipairs({ b, b .. "e", (#b > 2 and b:sub(-1) == b:sub(-2, -2)) and b:sub(1, -2) or b }) do
        local x = (P.hverb and P.hverb[c]) or P.he2x[c] or P.e2x[c]
        if x then x = x:match("^([^/]+)") or x end
        if x and not x:find(" ") and ((P.conj and P.conj[x]) or (P.verbxset and P.verbxset[x])) then inf = x break end
      end
      local person = PERSON[sj.src]
      if lang == "pt" and person == 2 then person = 3 end
      local f = inf and API.Conjugate(lang, inf, person, P)
      if f then
        if lang == "de" then v.s = f; ing.s = ""; v.finite = true
        else v.s = ""; ing.s = f; ing.finite = true
          if lang == "es" and (person == 2 or person == 1 or person == 4) then sj.s = "" end
        end
        v.cap = v.cap or false
        if v.cap and lang ~= "de" then sj.cap = true end
      end
    end
  end
end

-- "the tank pulls", "my guild needs", "the players want": a noun as the subject
function API.NounSubjOut(out, ws, plainOut, P, lang)
  local en = english()
  for j = 2, #ws do
    local v, sN = out[ws[j]], out[ws[j - 1]]
    local src = v.src or ""
    if not v.finite and not v.phrase and v.known and v.s ~= "" and not v.drop and plainOut(ws[j - 1], ws[j]) and not sN.phrase then
      local nsrc = sN.nsrc or sN.src or ""
      local isNoun = (sN.noun or en.nouns[nsrc] or (en.nounb[nsrc] and not en.adj[nsrc])) and not sN.det and not PERSON[nsrc]
      local before = out[ws[j - 2] or 0]
      local framed = before and (before.det or en.dets[before.src or ""] or before.compound) or sN.compound
      if isNoun and framed then
        local base, person
        if src:find("[^s]s$") and #src > 3 then
          for _, c in ipairs({ src:sub(1, -2), src:sub(1, -3), (src:gsub("ies$", "y")) }) do
            local x = (P.hverb and P.hverb[c]) or P.he2x[c] or P.e2x[c]
            if x then x = x:match("^([^/]+)") or x end
            local x1 = x and x:match("^(%S+)")
            if x1 and ((P.conj and P.conj[x1]) or (P.verbxset and P.verbxset[x1])) then base = x; person = 3 break end
          end
        elseif nsrc:find("[^s]s$") then
          local x = (P.hverb and P.hverb[src]) or nil
          if x and ((P.conj and P.conj[x]) or (P.verbxset and P.verbxset[x])) then base = x; person = 6 end
        end
        if base then
          local b1, brest = base:match("^(%S+)(.*)$")
          local f = API.Conjugate(lang, b1, person, P)
          if f then f = f .. brest end
          if f then v.s, v.finite, v.person = f, true, person end
        end
      end
    end
  end
end

---------------------------------------------------------------------------
-- (needDe runs after ConjugateOut)
local _conj = API.ConjugateOut
function API.ConjugateOut(out, ws, plainOut, P, lang)
  _conj(out, ws, plainOut, P, lang); API.ProgQuestionOut(out, ws, plainOut, P, lang); API.ProgressiveOut(out, ws, plainOut, P, lang); API.NounSubjOut(out, ws, plainOut, P, lang); needDe(out, ws, P, lang)
  if API.RulesOut then API.RulesOut(out, ws, plainOut, P, lang) end
end

---------------------------------------------------------------------------
-- English coming in: "I I need" -> "I need", "quest of the wolf" -> "wolf quest"
---------------------------------------------------------------------------
local OF = { de = true, del = true, ["do"] = true, da = true, dos = true, das = true, du = true, des = true, von = true, vom = true }
function API.PolishIn(out, ws, plainOut)
  local en = english()
  for n = 1, #ws - 1 do
    local a, b = out[ws[n]], out[ws[n + 1]]
    local al = API.Lower(a.s or "")
    if (al == "i" or al == "you" or al == "we") and API.Lower(b.s or ""):sub(1, #al + 1) == al .. " " then a.s = ""; a.drop = true end
  end
  for n = 1, #ws - 2 do
    local b, c = out[ws[n]], out[ws[n + 1]]
    if OF[c.src or ""] and b.known and not b.phrase and plainOut(ws[n], ws[n + 1]) then
      local k = n + 2
      local d = out[ws[k]]
      if d and d.det and ws[k + 1] and plainOut(ws[k], ws[k + 1]) then k = k + 1 end
      local e = out[ws[k]]
      local bl, el = API.Lower(b.s or ""), API.Lower(e and e.s or "")
      if e and e.known and not e.phrase and plainOut(ws[n + 1], ws[k]) and en.nounb[bl] and en.nounb[el] and not bl:find(" ") and not el:find(" ") then
        b.s = e.s .. " " .. b.s
        c.s = ""; e.s = ""
        if k == n + 3 then out[ws[n + 2]].s = "" end
      end
    end
  end
end

-- German nouns get their capital letter
function API.CapNouns(text, P)
  if not next(P.capnset) then return text end
  return (text:gsub("[%a\128-\255]+", function(w)
    if P.capnset[w] then return capFirst(w) end
  end))
end

-- "quieres venir?" -> "¿quieres venir?"
function API.SpanishMarks(text)
  if text:find("¿", 1, true) then return text end
  return (text:gsub("([^%.!%?]+)%?", function(body)
    local head, q = body:match("^(.*,%s*)(.-)$")          -- "soy nuevo, ¿alguien me ayuda?"
    if not head then head, q = body:match("^(%s*)(.*)$") end
    if q == "" then return body .. "?" end
    return head .. "¿" .. q .. "?"
  end))
end

-- text, from, to -> translated text, stats { total, known, approx, changed } (nil if a pack is missing)
-- for the grammar engine (Syntax.lua): the classic tables, one key at a time
function API.HandLookup(from, to, key)
  local T = tablesFor(from, to)
  if not T then return nil end
  local v = T.H[key]
  if v then return v, "hand" end
end
function API.DictLookup(from, to, key)
  local T = tablesFor(from, to)
  if not T then return nil end
  return lookup(T, key)
end
API.ExpandEnglish = function(items) return expandEnglish(items) end
API.TranslateClassicOne = function(text, from, to) return translateOne(text, from, to) end

function API:Translate(text, from, to)
  if not text or from == to then return text, { total = 0, known = 0, changed = false } end
  if from ~= "en" and to ~= "en" then                  -- two other languages: through English
    local mid, s1 = translateOne(text, from, "en")
    if not mid then return nil end
    local res, s2 = translateOne(mid, "en", to)
    if not res then return nil end
    s2.approx = s1.approx or s2.approx
    s2.known = math.min(s1.known, s2.known)
    return res, s2
  end
  return translateOne(text, from, to)
end

---------------------------------------------------------------------------
-- Suggestions and spelling
---------------------------------------------------------------------------
local function wordList(code)
  if code == "en" then local e = english(); return e.words, e.wstrip, e.wset, nil end
  local P = API.packs[code]
  if not (P and P.ready) then return nil end
  return P.words, P.wstrip, P.wset, P.strip
end

-- up to n words that start with prefix (accents optional), most common first
function API:Suggest(code, prefix, n)
  n = n or 3
  local words, wstrip = wordList(code)
  if not words or not prefix or #prefix < 1 then return {} end
  local lowp = API.Lower(prefix)
  local pk = API.Strip(lowp)
  local L, res = #pk, {}
  for i = 1, #words do
    local s = wstrip[i]
    if sub(s, 1, L) == pk and words[i] ~= lowp then
      res[#res + 1] = words[i]
      if #res >= n then break end
    end
  end
  return res
end

local function editDistance(a, b, cap)
  local la, lb = #a, #b
  if math.abs(la - lb) > cap then return cap + 1 end
  local prev, cur, prev2 = {}, {}, nil
  for j = 0, lb do prev[j] = j end
  for i = 1, la do
    cur[0] = i
    local best = i
    local ca = byte(a, i)
    for j = 1, lb do
      local cost = (ca == byte(b, j)) and 0 or 1
      local v = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
      if i > 1 and j > 1 and ca == byte(b, j - 1) and byte(a, i - 1) == byte(b, j) then
        v = math.min(v, (prev2 and prev2[j - 2] or v) + 1)       -- swapped letters ("teh") count once
      end
      cur[j] = v
      if v < best then best = v end
    end
    if best > cap then return cap + 1 end
    local old2 = prev2 or {}
    prev2 = {}
    for j = 0, lb do prev2[j] = prev[j] end
    prev, cur = cur, old2
  end
  return prev[lb]
end

-- a better spelling for word (accents put back, small typos), or nil if the word is fine / unknown
function API:Fix(code, word)
  local words, wstrip, wset, strip = wordList(code)
  if not words or not word or #word < 3 then return nil end
  local k = API.Lower(word)
  if english().pass[k] then return nil end
  if strip and strip[k] and strip[k] ~= k then return strip[k] end      -- "nao" -> "não", "voce" -> "você"
  if wset[k] then return nil end
  local sk = API.Strip(k)
  local cap = #k >= 7 and 2 or 1
  local first = sub(sk, 1, 1)
  -- prefer a word the typed letters fit into ("trainr" -> "trainer"), then same length, then shorter
  local cands = {}
  for i = 1, math.min(#words, 12000) do
    local s = wstrip[i]
    if sub(s, 1, 1) == first and math.abs(#s - #sk) <= cap and editDistance(sk, s, cap) <= cap then
      cands[#cands + 1] = i
      if #cands >= 8 then break end
    end
  end
  local function fits(small, big)
    local j = 1
    for c = 1, #big do if j <= #small and byte(big, c) == byte(small, j) then j = j + 1 end end
    return j > #small
  end
  for _, i in ipairs(cands) do if #wstrip[i] > #sk and fits(sk, wstrip[i]) then return words[i] end end
  for _, i in ipairs(cands) do if #wstrip[i] >= #sk then return words[i] end end
  return cands[1] and words[cands[1]]
end
