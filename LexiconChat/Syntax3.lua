-- Lexicon - grammar engine for languages without verb endings: Indonesian (id) and Mandarin Chinese (zh).
-- English is analysed by Syntax.lua (words, chunks, clauses, verb groups); this file only puts the pieces in the
-- target order: aspect words instead of tenses (sudah / akan / lagi, 了 / 会 / 在), possessives after the noun
-- (Indonesian), measure words and 的 (Chinese), question particles (吗), place and time before the verb (Chinese).
local _, own = ...
local API = LexiconChatAPI
if not API then return end
local SY = API.Syntax
if not SY then return end
local concat, insert = table.concat, table.insert
local function low(s) return API.Lower(s or "") end
local function set(list) local t = {}; for _, v in ipairs(list) do t[v] = true end; return t end
local function packOf(lang) return API.packs and API.packs[lang] end

local A = {}
A.id = {
  pron = { { "aku", "kita" }, { "kamu", "kalian" }, { "dia", "mereka", nt = "itu" } },
  posSuf = { { "ku", "kita" }, { "mu", "kalian" }, { "nya", "mereka" } },     -- singular: suffix; plural: word after
  dem = "ini", demfar = "itu",
  neg = "tidak", negNoun = "bukan", never = "tidak pernah", negImp = "jangan", negPast = "tidak",
  perf = "sudah", fut = "akan", prog = "lagi", just = "baru saja", cond = "akan",
  modal = { can = "bisa", could = "bisa", must = "harus", should = "sebaiknya", might = "mungkin", may = "boleh", ["have to"] = "harus" },
  prep = { ["in"] = "di", on = "di", at = "di", to = "ke", ["for"] = "untuk", with = "sama", from = "dari", by = "oleh", of = "dari", about = "tentang",
           into = "ke dalam", after = "setelah", before = "sebelum", without = "tanpa", near = "dekat", like = "seperti", during = "selama",
           ["until"] = "sampai", than = "daripada", inside = "di dalam", outside = "di luar", behind = "di belakang", between = "di antara", under = "di bawah", over = "di atas" },
  wh = { where = "di mana", what = "apa", who = "siapa", when = "kapan", why = "kenapa", how = "gimana", which = "yang mana" },
  cnj = { ["and"] = "dan", ["or"] = "atau", but = "tapi", so = "jadi", because = "karena", ["if"] = "kalau", when = "kalau", ["while"] = "sambil",
          although = "walaupun", since = "sejak", before = "sebelum", after = "setelah", ["until"] = "sampai", ["then"] = "lalu", that = "bahwa",
          cuz = "karena", cause = "karena", bc = "karena" },
  indef = { someone = "seseorang", somebody = "seseorang", anyone = "ada yang", anybody = "ada yang", everyone = "semua", everybody = "semua",
            nobody = "tidak ada yang", ["no one"] = "tidak ada yang", noone = "tidak ada yang", something = "sesuatu", anything = "apa-apa",
            nothing = "tidak ada", everything = "semuanya", who = "siapa", what = "apa" },
  qnt = { some = "beberapa", any = "", no = "tidak ada", every = "setiap", all = "semua", another = "satu lagi", many = "banyak", few = "sedikit",
          more = "lebih banyak", much = "banyak", other = "lain", both = "kedua" },
  adv = { very = "sangat", really = "benar-benar", so = "sangat", too = "terlalu", quite = "cukup", pretty = "cukup", super = "super", more = "lebih", most = "paling", less = "kurang" },
  vadv = { just = "baru", really = "benar-benar", still = "masih", already = "sudah", also = "juga", always = "selalu", never = "tidak pernah", only = "cuma", even = "bahkan", usually = "biasanya" },
  here = "di sini", there = "di sana", please = "tolong",
  num = { one = "satu", two = "dua", three = "tiga", four = "empat", five = "lima", six = "enam", seven = "tujuh", eight = "delapan", nine = "sembilan", ten = "sepuluh",
          eleven = "sebelas", twelve = "dua belas", fifteen = "lima belas", twenty = "dua puluh", thirty = "tiga puluh", hundred = "seratus" },
}
A.zh = {
  pron = { { "我", "我们" }, { "你", "你们" }, { "他", "他们", f = "她", fpl = "她们", nt = "它" } },
  pos = { { "我的", "我们的" }, { "你的", "你们的" }, { "他的", "他们的", f = "她的", nt = "它的" } },
  dem = "这个", demfar = "那个", demPl = "这些", demfarPl = "那些",
  neg = "不", negNoun = "不是", never = "从来没", negImp = "别", negPast = "没",
  perf = "了", fut = "会", prog = "在", just = "刚", cond = "会",
  modal = { can = "能", could = "能", must = "得", should = "应该", might = "可能", may = "可以", ["have to"] = "得" },
  negModal = { can = "不能", could = "不能", must = "不用", should = "不应该", might = "可能不", may = "不可以" },
  prep = { ["in"] = "在", on = "在", at = "在", to = "到", ["for"] = "给", with = "跟", from = "从", by = "被", of = "的", about = "关于",
           into = "进", after = "之后", before = "之前", without = "没有", near = "附近", like = "像", during = "期间", ["until"] = "到",
           than = "比", inside = "里面", outside = "外面", behind = "后面", between = "之间", under = "下面", over = "上面" },
  wh = { where = "哪里", what = "什么", who = "谁", when = "什么时候", why = "为什么", how = "怎么", which = "哪个" },
  cnj = { ["and"] = "和", ["or"] = "或者", but = "但是", so = "所以", because = "因为", ["if"] = "如果", when = "", ["while"] = "",
          although = "虽然", since = "自从", before = "", after = "", ["until"] = "直到", ["then"] = "然后", that = "", cuz = "因为", cause = "因为", bc = "因为" },
  cnjAfter = { when = "的时候", ["while"] = "的时候", before = "之前", after = "之后" },
  indef = { someone = "有人", somebody = "有人", anyone = "有人", anybody = "有人", everyone = "大家", everybody = "大家", nobody = "没有人",
            ["no one"] = "没有人", noone = "没有人", something = "东西", anything = "什么", nothing = "什么都没有", everything = "一切", who = "谁", what = "什么" },
  qnt = { some = "一些", any = "", no = "没有", every = "每个", all = "所有的", another = "另一个", many = "很多", few = "几个", more = "更多的", much = "很多",
          other = "其他的", both = "两个" },
  adv = { very = "很", really = "真的很", so = "那么", too = "太", quite = "挺", pretty = "挺", super = "超级", more = "更", most = "最", less = "没那么" },
  vadv = { just = "刚", really = "真的", still = "还", already = "已经", also = "也", always = "总是", never = "从来不", only = "只", even = "甚至", usually = "通常" },
  here = "这里", there = "那里", please = "请",
  num = { one = "一", two = "两", three = "三", four = "四", five = "五", six = "六", seven = "七", eight = "八", nine = "九", ten = "十",
          eleven = "十一", twelve = "十二", fifteen = "十五", twenty = "二十", thirty = "三十", hundred = "一百" },
  noMeasure = set({ "分钟", "小时", "天", "次", "秒", "周", "年", "月", "金", "金币", "银币", "级" }),
  time = set({ "tonight", "now", "later", "today", "tomorrow", "yesterday", "soon", "tonite", "tmrw", "tmr", "earlier", "again" }),
  family = set({ "wife", "husband", "mother", "father", "mom", "dad", "brother", "sister", "son", "daughter", "friend", "girlfriend", "boyfriend", "guild" }),
}
-- predicate words that read as a state change: "is broken" -> 坏了, "is dead" -> 死了
local ZH_STATE = set({ "broken", "dead", "done", "ready", "full", "finished", "gone", "lost", "back", "over", "afk", "online" })
local ID_STATE = {}
local PH3 = {
  ["look for"] = { id = "cari", zh = "找" }, ["wait for"] = { id = "tunggu", zh = "等" }, ["ask for"] = { id = "minta", zh = "要" },
  ["pay for"] = { id = "bayar", zh = "付" }, ["listen to"] = { id = "dengar", zh = "听" }, ["look at"] = { id = "lihat", zh = "看" },
  ["come back"] = { id = "kembali", zh = "回来" }, ["go back"] = { id = "kembali", zh = "回去" }, ["get back"] = { id = "kembali", zh = "回来" },
  ["pick up"] = { id = "ambil", zh = "捡" }, ["give up"] = { id = "menyerah", zh = "放弃" }, ["show up"] = { id = "datang", zh = "出现" },
  ["hurry up"] = { id = "cepat", zh = "快点" }, ["find out"] = { id = "cari tahu", zh = "弄清楚" }, ["log out"] = { id = "logout", zh = "下线" },
  ["log in"] = { id = "login", zh = "上线" }, ["sign up"] = { id = "daftar", zh = "报名" }, ["group up"] = { id = "bikin party", zh = "组队" },
  ["team up"] = { id = "bikin party", zh = "组队" }, ["talk to"] = { id = "ngobrol sama", zh = "跟" }, ["speak to"] = { id = "bicara sama", zh = "跟" },
  ["get in"] = { id = "masuk", zh = "进" }, ["come in"] = { id = "masuk", zh = "进来" }, ["get out"] = { id = "keluar", zh = "出去" }, ["wake up"] = { id = "bangun", zh = "醒" },
}
local CHAT_I = set({ "need", "want", "have", "got", "think", "hope", "know", "like", "love", "guess", "mean", "am", "see", "agree", "found", "lost", "killed", "died", "lf", "wts", "wtb" })

