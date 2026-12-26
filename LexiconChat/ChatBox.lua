-- Lexicon in the game's own chat box (no separate window):
--   * a language button inside the right end of the chat box: EN (off) / EN>ES (you write English, it goes
--     out in Spanish) / ES (you write Spanish yourself, with Spanish suggestions); click = next, right-click = menu
--   * a check button next to it: grammar + spelling check of the whole message (Undo on the strip above)
--   * a strip above the chat box: the translation preview / what the check fixed
--   * a suggestion list under the chat box (above it when the box sits at the bottom of the screen):
--     Up/Down picks a word and puts it straight into the message, Tab takes it, typing goes on as normal
--   * autocorrect as you type (space after a misspelled word), Backspace right after puts your word back
--   * the message is translated in the "just before sending" event the game gives addons for this
--
-- Taint rules on this client (learned from EllesmereUI's chat notes): no script hooks on the chat box's
-- show / hide / focus / text-changed (they run inside the game's chat-state code and can make it drop your
-- messages in raids, Mythic+ and PvP). Only OnChar / OnKeyDown (physical typing) and the game's EventRegistry
-- callbacks are used, the game's chat functions are never called, and while chat is locked down
-- (encounters, keys, rated PvP) Lexicon changes nothing in the box at all.
local _, own = ...
local S = own.S
if not S then return end
local L = own.L
local API = LexiconChatAPI
local UI = S.UI
if not (L and UI and API) then return end

local boxes = {}                         -- edit box -> state
L._boxes = boxes                         -- (read by the test harness)
local function G() return L.G() end
local GOLD = "|cffe0b04a"
local TEAL = "|cff4fd1c5"
local MUTED = "|cff8a979c"

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function restricted()
  if GetCVarBool and GetCVarBool("addonChatRestrictionsForced") then return true end
  if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return true end
  if C_ChallengeMode and C_ChallengeMode.IsChallengeModeActive and C_ChallengeMode.IsChallengeModeActive() then return true end
  return false
end
L.ChatRestricted = restricted

local function cut(s, n)
  if #s <= n then return s end
  local i = n
  while i > 0 do
    local b = s:byte(i + 1)
    if not b or b < 128 or b >= 192 then break end
    i = i - 1
  end
  return s:sub(1, i)
end

local function safeText(eb)
  local t = eb:GetText()
  if type(t) ~= "string" or (issecretvalue and issecretvalue(t)) then return nil end
  return t
end
local function safeAttr(eb, k)
  local v = eb:GetAttribute(k)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end

local function langOf(mode) return mode and mode:match("^%a+:(%a+)$") end

-- the mode this box uses right now (whispering someone Lexicon knows switches to their language)
local function effectiveMode(eb)
  local g = G()
  local mode = g.mode or "off"
  if g.autoWhisper and safeAttr(eb, "chatType") == "WHISPER" then
    local who = safeAttr(eb, "tellTarget")
    local pl = who and L.PlayerLang(who)
    if pl and API:HasPack(pl) then return "to:" .. pl, true end
  end
  if langOf(mode) and not API:HasPack(langOf(mode)) then return "off" end
  return mode
end
L.EffectiveMode = effectiveMode

local function modeLabel(mode)
  local c = langOf(mode)
  if mode == "off" or not c then return MUTED .. "EN|r" end
  local flag = API.LANGS[c].flag
  if mode:find("^to:") then return MUTED .. "EN|r" .. GOLD .. ">" .. flag .. "|r" end
  return GOLD .. flag .. "|r"
end

local function modeList()
  local t = { "off" }
  for _, c in ipairs(API.ORDER) do
    if API:HasPack(c) then t[#t + 1] = "to:" .. c; t[#t + 1] = "in:" .. c end
  end
  return t
end

local function describe(mode)
  local c = langOf(mode)
  if not c then return "Off - you write and send English" end
  local n = L.LangName(c)
  if mode:find("^to:") then return "You write English, it goes out in " .. n end
  return "You write " .. n .. " yourself (" .. n .. " suggestions and check)"
end

---------------------------------------------------------------------------
-- The pieces on each chat box
---------------------------------------------------------------------------
local refresh, hideList, applyInsets

local function setMode(mode)
  local g = G()
  g.mode = mode
  local c = langOf(mode)
  if c and not API:HasPack(c) then L.LoadPack(c) end
  for eb in pairs(boxes) do if eb:IsShown() then refresh(eb) end end
end
L.SetMode = setMode

local function nextMode()
  local list = modeList()
  local cur = G().mode or "off"
  local idx = 1
  for i, m in ipairs(list) do if m == cur then idx = i end end
  local nxt = list[idx % #list + 1]
  if #list == 1 then L.Say("Load a language first: right-click the language button, or " .. L.SLASH .. " load es") end
  setMode(nxt)
  return nxt
end
L.NextMode = nextMode

local function openMenu(st)
  local items = { { text = "Lexicon - how you write", title = true } }
  for _, m in ipairs(modeList()) do
    items[#items + 1] = { text = describe(m), checked = (G().mode or "off") == m, func = function() setMode(m) end }
  end
  for _, c in ipairs(API.ORDER) do
    local stt = L.PackState(c)
    if stt == "ready" then
      items[#items + 1] = { text = "Load " .. L.LangName(c) .. "...", func = function() if L.LoadPack(c) then setMode("to:" .. c) end end }
    end
  end
  items[#items + 1] = { text = "Check grammar of this message", func = function() L.CheckBox(st.eb) end }
  items[#items + 1] = { text = "Settings", func = function() S:LexiconSettings() end }
  UI:Menu(st.pill, items)
end

local function makeRow(list, i)
  local r = CreateFrame("Button", nil, list)
  r:SetHeight(18)
  r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 18)
  r:SetPoint("RIGHT", list, "RIGHT", -4, 0)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(0.88, 0.69, 0.29, 0.22); r.bg:Hide()
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.06)
  r.text = r:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
  r.text:SetPoint("LEFT", 6, 0); r.text:SetPoint("RIGHT", -6, 0); r.text:SetJustifyH("LEFT")
  r.hint = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  r.hint:SetPoint("RIGHT", -6, 0)
  return r
end

local function build(eb)
  local st = { eb = eb, items = {}, sel = 0 }
  boxes[eb] = st

  -- language button (inside the right end of the box)
  local pill = CreateFrame("Button", nil, eb, BackdropTemplateMixin and "BackdropTemplate" or nil)
  pill:SetSize(46, 18)
  pill:SetPoint("RIGHT", eb, "RIGHT", -6, 0)
  pill:SetFrameLevel(eb:GetFrameLevel() + 5)
  if UI.Backdrop then UI:Backdrop(pill) end
  pill.text = pill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  pill.text:SetPoint("CENTER", 0, 0)
  pill:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  pill:SetScript("OnClick", function(_, btn)
    if btn == "RightButton" then openMenu(st) else nextMode() end
  end)
  pill:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Lexicon", 0.88, 0.69, 0.29)
    local m, auto = effectiveMode(eb)
    GameTooltip:AddLine(describe(m) .. (auto and " (you're whispering someone who writes it)" or ""), 1, 1, 1, true)
    if restricted() then GameTooltip:AddLine("Chat is locked right now (encounter / key / rated PvP): Lexicon pauses so your messages always go out.", 1, 0.6, 0.4, true) end
    GameTooltip:AddLine("Click: next language. Right-click: all choices, load a language, settings.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
  end)
  pill:SetScript("OnLeave", function() GameTooltip:Hide() end)
  st.pill = pill

  -- grammar check button
  local chk = CreateFrame("Button", nil, eb, BackdropTemplateMixin and "BackdropTemplate" or nil)
  chk:SetSize(22, 18)
  chk:SetPoint("RIGHT", pill, "LEFT", -3, 0)
  chk:SetFrameLevel(eb:GetFrameLevel() + 5)
  if UI.Backdrop then UI:Backdrop(chk) end
  chk.icon = chk:CreateTexture(nil, "OVERLAY")
  chk.icon:SetSize(12, 12); chk.icon:SetPoint("CENTER")
  chk.icon:SetTexture((UI.MEDIA or own.MEDIA) .. "UI\\i_check")
  chk.icon:SetVertexColor(0.31, 0.82, 0.77)
  chk:SetScript("OnClick", function() L.CheckBox(eb) end)
  chk:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Check my message", 0.88, 0.69, 0.29)
    GameTooltip:AddLine("Fixes spelling, accents, capitals, \"dont\" -> \"don't\", \"should of\" -> \"should have\" and more. Undo on the strip above the chat box.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  chk:SetScript("OnLeave", function() GameTooltip:Hide() end)
  st.chk = chk

  -- strip above the box
  local strip = CreateFrame("Frame", nil, eb, BackdropTemplateMixin and "BackdropTemplate" or nil)
  strip:SetHeight(20)
  strip:SetPoint("BOTTOMLEFT", eb, "TOPLEFT", 4, 2)
  strip:SetPoint("BOTTOMRIGHT", eb, "TOPRIGHT", -4, 2)
  strip:SetFrameLevel(eb:GetFrameLevel() + 4)
  if UI.Backdrop then UI:Backdrop(strip) end
  strip.text = strip:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
  strip.text:SetPoint("LEFT", 8, 0); strip.text:SetPoint("RIGHT", -60, 0)
  strip.text:SetJustifyH("LEFT"); strip.text:SetWordWrap(false)
  strip.undo = CreateFrame("Button", nil, strip)
  strip.undo:SetSize(50, 16); strip.undo:SetPoint("RIGHT", -6, 0)
  strip.undo.t = strip.undo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  strip.undo.t:SetPoint("CENTER"); strip.undo.t:SetText(GOLD .. "Undo|r")
  strip.undo:SetScript("OnClick", function()
    if st.undoText and not restricted() then
      eb:SetText(st.undoText); eb:SetCursorPosition(#st.undoText)
      st.undoText, st.note = nil, nil
      refresh(eb)
    end
  end)
  strip:Hide()
  st.strip = strip

  -- suggestion list
  local list = CreateFrame("Frame", nil, eb, BackdropTemplateMixin and "BackdropTemplate" or nil)
  list:SetWidth(230)
  list:SetFrameStrata("TOOLTIP")
  if UI.Backdrop then UI:Backdrop(list) end
  list.rows = {}
  for i = 1, 5 do
    local r = makeRow(list, i)
    r:SetScript("OnClick", function() L.Accept(eb, i) end)
    list.rows[i] = r
  end
  list:Hide()
  st.list = list

  -- physical typing only (see the taint note at the top)
  eb:HookScript("OnChar", function(self, ch)
    local s = boxes[self]
    if not s then return end
    s.navigating = false
    if G().autocorrect and ch and ch:find("^[%s,%.!%?;:]$") then L.AutoCorrect(self) end
    refresh(self)
  end)
  eb:HookScript("OnKeyDown", function(self, key)
    local s = boxes[self]
    if not s then return end
    if (key == "UP" or key == "DOWN") and s.list:IsShown() and not IsAltKeyDown() then
      -- run after every other key handler (EllesmereUI recalls chat history on Up/Down)
      C_Timer.After(0, function() L.Navigate(self, key == "DOWN" and 1 or -1) end)
      return
    end
    if key == "ESCAPE" then hideList(s) return end
    if key == "BACKSPACE" and s.lastAuto then
      local la = s.lastAuto
      s.lastAuto = nil
      C_Timer.After(0, function()
        local t = safeText(self)
        if t and t == la.afterBackspace and not restricted() then
          self:SetText(la.beforeText); self:SetCursorPosition(la.cursor)
          s.note = MUTED .. "Kept \"" .. la.from .. "\"|r"
          refresh(self)
        end
      end)
      return
    end
    if key == "BACKSPACE" or key == "DELETE" or key == "LEFT" or key == "RIGHT" or key == "HOME" or key == "END" then
      s.navigating = false
      C_Timer.After(0, function() refresh(self) end)
    end
  end)
  applyInsets(eb)
  return st
end

function applyInsets(eb)
  local st = boxes[eb]
  if not st then return end
  local show = G().chatButton ~= false
  st.pill:SetShown(show); st.chk:SetShown(show)
  local l, r, t, b = eb:GetTextInsets()
  local want = show and (13 + 46 + 3 + 22 + 6) or 13
  if r ~= want then eb:SetTextInsets(l or 8, want, t or 0, b or 0) end
end

function hideList(st)
  st.list:Hide(); st.items = {}; st.sel = 0; st.navigating = false
end

---------------------------------------------------------------------------
-- Suggestions, navigation, autocorrect
---------------------------------------------------------------------------
local function suggestLang(eb)
  local m = effectiveMode(eb)
  if m:find("^in:") then return langOf(m) end
  return "en"
end

local function wordAtCursor(text, cur)
  local before = text:sub(1, cur)
  local w = before:match("([%w\128-\255']+)$")
  if not w then return nil end
  return w, cur - #w + 1, cur
end

local function placeList(st)
  local list, eb = st.list, st.eb
  list:ClearAllPoints()
  local bottom = eb:GetBottom() or 200
  local h = 8 + #st.items * 18
  list:SetHeight(h)
  local l = eb:GetTextInsets() or 8
  if bottom > h + 12 then
    list:SetPoint("TOPLEFT", eb, "BOTTOMLEFT", l, -2)
  else
    list:SetPoint("BOTTOMLEFT", st.strip:IsShown() and st.strip or eb, "TOPLEFT", l, 2)
  end
end

local function renderList(st)
  local list = st.list
  if #st.items == 0 then list:Hide() return end
  for i, r in ipairs(list.rows) do
    local it = st.items[i]
    if it then
      r.text:SetText((it.fix and "|cffff9955" or "") .. it.word .. (it.fix and "|r" or ""))
      r.hint:SetText(it.fix and "fix" or (i == 1 and st.sel == 0 and "Tab" or ""))
      r.bg:SetShown(st.sel == i)
      r:Show()
    else
      r:Hide()
    end
  end
  placeList(st)
  list:Show()
end

local function buildSuggestions(eb, st, text)
  st.items = {}
  if not G().suggest or restricted() then return end
  local cur = eb:GetCursorPosition() or #text
  local w, s, e = wordAtCursor(text, cur)
  if not w or #w < 2 or w:find("%d") then return end
  local code = suggestLang(eb)
  local lw = API.Lower(w)
  local seen = { [lw] = true }
  local fix = API:Fix(code, w)
  if fix and not seen[API.Lower(fix)] then st.items[#st.items + 1] = { word = fix, fix = true }; seen[API.Lower(fix)] = true end
  for _, x in ipairs(API:Suggest(code, w, 5)) do
    if not seen[x] and #st.items < 5 then st.items[#st.items + 1] = { word = x }; seen[x] = true end
  end
  -- keep the player's capital letter
  if w:find("^%u") then for _, it in ipairs(st.items) do it.word = API.CapFirst(it.word) end end
  st.sel = 0
  st.origWord, st.prefix, st.suffix = w, text:sub(1, s - 1), text:sub(e + 1)
end

-- move the highlight; the picked word goes straight into the message
function L.Navigate(eb, dir)
  local st = boxes[eb]
  if not st or #st.items == 0 or restricted() then return end
  local n = #st.items
  st.sel = st.sel + dir
  if st.sel > n then st.sel = 0 elseif st.sel < 0 then st.sel = n end
  local word = st.sel == 0 and st.origWord or st.items[st.sel].word
  local text = st.prefix .. word .. st.suffix
  st.navigating = true
  eb:SetText(text)
  eb:SetCursorPosition(#st.prefix + #word)
  renderList(st)
  L.UpdateStrip(eb, text)
end

-- Tab / click: take a suggestion (the highlighted one, else the first) and go on typing
function L.Accept(eb, index)
  local st = boxes[eb]
  if not st or #st.items == 0 or restricted() then return false end
  local it = st.items[index or (st.sel > 0 and st.sel or 1)]
  if not it then return false end
  local suffix = st.suffix
  local add = (suffix:sub(1, 1) == " " or suffix:sub(1, 1):find("[%p]")) and "" or " "
  local text = st.prefix .. it.word .. add .. suffix
  eb:SetText(text)
  eb:SetCursorPosition(#st.prefix + #it.word + #add)
  hideList(st)
  L.UpdateStrip(eb, text)
  return true
end

-- space / punctuation after a misspelled word: fix it like a phone keyboard does
function L.AutoCorrect(eb)
  local st = boxes[eb]
  if not st or restricted() then return end
  local text = safeText(eb)
  if not text or text:sub(1, 1) == "/" then return end
  local cur = eb:GetCursorPosition() or #text
  local before = text:sub(1, cur)
  local w, sep = before:match("([%w\128-\255']+)([%s,%.!%?;:])$")
  if not w or w:find("%d") then return end
  local code = suggestLang(eb)
  local QUICK = { dont = "don't", cant = "can't", wont = "won't", im = "I'm", didnt = "didn't", doesnt = "doesn't", isnt = "isn't",
    thats = "that's", teh = "the", alot = "a lot", i = "I", youre = "you're", ive = "I've", wasnt = "wasn't", arent = "aren't" }
  if #w < 3 and not (code == "en" and QUICK[API.Lower(w)]) then return end
  local en = API.English()
  local lw = API.Lower(w)
  if en.pass[lw] then return end
  -- a Name in the middle of a sentence is left alone
  local start = #before - #sep - #w
  if w:find("^%u") and start > 0 and not before:sub(1, start):find("[%.!%?]%s*$") then return end
  local fix
  if code == "en" then
    if not en.wset[lw] then fix = API:Fix("en", w) end
    fix = QUICK[lw] or fix
  else
    local P = API.packs[code]
    if P and P.ready then
      if P.strip[lw] and P.strip[lw] ~= lw then fix = P.strip[lw]
      elseif not P.wset[lw] then fix = API:Fix(code, w) end
    end
  end
  if not fix or fix == w or (API.Lower(fix) == lw and lw ~= "i") then return end
  if w:find("^%u") or (lw == "i") then fix = (fix == "I" or fix:find("^I'")) and fix or API.CapFirst(fix) end
  local prefix, rest = before:sub(1, start), text:sub(cur + 1)
  local newText = prefix .. fix .. sep .. rest
  -- Backspace right after puts the player's own word back
  st.lastAuto = { from = w, afterBackspace = prefix .. fix .. rest, beforeText = prefix .. w .. rest, cursor = start + #w }
  eb:SetText(newText)
  eb:SetCursorPosition(start + #fix + #sep)
  st.note = MUTED .. "Corrected |r" .. w .. MUTED .. " > |r" .. fix .. MUTED .. "  (Backspace keeps yours)|r"
end

---------------------------------------------------------------------------
-- The strip: translation preview / notes
---------------------------------------------------------------------------
function L.UpdateStrip(eb, text)
  local st = boxes[eb]
  if not st then return end
  local strip = st.strip
  text = text or safeText(eb) or ""
  local mode = effectiveMode(eb)
  local c = langOf(mode)
  local line
  if restricted() then
    if c then line = MUTED .. "Chat is locked here - Lexicon is paused so your message always goes out.|r" end
  elseif text ~= "" and text:sub(1, 1) ~= "/" and c then
    if mode:find("^to:") then
      local tr, stt = API:Translate(text, "en", c)
      if tr then
        local left = (stt.total or 0) - (stt.known or 0)
        line = TEAL .. API.LANGS[c].flag .. ":|r " .. tr
        if left > 0 then line = line .. "  |cffff9955(" .. left .. " word" .. (left == 1 and "" or "s") .. " left in English)|r" end
      end
    else
      local tr, stt = API:Translate(text, c, "en")
      if tr then line = MUTED .. "Means:|r " .. tr .. ((stt and stt.approx) and MUTED .. "  (rough)|r" or "") end
    end
  end
  if st.note then line = st.note .. (line and ("   " .. line) or "") end
  strip.undo:SetShown(st.undoText ~= nil)
  if line then strip.text:SetText(line); strip:Show() else strip:Hide() end
end

function refresh(eb)
  local st = boxes[eb]
  if not st then return end
  applyInsets(eb)
  st.pill.text:SetText(modeLabel(effectiveMode(eb)))
  local text = safeText(eb)
  if not text or text:sub(1, 1) == "/" then hideList(st); st.strip:Hide(); return end
  if not st.navigating then
    buildSuggestions(eb, st, text)
    renderList(st)
  end
  L.UpdateStrip(eb, text)
  st.note = st.note and st.noteKeep and st.note or nil
end

---------------------------------------------------------------------------
-- Grammar check button
---------------------------------------------------------------------------
function L.CheckBox(eb)
  local st = boxes[eb]
  if not st then return end
  if restricted() then L.Say("Chat is locked right now - the check runs again once it isn't.") return end
  local text = safeText(eb)
  if not text or text == "" then return end
  local m = effectiveMode(eb)
  local lang = m:find("^in:") and langOf(m) or "en"
  local fixed, changes = API:Check(text, lang)
  if fixed == text then
    st.note = TEAL .. "Looks good.|r"
  else
    local list = {}
    for _, ch in ipairs(changes) do
      if #ch.from > 1 and ch.from ~= "spacing" and ch.from ~= "nouns" and #list < 4 then list[#list + 1] = ch.from .. ">" .. ch.to end
    end
    st.undoText = text
    st.note = TEAL .. "Fixed:|r " .. (#list > 0 and table.concat(list, ", ") or "capitals and spacing")
    eb:SetText(fixed)
    eb:SetCursorPosition(#fixed)
  end
  st.noteKeep = true
  hideList(st)
  L.UpdateStrip(eb, fixed)
  C_Timer.After(6, function() if st.noteKeep then st.noteKeep = false; st.note = nil; if eb:IsShown() then L.UpdateStrip(eb) end end end)
end

---------------------------------------------------------------------------
-- Translate right before sending (the event the game gives addons for final edits)
---------------------------------------------------------------------------
local function preSend(eb)
  local st = boxes[eb]
  if st then hideList(st); st.strip:Hide(); st.undoText = nil; st.note = nil end
  if restricted() then return end
  local text = safeText(eb)
  if not text or text == "" or text:sub(1, 1) == "/" then return end
  local mode = effectiveMode(eb)
  if not mode:find("^to:") then return end
  local c = langOf(mode)
  if not API:HasPack(c) then return end
  local tr = API:Translate(text, "en", c)
  if not tr or tr == "" or tr == text then return end
  if G().sendOriginal then tr = tr .. " (" .. text .. ")" end
  eb:SetText(cut(tr, 255))
end

-- Tab takes the suggestion (the game keeps this hook global on purpose, for addons)
local prevTab = ChatEdit_CustomTabPressed
function ChatEdit_CustomTabPressed(editBox, ...)
  local st = editBox and boxes[editBox]
  if st and st.list:IsShown() and #st.items > 0 then
    if L.Accept(editBox) then return true end
  end
  if prevTab then return prevTab(editBox, ...) end
end

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------
function L.HookChatBoxes()
  for i = 1, math.min(NUM_CHAT_WINDOWS or 10, 10) do        -- never the temporary whisper windows (11+)
    local eb = _G["ChatFrame" .. i .. "EditBox"]
    if eb and not boxes[eb] then build(eb) end
  end
  for eb in pairs(boxes) do applyInsets(eb) end
end

local registered
function L.RegisterChatEvents()
  if registered or not (EventRegistry and EventRegistry.RegisterCallback) then return end
  registered = true
  EventRegistry:RegisterCallback("ChatFrame.OnEditBoxPreSendText", function(_, eb) preSend(eb) end, "LexiconChat_PreSend")
  EventRegistry:RegisterCallback("ChatFrame.OnEditBoxHide", function(_, eb)
    local st = boxes[eb]; if st then hideList(st); st.strip:Hide(); st.lastAuto = nil end
  end, "LexiconChat_Hide")
  EventRegistry:RegisterCallback("ChatFrame.OnEditBoxFocusLost", function(_, eb)
    local st = boxes[eb]; if st then hideList(st) end
  end, "LexiconChat_FocusLost")
  EventRegistry:RegisterCallback("ChatFrame.OnEditBoxFocusGained", function(_, eb)
    if boxes[eb] then C_Timer.After(0, function() if eb:IsShown() then refresh(eb) end end) end
  end, "LexiconChat_FocusGained")
end
if not (EventRegistry and EventRegistry.RegisterCallback) then
  -- older clients: translate in the parse step of the send
  if hooksecurefunc and ChatEdit_ParseText then
    hooksecurefunc("ChatEdit_ParseText", function(eb, send) if send == 1 then preSend(eb) end end)
  end
end

function L.OnPacksChanged()
  for eb in pairs(boxes) do if eb:IsShown() then refresh(eb) end end
  if L.RefreshSettings then L.RefreshSettings() end
end

-- kept for /lx and the key binding: there is no separate window any more
function S:LexiconBox(prefill, lang)
  if lang then
    if L.LoadPack(lang) then setMode("to:" .. lang) end
  else
    nextMode()
  end
  local m = G().mode or "off"
  L.Say("Chat box: " .. describe(m) .. ". " .. (prefill and "" or "Press Enter to write."))
  if prefill and langOf(m) then
    local tr = API:Translate(prefill, "en", langOf(m))
    if tr then L.Say(TEAL .. API.LANGS[langOf(m)].flag .. ":|r " .. tr .. MUTED .. "  (copy it, or just type in the chat box)|r") end
  end
end
function LexiconChat_ToggleBox() nextMode(); L.Say("Chat box: " .. describe(G().mode or "off")) end
BINDING_HEADER_LEXICONCHAT = "Lexicon"
BINDING_NAME_LEXICONCHAT_BOX = "Next typing language (English > Spanish, Spanish, ...)"
