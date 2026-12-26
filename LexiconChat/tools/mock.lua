-- Minimal fake WoW API for smoke tests (no rendering; enough to catch nil calls and logic errors).
MOCK = { missing = {}, sent = {}, filters = {}, printed = {}, timers = {}, loadable = {} }
local function noop() end
local DEFAULTS = {
  GetWidth = 100, GetHeight = 20, GetStringWidth = 40, GetStringHeight = 12, GetFrameLevel = 5, GetEffectiveScale = 1,
  GetLeft = 100, GetTop = 400, GetRight = 200, GetBottom = 300, GetNumPoints = 1, GetCursorPosition = 0, GetAlpha = 1,
  IsEnabled = true, GetObjectType = "Frame", GetScale = 1,
}
local Obj = {}
Obj.__index = function(t, k)
  local v = rawget(Obj, k)
  if v then return v end
  if type(k) == "string" and k:sub(1, 2) == "__" then return nil end
  if DEFAULTS[k] ~= nil then local d = DEFAULTS[k]; return function() return d end end
  return noop
end
local function new(kind, name, parent)
  local o = setmetatable({ __kind = kind, __name = name, __parent = parent, __scripts = {}, __hooks = {}, __shown = true, __text = "", __attr = {}, __points = {} }, Obj)
  if name then _G[name] = o end
  return o
end
function Obj:SetScript(k, fn) self.__scripts[k] = fn end
function Obj:GetScript(k) return self.__scripts[k] end
function Obj:HookScript(k, fn) self.__hooks[k] = self.__hooks[k] or {}; table.insert(self.__hooks[k], fn) end
function Obj:Fire(k, ...)
  local f = self.__scripts[k]; if f then f(self, ...) end
  for _, h in ipairs(self.__hooks[k] or {}) do h(self, ...) end
end
function Obj:Show() local was = self.__shown; self.__shown = true; if not was then self:Fire("OnShow") end end
function Obj:Hide() local was = self.__shown; self.__shown = false; if was then self:Fire("OnHide") end end
function Obj:SetShown(v) if v then self:Show() else self:Hide() end end
function Obj:IsShown() return self.__shown end
function Obj:IsVisible() return self.__shown end
function Obj:SetText(t) self.__text = t or ""; self.__cursor = nil; if self.__kind == "EditBox" then self:Fire("OnTextChanged", false) end end
function Obj:GetText() return self.__text end
function Obj:GetCursorPosition() return self.__cursor or #self.__text end
function Obj:SetCursorPosition(n) self.__cursor = n end
function Obj:GetTextInsets() return self.__il or 8, self.__ir or 13, 0, 0 end
function Obj:Type(t) self.__text = t; self.__cursor = #t; self:Fire("OnTextChanged", true) end
function Obj:CreateTexture(name) return new("Texture", name, self) end
function Obj:CreateFontString(name) return new("FontString", name, self) end
function Obj:CreateAnimationGroup() return new("AnimationGroup", nil, self) end
function Obj:CreateAnimation() return new("Animation", nil, self) end
function Obj:GetAttribute(k) return self.__attr[k] end
function Obj:SetAttribute(k, v) self.__attr[k] = v end
function Obj:GetPoint() return "CENTER", UIParent, "CENTER", 0, 0 end
function Obj:GetChecked() return self.__checked end
function Obj:SetChecked(v) self.__checked = v end
function Obj:GetName() return self.__name end
function Obj:GetParent() return self.__parent end
function Obj:GetChildren() return end
function Obj:GetRegions() return end
function Obj:GetFontObject() return nil end
function Obj:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
function Obj:SetFont() return true end
function Obj:HasFocus() return self.__focus end
function Obj:SetFocus() self.__focus = true end
function Obj:ClearFocus() self.__focus = false end
function Obj:GetMinMaxValues() return 0, 1 end
function Obj:GetValue() return 0 end
function Obj:AddMessage(m) table.insert(MOCK.printed, m) end
function Obj:Click(btn) self:Fire("OnClick", btn or "LeftButton") end

