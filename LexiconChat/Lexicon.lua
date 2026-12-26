-- Lexicon: reads every chat line, works out its language, and adds an English translation
-- under it once that language's pack is loaded. A small pop-up offers to load a pack the first
-- time a language shows up. Runs inside Command Center when it is installed, on its own otherwise.
local _, own = ...
local S = own.S
if not S then return end
if S.ModuleRev then S:ModuleRev("Lexicon", 6) end
local API = LexiconChatAPI
local UI = S.UI
local L = {}
S.Lexicon = L
own.L = L
L.API = API
L.SLASH = "/lx"

local DEFAULTS = {
  langs = { es = "ask", pt = "ask", fr = "ask", de = "ask" },   -- ask / auto / never
  channels = { say = true, group = true, guild = true, whisper = true, public = true },
  show = true, tag = true, rough = true, popup = true,
  sendOriginal = false, chatButton = true, suggest = true, autocorrect = true, autoWhisper = true, mode = "off",
  engine = "both", players = {},
}
function L.G()
  local g = S.db and S.db.global
  if not g then return nil end
  local t = g.lexicon
  if type(t) ~= "table" then t = {}; g.lexicon = t end
  for k, v in pairs(DEFAULTS) do
    if t[k] == nil then t[k] = (type(v) == "table") and {} or v end
    if type(v) == "table" and type(t[k]) == "table" then
      for kk, vv in pairs(v) do if t[k][kk] == nil then t[k][kk] = vv end end
    end
  end
  return t
end

local function say(msg) if S.Print then S:Print(msg) end end
L.Say = say
local function langName(code) local d = API.LANGS[code]; return d and d.name or tostring(code) end
L.LangName = langName
local ACCENT = "|cff4fd1c5"
local DIM = "|cffaab7bd"
local TAGC = "|cff6f8f96"

---------------------------------------------------------------------------
-- Packs
---------------------------------------------------------------------------
local GetAddOnInfo = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
local LoadAddOn = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
local EnableAddOn = (C_AddOns and C_AddOns.EnableAddOn) or EnableAddOn
local IsAddOnLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded

-- "loaded", "ready" (installed, not loaded yet), "missing" or "none" (no pack for this language)
function L.PackState(code)
  if API:HasPack(code) then return "loaded" end
  local d = API.LANGS[code]
  if not (d and d.pack) then return "none" end
  local ok, name, _, _, _, reason = pcall(GetAddOnInfo, d.pack)
  if not ok or not name or reason == "MISSING" then return "missing" end
  return "ready"
end

local pending = {}                      -- code -> recent lines waiting for the pack
function L.LoadPack(code, quiet)
  if API:HasPack(code) then return true end
  local d = API.LANGS[code]
  if not (d and d.pack) then if not quiet then say(langName(code) .. " has no language pack yet.") end return false end
  if L.PackState(code) == "missing" then
    if not quiet then say("The " .. langName(code) .. " pack (" .. d.pack .. ") isn't installed.") end
    return false
  end
  -- the grammar engine's English data comes first (LexiconChat_EN, shared by every pack)
  if not (API.Morph and API.Morph.en) then
    local ok2, loaded2, why2 = pcall(LoadAddOn, "LexiconChat_EN")
    if ok2 and not loaded2 and why2 == "DISABLED" and EnableAddOn then
      pcall(EnableAddOn, "LexiconChat_EN", UnitName and UnitName("player"))
      pcall(LoadAddOn, "LexiconChat_EN")
    end
  end
  local ok, loaded, reason = pcall(LoadAddOn, d.pack)
  if ok and not loaded and reason == "DISABLED" and EnableAddOn then
    pcall(EnableAddOn, d.pack, UnitName and UnitName("player"))
    ok, loaded, reason = pcall(LoadAddOn, d.pack)
  end
  if not (ok and (loaded or (IsAddOnLoaded and IsAddOnLoaded(d.pack)))) then
    say("Couldn't load the " .. langName(code) .. " pack (" .. tostring(reason or loaded) .. ").")
    return false
  end
  API:FinishPack(code)
  if not API:HasPack(code) then say("The " .. langName(code) .. " pack is damaged - reinstall Lexicon.") return false end
  if not quiet then say(langName(code) .. " loaded - you'll see English under " .. langName(code) .. " chat, and you can write in it with " .. L.SLASH .. ".") end
  -- show what was said while the pack wasn't there
  local list = pending[code]
  pending[code] = nil
  if list then
    local now = GetTime()
    for _, p in ipairs(list) do
      if now - p.t < 180 then
        local tr = L.TranslateLine(p.msg, code)
        if tr then say(DIM .. p.who .. ":|r " .. tr) end
      end
    end
  end
  if L.OnPacksChanged then L.OnPacksChanged() end
  return true
