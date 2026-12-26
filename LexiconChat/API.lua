-- Lexicon: the shared table the language packs and the data files fill in.
-- (A global on purpose: each language pack is its own load-on-demand addon.)
local _, own = ...
LexiconChatAPI = LexiconChatAPI or {}
local API = LexiconChatAPI
own.API = API
API.packs = API.packs or {}

-- Languages Lexicon knows about. pack = the load-on-demand addon that holds it.
API.LANGS = {
  es = { name = "Spanish",    native = "Español",   pack = "LexiconChat_ES", flag = "ES" },
  pt = { name = "Portuguese", native = "Português", pack = "LexiconChat_PT", flag = "PT" },
  fr = { name = "French",     native = "Français",  pack = "LexiconChat_FR", flag = "FR" },
  de = { name = "German",     native = "Deutsch",   pack = "LexiconChat_DE", flag = "DE" },
  it = { name = "Italian",    native = "Italiano",  pack = "LexiconChat_IT", flag = "IT" },
  id = { name = "Indonesian", native = "Indonesia", pack = "LexiconChat_ID", flag = "ID" },
  zh = { name = "Chinese",    native = "Mandarin",  pack = "LexiconChat_ZH", flag = "ZH" },
  -- recognised but no pack yet
  ru = { name = "Russian",    native = "Русский",   flag = "RU" },
  ko = { name = "Korean",     native = "한국어",     flag = "KO" },
  ja = { name = "Japanese",   native = "日本語",     flag = "JA" },
}
API.ORDER = { "es", "pt", "fr", "de", "it", "id", "zh" }

-- called by every file of a language pack
function API:Pack(code)
  local p = self.packs[code]
  if not p then p = { code = code }; self.packs[code] = p end
  return p
end
function API:HasPack(code) local p = self.packs[code]; return p and p.ready and true or false end
