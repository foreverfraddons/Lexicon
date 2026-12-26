-- Lexicon - grammar engine: morphology (analysis + generation) over the paradigm tables in
-- LexiconChat_EN/Morph.lua and LexiconChat_XX/Morph.lua (built from Apertium dictionaries, GNU GPL).
-- analyze("es", "pongo")             -> { { lemma = "poner", pos = "vblex", tags = "vblex.pri.p1.sg", t = {set} }, ... }
-- generate("es", "poner", "vblex", { "pri", "p1", "sg" }) -> "pongo"
local _, own = ...
local API = LexiconChatAPI
if not API then return end

local MO = {}
API.MorphEngine = MO
local sub, find, lower = string.sub, string.find, string.lower

local function low(s) return API.Lower and API.Lower(s) or lower(s) end

local function prepare(code)
  local M = API.Morph and API.Morph[code]
  if not M then return nil end
  if M._ready then return M end
  M._tset, M._tlist = {}, {}
  for i, t in ipairs(M.tags) do
    local set, list = {}, {}
    for x in t:gmatch("[^%.]+") do set[x] = true; list[#list + 1] = x end
    M._tset[i], M._tlist[i] = set, list
  end
  M._stem, M._lem = {}, {}
  for i, s in ipairs(M.ent) do
    local sp, rest = s:match("^(.-)|(.*)$")
    local t = M._stem[sp]
    if not t then M._stem[sp] = i else
      if type(t) == "number" then M._stem[sp] = { t, i } else t[#t + 1] = i end
    end
    local lem = s:match("|([^|]*)$")
    local k = low(lem)
    local u = M._lem[k]
    if not u then M._lem[k] = i else
      if type(u) == "number" then M._lem[k] = { u, i } else u[#u + 1] = i end
    end
  end
  M._full, M._fullLem = {}, {}
  for i, s in ipairs(M.full) do
    local surf, lem = s:match("^(.-)|(.-)|")
    local t = M._full[surf]; if not t then t = {}; M._full[surf] = t end; t[#t + 1] = i
    local k = low(lem)
    local u = M._fullLem[k]; if not u then u = {}; M._fullLem[k] = u end; u[#u + 1] = i
  end
  M._par = {}
  M._ready = true
  return M
end

local function paradigm(M, pid)
  local p = M._par[pid]
  if p then return p end
  p = { rows = {}, bySurf = {}, byLem = {} }
  for row in (M.par[pid] or ""):gmatch("[^;]+") do
    local l, ls, tid, d = row:match("^(.-)|(.-)|(%d+)|(.*)$")
    if l then
      local r = { l, ls, tonumber(tid), d }
      p.rows[#p.rows + 1] = r
      local a = p.bySurf[l]; if not a then a = {}; p.bySurf[l] = a end; a[#a + 1] = r
      local b = p.byLem[ls]; if not b then b = {}; p.byLem[ls] = b end; b[#b + 1] = r
    end
  end
  M._par[pid] = p
  return p
end

local function each(x, fn)
  if not x then return end
  if type(x) == "number" then fn(x) else for _, v in ipairs(x) do fn(v) end end
end

local function entry(M, i)
  local sp, lp, pid, d, lem = M.ent[i]:match("^(.-)|(.-)|(%d+)|(.-)|(.*)$")
  return sp, lp, tonumber(pid), d, lem
end

function MO.Has(code) return API.Morph and API.Morph[code] ~= nil end

-- all readings of one surface form (exact case first, then lower / Capitalised)
function MO.Analyze(code, word)
  local M = prepare(code)
  if not M or not word or word == "" then return {} end
  local res, seen = {}, {}
  local function add(lemma, tid)
    local key = lemma .. "|" .. tid
    if seen[key] then return end
    seen[key] = true
    local tl = M._tlist[tid]
    res[#res + 1] = { lemma = lemma, pos = tl[1], tags = M.tags[tid], t = M._tset[tid] }
  end
  local cands = { word }
  local lw = low(word)
  if lw ~= word then cands[#cands + 1] = lw end
  local cap = word:sub(1, 1):upper() .. word:sub(2)
  if cap ~= word then cands[#cands + 1] = cap end
  for _, w in ipairs(cands) do
    for k = 0, #w do
      local s = k == 0 and "" or sub(w, 1, k)
      local suf = sub(w, k + 1)
      each(M._stem[s], function(i)
        local sp, lp, pid, d = entry(M, i)
        if d == "RL" then return end
        local p = paradigm(M, pid)
        local rows = p.bySurf[suf]
        if rows then
          for _, r in ipairs(rows) do if r[4] ~= "RL" then add(lp .. r[2], r[3]) end end
        end
      end)
    end
    for _, i in ipairs(M._full[w] or {}) do
      local surf, lem, tid, d = M.full[i]:match("^(.-)|(.-)|(%d+)|(.*)$")
      if d ~= "RL" then add(lem, tonumber(tid)) end
    end
    if #res > 0 then break end
  end
  return res
end

-- does a tag set hold every wanted tag? (wanted: list; "?" entries are skipped)
local function holds(set, want)
  for _, w in ipairs(want) do
    if w:sub(1, 1) == "!" then
      if set[w:sub(2)] then return false end
    elseif w ~= "?" and not set[w] then return false end
  end
  return true
end

-- surface form for lemma + part of speech + wanted tags; best = fewest extra tags
function MO.Generate(code, lemma, pos, want)
  local M = prepare(code)
  if not M or not lemma then return nil end
  want = want or {}
  local best, bestScore
  local function try(surface, tid, d)
    if d == "LR" then return end
    local set = M._tset[tid]
    if pos and not set[pos] then return end
    if not holds(set, want) then return end
    local score = #M._tlist[tid]
    if not bestScore or score < bestScore then best, bestScore = surface:gsub("~", ""), score end
  end
  local keys = { lemma }
  local ll = low(lemma)
  if ll ~= lemma then keys[#keys + 1] = ll end
  for _, key in ipairs(keys) do
    each(M._lem[low(key)], function(i)
      local sp, lp, pid, d, lem = entry(M, i)
      if lem ~= key and low(lem) ~= low(key) then return end
      if d == "LR" then return end
      local p = paradigm(M, pid)
      local rest = sub(lem, #lp + 1)
      for _, r in ipairs(p.byLem[rest] or {}) do try(sp .. r[1], r[3], r[4]) end
    end)
    for _, i in ipairs(M._fullLem[low(key)] or {}) do
      local surf, lem, tid, d = M.full[i]:match("^(.-)|(.-)|(%d+)|(.*)$")
      if lem == key or low(lem) == low(key) then try(surf, tonumber(tid), d) end
    end
    if best then break end
  end
  return best
end

-- the lexical info of a lemma: first reading's tags for that part of speech (gender of a noun, etc.)
function MO.LemmaTags(code, lemma, pos)
  local M = prepare(code)
  if not M then return nil end
  local found
  each(M._lem[low(lemma)], function(i)
    if found then return end
    local sp, lp, pid, d, lem = entry(M, i)
    local p = paradigm(M, pid)
    for _, r in ipairs(p.rows) do
      local set = M._tset[r[3]]
      if (not pos or set[pos]) then found = set; break end
    end
  end)
  if not found then
    for _, i in ipairs(M._fullLem[low(lemma)] or {}) do
      local _, _, tid = M.full[i]:match("^(.-)|(.-)|(%d+)|")
      local set = M._tset[tonumber(tid)]
      if not pos or set[pos] then found = set; break end
    end
  end
  return found
end

-- gender of a noun lemma: the singular row whose surface is the lemma itself (entrenador -> m, not entrenadora)
function MO.NounGender(code, lemma)
  local M = prepare(code)
  if not M or not lemma then return nil end
  local g
  local function look(key)
    each(M._lem[low(key)], function(i)
      if g then return end
      local sp, lp, pid, d, lem = entry(M, i)
      if lem ~= key then return end
      local p = paradigm(M, pid)
      for _, r in ipairs(p.rows) do
        local set = M._tset[r[3]]
        if set.n and set.sg and (sp .. r[1]) == key then
          g = set.f and "f" or set.nt and "nt" or set.m and "m" or set.mf and "m" or nil
          if g then return end
        end
      end
      if not g then
        for _, r in ipairs(p.rows) do
          local set = M._tset[r[3]]
          if set.n then g = set.f and "f" or set.nt and "nt" or set.m and "m" or nil; if g then return end end
        end
      end
    end)
  end
  look(lemma)
  if not g and code == "de" then look(lemma:sub(1, 1):upper() .. lemma:sub(2)) end
  return g
end

-- the lemma of a word form for one part of speech ("letzte" -> "letzt", "minutos" -> "minuto")
function MO.LemmaOf(code, word, pos)
  for _, a in ipairs(MO.Analyze(code, word)) do
    if a.pos == pos or (pos == "v" and (a.pos == "vblex" or a.pos == "vbser" or a.pos == "vbhaver" or a.pos == "vbmod")) then return a.lemma end
  end
end

-- is this word a dictionary lemma of that part of speech? ("vir" is, even though it is also a form of "ver")
function MO.IsLemma(code, word, pos)
  local M = prepare(code)
  if not M then return false end
  local yes = false
  each(M._lem[low(word)], function(i)
    if yes then return end
    local sp, lp, pid, d, lem = entry(M, i)
    if lem == word then
      if not pos then yes = true return end
      local p = paradigm(M, pid)
      local r = p.rows[1]
      if r and M._tset[r[3]][pos] then yes = true end
    end
  end)
  return yes
end

function MO.Ready(code) return prepare(code) ~= nil end
