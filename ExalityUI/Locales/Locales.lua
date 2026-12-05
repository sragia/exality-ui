---@class ExalityUI
local EXUI = select(2, ...)

---@class ExalityFrames
local EXFrames = EXUI.EXFrames

local registered = {}
local active = {}
local activeCode = 'enUS'

EXUI.languages = {
    { code = 'enUS', name = 'English' },
    { code = 'deDE', name = 'Deutsch' },
    { code = 'esES', name = 'Español (España)' },
    { code = 'esMX', name = 'Español (México)' },
    { code = 'frFR', name = 'Français' },
    { code = 'itIT', name = 'Italiano' },
    { code = 'koKR', name = '한국어 (Korean)' },
    { code = 'lvLV', name = 'Latviešu' },
    { code = 'plPL', name = 'Polski' },
    { code = 'ptBR', name = 'Português (Brasil)' },
    { code = 'ruRU', name = 'Русский' },
    { code = 'trTR', name = 'Türkçe' },
    { code = 'ukUA', name = 'Українська' },
    { code = 'zhCN', name = '简体中文 (Simplified Chinese)' },
    { code = 'zhTW', name = '繁體中文 (Traditional Chinese)' },
}

-- DMSans covers Latin and Cyrillic, but has no Hangul or Han glyphs.
local FONT_FALLBACK = {
    koKR = [[Fonts\2002.TTF]],
    zhCN = [[Fonts\ARKai_T.ttf]],
    zhTW = [[Fonts\blei00d.TTF]],
}

local CLIENT_ALIASES = {
    enGB = 'enUS',
}

-- Resolved on every lookup. The locale is picked on ADDON_LOADED, so strings looked up
-- at file load come out in English: look them up when building the UI instead.
EXUI.L = setmetatable({}, {
    __index = function(_, key)
        return active[key] or key
    end,
    __newindex = function() end,
})

EXUI.RegisterLocale = function(self, code, strings)
    registered[code] = strings
end

EXUI.IsSupportedLocale = function(self, code)
    for _, language in ipairs(self.languages) do
        if language.code == code then
            return true
        end
    end
    return false
end

EXUI.GetClientLocale = function(self)
    local code = GetLocale()
    code = CLIENT_ALIASES[code] or code
    return self:IsSupportedLocale(code) and code or 'enUS'
end

---@return string|nil code Saved override, nil means follow the client
EXUI.GetSavedLocale = function(self)
    local store = ExalityUIData or self:GetModule('data').data
    local code = store and store.locale
    if code and self:IsSupportedLocale(code) then
        return code
    end
    return nil
end

EXUI.GetActiveLocale = function(self)
    return activeCode
end

EXUI.GetLanguageName = function(self, code)
    for _, language in ipairs(self.languages) do
        if language.code == code then
            return language.name
        end
    end
    return code
end

EXUI.ApplyLocale = function(self)
    activeCode = self:GetSavedLocale() or self:GetClientLocale()
    active = registered[activeCode] or {}
    wipe(registered)

    local font = FONT_FALLBACK[activeCode]
    if font then
        self.const.fonts.DEFAULT = font
        EXFrames.config.defaultFontPath = font
    end
end
