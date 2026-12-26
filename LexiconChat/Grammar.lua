-- Lexicon grammar check: fixes a whole message before it is sent. English: spelling, "dont" -> "don't",
-- "i" -> "I", "should of" -> "should have", "a apple" -> "an apple", doubled words, spacing, capitals,
-- question marks. Other languages: spelling and accents, capitals, Spanish ¿, German noun capitals.
local _, own = ...
local API = LexiconChatAPI
if not API then return end
local sub, find, gsub, lower, upper = string.sub, string.find, string.gsub, string.lower, string.upper

local CONTRACT = {
  dont = "don't", doesnt = "doesn't", didnt = "didn't", cant = "can't", wont = "won't", isnt = "isn't", arent = "aren't",
  wasnt = "wasn't", werent = "weren't", havent = "haven't", hasnt = "hasn't", hadnt = "hadn't", couldnt = "couldn't",
  shouldnt = "shouldn't", wouldnt = "wouldn't", mustnt = "mustn't", im = "I'm", ive = "I've", youre = "you're",
  theyre = "they're", thats = "that's", whats = "what's", wheres = "where's", hows = "how's", whos = "who's",
  youve = "you've", weve = "we've", theyve = "they've", youll = "you'll", theyll = "they'll", itll = "it'll",
  hes = "he's", shes = "she's", aint = "ain't", lets = nil,
  i = "I", ["i'm"] = "I'm", ["i've"] = "I've", ["i'll"] = "I'll", ["i'd"] = "I'd",
}
local SHORT = {   -- chat shorthand written out in full (part of the check, Undo puts them back)
  u = "you", ur = "your", r = "are", ppl = "people", pls = "please", plz = "please", plx = "please", thx = "thanks",
  ty = "thank you", idk = "I don't know", ya = "you", b4 = "before", w8 = "wait", gr8 = "great", nvm = "never mind",
}
local MISSPELL = {
  alot = "a lot", definately = "definitely", definatly = "definitely", recieve = "receive", seperate = "separate",
  untill = "until", wich = "which", becuase = "because", becasue = "because", teh = "the", adn = "and", waht = "what",
  thier = "their", freind = "friend", freinds = "friends", beleive = "believe", goign = "going", tommorow = "tomorrow",
  tommorrow = "tomorrow", tomorow = "tomorrow", realy = "really", wierd = "weird", occured = "occurred", truely = "truly",
  noone = "no one", gaurd = "guard", lvl = nil, alittle = "a little", aswell = "as well", everytime = "every time",
  thankyou = "thank you", wat = "what", whaat = "what", dosnt = "doesn't", doesent = "doesn't", wouldve = "would've",
  couldve = "could've", shouldve = "should've", should = nil, probly = "probably", prolly = "probably", alright = "alright",
}
local PHRASES = {
  { "should of", "should have" }, { "could of", "could have" }, { "would of", "would have" }, { "must of", "must have" },
  { "might of", "might have" }, { "your welcome", "you're welcome" }, { "your right", "you're right" },
  { "your going", "you're going" }, { "your not", "you're not" }, { "your ready", "you're ready" },
  { "its a", "it's a" }, { "its not", "it's not" }, { "its ok", "it's ok" }, { "its fine", "it's fine" },
  { "its time", "it's time" }, { "its been", "it's been" },
  { "better then", "better than" }, { "more then", "more than" }, { "less then", "less than" },
  { "rather then", "rather than" }, { "other then", "other than" }, { "faster then", "faster than" },
  { "higher then", "higher than" }, { "lower then", "lower than" }, { "bigger then", "bigger than" },
  { "alot of", "a lot of" }, { "a lot more then", "a lot more than" },
}
local DOUBLE_OK = { ha = true, haha = true, very = true, so = true, no = true, bye = true, go = true, that = true, had = true }
local QWORDS = { who = true, what = true, where = true, when = true, why = true, how = true, which = true, can = true,
  could = true, would = true, should = true, will = true, ["do"] = true, does = true, did = true, is = true, are = true,
  was = true, were = true, have = true, has = true, anyone = true, ["any1"] = true, wanna = true }
local AN_EXCEPT = { one = true, once = true, user = true, unique = true, unit = true, use = true, used = true, useful = true,
  usual = true, ["eu"] = true, euro = true, university = true, uniform = true }
local A_EXCEPT = { hour = true, hours = true, honest = true, honor = true, honour = true, heir = true }

local function caseLike(src, rep)
  if src:find("^%u%u") and #src > 1 then return upper(rep) end
  if src:find("^%u") then return API.CapFirst(rep) end
  return rep
end

