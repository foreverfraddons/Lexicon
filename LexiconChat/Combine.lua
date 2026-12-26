-- Lexicon - the two engines together.
-- Every line goes through the classic engine (phrase tables + rules) and the grammar engine (Syntax.lua / Syntax2.lua).
-- The better result is kept: the one that leaves fewer words untranslated; on a tie the grammar engine wins going out
-- (it builds every sentence from grammar) and the classic one wins coming in (its slang and phrase tables read chat better).
-- A line the classic tables know as a whole phrase always stays classic. Setting: lexicon.engine = "both" | "classic" | "grammar".
local _, own = ...
local API = LexiconChatAPI
if not API then return end

local SY = API.Syntax
local function low(s) return API.Lower(s or "") end

API.ENGINE = API.ENGINE or "both"
function API.SetEngine(mode) API.ENGINE = (mode == "classic" or mode == "grammar") and mode or "both" end

-- words in the result that aren't words of the target language (untranslated leftovers)
local function leftovers(text, to)
  if not text then return 99 end
  local set
  if to == "en" then set = API.English().wset
  else
    local P = API.packs and API.packs[to]
    set = P and P.wset
  end
  if not set then return 0 end
  if to == "zh" then                                   -- Chinese output: only Latin-letter words can be left over
    local n = 0
    local pass = API.English().pass
    for w in text:gmatch("%a[%a']*") do
      local lw = low(w)
      if #lw > 1 and not pass[lw] and not lw:find("^lxk%d") and not set[lw] then n = n + 1 end
    end
    return n
  end
  local n = 0
  local first = true
  for w in text:gmatch("[%a\128-\255']+") do
    local lw = low(w)
    local isName = (not first) and w:find("^%u")
    local MO = API.MorphEngine
    if to == "id" and not set[lw] then lw = (lw:gsub("ku$", ""):gsub("mu$", ""):gsub("nya$", "")) end   -- pedangku, istrimu, questnya
    if not isName and not set[lw] and not set[lw:gsub("'s$", "")] and #lw > 1
      and not (to == "it" and MO and MO.Has and MO.Has(to) and #MO.Analyze(to, lw) > 0) then
      -- English leftovers in an English result, or anything unknown in the target language
      if to ~= "en" or not (API.English().pass[lw]) then n = n + 1 end
    end
    first = false
  end
  return n
end
API.Leftovers = leftovers

local function grammarOne(text, from, to)
  if not SY then return nil end
  -- item / spell / quest links, colours, textures and raid marks stay exactly as they are
  local saved = {}
  local function keep(x) saved[#saved + 1] = x; return " Lxk" .. #saved .. "z " end
  local orig = text
  text = text:gsub("|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", keep):gsub("|H.-|h.-|h", keep):gsub("|T.-|t", keep):gsub("|A.-|a", keep)
    :gsub("{[%a%d]+}", keep):gsub("|c%x%x%x%x%x%x%x%x", keep):gsub("|r", keep)
  local ok, res
  if from == "en" then
    if not SY.FromEnglish then return nil end
    ok, res = pcall(SY.FromEnglish, text, to)
  else
    if not SY.FromForeign then return nil end
    ok, res = pcall(SY.FromForeign, text, from)
  end
  if not ok or not res or res == "" then return nil, (not ok) and res or nil end
  res = API.PostProcess(res, from, to)
  if #saved > 0 then
    local missing = false
    for n = 1, #saved do if not res:lower():find("lxk" .. n .. "z", 1, true) then missing = true end end
    if missing then return nil, "link lost" end
    res = res:gsub("%s*[Ll][Xx][Kk](%d+)[Zz]%s*", function(n) return " " .. saved[tonumber(n)] .. " " end):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+([,%.!%?])", "%1"):gsub("  +", " ")
  end
  text = orig
  if to == "pt" then res = res:gsub("(%a)ámos%f[%A]", "%1amos"):gsub("(%a)êmos%f[%A]", "%1emos") end    -- Brazilian forms
  if to == "fr" then res = res:gsub("([Dd])e des ", "%1e "):gsub("([Dd])e du ", "%1e "):gsub("([Dd])e de la ", "%1e "):gsub("([Dd])e de l'", "%1e l'") end
  -- the first letter follows the original
  local f = text:match("^%s*(%a)")
  if f and f:match("%u") then res = res:sub(1, 1):upper() .. res:sub(2)
  elseif f and to ~= "de" and to ~= "en" then
    local b = res:byte(1)
    if b and b < 128 then res = res:sub(1, 1):lower() .. res:sub(2) end
  end
  if to == "en" then res = res:gsub("^i ", "I "):gsub(" i ", " I ") end
  return res
end
API.TranslateGrammarOne = grammarOne

local function bothOne(text, from, to)
  local c, cs = API.TranslateClassicOne(text, from, to)
  if API.ENGINE == "classic" then if cs then cs.engine = "classic" end return c, cs end
  local g, err = grammarOne(text, from, to)
  if API.ENGINE == "grammar" and g then
    cs = cs or { total = 0, known = 0, changed = true }
    cs.engine, cs.classic, cs.grammar = "grammar", c, g
    return g, cs
  end
  if not g then if cs then cs.engine = "classic"; cs.grammarError = err end return c, cs end
  if not c then return g, { total = 1, known = 1, changed = true, engine = "grammar", grammar = g } end
  cs.classic, cs.grammar = c, g
  -- a whole line the classic phrase table knows stays classic ("ya voy", "gg wp", "lf tank")
  local whole = low(text):gsub("[%p%s]+$", ""):gsub("^%s+", "")
  if API.HandLookup(from, to, whole) then cs.engine = "classic" return c, cs end
  local lc, lg = leftovers(c, to), leftovers(g, to)
  cs.leftClassic, cs.leftGrammar = lc, lg
  local pickGrammar
  if from == "en" then pickGrammar = lg <= lc
  else pickGrammar = lg < lc end
  if pickGrammar then cs.engine = "grammar"; cs.approx = cs.approx and lg > 0 return g, cs end
  cs.engine = "classic"
  return c, cs
end

-- the public entry point (Lexicon.lua / ChatBox.lua call API:Translate)
function API:Translate(text, from, to)
  if not text or from == to then return text, { total = 0, known = 0, changed = false } end
  if from ~= "en" and to ~= "en" then                  -- two other languages: through English
    local mid, s1 = bothOne(text, from, "en")
    if not mid then return nil end
    local res, s2 = bothOne(mid, "en", to)
    if not res then return nil end
    s2.approx = s1.approx or s2.approx
    s2.known = math.min(s1.known or 0, s2.known or 0)
    return res, s2
  end
  return bothOne(text, from, to)
end
