-- Run with Lua 5.3 and pass the installed SCRIPTS/UltraDot/locales directory.
local root = assert(arg[1], "Usage: lua5.3 tools/locale-smoke.lua <installed-locale-directory>")
local latinLocales = { "cz", "da", "de", "es", "fi", "fr", "hu", "it", "nl", "pl", "pt", "se", "sk" }
local rasterLocales = { "cn", "jp", "ko", "ru", "tw", "ua" }
local maskKeys = {
    ["@LEVEL"] = "LEVEL", ["@HULL"] = "HULL", ["@BEST"] = "BEST",
    ["@FUSE WRAITH"] = "FUSE WRAITH", ["@NOVA HUSK"] = "NOVA HUSK",
    ["@THREE BODY ENTITY"] = "THREE BODY ENTITY", ["@DEAD HORIZON"] = "DEAD HORIZON",
    ["@GRAVITOR"] = "GRAVITOR",
}
local keyList = [[
LEVEL
HULL
BEST
ABOUT ULTRA DOT
Based on Ultra Dot,
created by DefyGravityFPV / Variable Gravity.
RTN  BACK
Turn both RF modules off.
1  Open Model Setup
2  Set Internal RF to OFF
3  Set External RF to OFF
FRESH START READY
START FRESH?
SAVE HOLD
The saved best level was reset.
Exit and reopen Ultra Dot.
This clears the saved best level.
Release OK, then hold OK again.
Could not verify the saved best level.
HOLD OK  FRESH START
Check the SD card and reopen Ultra Dot.
RTN to exit
RF SAFETY
PREFLIGHT HOLD
FIRMWARE UPDATE
Required  EdgeTX %s
Detected  %s
Unavailable
Update EdgeTX for this radio.
Reopen Ultra Dot after updating.
Color LCD required
Ultra Dot requires a color LCD.
Ultra Dot requires an STM32H7 radio.
Right stick inputs are unavailable.
MODE %d  /  WHEEL OR + / -
Center right throttle before starting
Right stick moves  /  %s bombs
BOMB
SHIELD
SLOW
ALIEN SURVIVAL
%s  START
BEST %d
HOLD OK  ABOUT
SIGNAL LOST
LEVEL REACHED
RECORD NOT SAVED
NEW RECORD
%s  RETRY
RTN  EXIT
LUA DRAW %.1f Hz
FUSE WRAITH
NOVA HUSK
THREE BODY ENTITY
DEAD HORIZON
GRAVITOR
EXTRA LIFE
SCREEN CLEAR
SHIELD ON
TIME SLOWED
SHIELD BROKEN
SECTOR %d
BOMB READY
Score storage is unavailable.
Score module is unavailable.
Score key missing or invalid.
Score storage unavailable.
Score key could not be saved.
Verified score copies disagree.
Score data failed verification.
Score rejected. Reopen for backup.
Score backup could not be restored.
Score backup could not be saved.
Score files changed. Reopen Ultra Dot.
]]

