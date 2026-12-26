-- Lexicon settings window: which languages load and when, which chats get translated, how it looks.
local _, own = ...
local S = own.S
if not S then return end
local L = own.L
local API = LexiconChatAPI
local UI = S.UI
if not (L and UI) then return end

local win
local rows = {}
local WHEN = {
  { value = "ask", text = "Ask me (pop-up)" },
  { value = "auto", text = "Load by itself" },
  { value = "never", text = "Ignore it" },
}
local STATE_TEXT = {
  loaded = "|cff66dd66Loaded|r", ready = "|cffcccccc Installed|r", missing = "|cffff7766Not installed|r", none = "|cff888888No pack yet|r",
}

function L.RefreshSettings()
  if not win or not win:IsShown() then return end
  local g = L.G()
  for code, r in pairs(rows) do
    local st = L.PackState(code)
    r.state:SetText(STATE_TEXT[st] or st)
    r.when:SetValue(g.langs[code] or "ask")
    r.load:SetShown(st == "ready")
  end
end

local function build()
  local g = L.G()
  win = UI:Window("LexiconChat_Settings", "Lexicon", 470, 724)
  win:SetFrameStrata("HIGH")
  local y = -40
  local intro = UI:Text(win, "Lexicon puts English under other languages in chat. The language button in your chat box switches how you write.", "muted")
  intro:SetPoint("TOPLEFT", 16, y); intro:SetWidth(438); intro:SetWordWrap(true)
  y = y - 32

  local h1 = UI:Header(win, "Languages"); h1:SetPoint("TOPLEFT", 16, y); y = y - 26
  local wh = UI:Text(win, "When it shows up in chat", "small"); wh:SetPoint("TOPLEFT", 246, y + 20)
  for _, code in ipairs(API.ORDER) do
    local d = API.LANGS[code]
    local r = {}
    r.name = UI:Text(win, d.name .. "  |cff888888" .. d.native .. "|r"); r.name:SetPoint("TOPLEFT", 18, y - 4)
    r.state = UI:Text(win, "", "small"); r.state:SetPoint("TOPLEFT", 170, y - 5)
    r.when = UI:Dropdown(win, 140, WHEN, g.langs[code] or "ask", function(v) L.G().langs[code] = v end)
    r.when:SetPoint("TOPLEFT", 246, y)
    r.load = UI:Button(win, "Load", 64, 22, function() L.LoadPack(code); L.RefreshSettings() end)
    r.load:SetPoint("LEFT", r.when, "RIGHT", 8, 0)
    rows[code] = r
    y = y - 25
  end
  y = y - 8

  local h2 = UI:Header(win, "Translate these chats"); h2:SetPoint("TOPLEFT", 16, y); y = y - 28
  local CH = {
    { "whisper", "Whispers" }, { "group", "Party, raid, instance" }, { "guild", "Guild and officer" },
    { "say", "Say and yell" }, { "public", "Channels (General, Trade, LFG...)" },
  }
  for i, c in ipairs(CH) do
    local cb = UI:Check(win, c[2], g.channels[c[1]], function(on) L.G().channels[c[1]] = on; L.ClearCache() end)
    local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
    cb:SetPoint("TOPLEFT", 18 + col * 220, y - row * 26)
  end
  y = y - 3 * 26 - 8

  local h3 = UI:Header(win, "Look"); h3:SetPoint("TOPLEFT", 16, y); y = y - 28
  local function check(label, key, tip, after)
    local cb = UI:Check(win, label, g[key], function(on) L.G()[key] = on; L.ClearCache(); if after then after(on) end end, tip)
    cb:SetPoint("TOPLEFT", 18, y); y = y - 26
    return cb
  end
  check("Show translations in chat", "show", "Turn this off to stop translating (the typing box still works).")
  check("Language tag before each translation ([ES], [PT]...)", "tag")
  check("Mark rough translations with ~", "rough", "Rough = some words came from the dictionary rather than Lexicon's own phrase list.")
  check("Pop-up when a new language shows up", "popup")

  local h4 = UI:Header(win, "Chat box"); h4:SetPoint("TOPLEFT", 16, y - 4); y = y - 32
  check("Language and check buttons in the chat box", "chatButton", nil, function() if L.HookChatBoxes then L.HookChatBoxes() end end)
  check("Word suggestions under the chat box (Up/Down picks, Tab takes)", "suggest")
  check("Autocorrect as I type (Backspace right after keeps my word)", "autocorrect")
  check("Whispering someone: write in their language automatically", "autoWhisper", "Lexicon remembers the language each player writes in.")
  check("Also send what I wrote, in brackets", "sendOriginal", "\"necesito un tank (I need a tank)\" - handy when you're not sure the translation is right.")

  local box = UI:PrimaryButton(win, "Next typing language", 170, 26, function() if L.NextMode then L.NextMode() end end)
  box:SetPoint("BOTTOMRIGHT", -16, 16)
  local forget = UI:Button(win, "Forget players' languages", 190, 26, function()
    UI:Confirm("Forget which language each player writes in?", function() L.G().players = {}; L.Say("Forgotten.") end, "Forget")
  end, "Lexicon remembers the language each player writes in, so short lines like \"ok vamos\" still get translated.")
  forget:SetPoint("BOTTOMLEFT", 16, 16)
  -- which translator: both (the better result for every line), only the grammar engine, or only the classic phrase engine
  local ENG = { both = "Engine: both (best per line)", grammar = "Engine: grammar only", classic = "Engine: classic only" }
  local NEXT = { both = "grammar", grammar = "classic", classic = "both" }
  local eng
  eng = UI:Button(win, ENG[g.engine or "both"] or ENG.both, 230, 24, function()
    local gg = L.G()
    gg.engine = NEXT[gg.engine or "both"] or "both"
    if API.SetEngine then API.SetEngine(gg.engine) end
    if L.ClearCache then L.ClearCache() end
    if eng and eng.SetText then eng:SetText(ENG[gg.engine]) end
  end, "Both: every line goes through the grammar engine and the classic phrase engine, and the better result is used.")
  eng:SetPoint("BOTTOMLEFT", 16, 48)
  win:HookScript("OnShow", L.RefreshSettings)
end

function S:LexiconSettings()
  if not L.G() then return end
  if not win then build(); win:Hide()
  elseif win:IsShown() then win:Hide() return end
  win:Show(); win:Raise()
  L.RefreshSettings()
end