end

---------------------------------------------------------------------------
-- Players: the language each one writes in (helps with short lines like "ok vamos")
---------------------------------------------------------------------------
local function remember(name, code)
  local g = L.G(); if not g or not name then return end
  local p = g.players
  p[name] = { l = code, t = time() }
  -- keep the list small
  if not L.trimmed then
    L.trimmed = true
    local n, oldest, oldK = 0, math.huge, nil
    for k, v in pairs(p) do n = n + 1; if (v.t or 0) < oldest then oldest, oldK = v.t or 0, k end end
    if n > 400 and oldK then p[oldK] = nil; L.trimmed = false end
  end
end
function L.PlayerLang(name)
  local g = L.G(); if not g or not name then return end
  local p = g.players[name]
  return p and p.l
end

---------------------------------------------------------------------------
-- Translating one line for the chat window
---------------------------------------------------------------------------
-- translated text (with its tag) or nil if it isn't worth showing
function L.TranslateLine(msg, code)
  local tr, st = API:Translate(msg, code, "en")
  if not tr or not st or not st.changed or st.total == 0 then return nil end
  if st.known / st.total < 0.5 then return nil end
  if tr == msg then return nil end
  local g = L.G() or DEFAULTS
  local tag = ""
  if g.tag then tag = TAGC .. "[" .. (API.LANGS[code].flag or code:upper()) .. "]|r " end
  local rough = (g.rough and st.approx) and (TAGC .. "~|r") or ""
  return tag .. rough .. DIM .. tr .. "|r"
end