local function formatSpec(text)
    local tokens, start = {}, 1
    while true do
        local marker = string.find(text, "%", start, true)
        if not marker then return table.concat(tokens, " ") end
        local tail = string.sub(text, marker)
        local token = string.match(tail, "^%%[sd]") or string.match(tail, "^%%%.1f")
        if not token then return nil end
        tokens[#tokens + 1] = token
        start = marker + #token
    end
end

local keys, keyCount = {}, 0
for key in string.gmatch(keyList, "[^\n]+") do
    keys[key] = assert(formatSpec(key), key)
    keyCount = keyCount + 1
end

local function loadPack(name)
    local path = root .. "/" .. name .. ".lua"
    local pack = assert(loadfile(path, "t", {}))()
    assert(type(pack) == "table", path .. " must return a table")
    return pack
end

local function checkCatalog(id, raster)
    local catalog, chars = loadPack(id), {}
    for key, spec in pairs(keys) do
        local label = id .. " / " .. key
        local value = catalog[key]
        assert(type(value) == "string" and value ~= "", "Missing translation: " .. label)
        assert(formatSpec(value) == spec, "Format mismatch: " .. label)
        assert(utf8.len(value), "Invalid UTF-8: " .. label)
        for _, codepoint in utf8.codes(value) do
            assert(codepoint >= 0x20 and (codepoint <= 0x7E or codepoint >= 0xA0),
                "Control character: " .. label)
            if raster then
                chars[utf8.char(codepoint)] = true
            else
                assert(codepoint <= 0x7E or codepoint >= 0x00C0 and codepoint <= 0x017F,
                    "Character outside the stock Latin font: " .. label)
            end
        end
    end
    for key in pairs(catalog) do
        assert(keys[key] ~= nil, id .. " contains unexpected key " .. tostring(key))
    end
    return catalog, chars
end

local function checkMask(name, data, glyphs, value, heightLimit)
    assert(type(data) == "string" and #data >= 4, "Missing mask or header: " .. name)
    local widthLo, widthHi, heightLo, heightHi = string.byte(data, 1, 4)
    local width, height = widthLo + 256 * widthHi, heightLo + 256 * heightHi
    assert(width > 0 and width <= 320 and height > 0 and height <= heightLimit
        and #data == 4 + width * height, "Invalid mask dimensions or length: " .. name)

    local expectedWidth, expectedHeight, ink = 0, 0, {}
    for _, codepoint in utf8.codes(value) do
        local glyph = glyphs[utf8.char(codepoint)]
        for i = 2, #glyph, 4 do
            local x, y, w, h = string.byte(glyph, i, i + 3)
            local left = expectedWidth + x
            assert(left + w <= width and y + h <= height, "Mask clips glyph ink: " .. name)
            expectedHeight = math.max(expectedHeight, y + h)
            for row = y, y + h - 1 do
                for column = left, left + w - 1 do ink[row * width + column] = 255 end
            end
        end
        expectedWidth = expectedWidth + string.byte(glyph, 1)
    end
    assert(width == expectedWidth and height == expectedHeight, "Mask size differs from glyph run: " .. name)
    for pixel = 0, width * height - 1 do
        assert(string.byte(data, pixel + 5) == (ink[pixel] or 0), "Invalid mask pixel: " .. name)
    end
end

local function checkGlyphs(id, size, catalog, chars)
    local name = id .. "-" .. size
    -- The nominal size is the baseline. Both packs allow three rows for descenders.
    local height = size + 3
    local glyphs = loadPack(name)
    for c in pairs(glyphs) do
        assert(chars[c] or maskKeys[c], "Unexpected glyph or mask key: " .. name .. " / " .. tostring(c))
    end
    for c in pairs(chars) do
        local label = name .. " / " .. c
        local glyph = glyphs[c]
        assert(glyph ~= nil, name .. " is missing glyph " .. c)
        assert(type(glyph) == "string" and #glyph > 0 and (#glyph - 1) % 4 == 0,
            "Invalid glyph record: " .. label)
        local advance = string.byte(glyph, 1)
        assert(advance > 0 and advance <= size + 1, "Invalid glyph advance: " .. label)
        assert((c == " ") == (#glyph == 1), "Invalid glyph ink: " .. label)
        for i = 2, #glyph, 4 do
            local x, y, w, h = string.byte(glyph, i, i + 3)
            assert(w > 0 and h > 0 and x + w <= advance and y + h <= height,
                "Glyph rectangle exceeds cell bounds: " .. label)
        end
    end
    for mask, key in pairs(maskKeys) do checkMask(name .. " / " .. mask, glyphs[mask], glyphs, catalog[key], height) end
end

local rasterPacks = {}
for _, id in ipairs(latinLocales) do checkCatalog(id, false) end
for _, id in ipairs(rasterLocales) do
    local catalog, chars = checkCatalog(id, true)
    rasterPacks[id] = { catalog = catalog, chars = chars }
end
print(string.format("PASS Ultra Dot installed translations: %d catalogs with %d keys each",
    #latinLocales + #rasterLocales, keyCount))

for _, id in ipairs(rasterLocales) do
    local catalog, chars = rasterPacks[id].catalog, rasterPacks[id].chars
    for codepoint = 0x20, 0x7E do chars[string.char(codepoint)] = true end
    checkGlyphs(id, 10, catalog, chars)
    checkGlyphs(id, 13, catalog, chars)
end
print(string.format("PASS Ultra Dot installed glyphs: %d packs with complete coverage, valid bounds, and exact HUD masks",
    #rasterLocales * 2))