-- text, lang ("en" or a loaded pack) -> fixed text, list of { from, to }
function API:Check(text, lang)
  lang = lang or "en"
  if type(text) ~= "string" or text == "" or text:sub(1, 1) == "/" then return text, {} end
  local changes = {}
  local function note(a, b) if a ~= b then changes[#changes + 1] = { from = a, to = b } end end
  local en = API.English and API.English()
  local items = API.Tokens(text)
  -- 1) words
  local sentenceStart = true
  local prevWord
  for i, it in ipairs(items) do
    if it.sep then
      if it.s:find("[%.!%?]") then sentenceStart = true end
    else
      local k = it.k
      local rep
      if lang == "en" then
        rep = CONTRACT[k] or SHORT[k] or MISSPELL[k]
        if not rep and en and not en.pass[k] and not en.wset[k] and #k >= 3 and not k:find("[%d']")
          and not (it.s:find("^%u") and not sentenceStart) then
          rep = API:Fix("en", k)
        end
      elseif API:HasPack(lang) then
        local P = API.packs[lang]
        if P.strip[k] and P.strip[k] ~= k then
          rep = P.strip[k]                                     -- accents: voce -> você, manana -> mañana
        elseif not P.wset[k] and #k >= 3 and not k:find("[%d']") and not (en and en.pass[k])
          and not (it.s:find("^%u") and not sentenceStart) then
          rep = API:Fix(lang, k)
        end
      end
      if rep and rep ~= k then
        local new = (rep == "I" or rep:find("^I'")) and rep or caseLike(it.s, rep)
        note(it.s, new)
        it.s, it.k = new, API.Lower(new)
      end
      -- doubled words ("the the")
      if prevWord and prevWord.k == it.k and not DOUBLE_OK[it.k] and #it.k > 0 then
        local between = items[i - 1]
        if between and between.sep and between.s:find("^%s+$") then
          note(prevWord.s .. " " .. it.s, prevWord.s)
          between.s = ""; it.s = ""; it.k = ""
        end
      end
      if it.s ~= "" then prevWord = it end
      sentenceStart = false
    end
  end
  local parts = {}
  for _, it in ipairs(items) do parts[#parts + 1] = it.s end
  local out = table.concat(parts)
  if lang == "en" then
    -- 2) phrases
    for _, p in ipairs(PHRASES) do
      local pat = "%f[%a]" .. p[1]:gsub(" ", "%%s+") .. "%f[%A]"
      out = out:gsub(pat, function(m) note(m, p[2]); return caseLike(m, p[2]) end)
      local capPat = "%f[%a]" .. API.CapFirst(p[1]):gsub(" ", "%%s+") .. "%f[%A]"
      out = out:gsub(capPat, function(m) note(m, API.CapFirst(p[2])); return API.CapFirst(p[2]) end)
    end
    -- 3) a / an
    out = out:gsub("%f[%a]([Aa]n?) (%a+)", function(art, w)
      local lw = lower(w)
      local vowel = lw:find("^[aeiou]") and not AN_EXCEPT[lw] and not lw:find("^uni") and not lw:find("^eu")
      if A_EXCEPT[lw] then vowel = true end
      local want = vowel and "an" or "a"
      if lower(art) ~= want then
        local new = art:find("^A") and API.CapFirst(want) or want
        note(art .. " " .. w, new .. " " .. w)
        return new .. " " .. w
      end
    end)
  end
  -- 4) spacing
  local before = out
  out = out:gsub("  +", " "):gsub(" +([,%.!%?;:])", "%1"):gsub(",(%a)", ", %1"):gsub("^%s+", ""):gsub("%s+$", "")
  if lang == "fr" then out = out:gsub("(%S)([%?!])", "%1 %2") end    -- French spacing before ? and !
  if out ~= before and #changes == 0 then note("spacing", "spacing") end
  -- 5) capitals at the start of each sentence (links / colour codes left alone)
  out = out:gsub("^(%l)", function(c) note(c, upper(c)); return upper(c) end)
  out = out:gsub("([%.!%?]%s+)(%l)", function(p, c) return p .. upper(c) end)
  -- 6) a question without a question mark
  local firstWord = lower(out:match("^(%a+)") or "")
  if lang == "en" and QWORDS[firstWord] and not out:find("[%.!%?]%s*$") and not out:find("[%.!%?]") then
    out = out .. "?"; note("no ?", "?")
  end
  if lang == "es" then local o2 = API.SpanishMarks(out); if o2 ~= out then note("?", "¿?") end; out = o2 end
  if lang == "de" and API:HasPack("de") then
    local o2 = API.CapNouns(out, API.packs.de); if o2 ~= out then note("nouns", "Nouns") end; out = o2
  end
  return out, changes
end