local function plainText(msg)
  return (msg:gsub("|H.-|h(.-)|h", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("{.-}", ""))
end

local GROUP = {
  CHAT_MSG_SAY = "say", CHAT_MSG_YELL = "say",
  CHAT_MSG_PARTY = "group", CHAT_MSG_PARTY_LEADER = "group", CHAT_MSG_RAID = "group", CHAT_MSG_RAID_LEADER = "group",
  CHAT_MSG_RAID_WARNING = "group", CHAT_MSG_INSTANCE_CHAT = "group", CHAT_MSG_INSTANCE_CHAT_LEADER = "group",
  CHAT_MSG_GUILD = "guild", CHAT_MSG_OFFICER = "guild",
  CHAT_MSG_WHISPER = "whisper", CHAT_MSG_BN_WHISPER = "whisper",
  CHAT_MSG_CHANNEL = "public",
}
L.GROUP = GROUP

local cache, cacheN = {}, 0
local myName
local seenUnsupported = {}

-- the work for one chat line; returns the new message or nil
local function handle(msg, author)
  local g = L.G()
  if not g or not g.show then return nil end
  local who = author and Ambiguate and Ambiguate(author, "none") or author
  if not myName then myName = UnitName("player") end
  if who == myName then return nil end
  local plain = plainText(msg)
  local code = API:Detect(plain)
  if code then remember(author, code)
  else
    -- short line from someone we know writes in another language
    local known = L.PlayerLang(author)
    if known and API:HasPack(known) then code = known end
  end
  if not code or code == "en" then return nil end
  if API:HasPack(code) then
    local tr = L.TranslateLine(msg, code)
    if tr then return msg .. "  " .. tr end
    return nil
  end
  -- no pack yet
  local d = API.LANGS[code]
  if not d then return nil end
  if not d.pack then
    if g.popup and not seenUnsupported[code] then seenUnsupported[code] = true; L.ShowPill(code, false) end
    return nil
  end
  local mode = g.langs[code] or "ask"
  if mode == "never" then return nil end
  pending[code] = pending[code] or {}
  table.insert(pending[code], { msg = msg, who = who or "?", t = GetTime() })
  if #pending[code] > 4 then table.remove(pending[code], 1) end
  if mode == "auto" then
    C_Timer.After(0, function() L.LoadPack(code, true) end)
  elseif g.popup then
    L.ShowPill(code, true)
  end
  return nil
end
L.Handle = handle

local function filter(self, event, msg, author, ...)
  local grp = GROUP[event]
  local g = L.G()
  if not grp or not g or not g.channels[grp] then return false end
  if type(msg) ~= "string" or msg == "" then return false end
  if issecretvalue and (issecretvalue(msg) or issecretvalue(author)) then return false end   -- locked chat (instances)
  local lineID = select(9, ...)
  local key = lineID or msg
  local res = cache[key]
  if res == nil then
    local ok, out = pcall(handle, msg, author)
    if not ok then if S.report then S.report(out) end out = nil end
    res = out or false
    cache[key] = res
    cacheN = cacheN + 1
    if cacheN > 300 then cache, cacheN = {}, 0 end
  end
  if res then return false, res, author, ... end
  return false
end

local AddFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
for ev in pairs(GROUP) do pcall(AddFilter, ev, filter) end
function L.ClearCache() cache, cacheN = {}, 0 end

---------------------------------------------------------------------------
-- The "language detected" pill above the chat window
---------------------------------------------------------------------------
local pill
local function savePill()
  local g = L.G(); if not g or not pill then return end
  local p, _, rp, x, y = pill:GetPoint(1)
  g.pillPos = { p, rp, x, y }
end
local function placePill()
  pill:ClearAllPoints()
  local g = L.G()
  local pos = g and g.pillPos
  if pos then pill:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
  else
    local cf = DEFAULT_CHAT_FRAME or ChatFrame1
    if cf then pill:SetPoint("BOTTOMLEFT", cf, "TOPLEFT", 0, 34) else pill:SetPoint("CENTER", 0, -120) end
  end
end

function L.ShowPill(code, canLoad)
  if InCombatLockdown and InCombatLockdown() and not canLoad then return end
  if not pill then
    pill = CreateFrame("Frame", "LexiconChat_Pill", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    pill:SetSize(330, 32); pill:SetFrameStrata("HIGH"); pill:SetClampedToScreen(true)
    pill:EnableMouse(true); pill:SetMovable(true); pill:RegisterForDrag("LeftButton")
    pill:SetScript("OnDragStart", pill.StartMoving)
    pill:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); savePill() end)
    if UI and UI.Backdrop then
      UI:Backdrop(pill)
    else
      local t = pill:CreateTexture(nil, "BACKGROUND"); t:SetAllPoints(); t:SetColorTexture(0.05, 0.08, 0.09, 0.92)
    end
    pill.icon = pill:CreateTexture(nil, "ARTWORK"); pill.icon:SetSize(22, 22); pill.icon:SetPoint("LEFT", 6, 0)
    pill.icon:SetTexture("Interface\\AddOns\\" .. own.ADDON .. "\\icon")
    pill.text = pill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pill.text:SetPoint("LEFT", pill.icon, "RIGHT", 6, 0); pill.text:SetJustifyH("LEFT")
    local function btn(label, w, fn, primary)
      local b
      if UI and UI.Button then
        b = primary and UI:PrimaryButton(pill, label, w, 22, fn) or UI:Button(pill, label, w, 22, fn)
      else
        b = CreateFrame("Button", nil, pill, "UIPanelButtonTemplate"); b:SetSize(w, 22); b:SetText(label); b:SetScript("OnClick", fn)
      end
      return b
    end
    pill.close = btn("x", 22, function() pill:Hide() end)
    pill.close:SetPoint("RIGHT", -5, 0)
    pill.always = btn("Always", 58, function()
      local g = L.G(); if g and pill.code then g.langs[pill.code] = "auto" end
      local c = pill.code; pill:Hide(); L.LoadPack(c)
    end)
    pill.always:SetPoint("RIGHT", pill.close, "LEFT", -4, 0)
    pill.load = btn("Load", 50, function() local c = pill.code; pill:Hide(); L.LoadPack(c) end, true)
    pill.load:SetPoint("RIGHT", pill.always, "LEFT", -4, 0)
    pill:SetScript("OnUpdate", function(self, el)
      self.left = (self.left or 0) - el
      if self.left <= 0 then self:Hide() elseif self.left < 1 then self:SetAlpha(self.left) end
    end)
    pill:SetScript("OnEnter", function(self)
      self.left = math.max(self.left or 0, 8); self:SetAlpha(1)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:AddLine("Lexicon", 0.88, 0.69, 0.29)
      GameTooltip:AddLine("Load: translate " .. langName(self.code) .. " from now on (this session).", 1, 1, 1, true)
      GameTooltip:AddLine("Always: load it by itself whenever " .. langName(self.code) .. " shows up.", 1, 1, 1, true)
      GameTooltip:AddLine("Change this any time: " .. L.SLASH .. " settings. Drag to move.", 0.7, 0.7, 0.7, true)
      GameTooltip:Show()
    end)
    pill:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  if pill:IsShown() and pill.code == code then pill.left = 25 return end
  pill.code = code
  local d = API.LANGS[code]
  local state = L.PackState(code)
  local flag = ACCENT .. "[" .. (d.flag or code:upper()) .. "]|r "
  if canLoad and state == "ready" then
    pill.text:SetText(flag .. d.name .. " detected")
    pill.load:Show(); pill.always:Show()
  else
    pill.text:SetText(flag .. d.name .. " detected - " .. ((state == "missing") and "pack not installed" or "no pack yet"))
    pill.load:Hide(); pill.always:Hide()
  end
  placePill()
  pill.left = 25
  pill:SetAlpha(1); pill:Show()
  if PlaySound and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then PlaySound(SOUNDKIT.TELL_MESSAGE) end
