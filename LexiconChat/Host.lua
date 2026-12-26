-- Lexicon host: runs Lexicon inside Command Center when it is installed, on its own otherwise
-- (the Command Center module standard, claude/standalone-module-standard.md).
--
-- With Command Center: Lexicon runs inside Command Center's S (settings in
-- CommandCenterDB.global.lexicon, a tool tile with the gold glyph, /ccenter lexicon).
-- On its own: this file builds the small part of Command Center that Lexicon needs (events,
-- messages, saved settings in LexiconChatDB, chat output, a minimap button with its own icon).
local ADDON, own = ...
own.ADDON = ADDON
own.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local CC = _G.CommandCenter
if type(CC) == "table" and CC.RegisterTool and CC.On and CC.Listen then
  -- Command Center loaded first (OptionalDeps): run inside it
  own.S, own.withCC = CC, true
  return
end

-- On its own -----------------------------------------------------------------------------
local S = {}
own.S = S
_G.LexiconChat = S
S.name, S.standalone = "Lexicon", true
S.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version"))
  or (GetAddOnMetadata and GetAddOnMetadata(ADDON, "Version")) or "?"
S.ACCENT_HEX = "4fd1c5"

local ev, handlers, bus = CreateFrame("Frame"), {}, {}
S.eventFrame = ev
local function report(err) local h = geterrorhandler and geterrorhandler(); if h then h(err) else print(err) end end
S.report = report
function S:On(event, fn)
  if not handlers[event] then handlers[event] = {}; pcall(ev.RegisterEvent, ev, event) end
  table.insert(handlers[event], fn)
end
ev:SetScript("OnEvent", function(_, event, ...)
  local list = handlers[event]
  if not list then return end
  for i = 1, #list do local ok, err = pcall(list[i], event, ...); if not ok then report(err) end end
end)
function S:Listen(msg, fn) bus[msg] = bus[msg] or {}; table.insert(bus[msg], fn) end
function S:Fire(msg, ...) for _, fn in ipairs(bus[msg] or {}) do local ok, err = pcall(fn, ...); if not ok then report(err) end end end
function S.PerfWrap(_, fn) return fn end
function S:ModuleRev() end
function S:RegisterTool() return false end
function S:IsOfficer() return false end

---------------------------------------------------------------------------
-- Helpers copied from Command Center's Core.lua (only what Lexicon + the UI kit use)
---------------------------------------------------------------------------
function S:Print(msg)
  local f = DEFAULT_CHAT_FRAME or ChatFrame1
  if f then f:AddMessage("|cff" .. S.ACCENT_HEX .. "Lexicon|r: " .. tostring(msg)) end
end
function S:Debug(...)
  if S.db and S.db.global.debug then S:Print("|cff888888[debug]|r " .. strjoin(" ", tostringall(...))) end
end
function S.now() return (GetServerTime and GetServerTime()) or time() end
function S.Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function S.Copy(t)
  if type(t) ~= "table" then return t end
  local c = {}
  for k, v in pairs(t) do c[k] = S.Copy(v) end
  return c
end

---------------------------------------------------------------------------
-- Saved settings: LexiconChatDB.global (Lexicon keeps its own settings in .lexicon, the same
-- key it uses inside Command Center)
---------------------------------------------------------------------------
S.defaults = {
  font = "Friz Quadrata", fontSize = 12, scale = 1.0, theme = "horde", anim = "smooth", debug = false,
  minimap = { angle = 175, hide = false },
}
function S:InitDB()
  LexiconChatDB = type(LexiconChatDB) == "table" and LexiconChatDB or {}
  local db = LexiconChatDB
  db.global = db.global or {}
  for k, v in pairs(S.defaults) do if db.global[k] == nil then db.global[k] = S.Copy(v) end end
  S.db = db
end

S.commands = {}
function S:AddCommand(cmd, args, desc, fn) table.insert(S.commands, { cmd = cmd, args = args, desc = desc, fn = fn }) end

---------------------------------------------------------------------------
-- Minimap button (its own coloured icon - inside Command Center the tile shows the gold glyph)
---------------------------------------------------------------------------
local function makeMinimapButton()
  if not Minimap or S.MinimapButton then return end
  local m = S.db.global.minimap
  local b = CreateFrame("Button", "LexiconChat_MinimapButton", Minimap)
  b:SetSize(31, 31); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  local bg = b:CreateTexture(nil, "BACKGROUND", nil, -1)
  bg:SetSize(22, 22); bg:SetPoint("CENTER", 0, 1)
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  local icon = b:CreateTexture(nil, "BACKGROUND")
  icon:SetSize(20, 20); icon:SetPoint("CENTER", 0, 1)
  icon:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\icon")
  icon:SetTexCoord(0.04, 0.96, 0.04, 0.96)
  local ring = b:CreateTexture(nil, "OVERLAY")
  ring:SetSize(53, 53); ring:SetPoint("TOPLEFT")
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local function place()
    local a = math.rad(m.angle or 175)
    local r = (Minimap:GetWidth() / 2) + 10
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
  end
  b:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local cx, cy = GetCursorPosition()
      local sc = Minimap:GetEffectiveScale()
      m.angle = math.deg(math.atan2(cy / sc - my, cx / sc - mx))
      place()
    end)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnClick", function(_, btn)
    if btn == "RightButton" then if S.LexiconSettings then S:LexiconSettings() end
    elseif S.LexiconBox then S:LexiconBox() end
  end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Lexicon", 0.88, 0.69, 0.29)
    if S.LexiconStatusLine then GameTooltip:AddLine(S:LexiconStatusLine(), 1, 1, 1, true) end
    GameTooltip:AddLine("Click: next typing language for the chat box", 1, 1, 1)
    GameTooltip:AddLine("Right-click: settings", 1, 1, 1)
    GameTooltip:AddLine("Drag: move this button", 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  place()
  b:SetShown(not m.hide)
  S.MinimapButton = b
end

---------------------------------------------------------------------------
-- Lifecycle (the same messages Command Center fires)
---------------------------------------------------------------------------
S:On("ADDON_LOADED", function(_, name)
  if name ~= ADDON then return end
  S:InitDB()
  if S.UI and S.UI.ApplyTheme then pcall(S.UI.ApplyTheme, S.UI) end
  S:Fire("DB_READY")
end)
S:On("PLAYER_LOGIN", function()
  S:Fire("LOGIN")
  pcall(makeMinimapButton)
end)
