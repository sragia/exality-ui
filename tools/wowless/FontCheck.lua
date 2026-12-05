-- Loaded only by tools/wowless/run.sh as the first file of a staged ExalityUI TOC.
-- wowless doesn't model fonts; the client errors with "Font not set" when SetText runs on a
-- FontString that has neither a font nor a font object. Reports those cases.
local fontSet = setmetatable({}, { __mode = 'k' })
local reported = {}

local function caller()
    local stack = debugstack(3, 4, 0) or ''
    for line in stack:gmatch('[^\n]+') do
        if not line:find('FontCheck') then
            return line:match('(Interface[^%]"]+%.lua"?%]?:%d+)') or line
        end
    end
    return '?'
end

local function report(message)
    local where = caller()
    if reported[where] then
        return
    end
    reported[where] = true
    geterrorhandler()(message .. ' at ' .. where)
end

local function wrapFontString(meta)
    local index = meta.__index
    local SetText, SetFormattedText = index.SetText, index.SetFormattedText
    local SetFont, SetFontObject = index.SetFont, index.SetFontObject
    index.SetFont = function(self, path, ...)
        if type(path) ~= 'string' or path == '' then
            report('FontString:SetFont(): invalid font path ' .. tostring(path))
        else
            fontSet[self] = true
        end
        return SetFont(self, path, ...)
    end
    index.SetFontObject = function(self, object, ...)
        if object then
            fontSet[self] = true
        end
        return SetFontObject(self, object, ...)
    end
    index.SetText = function(self, ...)
        if fontSet[self] == false then
            report('FontString:SetText(): Font not set')
        end
        return SetText(self, ...)
    end
    if SetFormattedText then
        index.SetFormattedText = function(self, ...)
            if fontSet[self] == false then
                report('FontString:SetText(): Font not set')
            end
            return SetFormattedText(self, ...)
        end
    end
end

local probe = CreateFrame('Frame')
wrapFontString(getmetatable(probe:CreateFontString()))

local wrapped = {}
for _, frameType in ipairs({ 'Frame', 'Button', 'CheckButton', 'StatusBar', 'ScrollFrame', 'EditBox', 'Slider', 'Cooldown' }) do
    local ok, frame = pcall(CreateFrame, frameType)
    local index = ok and frame and getmetatable(frame).__index
    if index and not wrapped[index] and index.CreateFontString then
        wrapped[index] = true
        local CreateFontString = index.CreateFontString
        index.CreateFontString = function(self, name, layer, template, ...)
            local fontString = CreateFontString(self, name, layer, template, ...)
            if fontString and not template then
                fontSet[fontString] = false
            end
            return fontString
        end
    end
end