local function lookup(lang, k)
  if not k then return nil end
  local v = API.HandLookup("en", lang, k)
  if not v then v = select(1, API.DictLookup("en", lang, k)) end
  if v then v = v:match("^([^/]+)") end
  return v
end
local function word(lang, lemma, pos, k)
  local v = SY.lexOut and SY.lexOut(lang, lemma, pos, k)
  if not v and k and k ~= lemma then v = lookup(lang, k) end
  if not v then v = lookup(lang, lemma) end
  return v
end
local function cjkLen(s) local n = 0; for _ in (s or ""):gmatch("[\228-\233][\128-\191][\128-\191]") do n = n + 1 end; return n end

---------------------------------------------------------------------------
-- noun phrases
---------------------------------------------------------------------------
local function numWord(lang, np)
  if not np.num then return nil end
  local k = np.numk or np.num
  return A[lang].num[k] or (tostring(k):find("^%d") and tostring(k)) or lookup(lang, k) or np.num
end

local function buildNP(lang, np, role)
  local C = A[lang]
  if not np then return "" end
  if np.pron then
    local row = C.pron[np.pron.p or 3]
    local pl = np.pron.n == "pl"
    local w = row[pl and 2 or 1]
    if (np.pron.p or 3) == 3 then
      if np.pron.g == "f" then w = pl and (row.fpl or row[2]) or (row.f or row[1])
      elseif np.pron.g == "nt" and not pl then w = row.nt or row[1] end
      if np.pron.dem then w = (lang == "zh") and "这" or "itu" end
    end
    return w
  end
  if np.indef then
    if lang == "id" and role == "subj" and (np.indef == "someone" or np.indef == "somebody") and np._q then return "ada yang" end
    return C.indef[np.indef] or lookup(lang, np.indef) or np.indef
  end
  -- nouns: the last is the head, earlier ones modify it
  local parts, known = {}, true
  for _, nn in ipairs(np.nouns or {}) do
    if nn.fixed then parts[#parts + 1] = nn.fixed
    elseif nn.name then parts[#parts + 1] = (lang == "zh" and API.HandLookup("en", "zh", low(nn.s or ""))) or nn.s
    else
      local w = word(lang, nn.lemma, "n", nn.k)
      if not w then w = nn.s or nn.k; known = false end
      parts[#parts + 1] = w
    end
  end
  local noun
  if lang == "zh" then noun = concat(parts, "")
  else
    local rev = {}
    for i = #parts, 1, -1 do rev[#rev + 1] = parts[i] end             -- "trainer quest" -> "quest trainer"
    noun = concat(rev, " ")
  end
  -- adjectives
  local adjs = {}
  local pendingAdv
  for _, a in ipairs(np.adjs or {}) do
    if a.adv then pendingAdv = C.adv[a.adv]
    else
      local w = word(lang, a.lemma, "adj", a.k) or a.k
      if a.comp then w = (lang == "zh" and "更" or "lebih ") .. w end
      if a.k == "best" then w = (lang == "zh") and "最好" or "terbaik" end
      if pendingAdv then w = pendingAdv .. ((lang == "zh") and "" or " ") .. w; pendingAdv = nil end
      adjs[#adjs + 1] = w
    end
  end
  local d = np.det
  local dk = d and d.k
  local pl = np.nouns and np.nouns[#np.nouns] and np.nouns[#np.nouns].pl
  local headEn = np.nouns and np.nouns[#np.nouns] and (np.nouns[#np.nouns].lemma or np.nouns[#np.nouns].k) or ""
  local out
  if lang == "zh" then
    local pre = ""
    for _, w in ipairs(adjs) do pre = pre .. w .. (((cjkLen(w) > 1 and not w:find("^第") and not w:find("^最后$")) or w:find("[%a]")) and "的" or "") end
    out = pre .. (noun or "")
    local n = numWord(lang, np)
    if n then
      local measure = (#parts == 0 or C.noMeasure[parts[#parts] or ""] or C.noMeasure[noun or ""]) and "" or "个"
      out = n .. measure .. out
    end
    if dk == "dem" then out = (d.far and (pl and C.demfarPl or C.demfar) or (pl and C.demPl or C.dem)) .. out
    elseif dk == "pos" then
      local row = C.pos[d.p or 3]
      local w = row[(d.pn == "pl") and 2 or 1]
      if d.g == "f" and row.f then w = row.f end
      if C.family[headEn] and #adjs == 0 then w = w:gsub("的$", "") end
      out = w .. out
    elseif dk == "ind" and role == "obj" and not n then out = "一个" .. out
    elseif dk and C.qnt[dk] then out = C.qnt[dk] .. out
    end
  else
    out = noun or ""
    if #adjs > 0 then out = out .. " " .. concat(adjs, " ") end
    local n = numWord(lang, np)
    if n then out = n .. " " .. out end
    if dk == "dem" then out = out .. " " .. (d.far and C.demfar or C.dem)
    elseif dk == "pos" then
      local row = C.posSuf[d.p or 3]
      if d.pn == "pl" then out = out .. " " .. row[2] else out = out .. row[1] end
    elseif dk and C.qnt[dk] and C.qnt[dk] ~= "" then
      if dk == "other" or dk == "another" then out = out .. " " .. C.qnt[dk] else out = C.qnt[dk] .. " " .. out end
    end
  end
  if pendingAdv then out = pendingAdv .. ((lang == "zh") and "" or " ") .. out end
  return out, known
end

---------------------------------------------------------------------------
-- one clause
---------------------------------------------------------------------------
local function isPersonNP(np)
  return np and (np.pron or np.indef or (np.nouns and np.nouns[1] and (np.nouns[1].name or ({ player = 1, friend = 1, healer = 1, tank = 1, guy = 1, guys = 1, wife = 1, husband = 1 })[np.nouns[1].lemma or ""])))
end

local function render(lang, clause)
  local C = A[lang]
  local U = {}
  for _, u in ipairs(clause.units) do if not (u.kind == "punct" and u.s:find("^%s+$")) then U[#U + 1] = u end end
  local endP
  if U[#U] and U[#U].kind == "punct" then endP = U[#U].s; U[#U] = nil end
  local question = (endP and endP:find("%?")) or (clause.endP and clause.endP:find("%?"))
  local out = {}
  local function emit(x) if x and x ~= "" then out[#out + 1] = x end end
  local vpIdx
  for i, u in ipairs(U) do if u.kind == "vp" then vpIdx = i break end end
  local function plain(u)
    if u.kind == "np" then return (buildNP(lang, u, "obj")) end
    if u.kind == "ap" then
      local t = {}
      for _, a in ipairs(u.adjs or {}) do
        if a.adv then t[#t + 1] = C.adv[a.adv] else t[#t + 1] = word(lang, a.lemma, "adj", a.k) or a.k end
      end
      return concat(t, lang == "zh" and "" or " ")
    end
    if u.kind == "pp" then
      local np = u.np
      local isTime = np and np.num and np.nouns and np.nouns[1] and ({ minute = 1, hour = 1, second = 1, day = 1, sec = 1, min = 1 })[np.nouns[1].lemma or ""]
      if isTime and u.prep == "in" then return lang == "zh" and (buildNP(lang, np, "pobj") .. "后") or ("dalam " .. buildNP(lang, np, "pobj")) end
      if lang == "zh" then return (C.prep[u.prep] or "") .. buildNP(lang, u.np, "pobj") end
      return (C.prep[u.prep] or u.prep) .. " " .. buildNP(lang, u.np, "pobj")
    end
    if u.kind == "keep" and lang == "zh" then return API.HandLookup("en", "zh", low(u.s or "")) or u.s end
    if u.kind == "frozen" or u.kind == "keep" then return u.s end
    if u.kind == "sub" or u.kind == "coord" then return C.cnj[u.k] or lookup(lang, u.k) end
    if u.kind == "wh" then return C.wh[u.k] end
    if u.kind == "adv" or u.kind == "intj" then
      if u.k == "here" then return C.here elseif u.k == "there" then return C.there end
      if u.k == "please" or u.k == "pls" or u.k == "plz" then return C.please end
      return lookup(lang, u.k) or u.s or u.k
    end
    if u.kind == "punct" then return { punct = u.s } end
    return u.s or u.k
  end
  if not vpIdx then
    for _, u in ipairs(U) do
      local x = plain(u)
      if type(x) == "table" then out[#out + 1] = x else emit(x) end
    end
    if endP then out[#out + 1] = { punct = endP } end
    return out
  end
  -- verb group: "can you help", "do you want", "are you ready", "is anyone selling"
  local f = SY.analyzeVP(U[vpIdx])
  local subj, subjIdx
  for i = vpIdx - 1, 1, -1 do
    local u = U[i]
    if u.kind == "np" then subj = u; subjIdx = i break end
    if u.kind ~= "adv" then break end
  end
  local restStart = vpIdx + 1
  local auxOnly = (#f.verbs == 0 or f.doAux or (f.main and f.main.lemma == "do")) and U[vpIdx + 2] and U[vpIdx + 2].kind == "vp"
  if not subj and U[vpIdx + 1] and U[vpIdx + 1].kind == "np" and (auxOnly or ((f.copula or #f.verbs == 0) and (question or U[1].kind == "wh"))) then
    subj = U[vpIdx + 1]; subjIdx = vpIdx + 1; restStart = vpIdx + 2
    if U[restStart] and U[restStart].kind == "vp" then
      local f2 = SY.analyzeVP(U[restStart])
      f2.modal = f2.modal or f.modal; f2.neg = f2.neg or f.neg; f2.past = f2.past or f.past
      f2.future = f2.future or f.future; f2.cond = f2.cond or f.cond
      if f.copula and f2.main and f2.main.form == "ger" then f2.prog = true end
      f = f2; restStart = restStart + 1
    end
    question = question or true
  end
  -- a second verb group later ("want to run", "need to go"): its verbs follow
  local rest = {}
  local extraVerbs = {}
  for i = restStart, #U do
    local u = U[i]
    if u.kind == "vp" then
      local f3 = SY.analyzeVP(u)
      for _, v in ipairs(f3.verbs or {}) do extraVerbs[#extraVerbs + 1] = v end
    else rest[#rest + 1] = u end
  end
  local lead, whU = {}, nil
  for i = 1, vpIdx - 1 do
    if i ~= subjIdx then
      local u = U[i]
      if u.kind == "wh" then whU = u else lead[#lead + 1] = u end
    end
  end
  if clause.embedded and clause.sub and C.wh[clause.sub] then whU = whU or { kind = "wh", k = clause.sub } end
  -- imperative / chat-style "need a tank"
  local imperative = false
  local m = f.main
  if not subj and not whU then
    if m and (m.form == "base" or m.form == "inf") and not CHAT_I[m.lemma or ""] and not f.modal then imperative = true
    elseif m then subj = { pron = { p = 1, n = "sg", c = "subj" }, kind = "np", implicit = true } end
  end
  -- leading words: conjunctions, interjections, "please"
  local tailCnj
  for _, u in ipairs(lead) do
    if (u.kind == "sub" or u.kind == "coord") and lang == "zh" and C.cnjAfter[u.k] and not question then tailCnj = C.cnjAfter[u.k]
    elseif u.kind == "coord" and lang == "zh" and u.k == "and" then if #out == 0 then out[#out + 1] = { punct = ", " } end
    else
      local x = plain(u)
      if type(x) == "table" then out[#out + 1] = x else emit(x) end
    end
  end
  if clause.sub and not clause.embedded and lang == "zh" and C.cnjAfter[clause.sub] then tailCnj = C.cnjAfter[clause.sub] end
  -- subject
  if subj and question then subj._q = true end
  local subjW = subj and not subj.implicit and buildNP(lang, subj, "subj") or (subj and subj.implicit and buildNP(lang, subj, "subj")) or nil
  if subj and subj.pron and subj.pron.g == "nt" and (subj.pron.p or 3) == 3 and f.copula and lang == "zh" then subjW = nil end   -- "it's expensive" -> 很贵
  local negSubj = subj and subj.indef and (subj.indef == "nobody" or subj.indef == "noone" or subj.indef == "no one" or subj.indef == "nothing")
  -- adverbs inside the verb group ("I really need", "I just got")
  local vadvs = {}
  for _, a in ipairs((U[vpIdx].advs) or f.advs or {}) do
    if a == "just" and (f.past or f.perfect) then f.just = true
    elseif C.vadv[a] then vadvs[#vadvs + 1] = C.vadv[a] end
  end
  -- the verb words
  local verbWords = {}
  local mainEn = m and m.lemma
  local copula = f.copula
  for vi, v in ipairs(f.verbs or {}) do
    if v.lemma == "be" then
      if vi > 1 then copula = copula or true end
    else
      local w = word(lang, v.lemma, "v", v.k)
      if not w and v.lemma == "have" then w = (lang == "zh") and "有" or "punya" end
      verbWords[#verbWords + 1] = w or v.k or v.lemma
    end
  end
  for _, v in ipairs(extraVerbs) do
    if v.lemma ~= "be" then verbWords[#verbWords + 1] = word(lang, v.lemma, "v", v.k) or v.k or v.lemma end
  end
  if #verbWords > 0 and copula and (f.verbs[1] and f.verbs[1].lemma ~= "be") then copula = false end
  if #verbWords > 0 and f.verbs[1] and f.verbs[1].lemma == "be" and f.prog then copula = false end
  -- phrasal verbs: "look for" -> cari / 找, "come back" -> kembali / 回来
  do
    local lastEn = (#extraVerbs > 0 and extraVerbs[#extraVerbs].lemma) or (f.verbs[#f.verbs] and f.verbs[#f.verbs].lemma)
    for ri, u in ipairs(rest) do
      if u.kind ~= "punct" then
        local key = lastEn and ((u.kind == "pp" and (lastEn .. " " .. u.prep)) or ((u.kind == "adv" or u.kind == "ap") and (lastEn .. " " .. (u.k or (u.adjs and u.adjs[1] and u.adjs[1].k) or ""))))
        local ph = key and PH3[key]
        if ph and #verbWords > 0 then
          local w = ph[lang]
          if lang == "zh" and (key == "talk to" or key == "speak to") and u.kind == "pp" then
            verbWords[#verbWords] = "说"; rest[ri] = { kind = "pp", prep = "to", np = u.np }
          else
            verbWords[#verbWords] = w
            if u.kind == "pp" then rest[ri] = u.np else table.remove(rest, ri) end
          end
        end
        break
      end
    end
  end
  -- "run Deadmines": the dungeon verb
  if mainEn == "run" and lang == "zh" then verbWords[1] = "刷" end
  if mainEn == "run" and lang == "id" and rest[1] and rest[1].kind == "np" then verbWords[1] = "main" end
  -- objects, places, times
  local objs, preVerb, postObj = {}, {}, {}
  local predicate
  for ri, u in ipairs(rest) do
    if u.kind == "punct" then postObj[#postObj + 1] = { punct = u.s }
    elseif copula and not predicate and (u.kind == "ap" or u.kind == "np" or (u.kind == "pp" and (u.prep == "in" or u.prep == "at" or u.prep == "on")) or (u.kind == "adv" and (u.k == "here" or u.k == "there" or u.k == "back" or u.k == "home"))) then
      predicate = u
    elseif u.kind == "np" then objs[#objs + 1] = u
    elseif u.kind == "coord" and #objs > 0 then objs[#objs + 1] = { conj = (u.k == "and") and (lang == "zh" and "和" or "dan") or (C.cnj[u.k] or u.k) }
    elseif u.kind == "pp" then
      local np = u.np
      local isTime = np and np.num and np.nouns and np.nouns[1] and ({ minute = 1, minutes = 1, hour = 1, hours = 1, second = 1, seconds = 1, day = 1, days = 1, sec = 1, min = 1, mins = 1 })[np.nouns[1].lemma or np.nouns[1].k or ""]
      if lang == "zh" then
        if u.prep == "in" and isTime then preVerb[#preVerb + 1] = buildNP(lang, np, "pobj") .. "后"
        elseif u.prep == "with" and isPersonNP(np) then preVerb[#preVerb + 1] = "跟" .. buildNP(lang, np, "pobj")
        elseif (u.prep == "in" or u.prep == "at" or u.prep == "on") and not (mainEn == "go" or mainEn == "come") then preVerb[#preVerb + 1] = "在" .. buildNP(lang, np, "pobj")
        elseif u.prep == "for" and isPersonNP(np) then preVerb[#preVerb + 1] = "给" .. buildNP(lang, np, "pobj")
        elseif u.prep == "for" then postObj[#postObj + 1] = "为了" .. buildNP(lang, np, "pobj")
        elseif u.prep == "from" then preVerb[#preVerb + 1] = "从" .. buildNP(lang, np, "pobj")
        elseif u.prep == "with" and mainEn == "help" then postObj[#postObj + 1] = "做" .. buildNP(lang, np, "pobj")
        elseif u.prep == "with" then preVerb[#preVerb + 1] = "在" .. buildNP(lang, np, "pobj") .. "上"
        elseif u.prep == "to" then
          if mainEn == "go" or mainEn == "come" then objs[#objs + 1] = np
          elseif isPersonNP(np) then preVerb[#preVerb + 1] = "跟" .. buildNP(lang, np, "pobj")
          else postObj[#postObj + 1] = "到" .. buildNP(lang, np, "pobj") end
        else postObj[#postObj + 1] = plain(u) end
      else
        if u.prep == "in" and isTime then postObj[#postObj + 1] = "dalam " .. buildNP(lang, np, "pobj")
        else postObj[#postObj + 1] = plain(u) end
      end
    elseif u.kind == "adv" and lang == "zh" and C.time[u.k or ""] then preVerb[#preVerb + 1] = plain(u)
    elseif u.kind == "adv" and (u.k == "here" or u.k == "there") and lang == "zh" then preVerb[#preVerb + 1] = "在" .. plain(u)
    elseif u.kind == "frozen" and lang == "zh" and ({ ["later tonight"] = 1, ["right now"] = 1, ["in a minute"] = 1, tonight = 1 })[u.src or ""] then preVerb[#preVerb + 1] = u.s
    elseif u.kind == "frozen" and lang == "zh" and (u.src or ""):find("^with ") then preVerb[#preVerb + 1] = u.s
    else
      local x = plain(u)
      postObj[#postObj + 1] = x
    end
  end
  -- predicate of "be"
  local predW
  if copula and predicate then
    local u = predicate
    if lang == "zh" then
      if u.kind == "ap" then
        local a = u.adjs and u.adjs[#u.adjs]
        local x = plain(u)
        if a and ZH_STATE[a.k or a.lemma or ""] then
          if a.k == "back" then predW = { verb = "回来" }
          else predW = { adj = x .. ((x:find("了$")) and "" or "了"), state = true } end
        else
          local hasAdv = u.adjs[1] and u.adjs[1].adv
          predW = { adj = (hasAdv and "" or "很") .. x }
        end
      elseif u.kind == "np" then predW = { noun = "是" .. buildNP(lang, u, "pred") }
      elseif u.kind == "pp" then predW = { place = "在" .. buildNP(lang, u.np, "pobj") }
      elseif u.kind == "adv" then
        if u.k == "back" then predW = { verb = "回来" } else predW = { place = "在" .. (plain(u) or "") } end
      end
    else
      if u.kind == "ap" then
        local a = u.adjs and u.adjs[#u.adjs]
        if a and a.k == "back" then predW = { verb = "kembali" } else predW = { adj = plain(u) } end
      elseif u.kind == "np" then predW = { noun = buildNP(lang, u, "pred") }
      elseif u.kind == "pp" then predW = { place = plain(u) }
      elseif u.kind == "adv" then
        if u.k == "back" then predW = { verb = "kembali" } elseif u.k == "home" then predW = { place = "di rumah" } else predW = { place = plain(u) } end
      end
    end
  end
  if copula and predicate and not predW then copula = false end
  if copula and not predicate and whU and whU.k == "where" then predW = { place = "" }; predicate = true end
  -- aspect and modal words in front of the verb
  local before, after = {}, {}
  local modal = f.modal
  local neg = f.neg
  if imperative then
    if neg then before[#before + 1] = C.negImp end
  else
    if modal then
      if neg and lang == "zh" and C.negModal[modal] then before[#before + 1] = C.negModal[modal]; neg = false
      else
        if neg then before[#before + 1] = C.neg; neg = false end
        before[#before + 1] = C.modal[modal] or lookup(lang, modal)
      end
    end
    if f.future or f.cond then
      if neg then before[#before + 1] = (lang == "zh") and "不" or C.neg; neg = false end
      if not (predW and predW.verb == "回来" and lang == "zh" and false) then before[#before + 1] = C.fut end
    end
    if f.just then before[#before + 1] = C.just end
    local hasZai = false
    for _, x in ipairs(preVerb) do if x:find("^在") then hasZai = true end end
    if f.prog and not (f.past and lang == "zh") and not (lang == "zh" and hasZai) then
      if neg then before[#before + 1] = (lang == "zh") and "没" or C.neg; neg = false end
      before[#before + 1] = C.prog
    end
    if (f.past or f.perfect) and not copula and not modal then
      if neg then before[#before + 1] = C.negPast; neg = false
      elseif lang == "zh" and not f.just and not negSubj then after[#after + 1] = "了"
      elseif lang == "id" and not f.just and not negSubj then before[#before + 1] = C.perf end
    end
    if neg then
      if copula and predW and predW.noun then before[#before + 1] = C.negNoun
      else before[#before + 1] = (f.never and C.never) or C.neg end
      neg = false
    end
  end
  for _, a in ipairs(vadvs) do insert(before, 1, a) end
  -- assemble: [lead] subject [time / place / with] [aspect] verb [了] objects [rest]
  local core = {}
  local function cadd(x) if x and x ~= "" then core[#core + 1] = x end end
  local wh = whU and whU.k
  local whWord = wh and C.wh[wh]
  local whAtEnd = false
  if wh and lang == "zh" then
    if wh == "what" and #objs == 0 and not copula then whAtEnd = true
    elseif wh == "where" then whAtEnd = copula or false
    end
  elseif wh and lang == "id" then
    if (wh == "where" and copula) or (wh == "what" and #objs == 0) then whAtEnd = true end
  end
  if wh and not whAtEnd and lang == "id" then cadd(whWord) end
  if subjW then cadd(subjW) end
  local splitAfter = lang == "zh" and #verbWords >= 2 and ({ want = 1, need = 1, like = 1, love = 1, try = 1, hope = 1, plan = 1 })[mainEn or ""] and not copula
  if lang == "zh" and not splitAfter then for _, x in ipairs(preVerb) do cadd(x) end end
  if wh and not whAtEnd and lang == "zh" then
    if wh == "where" then cadd("在哪里") else cadd(whWord) end
  end
  for _, x in ipairs(before) do cadd(x) end
  if copula and predW then
    if predW.verb then cadd(predW.verb)
    elseif predW.adj then cadd(predW.adj)
    elseif predW.noun then
      if lang == "zh" or (f.past or f.future) then cadd(predW.noun) else cadd(predW.noun) end
    elseif predW.place then
      if wh == "where" and whAtEnd then
        if lang == "zh" then cadd("在") end
        if predW.place ~= "" and lang == "id" then end
      else cadd(predW.place) end
    end
  else
    local vs = concat(verbWords, lang == "zh" and "" or " ")
    if splitAfter then vs = verbWords[1] .. concat(preVerb, "") .. concat(verbWords, "", 2) end
    if mainEn == "be" and #verbWords == 0 then vs = (lang == "zh") and "是" or "" end
    cadd(vs)
    for _, x in ipairs(after) do
      if #objs > 0 or lang == "zh" then core[#core] = (core[#core] or "") .. x end
    end
  end
  for _, o in ipairs(objs) do if o.conj then cadd(o.conj) else cadd(buildNP(lang, o, "obj")) end end
  if lang == "id" then for _, x in ipairs(preVerb) do cadd(x) end end
  if whAtEnd then
    if lang == "zh" then cadd(wh == "where" and "哪里" or whWord) else cadd(whWord) end
  end
  for _, x in ipairs(core) do emit(x) end
  for _, x in ipairs(postObj) do
    if type(x) == "table" then out[#out + 1] = x else emit(x) end
  end
  if tailCnj and tailCnj ~= "" then emit(tailCnj) end
  if question and lang == "zh" and not wh and not subj or (question and lang == "zh" and not wh) then emit("吗") end
  if endP then out[#out + 1] = { punct = endP } end
  return out
end

---------------------------------------------------------------------------
-- entry point (called by SY.FromEnglish for id / zh)
---------------------------------------------------------------------------
function SY.RenderAnalytic(lang, clause)
  if not A[lang] then return nil end
  return render(lang, clause)
end
SY.ANALYTIC = A