end

---------------------------------------------------------------------------
-- Status, commands, Command Center tool
---------------------------------------------------------------------------
function L.LoadedList()
  local t = {}
  for _, c in ipairs(API.ORDER) do if API:HasPack(c) then t[#t + 1] = langName(c) end end
  return t
end
function S:LexiconStatusLine()
  local t = L.LoadedList()
  return #t > 0 and ("Loaded: " .. table.concat(t, ", ")) or "No language loaded yet"
end

local function help()
  say("Commands:")
  print("  " .. ACCENT .. "/lx|r - next typing language for the chat box (EN > ES, ES, ...)")
  print("  " .. ACCENT .. "/lx es|pt|fr|de|r - write English, it goes out in that language   " .. ACCENT .. "/lx off|r - back to plain English")
  print("  " .. ACCENT .. "/lx check <text>|r - grammar check (or the check button in the chat box)")
  print("  " .. ACCENT .. "/lx load es|pt|fr|de|r - load a language now")
  print("  " .. ACCENT .. "/lx test <text>|r - which language is this, and what does it say (both engines)")
  print("  " .. ACCENT .. "/lx out es <text>|r - your English going out, both engines side by side")
  print("  " .. ACCENT .. "/lx engine both|classic|grammar|r - which translator to use (both = the better per line)")
  print("  " .. ACCENT .. "/lx settings|r - languages, channels, look")
  if S.standalone then print("  " .. ACCENT .. "/lx minimap|r - show / hide the minimap button") end
end

local function command(input)
  input = S.Trim and S.Trim(input or "") or (input or "")
  local cmd, rest = input:match("^(%S*)%s*(.-)$")
  cmd = (cmd or ""):lower()
  if not L.G() then return end
  if cmd == "" or cmd == "box" or cmd == "next" then if S.LexiconBox then S:LexiconBox() end return end
  if cmd == "off" or cmd == "en" then if L.SetMode then L.SetMode("off") end say("Chat box: you write and send English.") return end
  if cmd == "check" then
    if rest == "" then say("Write something after " .. L.SLASH .. " check, or use the check button in the chat box.") return end
    local fixed = API:Check(rest, "en")
    say(fixed)
    return
  end
  if cmd == "settings" or cmd == "options" or cmd == "config" then S:LexiconSettings() return end
  if API.LANGS[cmd] and API.LANGS[cmd].pack then
    if S.LexiconBox then S:LexiconBox(rest ~= "" and rest or nil, cmd) end
    return
  end
  if cmd == "load" then
    local c = (rest or ""):lower()
    if API.LANGS[c] then L.LoadPack(c) else say("Which one? " .. L.SLASH .. " load es / pt / fr / de") end
    return
  end
  if cmd == "test" then
    if rest == "" then say("Write something after " .. L.SLASH .. " test.") return end
    local c, conf = API:Detect(rest)
    if not c then say("I can't tell which language that is (or it's English).") return end
    say("That looks like " .. langName(c) .. string.format(" (%d%%).", math.floor((conf or 0) * 100 + 0.5)))
    if API.LANGS[c].pack and not API:HasPack(c) then L.LoadPack(c) end
    if API:HasPack(c) then
      local tr, st = API:Translate(rest, c, "en")
      if tr then say(DIM .. tr .. "|r" .. ((st and st.approx) and (TAGC .. "  (rough)|r") or "")) end
      if st and st.classic and st.grammar and st.classic ~= st.grammar then
        say(TAGC .. "  classic:|r " .. st.classic .. ((st.engine == "classic") and (TAGC .. "  <|r") or ""))
        say(TAGC .. "  grammar:|r " .. st.grammar .. ((st.engine == "grammar") and (TAGC .. "  <|r") or ""))
      end
    end
    return
  end
  if cmd == "out" then          -- /lx out es <english>: both engines side by side, going out
    local code, txt = rest:match("^(%a%a)%s+(.+)$")
    if not code then say("Use: " .. L.SLASH .. " out es|pt|fr|de <English text>") return end
    if not API:HasPack(code) then L.LoadPack(code, true) end
    if not API:HasPack(code) then return end
    local tr, st = API:Translate(txt, "en", code)
    say(DIM .. (tr or "?") .. "|r")
    if st and st.classic and st.grammar and st.classic ~= st.grammar then
      say(TAGC .. "  classic:|r " .. st.classic .. ((st.engine == "classic") and (TAGC .. "  <|r") or ""))
      say(TAGC .. "  grammar:|r " .. st.grammar .. ((st.engine == "grammar") and (TAGC .. "  <|r") or ""))
    end
    return
  end
  if cmd == "engine" then        -- /lx engine both | classic | grammar
    local m = rest:lower()
    if m ~= "classic" and m ~= "grammar" then m = "both" end
    local g = L.G(); if g then g.engine = m end
    if API.SetEngine then API.SetEngine(m) end
    say("Translation engine: " .. m .. (m == "both" and " (the better of the two for every line)" or "") .. ".")
    return
  end
  if cmd == "minimap" and S.standalone then
    local m = S.db.global.minimap
    m.hide = not m.hide
    if S.MinimapButton then S.MinimapButton:SetShown(not m.hide) end
    say("Minimap button " .. (m.hide and "hidden" or "shown") .. ".")
    return
  end
  if cmd == "debug" then
    local t = {}
    for _, c in ipairs(API.ORDER) do t[#t + 1] = c .. "=" .. L.PackState(c) end
    say(table.concat(t, "  "))
    return
  end
  help()
end
L.Command = command

SLASH_LEXICONCHAT1, SLASH_LEXICONCHAT2 = "/lx", "/lexicon"
SlashCmdList.LEXICONCHAT = command
if S.AddCommand and not S.standalone then
  S:AddCommand("lexicon", "", "Lexicon: translate chat both ways (" .. L.SLASH .. " help)", function(rest) command(rest or "") end)
end

-- inside Command Center: a tool (home tile, Tools window, dock, Button Box) with the gold glyph
if own.withCC and S.RegisterTool then
  S:RegisterTool({
    label = "Lexicon", desc = "Translate chat to and from other languages", icon = own.MEDIA .. "i_lexicon", tint = true,
    isOn = function() local w = _G.LexiconChat_Settings; return w and w:IsShown() or false end,
    set = function(on) if on then S:LexiconSettings() elseif _G.LexiconChat_Settings then _G.LexiconChat_Settings:Hide() end end,
    window = "LexiconChat_Settings",
  })
end

S:On("PLAYER_LOGIN", function()
  local g = L.G()
  if g and API.SetEngine then API.SetEngine(g.engine) end
  -- packs set to "always" for a language you saw this session come in by themselves; nothing loads at login
  if L.RegisterChatEvents then L.RegisterChatEvents() end
  if L.HookChatBoxes then L.HookChatBoxes() end
end)