function CreateFrame(kind, name, parent, tpl) return new(kind, name, parent) end
function CreateFont(name) return new("Font", name) end
UIParent = new("Frame", "UIParent"); Minimap = new("Frame", "Minimap"); WorldFrame = new("Frame", "WorldFrame")
GameTooltip = new("GameTooltip", "GameTooltip")
DEFAULT_CHAT_FRAME = new("ScrollingMessageFrame", "ChatFrame1"); ChatFrame1 = DEFAULT_CHAT_FRAME
DEFAULT_CHAT_FRAME.editBox = new("EditBox", "ChatFrame1EditBox", DEFAULT_CHAT_FRAME)
DEFAULT_CHAT_FRAME.editBox:SetAttribute("chatType", "SAY")
NUM_CHAT_WINDOWS = 1
UISpecialFrames = {}
SOUNDKIT = {}
BackdropTemplateMixin = {}
function PlaySound() end
function PlaySoundFile() end
function GetTime() return os.clock() + 1000 end
function GetServerTime() return os.time() end
time = os.time; date = os.date
function UnitName(u) return "Me" end
function Ambiguate(n) return (n or ""):match("^[^-]+") end
function InCombatLockdown() return false end
function GetCursorPosition() return 0, 0 end
function IsInGroup() return true end
function IsInRaid() return false end
function IsInGuild() return true end
function GetChannelList() return 1, "General", false, 2, "Trade", false end
function GetChannelName(id) return id, ({ "General", "Trade" })[id] end
function geterrorhandler() return function(e) error(e, 0) end end
function hooksecurefunc() end
function strjoin(sep, ...) return table.concat({ ... }, sep) end
function tostringall(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end return unpack(t) end
tinsert, tremove, wipe = table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
format = string.format
C_Timer = { After = function(t, fn) table.insert(MOCK.timers, fn) end,
            NewTicker = function() return { Cancel = noop } end, NewTimer = function() return { Cancel = noop } end }
function MOCK.RunTimers() local list = MOCK.timers; MOCK.timers = {}; for _, f in ipairs(list) do f() end end
ChatFrameUtil = { AddMessageEventFilter = function(ev, fn) MOCK.filters[ev] = MOCK.filters[ev] or {}; table.insert(MOCK.filters[ev], fn) end }
C_ChatInfo = { SendChatMessage = function(msg, ct, lang, target) table.insert(MOCK.sent, { msg = msg, ct = ct, target = target }) end }
C_AddOns = {
  GetAddOnMetadata = function() return "1.0.0" end,
  GetAddOnInfo = function(n) if MOCK.loadable[n] then return n, n, "", true, nil end return n, n, "", false, "MISSING" end,
  LoadAddOn = function(n) local f = MOCK.loadable[n]; if not f then return false, "MISSING" end; f(); return true end,
  IsAddOnLoaded = function() return false end,
  EnableAddOn = noop,
}
SlashCmdList = {}
EventRegistry = { cb = {} }
function EventRegistry:RegisterCallback(ev, fn, owner) self.cb[ev] = self.cb[ev] or {}; self.cb[ev][owner or fn] = fn end
function EventRegistry:TriggerEvent(ev, ...) for _, fn in pairs(self.cb[ev] or {}) do fn(nil, ...) end end
function IsAltKeyDown() return false end
function GetCVarBool() return false end
MOCK.lockdown = false
C_ChatInfo.InChatMessagingLockdown = function() return MOCK.lockdown end
function Obj:GetTextInsets() return self.__il or 8, self.__ir or 13, 0, 0 end
function Obj:SetTextInsets(l, r) self.__il, self.__ir = l, r end
function MOCK.Type(eb, s)
  for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    local cur = eb.__cursor or #eb.__text
    eb.__text = eb.__text:sub(1, cur) .. ch .. eb.__text:sub(cur + 1)
    eb.__cursor = cur + #ch
    eb:Fire("OnChar", ch)
    MOCK.RunTimers()
  end
end
function MOCK.Key(eb, key)
  eb:Fire("OnKeyDown", key)
  if key == "BACKSPACE" then
    local cur = eb.__cursor or #eb.__text
    eb.__text = eb.__text:sub(1, cur - 1) .. eb.__text:sub(cur + 1); eb.__cursor = cur - 1
  end
  MOCK.RunTimers()
end
function MOCK.Send(eb)
  EventRegistry:TriggerEvent("ChatFrame.OnEditBoxPreSendText", eb)
  local t = eb.__text
  C_ChatInfo.SendChatMessage(t, eb:GetAttribute("chatType"), nil, eb:GetAttribute("tellTarget"))
  eb.__text = ""; eb.__cursor = 0
  return t
end
-- anything else is reported (so we can check it is a real WoW API)
setmetatable(_G, { __index = function(_, k)
  if type(k) == "string" and not k:match("^SLASH_") and not k:match("^BINDING") then MOCK.missing[k] = true end
  return nil
end })
