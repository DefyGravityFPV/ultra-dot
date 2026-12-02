-- Ultra Dot | EdgeTX standalone tool for STM32H7 color radios.
-- Current distribution terms: Ultra Dot Free Distribution License 1.0 (LICENSE).
-- Based on Ultra Dot, created by DefyGravityFPV / Variable Gravity.
-- The earlier MIT grant and copyright notice are preserved below and in LICENSE-MIT.
--[[
MIT License

Copyright (c) 2026 Ultra Dot contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

local floor, min, max, sqrt, abs = math.floor, math.min, math.max, math.sqrt, math.abs
local VERSION = "1.0.0"
local W, H = LCD_W or 0, LCD_H or 0
local scale = min(W / 480, H / 320)
local function px(n) return max(1, floor(n * scale + 0.5)) end

-- BEGIN STANDALONE
local random = math.random
-- Minimum EdgeTX 2.12 revision and preferred stock spring switch.
local radioProfiles = {
    tx15 = { 3, "sf" }, tx16smk3 = { 3, "sh" }, gx15 = { 3, "sh" }, gx10 = { 6, "sh" },
    t15pro = { 3, "sf" }, t15h7 = { 5, "sf" }, t18h7 = { 5, "sh" }, t22 = { 3, "sg" },
    pa01 = { 3, "sf" }, st16 = { 3, "sh" }, v12 = { 3, "sd" }, v15 = { 5, "sf" },
    c14 = { 3 }, h17 = { 5, "sg" },
}
local springCandidates = { "sa", "sb", "sc", "sd", "se", "sf", "sg", "sh", "si", "sj", "sk", "sl" }
-- END STANDALONE
local MAX_OBJECTS, MAX_LIVES, LEVEL_TICKS = 64, 6, 1100
local ION, COMET, LANCER, GATE, GRAVITOR, LANCE, SKIPPER = 1, 2, 3, 4, 5, 6, 7
local PURSUER, MINE, ACE, TRIAD = 8, 9, 10, 11
local BOMB, SHIELD, SLOW = 1, 2, 3
local left, right, top, bottom = px(9), W - px(10), px(46), H - px(18)
local cx, cy = floor(W / 2), floor((top + bottom) / 2)
local playerRadius, playerSpeed = px(4), 3.5 * scale
local triadOrbit, triadHull, triadPeriod = px(26), px(6), 162
local hazardRadius = { px(4), px(8), px(8), px(5), px(10), px(4), px(8), px(8), px(10), px(9), px(29) + triadHull }
local bonusRadius = px(9)
local safeMuzzleRange = px(57) ^ 2
local gravityRadius, gravityReach = px(156), px(212)
local steadyWell = {
    radius = gravityRadius, reach = gravityReach, duration = 170,
    pull = 2.13, drag = 0.28, hazardTurn = 0.030, turnLimit = 0.39, hazardDrag = 0.28,
}
local surgeWell = {
    radius = gravityRadius, reach = gravityReach, duration = 194,
    pull = 2.55, drag = 0.31, hazardTurn = 0.034, turnLimit = 0.46, hazardDrag = 0.34, surge = true,
}
local bendingWell = {
    radius = px(172), reach = px(464), coreReach = px(184), tailWeight = 0.34, duration = 250,
    pull = 2.55, drag = 0.27, hazardTurn = 0.054, turnLimit = 0.82, hazardDrag = 0, surge = true, bends = true,
}
local trailSample, trailFade = 5, 20
local shipCycle = { LANCER, GRAVITOR, SKIPPER, LANCER, PURSUER, MINE, ACE, GRAVITOR, TRIAD }
local shipIntroductions = { LANCER, GRAVITOR, SKIPPER, PURSUER, MINE, ACE, TRIAD }
local shipUnlock = { [LANCER] = 1, [GRAVITOR] = 1, [SKIPPER] = 2, [PURSUER] = 3, [MINE] = 5, [ACE] = 6, [TRIAD] = 9 }
local shipSpecs = {
    [LANCER] = { speed = 0.94, charge = 92, locked = 52, range = px(96) },
    [GRAVITOR] = { speed = 0.91, charge = 68 },
    [SKIPPER] = { speed = 1.08, charge = 66, range = px(110) },
    [PURSUER] = { speed = 0.86, charge = 205, blast = px(42), callout = "FUSE WRAITH" },
    [MINE] = { speed = 0.82, charge = 212, blast = px(136), callout = "NOVA HUSK" },
    [ACE] = { speed = 0.97, scan = 54, flank = 36, charge = 62, range = px(106) },
    [TRIAD] = { speed = 0.88, scan = 168, charge = 57, callout = "THREE BODY ENTITY" },
}

local clear, fill, rect, line = lcd.clear, lcd.drawFilledRectangle, lcd.drawRectangle, lcd.drawLine
local disk, circle, text, number = lcd.drawFilledCircle, lcd.drawCircle, lcd.drawText, lcd.drawNumber
local triangle = lcd.drawFilledTriangle
local solid, center, rightAlign = SOLID or 0, CENTER or CENTERED or 0, RIGHT or 0
local small, large = SMLSIZE or 0, DBLSIZE or MIDSIZE or 0
local medium = scale >= 0.8 and (MIDSIZE or 0) or 0
local game, colors, hazardColor, hazardShade, hazardGlint, bonusColor, stars
-- BEGIN STANDALONE
local titleFont = scale >= 0.9 and (XXLSIZE or XLSIZE or large) or large
local readSource = getSourceValue or getValue
local xSource, ySource, actionSource, actionDown, throttleOnRight
-- END STANDALONE
local pendingSound, nextSoundAt
local sounds = {
    start  = { frequency = 830, beepMs = 70, priority = 3 },
    pack   = { frequency = 1250, beepMs = 73, priority = 2 },
    shield = { frequency = 1130, beepMs = 73, priority = 2 },
    slow   = { frequency = 810, beepMs = 100, priority = 2 },
    level  = { frequency = 990, beepMs = 70, priority = 1 },
    life   = { frequency = 1440, beepMs = 115, priority = 3 },
    gravwarn = { frequency = 600, beepMs = 76, priority = 3 },
    gravity = { frequency = 290, beepMs = 125, priority = 3 },
    ["break"] = { frequency = 560, beepMs = 85, priority = 4 },
    hit    = { frequency = 330, beepMs = 105, priority = 4 },
    bomb   = { frequency = 230, beepMs = 135, priority = 4 },
    over   = { frequency = 185, beepMs = 220, priority = 5 },
}

local function clamp(value, low, high) return max(low, min(high, value)) end

local function wellEase(progress)
    progress = clamp(progress, 0, 1)
    return progress * progress * (3 - 2 * progress)
end

local function wellDepth(ship)
    if ship.phase == "charge" then
        local charging = 1 - ship.timer / shipSpecs[GRAVITOR].charge
        return wellEase((charging - 0.20) / 0.80)
    end
    if ship.phase == "active" then
        local pulse = 1
        if ship.well.surge then pulse = 1 - 0.20 * abs(ship.timer % 56 - 28) / 28 end
        return pulse * wellEase(ship.timer / 25)
    end
    return 0
end

local function wellCoreY(ship, depth)
    local drop = min(px(55), max(0, bottom - ship.radius - ship.y))
    return ship.y + drop * depth
end

local function gravityDepth(well, distanceSq)
    local reach = well.reach
    if distanceSq >= reach * reach then return 0 end
    local distance = sqrt(distanceSq)
    local core = max(0, 1 - distance / (well.coreReach or reach))
    local depth = core * (0.54 + 0.46 * core)
    -- The major well trades a small share of the core taper for a long, gentle pull.
    if well.tailWeight then depth = depth * (1 - well.tailWeight) + (1 - distance / reach) * well.tailWeight end
    return depth
end

-- BEGIN STANDALONE
local localization = {}
do
    local nativeText, catalog, glyphs = text
    local nativeLocales = " cz da de es fi fr hu it nl pl pt se sk "
    local glyphLocales = " cn jp ko ru tw ua "
    local aliases = { cs = "cz", ja = "jp", sv = "se", uk = "ua", zh = "cn",
        ["zh-hans"] = "cn", ["zh-hant"] = "tw", ["zh-tw"] = "tw", ["zh-hk"] = "tw", ["zh-mo"] = "tw" }
    local character = "[\0-\127\194-\244][\128-\191]*"
    local nonAscii = "[\128-\255]"
    local fontMask, rgbMask = 0x0F00, 0xFFFF8000

    local function readPack(name)
        local opened, chunk = pcall(loadScript, "/SCRIPTS/UltraDot/locales/" .. name .. ".lua", "tx")
        if not opened or type(chunk) ~= "function" then return end
        local ok, pack = pcall(chunk)
        if ok and type(pack) == "table" then return pack end
    end

    local function menuLocale()
        local ok, settings = pcall(getGeneralSettings)
        if not ok or type(settings) ~= "table" or type(settings.language) ~= "string" then return end
        local tag = string.gsub(string.lower(settings.language), "_", "-")
        local base = string.match(tag, "^(%a+)")
        return aliases[tag] or aliases[base] or base
    end

    local function alignX(x, width, flags)
        if flags & rightAlign ~= 0 then return x - width end
        if flags & center ~= 0 then return x - floor(width / 2) end
        return x
    end

    local function drawHotLabel(x, y, key, flags)
        local mask = glyphs["@" .. key]
        if type(mask) ~= "string" or #mask < 5 then return false end
        local w, hi, h, hh = string.byte(mask, 1, 4)
        w, h = w + (hi << 8), h + (hh << 8)
        if w < 1 or h < 1 or w > W or h > 16 or #mask ~= 4 + w * h then return false end
        lcd.drawBitmapPattern(mask, alignX(x, w, flags), y, flags & rgbMask)
        return true
    end

    local function drawGlyphs(x, y, value, flags, limit)
        local width = 0
        for c in string.gmatch(value, character) do
            local glyph = glyphs[c]
            if not glyph then return false end
            width = width + string.byte(glyph, 1)
        end
        local font = flags & fontMask
        local zoom = large ~= 0 and font == large and width * 2 <= limit and 2 or 1
        if width * zoom > limit then return false end
        x = alignX(x, width * zoom, flags)
        local color = flags & rgbMask
        for c in string.gmatch(value, character) do
            local glyph = glyphs[c]
            for i = 2, #glyph, 4 do
                local gx, gy, w, h = string.byte(glyph, i, i + 3)
                fill(x + gx * zoom, y + gy * zoom, w * zoom, h * zoom, color)
            end
            x = x + string.byte(glyph, 1) * zoom
        end
        return true
    end

    function localization.format(key, argument)
        local value = catalog and catalog[key] or key
        return string.format(value, argument)
    end

    function localization.fit(x, y, key, flags, width, argument)
        if catalog then
            local value, fallback = catalog[key] or key, key
            if argument ~= nil then value, fallback = string.format(value, argument), string.format(key, argument) end
            if glyphs and string.find(value, nonAscii) then
                if drawGlyphs(x, y, value, flags, width or W) then return end
                value = fallback
            end
            if width and lcd.sizeText and lcd.sizeText(value, flags) > width then
                flags = (flags & ~fontMask) | small
            end
            nativeText(x, y, value, flags)
        else
            nativeText(x, y, argument ~= nil and string.format(key, argument) or key, flags)
        end
    end

    local function translatedText(x, y, key, flags)
        if glyphs and lcd.drawBitmapPattern and drawHotLabel(x, y, key, flags) then return end
        localization.fit(x, y, key, flags)
    end

    function localization.configure()
        catalog, glyphs, text = nil, nil, nativeText
        local locale = menuLocale()
        if not locale then return end
        local token = " " .. locale .. " "
        local needsGlyphs = string.find(glyphLocales, token, 1, true)
        if not needsGlyphs and not string.find(nativeLocales, token, 1, true) then return end
        local pack = readPack(locale)
        if not pack then return end
        if needsGlyphs then
            glyphs = readPack(locale .. (scale >= 0.85 and "-13" or "-10"))
            if not glyphs then return end
        end
        catalog, text = pack, translatedText
    end
end

local function source(name, physicalSwitch)
    local id = _ENV["MIXSRC_" .. string.upper(name)]
    if type(id) == "number" and id > 0 then return id, true end
    if getSourceIndex then
        id = getSourceIndex(string.upper(name))
        if type(id) == "number" and id > 0 then return id, true end
    end
    local info = getFieldInfo and getFieldInfo(name)
    local description = physicalSwitch and "Switch " .. string.upper(string.sub(name, 2))
    if info and type(info.id) == "number" and info.id > 0 and (not physicalSwitch or info.desc == description) then
        return info.id
    end
end

local function axis(id)
    local value = id and readSource and readSource(id)
    return type(value) == "number" and value or 0
end

local function configureRightStick(mode)
    local throttle = mode == 1 or mode == 3
    local x = source((mode == 3 or mode == 4) and "rud" or "ail")
    local y = source(throttle and "thr" or "ele")
    if not (x and y and readSource) then return false end
    xSource, ySource, throttleOnRight = x, y, throttle
    game.stickMode = mode
    return true
end

local function springSource(name, radio, earlyMetadata, preferred)
    local id, canonical = source(name, true)
    if not id or type(readSource(id)) ~= "number" then return end
    local info = getSwitchInfo and (canonical or not earlyMetadata) and getSwitchInfo(id)
    if type(info) == "table" then
        if info.isCustomisableSwitch then return end
        -- These factory spring switches shipped with 2POS metadata.
        local stockTwoPosition = preferred and info.type == 2 and
            (radio == "tx16smk3" or radio == "t15pro" and earlyMetadata)
        if info.type == 1 or stockTwoPosition then return id end
    elseif preferred and (not getSwitchInfo or earlyMetadata) then
        return id
    end
end

local function configureAction(radio, earlyMetadata, preferred)
    actionSource = preferred and springSource(preferred, radio, earlyMetadata, true)
    local name = preferred
    if not actionSource then
        for i = 1, #springCandidates do
            local candidate = springCandidates[i]
            if candidate ~= preferred then
                actionSource = springSource(candidate, radio, earlyMetadata)
                if actionSource then name = candidate; break end
            end
        end
    end
    game.actionLabel = actionSource and string.upper(name) .. " / OK" or "OK"
    actionDown = axis(actionSource) > 512
end

local preflight = {}
do
    local function moduleIsOff(slot)
        local module = model.getModule(slot)
        return type(module) == "table" and module.Type == 0
    end

    function preflight.rfIsOff()
        for slot = 0, 1 do
            local ok, off = pcall(moduleIsOff, slot)
            if not ok or not off then return false end
        end
        return true
    end

    local function versionPart(value)
        return type(value) == "number" and value >= 0 and math.tointeger(value) ~= nil
    end

    function preflight.versionVerified(major, minor, revision, osName)
        return (osName == nil or osName == "EdgeTX") and versionPart(major) and versionPart(minor) and versionPart(revision)
    end

    function preflight.firmwareAtLeast(major, minor, revision, minimumRevision)
        return major > 2 or major == 2 and (minor > 12 or minor == 12 and revision >= minimumRevision)
    end

    function preflight.blockForRf()
        game.screen, game.blockKind = "blocked", "rf"
        game.block = "Turn Internal and External RF off, then reopen Ultra Dot."
        game.rfConfirmedOff, pendingSound = false, nil
    end

    function preflight.isLongOk(event)
        return EVT_VIRTUAL_ENTER_LONG ~= nil and event == EVT_VIRTUAL_ENTER_LONG
            or EVT_ENTER_LONG ~= nil and event == EVT_ENTER_LONG
    end
end

local scoreStore = {}
do
    local function validBest(level)
        return type(level) == "number" and math.tointeger(level) ~= nil and level >= 0 and level <= 999999
    end

    local function checkedRecord(ok, record)
        if ok and type(record) == "table" then
            if record.status == "ready" and validBest(record.best) or record.status == "blocked" then return record end
        end
        return { status = "blocked", reason = "Score storage is unavailable." }
    end

    function scoreStore.open()
        local loaded, chunk = pcall(loadScript, "/SCRIPTS/UltraDot/scores.lua", "tx")
        if loaded and type(chunk) == "function" then
            local ran, api = pcall(chunk)
            if ran and type(api) == "table" and type(api.open) == "function"
                and type(api.save) == "function" and type(api.reset) == "function" then
                game.scoreApi = api
                return checkedRecord(pcall(api.open))
            end
        end
        return { status = "blocked", reason = "Score module is unavailable." }
    end

    function scoreStore.hold(record)
        game.scores, game.scoreConfirm, game.pendingScoreHold = record, false, nil
        game.screen, game.blockKind, game.blockFrame = "blocked", "score", nil
        pendingSound = nil
    end

    function scoreStore.reset()
        local ok, record = pcall(game.scoreApi.reset, game.scores)
        record = checkedRecord(ok, record)
        scoreStore.hold(record)
        if record.status == "ready" then
            game.blockKind = "score-reset"
        end
    end

    function scoreStore.save()
        local ok, saved = pcall(game.scoreApi.save, game.scores, game.best)
        if not ok then
            game.pendingScoreHold = checkedRecord(false)
        elseif game.scores.status == "blocked" then
            game.pendingScoreHold = game.scores
        elseif saved == true and game.scores.best == game.best then
            game.savedBest = game.best
        end
    end
end

local function saveBest()
    if game.savedBest ~= game.best and not game.pendingScoreHold then scoreStore.save() end
end

local function initSounds()
    pendingSound, nextSoundAt = nil, 0
    if not (playFile and fstat) then return end
    for name, effect in pairs(sounds) do
        local path = "/SCRIPTS/UltraDot/sfx/" .. name .. ".wav"
        local info = fstat(path)
        effect.path, effect.sampleTicks = nil, nil
        if info and info.size > 44 then
            -- The shipped WAVs have a 44-byte header and 640 PCM bytes per 10 ms.
            effect.path = path
            effect.sampleTicks = (info.size - 44 + 639) // 640
        end
    end
end

-- END STANDALONE

local function cue(name)
    local effect = sounds[name]
    if not pendingSound or effect.priority >= pendingSound.priority then pendingSound = effect end
end

local function playSound(now)
    if not pendingSound or now < nextSoundAt then return end
    local effect = pendingSound
    pendingSound = nil
    -- Keep a single pending game cue and let EdgeTX mix its own alerts normally.
    if effect.path then
        playFile(effect.path)
        nextSoundAt = now + effect.sampleTicks + 2
    elseif playTone then
        playTone(effect.frequency, effect.beepMs, 0)
        nextSoundAt = now + (effect.beepMs + 9) // 10
    end
end

local function targetLevel(level)
    game.level = level
    game.spawnInterval = 16.5 + 59.5 * 0.875 ^ (level - 1)
    game.speed = (1.14 + 3.87 * (level - 1) / (level + 20)) * scale
    game.volleyEvery = 120 + 190 * 0.90 ^ (level - 1)
    game.shipEvery = 210 + 138 * 0.91 ^ (level - 1)
    if level > game.best then game.best, game.newBest = level, true end
end

local function allocateHazards()
    game.hazards, game.ships = {}, {}
    for i = 1, MAX_OBJECTS do game.hazards[i] = {} end
end

local function start(now)
    game.screen, game.level, game.lives = "play", 1, 3
    game.gravityReach, game.gravityMajorReach = gravityReach, bendingWell.reach
    game.x, game.y, game.count, game.shipCount = cx, cy, 0, 0
    game.driveX, game.driveY = 0, 0
    game.shield, game.bombs, game.slow, game.grace = false, 0, 0, 0
    game.age, game.ticks, game.bonusKind, game.nextBonus = 0, 0, nil, 570
    game.spawnIn, game.volleyIn, game.bonusIndex = 20, 220, 0
    game.shipIn, game.shipLaunches, game.wellLaunches = 270, 0, 0
    game.shipCycleIndex, game.nextShipIntroduction, game.advancedWellSeen = 1, 1, false
    game.patternWait, game.sectorPulse, game.blastUntil = 0, 0, nil
    game.actionShip, game.projectile = nil, nil
    game.flash, game.flashKind, game.notice, game.noticeUntil = 0, nil, nil, 0
    game.last, game.rateStart, game.rateFrames, game.rate = now, now, 0, 0
    game.newBest = false
    targetLevel(1)
    saveBest()
    cue("start")
end

local function removeHazard(index)
    local pool, count = game.hazards, game.count
    local removed = pool[index]
    if removed == game.actionShip then
        game.actionShip, game.patternWait = nil, 50
    elseif removed == game.projectile then
        game.projectile, game.patternWait = nil, 50
    end
    local slot = removed.shipIndex
    if slot then
        local last = game.ships[game.shipCount]
        game.ships[slot], last.shipIndex = last, slot
        game.ships[game.shipCount] = nil
        game.shipCount = game.shipCount - 1
        removed.shipIndex = nil
    end
    pool[index], pool[count] = pool[count], removed
    game.count = count - 1
end

local function edges(side, lane)
    if side <= 2 then
        return side == 1 and left or right, top + lane * (bottom - top), side == 1 and 1 or -1, 0
    end
    return left + lane * (right - left), side == 3 and top or bottom, 0, side == 3 and 1 or -1
end

local function spawn(kind, side, lane, drift, delay, speedFactor)
    if game.count == MAX_OBJECTS then return end
    local x, y, nx, ny = edges(side, lane)
    local speed = game.speed * speedFactor
    local item = game.hazards[game.count + 1]
    item.x, item.y = x, y
    item.vx, item.vy = (nx + ny * drift) * speed, (ny + nx * drift) * speed
    item.kind, item.radius = kind, hazardRadius[kind]
    item.delay, item.age, item.nx, item.ny = delay, 0, nx, ny
    item.aimX, item.shipIndex, item.turnUsed, item.trailAt = nil, nil, 0, nil
    game.count = game.count + 1
    if shipSpecs[kind] then
        game.shipCount = game.shipCount + 1
        game.ships[game.shipCount], item.shipIndex = item, game.shipCount
        local travel = nx ~= 0 and px(78) or px(66)
        if kind == GRAVITOR then
            travel = nx ~= 0 and px(124) or px(92)
            item.coreY = nil
            game.wellLaunches = game.wellLaunches + 1
            item.well = game.wellLaunches % 2 == 1 and steadyWell or surgeWell
            if game.level >= 7 and (not game.advancedWellSeen or game.wellLaunches % 3 == 0) then
                item.well, game.advancedWellSeen = bendingWell, true
            end
        end
        item.phase, item.timer = "approach", travel / speed
    end
end

local function scatter()
    local level = game.level
    local side, lane, roll = random(4), random(7, 93) / 100, random(100)
    if level >= 2 and roll <= (level >= 4 and 27 or 32) then
        spawn(COMET, side, lane, (random(2) == 1 and -1 or 1) * 0.53, 22, 0.79)
    else
        if roll >= 73 then
            local position, lo, hi = game.y, top, bottom
            if side > 2 then position, lo, hi = game.x, left, right end
            lane = clamp((position - lo) / (hi - lo) + (random(-15, 15) / 100), 0.06, 0.94)
        end
        spawn(ION, side, lane, random(-17, 17) / 100, 16, 1.20)
    end
end

local volleyWarning, volleySpacing = 40, 28
local clockwiseEdges = { 1, 3, 2, 4 }

local function volley()
    local playerX, playerY = game.x, game.y
    local first = random(4) - 1
    local turn = random(2) == 1 and -1 or 1
    local shots = game.level >= 8 and 3 or 2
    for i = 0, shots - 1 do
        if game.count == MAX_OBJECTS then break end
        local side = clockwiseEdges[(first + i * turn) % 4 + 1]
        local lane = random(14, 86) / 100
        local x, y = edges(side, lane)
        local dx, dy = playerX - x, playerY - y
        if dx * dx + dy * dy < px(104) ^ 2 then
            local nearerStart = (side <= 2 and playerY < cy) or (side > 2 and playerX < cx)
            lane = nearerStart and 0.93 or 0.07
            x, y = edges(side, lane)
            dx, dy = playerX - x, playerY - y
        end

        -- Miss the player's starting point on purpose and place each path on a different side of it.
        local distance = sqrt(dx * dx + dy * dy)
        local offset = (i % 2 == 0 and 1 or -1) * px(random(24, 44))
        local aimX = clamp(playerX - dy * offset / distance, left + px(9), right - px(9))
        local aimY = clamp(playerY + dx * offset / distance, top + px(9), bottom - px(9))
        dx, dy = aimX - x, aimY - y
        distance = sqrt(dx * dx + dy * dy)
        local speedFactor = random(88, 104) / 100
        spawn(GATE, side, lane, 0, volleyWarning + i * volleySpacing, speedFactor)
        local item = game.hazards[game.count]
        item.nx, item.ny = dx / distance, dy / distance
        item.vx, item.vy = item.nx * game.speed * speedFactor, item.ny * game.speed * speedFactor
    end
end

local function sendShip()
    if game.shipCount >= 2 or game.count == MAX_OBJECTS then return end
    if game.level == 1 and game.shipLaunches >= 2 then return end
    local kind = shipIntroductions[game.nextShipIntroduction]
    if kind and game.level >= shipUnlock[kind] then
        game.nextShipIntroduction = game.nextShipIntroduction + 1
    else
        repeat
            kind = shipCycle[game.shipCycleIndex]
            game.shipCycleIndex = game.shipCycleIndex % #shipCycle + 1
        until game.level >= shipUnlock[kind]
    end
    game.shipLaunches = game.shipLaunches + 1
    local side, lane, drift = random(4), random(26, 74) / 100, random(-14, 14) / 100
    if kind == GRAVITOR or kind == MINE then
        local lo, hi, player = left, right, game.x
        if side <= 2 then lo, hi, player = top, bottom, game.y end
        local offset = px(random(34, 66))
        local target = player + (random(2) == 1 and offset or -offset)
        lane = clamp((target - lo) / (hi - lo), 0.20, 0.80)
    end
    spawn(kind, side, lane, drift, 32, shipSpecs[kind].speed)
end

local function spawnProjectile(ship)
    if game.count == MAX_OBJECTS then return end
    local r = hazardRadius[LANCE]
    local offset = ship.radius + r + px(1)
    local x, y = ship.x + ship.aimX * offset, ship.y + ship.aimY * offset
    local dx, dy = game.x - x, game.y - y
    if dx * dx + dy * dy < safeMuzzleRange or x < left or x > right or y < top or y > bottom then return end

    local speed = 3.1 * scale + 0.11 * game.speed
    local item = game.hazards[game.count + 1]
    item.x, item.y = x, y
    item.vx, item.vy = ship.aimX * speed, ship.aimY * speed
    item.kind, item.radius, item.delay, item.age, item.sourceKind = LANCE, r, 0, 0, ship.kind
    item.aimX, item.shipIndex, item.trailAt = nil, nil, nil
    game.count = game.count + 1
    game.projectile = item
end

local function canStartPattern()
    -- Give players one new pattern to read at a time, even while a bolt is in flight.
    return game.patternWait <= 0 and not game.actionShip and not game.projectile
end

local function bearingToPlayer(ship, minimum)
    local dx, dy = game.x - ship.x, game.y - ship.y
    local lengthSq = dx * dx + dy * dy
    if lengthSq == 0 or lengthSq < minimum * minimum then return end
    local length = sqrt(lengthSq)
    return dx / length, dy / length
end

local function lockAction(ship)
    local spec = shipSpecs[ship.kind]
    if spec.range then
        local dx, dy = bearingToPlayer(ship, spec.range)
        if not dx then return end
        ship.aimX, ship.aimY = dx, dy
    end
    ship.phase, ship.timer, game.actionShip = "charge", spec.charge, ship
    ship.blastRadius = spec.blast
    ship.callout, ship.calloutUntil = spec.callout, game.ticks + 100
    if ship.kind == ACE or ship.kind == TRIAD then
        ship.phase, ship.timer = ship.kind == TRIAD and "triadTrack" or "scan", spec.scan
        ship.watchX, ship.watchY, ship.watchVX, ship.watchVY = game.x, game.y, 0, 0
        ship.targetX, ship.targetY = game.x, game.y
        if ship.kind == TRIAD then
            local dx, dy = ship.x - game.x, ship.y - game.y
            -- Start the orbit in the direction with more room to turn.
            ship.stalkSide = dx * (cy - ship.y) - dy * (cx - ship.x) >= 0 and 1 or -1
            ship.vx, ship.vy = 0, 0
        end
    elseif ship.kind == GRAVITOR then
        ship.coreY = ship.y
        ship.callout = ship.well.bends and "DEAD HORIZON" or "GRAVITOR"
        cue("gravwarn")
    end
end

local function endAction(ship)
    ship.phase, ship.aimX = "exit", nil
    game.actionShip, game.patternWait = nil, 50
end

local function trackPlayer(ship)
    ship.watchVX = 0.86 * ship.watchVX + 0.14 * (game.x - ship.watchX)
    ship.watchVY = 0.86 * ship.watchVY + 0.14 * (game.y - ship.watchY)
    ship.watchX, ship.watchY = game.x, game.y
    ship.targetX = clamp(game.x + clamp(ship.watchVX * 25, -px(56), px(56)), left + px(8), right - px(8))
    ship.targetY = clamp(game.y + clamp(ship.watchVY * 25, -px(56), px(56)), top + px(8), bottom - px(8))
end

local function updateAceScan(ship, tempo)
    trackPlayer(ship)
    ship.timer = ship.timer - tempo
    if ship.timer > 0 then return end

    -- Flank toward the player's drift. With no clear drift, take the side with more room.
    local dx, dy = bearingToPlayer(ship, 0)
    if not dx then
        endAction(ship)
        return
    end
    local lx, ly = -dy * px(52), dx * px(52)
    local bias = lx * ship.watchVX + ly * ship.watchVY
    if abs(bias) < px(52) * 0.18 then bias = (cx - ship.x) * lx + (cy - ship.y) * ly end
    local side = bias >= 0 and 1 or -1
    ship.flankX = clamp(ship.x + lx * side, left + px(16), right - px(16))
    ship.flankY = clamp(ship.y + ly * side, top + px(16), bottom - px(16))
    ship.exitVX, ship.exitVY = ship.vx, ship.vy
    ship.phase, ship.timer = "flank", shipSpecs[ACE].flank
    ship.vx, ship.vy = (ship.flankX - ship.x) / ship.timer, (ship.flankY - ship.y) / ship.timer
end

local function updateAceFlank(ship, tempo)
    ship.timer = ship.timer - tempo
    if ship.timer > 0 then return end
    ship.vx, ship.vy = ship.exitVX, ship.exitVY
    local dx, dy = ship.targetX - ship.x, ship.targetY - ship.y
    local distance = sqrt(dx * dx + dy * dy)
    if distance < px(58) then
        endAction(ship)
        return
    end
    ship.aimX, ship.aimY = dx / distance, dy / distance
    ship.phase, ship.timer = "charge", shipSpecs[ACE].charge
end

-- One period of the equal-mass figure eight, sampled with offline RK4.
-- Chenciner and Montgomery: https://annals.math.princeton.edu/articles/12364
local triadPath = {
    0.97000, -0.24309,   1.02153, -0.18413,   1.05553, -0.12312,   1.07479, -0.06158,
    1.08102, 0,   1.07479, 0.06158,   1.05553, 0.12312,   1.02153, 0.18413,
    0.97000, 0.24309,   0.89743, 0.29651,   0.80072, 0.33794,   0.67974, 0.35764,
    0.54051, 0.34526,   0.39505, 0.29606,   0.25481, 0.21482,   0.12410, 0.11237,
    0, 0,   -0.12410, -0.11237,   -0.25481, -0.21482,   -0.39505, -0.29606,
    -0.54051, -0.34526,   -0.67974, -0.35764,   -0.80072, -0.33794,   -0.89743, -0.29651,
    -0.97000, -0.24309,   -1.02153, -0.18413,   -1.05553, -0.12312,   -1.07479, -0.06158,
    -1.08102, 0,   -1.07479, 0.06158,   -1.05553, 0.12312,   -1.02153, 0.18413,
    -0.97000, 0.24309,   -0.89743, 0.29651,   -0.80072, 0.33794,   -0.67974, 0.35764,
    -0.54051, 0.34526,   -0.39505, 0.29606,   -0.25481, 0.21482,   -0.12410, 0.11237,
    0, 0,   0.12410, -0.11237,   0.25481, -0.21482,   0.39505, -0.29606,
    0.54051, -0.34526,   0.67974, -0.35764,   0.80072, -0.33794,   0.89743, -0.29651,
}

local function triadPose(ship, craft)
    local samples = #triadPath / 2
    local stride = samples / triadPeriod
    local phase = (ship.age * stride + craft * (samples / 3)) % samples
    local sample = floor(phase)
    local current, next = 2 * sample + 1, 2 * ((sample + 1) % samples) + 1
    local x, y = triadPath[current], triadPath[current + 1]
    local dx, dy = triadPath[next] - x, triadPath[next + 1] - y
    local fraction = phase - sample
    return (x + dx * fraction) * triadOrbit, (y + dy * fraction) * triadOrbit, dx * stride * triadOrbit, dy * stride * triadOrbit
end

local function triadContact(ship, x, y)
    local hx, hy = ship.x, ship.y
    if hx < left or hx > right or hy < top or hy > bottom then return false end
    local reach = triadHull + playerRadius - 1
    if abs(x - hx) > ship.radius + playerRadius or abs(y - hy) > ship.radius + playerRadius then return false end
    for craft = 0, 2 do
        local dx, dy = triadPose(ship, craft)
        local sx, sy = hx + dx, hy + dy
        local gx, gy = x - sx, y - sy
        if sx >= left and sx <= right and sy >= top and sy <= bottom and gx * gx + gy * gy < reach * reach then
            return true
        end
    end
    return false
end

local function stalkTriad(ship)
    local margin = px(52)
    local anchorX = clamp(game.x + ship.watchVX * 7, left + margin, right - margin)
    local anchorY = clamp(game.y + ship.watchVY * 7, top + margin, bottom - margin)
    local dx, dy = ship.x - anchorX, ship.y - anchorY
    local distance = sqrt(dx * dx + dy * dy)
    if distance < 1 then dx, dy, distance = -ship.nx, -ship.ny, 1 end
    local radial = clamp((px(102) - distance) * 0.045, -1.25 * scale, 1.85 * scale)
    local tangent = ship.stalkSide * 1.65 * scale
    local vx, vy = (dx * radial - dy * tangent) / distance, (dy * radial + dx * tangent) / distance
    local pad = px(20)
    ship.vx = clamp(vx, left + pad - ship.x, right - pad - ship.x)
    ship.vy = clamp(vy, top + pad - ship.y, bottom - pad - ship.y)
end

local function updateTriad(ship, tempo)
    local phase = ship.phase
    if phase == "triadTrack" then
        trackPlayer(ship)
        stalkTriad(ship)
    end
    ship.timer = ship.timer - tempo
    if ship.timer > 0 then return end
    if phase == "triadTrack" then
        local dx, dy = ship.targetX - ship.x, ship.targetY - ship.y
        local distance = sqrt(dx * dx + dy * dy)
        if distance < px(58) then
            endAction(ship)
            return
        end
        ship.aimX, ship.aimY = dx / distance, dy / distance
        ship.vx, ship.vy = 0, 0
        ship.diveDistance = distance + px(24)
        ship.phase, ship.timer = "triadLock", shipSpecs[TRIAD].charge
    elseif phase == "triadLock" then
        local speed = 3.05 * scale + 0.08 * game.speed
        ship.vx, ship.vy = ship.aimX * speed, ship.aimY * speed
        ship.phase, ship.timer = "triadDive", ship.diveDistance / speed
    else
        endAction(ship)
    end
end

local function updateShips(tempo)
    for i = 1, game.shipCount do
        local ship = game.ships[i]
        local phase, kind = ship.phase, ship.kind
        if phase == "ready" then
            ship.timer = ship.timer - tempo
            if ship.timer <= 0 then
                ship.phase = "exit"
            elseif (game.level == 1 or game.volleyIn > 0) and canStartPattern() then
                lockAction(ship)
            end
        elseif kind == TRIAD and (phase == "triadTrack" or phase == "triadLock" or phase == "triadDive") then
            updateTriad(ship, tempo)
        elseif phase == "scan" then
            updateAceScan(ship, tempo)
        elseif phase == "flank" then
            updateAceFlank(ship, tempo)
        elseif kind == GRAVITOR and (phase == "charge" or phase == "active") then
            ship.timer = ship.timer - tempo
            if ship.timer <= 0 then
                if phase == "charge" then
                    ship.phase, ship.timer = "active", ship.well.duration
                    cue("gravity")
                else
                    endAction(ship)
                end
            end
            ship.coreY = ship.phase ~= "exit" and wellCoreY(ship, wellDepth(ship)) or nil
        elseif phase == "charge" and not shipSpecs[kind].blast then
            if kind == LANCER and ship.timer > shipSpecs[LANCER].locked then
                local dx, dy = bearingToPlayer(ship, 0)
                if dx then ship.aimX, ship.aimY = dx, dy end
            end
            ship.timer = ship.timer - tempo
            if ship.timer <= 0 then
                if kind == LANCER or kind == ACE then
                    spawnProjectile(ship)
                    endAction(ship)
                else
                    local speed = 4.05 * scale + 0.11 * game.speed
                    ship.phase, ship.vx, ship.vy = "active", ship.aimX * speed, ship.aimY * speed
                end
            end
        end
    end
end

local function toast(message)
-- BEGIN STANDALONE
    local level = string.match(message, "^SECTOR (%d+)$")
    if level then message = localization.format("SECTOR %d", tonumber(level)) end
-- END STANDALONE
    game.notice, game.noticeUntil = message, game.ticks + 120
end

local function flash(kind, duration, wide)
    game.flash, game.flashDuration, game.flashKind, game.flashWide = duration, duration, kind, wide
    game.flashX, game.flashY = game.x, game.y
end

local function deployBomb()
    if game.bombs == 0 then return end
    game.bombs, game.count, game.shipCount = game.bombs - 1, 0, 0
    game.actionShip, game.projectile = nil, nil
    game.blastUntil = nil
    game.spawnIn = max(37, game.spawnIn)
    game.volleyIn = max(55, game.volleyIn)
    game.shipIn, game.patternWait = max(90, game.shipIn), 0
    flash(BOMB, 28, true)
    toast("SCREEN CLEAR")
    cue("bomb")
end

local function dropBonus()
    game.bonusIndex = game.bonusIndex + 1
    local kind = (game.bonusIndex - 1) % 3 + 1
    if game.bombs == 2 and kind == BOMB then kind = SLOW end
    if game.shield and kind == SHIELD then kind = BOMB end
    local x, y
    for _ = 1, 6 do
        x = left + (right - left) * random(14, 86) / 100
        y = top + (bottom - top) * random(14, 86) / 100
        if abs(x - game.x) + abs(y - game.y) > px(62) then break end
    end
    game.bonusKind, game.bonusX, game.bonusY, game.bonusUntil = kind, x, y, game.ticks + 465
end

local function collectBonus(kind)
    game.bonusKind = nil
    flash(kind, 17)
    if kind == BOMB then
        game.bombs = min(2, game.bombs + 1)
        toast("BOMB READY")
        cue("pack")
    elseif kind == SHIELD then
        game.shield = true
        toast("SHIELD ON")
        cue("shield")
    else
        game.slow = 270
        toast("TIME SLOWED")
        cue("slow")
    end
end

local function hit(now)
    if game.shield then
        game.shield, game.grace = false, 68
        flash(SHIELD, 18)
        toast("SHIELD BROKEN")
        cue("break")
        return
    end
    game.lives, game.grace = game.lives - 1, 125
    flash(nil, 18)
    if game.lives > 0 then
        cue("hit")
    else
        game.screen, game.retryAt = "over", now + 40
        saveBest()
        cue("over")
    end
end

local function rememberBend(item, blue)
    local elapsed = item.trailAt and game.ticks - item.trailAt or trailFade
    if elapsed < trailSample then return end
    local x, y = floor(item.x), floor(item.y)
    if x < left or x > right or y < top or y > bottom then return end
    local trail = item.trail or {}
    if elapsed >= trailFade then trail[1], trail[3], trail[5] = nil, nil, nil end
    trail[1], trail[2], trail[3], trail[4], trail[5], trail[6] = x, y, trail[1], trail[2], trail[3], trail[4]
    item.trail, item.trailAt, item.trailBlue = trail, game.ticks, blue
end

local function bendHazard(item, field, tempo)
    local dx, dy = field.x - item.x, field.y - item.y
    local well = field.well
    local depth = gravityDepth(well, dx * dx + dy * dy)
    if depth == 0 then return tempo end
    local movement = tempo * (1 - well.hazardDrag * depth)
    local used = item.turnUsed or 0
    local remaining = well.turnLimit - used
    if remaining <= 0 then return movement end
    dy = (field.coreY or field.y) - item.y
    local coreDistanceSq = dx * dx + dy * dy
    local vx, vy = item.vx, item.vy
    local speedSq = vx * vx + vy * vy
    if speedSq == 0 or coreDistanceSq == 0 then return movement end
    -- The radial force has its strongest bite near the core. Rotate the nominal velocity
    -- without shrinking it so a purple field only slows travel within its reach.
    local force = well.hazardTurn * depth * (0.55 + 0.45 * depth)
    local turn = clamp((vx * dy - vy * dx) * force * tempo / sqrt(speedSq * coreDistanceSq), -remaining, remaining)
    local unit = 1 / sqrt(1 + turn * turn)
    item.vx, item.vy = (vx - vy * turn) * unit, (vy + vx * turn) * unit
    item.turnUsed = used + abs(turn)
    if abs(turn) >= (well.bends and 0.0024 or 0.004) then rememberBend(item, well.bends) end
    return movement
end

local function advanceBlast(ship, tempo)
    -- The fuse counts real play seconds. Slow still reduces the pursuer's movement.
    ship.timer = ship.timer - 1
    if ship.kind == MINE then return 0 end

    local dx, dy = game.x - ship.x, game.y - ship.y
    local distance = sqrt(dx * dx + dy * dy)
    if distance == 0 then return 0 end

    local speed = (0.56 + 0.88 * clamp(ship.timer / 27, 0, 1)) * scale
    local velocity = min(speed / distance, 1 / tempo)
    ship.vx, ship.vy = dx * velocity, dy * velocity
    return tempo
end

local blastFlashTicks = 18

local function resolveBlast(now)
    local ship = game.actionShip
    if not ship or ship.phase ~= "charge" or ship.timer > 0 then return end
    local radius = ship.blastRadius
    if not radius then return end

    local dx, dy = game.x - ship.x, game.y - ship.y
    game.blastX, game.blastY = floor(ship.x), floor(ship.y)
    game.blastRadius, game.blastKind, game.blastUntil = radius, ship.kind, game.ticks + blastFlashTicks
    for i = 1, game.count do
        if game.hazards[i] == ship then
            removeHazard(i)
            break
        end
    end
    cue("bomb")
    if game.grace == 0 and dx * dx + dy * dy <= radius * radius then hit(now) end
end

local function advanceHazards(tempo, now)
    local i, count = 1, game.count
    local x, y = game.x, game.y
    local field = game.actionShip
    if not (field and field.kind == GRAVITOR and field.phase == "active") then field = nil end
    while i <= count do
        local item = game.hazards[i]
        if item.delay > 0 then
            item.delay = item.delay - tempo
            i = i + 1
        else
            item.age = item.age + tempo
            local movement = tempo
            local blast = shipSpecs[item.kind] and shipSpecs[item.kind].blast
            if item.shipIndex then
                local phase = item.phase
                if phase == "approach" then
                    movement = min(tempo, item.timer)
                    item.timer = item.timer - movement
                    if item.timer <= 0 then item.phase, item.timer = "ready", 205 end
                elseif phase == "flank" then
                    movement = min(tempo, item.timer)
                elseif phase == "charge" and blast then
                    movement = advanceBlast(item, tempo)
                elseif phase == "ready" or phase == "scan" or phase == "charge" or (phase == "active" and item.kind == GRAVITOR) then
                    movement = 0
                end
            elseif field and field == game.actionShip and item.kind ~= LANCE then
                movement = bendHazard(item, field, tempo)
            end
            local hx, hy = item.x + item.vx * movement, item.y + item.vy * movement
            item.x, item.y = hx, hy
            local r = item.radius
            -- An active gravity well lasts until its own timer expires.
            local expired = item.age > 580 and item ~= field
            if hx < left - r or hx > right + r or hy < top - r or hy > bottom + r or expired then
                removeHazard(i)
                count = count - 1
            else
                local contact = false
                if not blast and game.grace == 0 then
                    if item.kind == TRIAD then
                        contact = triadContact(item, x, y)
                    else
                        local reach = r + playerRadius - 1
                        if item.kind == GRAVITOR and item.phase == "active" then reach = reach + px(3) end
                        local dx, dy = x - hx, y - (item.kind == GRAVITOR and item.coreY or hy)
                        contact = dx * dx + dy * dy < reach * reach
                    end
                end
                if contact then
                    removeHazard(i)
                    count = count - 1
                    hit(now)
                    if game.screen ~= "play" then return end
                else
                    i = i + 1
                end
            end
        end
    end
end

local function movePlayer(vx, vy, tempo)
    local ship = game.actionShip
    if ship and ship.kind == GRAVITOR and ship.phase == "active" then
        local dx, dy = ship.x - game.x, ship.y - game.y
        local well = ship.well
        local depth = gravityDepth(well, dx * dx + dy * dy)
        if depth > 0 then
            local pulse = 1
            if well.surge then pulse = 1 - 0.40 * abs(ship.timer % 56 - 28) / 28 end
            local thrust = 1 - well.drag * depth * tempo
            vx, vy = vx * thrust, vy * thrust
            dy = (ship.coreY or ship.y) - game.y
            local coreDistanceSq = dx * dx + dy * dy
            if coreDistanceSq > 0 then
                local force = well.pull * scale * tempo * pulse * depth * (0.4 + 0.6 * depth)
                -- Preserve a climb out when the stick points directly away from the core.
                local pull = min(force, playerSpeed * thrust - 0.50 * scale) / sqrt(coreDistanceSq)
                vx, vy = vx + dx * pull, vy + dy * pull
            end
        end
    end
    game.x = clamp(game.x + vx, left + playerRadius, right - playerRadius)
    game.y = clamp(game.y + vy, top + playerRadius, bottom - playerRadius)
end

local function step(vx, vy, now)
    game.ticks, game.age = game.ticks + 1, game.age + 1
    if game.grace > 0 then game.grace = game.grace - 1 end
    if game.flash > 0 then game.flash = game.flash - 1 end
    if game.sectorPulse > 0 then game.sectorPulse = game.sectorPulse - 1 end
    local tempo = 1
    if game.slow > 0 then game.slow, tempo = game.slow - 1, 0.48 end
    movePlayer(vx, vy, tempo)
    if game.patternWait > 0 then game.patternWait = game.patternWait - tempo end

    if game.age >= LEVEL_TICKS then
        game.age = 0
        targetLevel(game.level + 1)
        game.sectorPulse = 28
        if game.level % 4 == 1 and game.lives < MAX_LIVES then
            game.lives = game.lives + 1
            toast("EXTRA LIFE")
            cue("life")
        else
            toast("SECTOR " .. game.level)
            cue("level")
        end
        saveBest()
    end

    game.spawnIn, game.volleyIn = game.spawnIn - tempo, game.volleyIn - tempo
    if game.spawnIn <= 0 then
        scatter()
        game.spawnIn = game.spawnInterval
    end
    if game.level >= 2 and game.volleyIn <= 0 and canStartPattern() then
        volley()
        game.volleyIn, game.patternWait = game.volleyEvery, 100
    end
    game.shipIn = game.shipIn - tempo
    if game.shipIn <= 0 then
        sendShip()
        game.shipIn = game.shipEvery
    end
    if game.ticks >= game.nextBonus then
        dropBonus()
        game.nextBonus = game.ticks + 720
    end
    if game.bonusKind then
        local dx, dy = game.x - game.bonusX, game.y - game.bonusY
        local reach = bonusRadius + playerRadius
        if dx * dx + dy * dy <= reach * reach then collectBonus(game.bonusKind)
        elseif game.ticks >= game.bonusUntil then game.bonusKind = nil end
    end
    advanceHazards(tempo, now)
    if game.screen == "play" then resolveBlast(now) end
    if game.screen == "play" and game.shipCount > 0 then
        updateShips(tempo)
    end
end

local function motion(x, y)
    local magnitude = sqrt(x * x + y * y)
    if magnitude <= 72 then return 0, 0 end
    local input = (min(1024, magnitude) - 72) / 952
    local speed = playerSpeed * input * (0.50 + 0.50 * input) / magnitude
    return x * speed, y * speed
end

local function advanceRun(vx, vy, elapsed, now)
    game.driveX, game.driveY = vx, vy
    for _ = 1, elapsed do
        step(vx, vy, now)
        if game.screen == "over" then break end
    end
end

local function initPalette()
    local rgb = lcd.RGB
    colors = {
        ink = rgb(7, 10, 23), panel = rgb(15, 23, 43), blue = rgb(27, 47, 79),
        muted = rgb(119, 151, 183), white = rgb(232, 248, 255), teal = rgb(48, 255, 217),
        blastRed = rgb(255, 57, 48),
        magenta = rgb(255, 58, 155), yellow = rgb(255, 213, 89), red = rgb(255, 108, 83),
        violet = rgb(167, 112, 255), lime = rgb(168, 248, 108), cold = rgb(79, 185, 255),
        star = rgb(44, 65, 96), dimPink = rgb(96, 31, 73), dimTeal = rgb(18, 97, 104),
        rose = rgb(255, 117, 194), amber = rgb(255, 183, 63), gravity = rgb(194, 145, 255),
        surgeGravity = rgb(243, 151, 254), bendGravity = rgb(112, 197, 255),
        dimAmber = rgb(178, 104, 36), dimGravity = rgb(105, 71, 160),
        gravityWire = { rgb(51, 38, 74), rgb(79, 54, 113), rgb(116, 82, 166), rgb(153, 112, 199) },
        bendWire = { rgb(23, 49, 68), rgb(33, 74, 101), rgb(56, 111, 146), rgb(82, 151, 181) },
        horizonWire = { rgb(27, 24, 49), rgb(44, 33, 70), rgb(73, 47, 101) },
        horizonRing = { rgb(76, 36, 114), rgb(161, 84, 232), rgb(255, 167, 79), rgb(255, 237, 218) },
        horizonBlack = rgb(0, 0, 0), horizonHalo = rgb(34, 16, 51),
        ace = rgb(170, 255, 152), dimAce = rgb(82, 152, 108),
    }
    colors.gravityCore = {
        { colors.gravity, colors.dimGravity, colors.white },
        { rgb(171, 137, 218), rgb(89, 66, 134), rgb(202, 204, 234) },
        { rgb(143, 120, 184), rgb(66, 54, 106), rgb(179, 177, 210) },
        { rgb(122, 106, 154), rgb(49, 43, 84), rgb(154, 148, 181) },
    }
    -- A subdued blue skirt and indigo spine, aligned to RGB565 channel steps.
    colors.spaceGlow = { rgb(0, 8, 24), rgb(8, 12, 32) }
    hazardColor = { colors.magenta, colors.red, colors.lime, colors.violet, colors.gravity, colors.amber, colors.rose,
        colors.red, colors.amber, colors.ace }
    hazardShade = {
        [ION] = rgb(172, 42, 105), [COMET] = rgb(166, 53, 57),
        [GATE] = rgb(103, 65, 180), [LANCE] = colors.dimAmber,
    }
    hazardGlint = {
        [ION] = rgb(255, 164, 216), [COMET] = rgb(255, 182, 122),
        [GATE] = rgb(224, 196, 255), [LANCE] = colors.white,
    }
    bonusColor = { colors.yellow, colors.teal, colors.cold }
    stars = {}
    for i = 1, 24 do
        stars[i] = { x = (i * 983 + i * i * 29) % (right - left),
            y = top + (i * 463 + i * i * 17) % (bottom - top), color = i % 5 == 0 and colors.star or colors.blue }
    end
end

local function drawSpaceStrip(across, first, last, low, high, center, radius, color)
    local from = max(low, floor(center - radius + 0.5))
    local to = min(high, floor(center + radius + 0.5))
    if from >= to then return end
    if across then fill(first, from, last - first, to - from, color)
    else fill(from, first, to - from, last - first, color) end
end

local function drawBackdrop(ticks)
    local turn = 2 * math.pi
    local drift = math.sin(ticks % 2600 * (turn / 2600)) * px(38)
    local angle = -0.55 + ticks % 3600 * (turn / 3600)
    local breath = 1 + 0.22 * math.sin(ticks % 1000 * (turn / 1000))
    local sine, cosine = math.sin(angle), math.cos(angle)
    local across = abs(cosine) >= abs(sine)
    local start, stop = across and left or top, across and right + 1 or bottom + 1
    local low, high = across and top or left, across and bottom + 1 or right + 1
    local center, crossCenter = across and cx or cy, across and cy or cx
    local along, cross = across and cosine or sine, across and sine or cosine
    local slope, positionScale = cross / along, 2 / (along * W)
    local fromNormal = (across and 1 or -1) / along
    local count = 14
    local strip = (stop - start) / count
    local radius = px(43) * breath * abs(fromNormal)
    local curl, offset = px(16), px(7) * fromNormal
    local outer, spine = colors.spaceGlow[1], colors.spaceGlow[2]

    -- Follow the dominant axis to cover the visible length with at most 28 short fills.
    -- A shallow bend and a slightly offset spine give the ribbon an uneven profile.
    fill(0, 0, W, H, colors.ink)
    local first = start
    for i = 1, count do
        local last = floor(start + i * strip + 0.5)
        local distance = (first + last) * 0.5 - center
        local position = distance * positionScale
        local curve = curl * position * position
        local middle = crossCenter + distance * slope + (drift + curve) * fromNormal
        local width = radius * (1 - 0.12 * abs(position))
        drawSpaceStrip(across, first, last, low, high, middle, width, outer)
        drawSpaceStrip(across, first, last, low, high, middle + offset, width * 0.43, spine)
        first = last
    end
end

local function stroke(x1, y1, x2, y2, color)
    line(floor(x1), floor(y1), floor(x2), floor(y2), solid, color)
end

local function facet(x1, y1, x2, y2, x3, y3, color)
    triangle(floor(x1), floor(y1), floor(x2), floor(y2), floor(x3), floor(y3), color)
end

local function starfield(ticks)
    local span, drift = right - left, floor(ticks / 8)
    for i = 1, #stars do
        local s = stars[i]
        local x = left + (s.x - drift * (i % 4 == 0 and 2 or 1)) % span
        fill(x, s.y, i % 5 == 0 and px(3) or 1, 1, s.color)
    end
end

local function corners(color)
    local length, thickness = px(12), px(2)
    fill(left, top, length, thickness, color)
    fill(left, top, thickness, length, color)
    fill(right - length + 1, top, length, thickness, color)
    fill(right - thickness + 1, top, thickness, length, color)
    fill(left, bottom - thickness + 1, length, thickness, color)
    fill(left, bottom - length + 1, thickness, length, color)
    fill(right - length + 1, bottom - thickness + 1, length, thickness, color)
    fill(right - thickness + 1, bottom - length + 1, thickness, length, color)
end

local function bonusGlyph(x, y, kind, r)
    local color = bonusColor[kind]
    disk(x, y, r, colors.panel)
    circle(x, y, r, color)
    local a = max(2, floor(r / 2))
    if kind == BOMB then
        fill(x - a, y, a * 2 + 1, 1, color)
        fill(x, y - a, 1, a * 2 + 1, color)
    elseif kind == SHIELD then
        rect(x - a, y - a, a * 2 + 1, a * 2 + 1, color)
    else
        stroke(x - a, y - a, x + a, y + a, color)
        stroke(x + a, y - a, x - a, y + a, color)
    end
end

local wellVertices, wellSegments, wellRim = {}, {}, {}
local horizonGrid, horizonRingStart, horizonRingEnd = {}, {}, {}
do
    local spacing, lattice = 0.12, {}

    local function vertex(x, y, pinned)
        local r = pinned and 1 or sqrt(x * x + y * y)
        local u, v = 0, 0
        if r > 0 then u, v = x / r, y / r end
        local point = { x, y, (1 - r)^1.45, 0, 0, r, v * (3 - 4 * v * v), u * (4 * u * u - 3) }
        wellVertices[#wellVertices + 1] = point
        return point
    end

    local function gridPoint(u, v)
        local key = (u + 8) * 17 + v + 8
        local point = lattice[key]
        if not point then
            point = vertex(u * spacing, v * spacing)
            lattice[key] = point
        end
        return point
    end

    local function join(a, b)
        local distance = (a[6] + b[6]) * 0.5
        local shade = distance > 0.82 and 1 or (distance > 0.40 and 2 or 3)
        wellSegments[#wellSegments + 1] = { a, b, distance, shade }
    end

    -- Make a square grid with its line ends attached to the circular boundary.
    for row = -6, 6, 2 do
        local y = row * spacing
        local edge = sqrt(1 - y * y)
        local horizontal, vertical = vertex(-edge, y, true), vertex(y, -edge, true)
        for column = -8, 8 do
            if abs(column * spacing) < edge and (column % 2 == 0 or abs(column) <= 3) then
                local h, v = gridPoint(column, row), gridPoint(row, column)
                join(horizontal, h)
                join(vertical, v)
                horizontal, vertical = h, v
            end
        end
        join(horizontal, vertex(edge, y, true))
        join(vertical, vertex(y, edge, true))
    end

    for i = 1, 36 do
        local angle = (i - 1) * (2 * math.pi / 36)
        wellRim[i] = { math.cos(angle), math.sin(angle), math.sin(3 * angle), 0, 0, math.cos(3 * angle) }
    end
    for row = 0, 6 do
        for column = 0, 8 do
            local pinned = row == 0 or row == 6 or column == 0 or column == 8
            horizonGrid[#horizonGrid + 1] = { left + column * (right - left) / 8,
                top + row * (bottom - top) / 6, pinned and 0 or 1, 0, 0, 0 }
        end
    end
end

local function projectGravityMesh(x, y, radius, twist, pull, screenDrop, inset, waveSin, waveCos)
    radius = radius - px(1)
    for i = 1, #wellVertices do
        local point = wellVertices[i]
        local u, v, depth, edge = point[1], point[2], point[3], point[6]
        local angle = depth * twist
        local sine, cosine = math.sin(angle), math.cos(angle)
        local sag = depth * pull
        local flex = edge * edge * (inset + point[7] * waveSin + point[8] * waveCos)
        local perspective = (radius - flex) / (1 + 0.40 * sag)
        -- The rim flexes in the plane. Inside, the mesh turns and contracts as it sinks.
        point[4] = x + (u * cosine - v * sine) * perspective
        point[5] = y + (u * sine + v * cosine) * perspective + screenDrop * depth
    end
end

local function drawWellLine(a, b, color)
    local x, y, x2, y2 = a[4], a[5], b[4], b[5]
    local xMin, xMax, yMin, yMax = min(x, x2), max(x, x2), min(y, y2), max(y, y2)
    if xMin < left or xMax > right or yMin < top or yMax > bottom then
        if xMax < left or xMin > right or yMax < top or yMin > bottom then return end
        local dx, dy = x2 - x, y2 - y
        local first, last = 0, 1
        if dx ~= 0 then
            local enters, exits = (left - x) / dx, (right - x) / dx
            first, last = max(first, min(enters, exits)), min(last, max(enters, exits))
        end
        if dy ~= 0 then
            local enters, exits = (top - y) / dy, (bottom - y) / dy
            first, last = max(first, min(enters, exits)), min(last, max(enters, exits))
        end
        if first > last then return end
        x, y, x2, y2 = x + dx * first, y + dy * first, x + dx * last, y + dy * last
    end
    line(floor(x + 0.5), floor(y + 0.5), floor(x2 + 0.5), floor(y2 + 0.5), solid, color)
end

local function drawWellRipple(x, y, rim, inset, waveSin, waveCos, brightness, palette)
    rim = rim - px(1)
    local previous = nil
    local color = palette[brightness]
    for i = 1, #wellRim do
        local point = wellRim[i]
        local wave = point[3] * waveSin + point[6] * waveCos
        local radius = rim - inset - wave
        point[4], point[5] = x + point[1] * radius, y + point[2] * radius
        color = palette[brightness + (wave > 0 and 1 or 0)]
        if previous then drawWellLine(previous, point, color) end
        previous = point
    end
    drawWellLine(previous, wellRim[1], color)
end

local function drawHorizonMesh(ship, depth, coreY)
    local inverse = 1 / (ship.well.radius * ship.well.radius)
    local strength = ship.phase == "active" and (0.19 + 0.68 * depth) or (0.10 + 0.25 * depth)
    local drop = coreY - ship.y
    for i = 1, #horizonGrid do
        local point = horizonGrid[i]
        local dx, dy = point[1] - ship.x, point[2] - ship.y
        local influence = 1 / (1 + (dx * dx + dy * dy) * inverse)
        local bend = influence * strength * point[3]
        local pinch, curl = bend * 0.41, bend * influence * 0.73
        point[4] = point[1] - dx * pinch - dy * curl
        point[5] = point[2] - dy * pinch + dx * curl + drop * bend * influence
        point[6] = influence
    end
    local palette = colors.horizonWire
    for row = 0, 6 do
        for column = 0, 8 do
            local index = row * 9 + column + 1
            local point = horizonGrid[index]
            local tone = point[6] > 0.79 and 3 or (point[6] > 0.50 and 2 or 1)
            if column > 0 and row > 0 and row < 6 then drawWellLine(horizonGrid[index - 1], point, palette[tone]) end
            if row > 0 and column > 0 and column < 8 then drawWellLine(horizonGrid[index - 9], point, palette[tone]) end
        end
    end
end

local function drawHorizonCore(ship, depth, coreY)
    local x, y = floor(ship.x + 0.5), floor(coreY + 0.5)
    local shadow = ship.radius + px(1)
    disk(x, y, shadow + px(4), colors.horizonHalo)
    circle(x, y, shadow + px(2), colors.horizonRing[2])
    disk(x, y, shadow, colors.horizonBlack)
    local radius = shadow + px(8 + 6 * depth)
    local hot = floor(ship.age / 5) % 18
    local first, last = horizonRingStart, horizonRingEnd
    for i = 0, 18 do
        local angle = wellRim[(i * 2) % 36 + 1]
        last[4], last[5] = x + angle[1] * radius, y + angle[2] * radius
        if i > 0 then
            local offset = (i - hot) % 18
            local shade = (offset <= 7 or offset >= 15) and 2 or 1
            if offset <= 3 then shade = offset == 1 and 4 or 3 end
            drawWellLine(first, last, colors.horizonRing[shade])
        end
        first, last = last, first
    end
end

local function drawGravity(ship)
    local x, y = floor(ship.x), floor(ship.y)
    local active = ship.phase == "active"
    local pull = wellDepth(ship)
    local coreY = wellCoreY(ship, pull)
    if ship.well.bends then
        drawHorizonMesh(ship, pull, coreY)
        drawHorizonCore(ship, pull, coreY)
        return
    end
    local ring = ship.well.surge and colors.surgeGravity or colors.gravity
    local palette, dimRim = colors.gravityWire, colors.dimGravity
    local twist, pulse = 0.98, -1
    local inset, waveSin, waveCos = 0, 0, 0
    local elapsed
    if active then
        elapsed = ship.well.duration - ship.timer
        twist = (twist + 0.14 * (1 - abs(elapsed % 54 - 27) / 27)) * wellEase(ship.timer / 25)
        pulse = 0.90 - elapsed % 48 / 55
        local opening = wellEase(1 - elapsed / 48)
        local wave = (px(4) + px(10) * opening) * pull
        inset = (px(7) + px(14) * opening) * pull
        waveSin, waveCos = wave * math.cos(elapsed * 0.18), -wave * math.sin(elapsed * 0.18)
    else
        local charging = 1 - ship.timer / shipSpecs[GRAVITOR].charge
        twist = twist * wellEase((charging - 0.12) / 0.88)
    end
    projectGravityMesh(ship.x, ship.y, ship.well.radius, twist, pull, coreY - ship.y, inset, waveSin, waveCos)
    for i = 1, #wellSegments do
        local segment = wellSegments[i]
        local shade = segment[4]
        if abs(segment[3] - pulse) < 0.08 then shade = shade + 1 end
        drawWellLine(segment[1], segment[2], palette[shade])
    end
    -- The faint outer halo shows where the pull fades to zero.
    circle(x, y, ship.well.reach, palette[1])
    if active then
        drawWellRipple(ship.x, ship.y, ship.well.radius, inset, waveSin, waveCos, pull > 0.3 and 3 or 2, palette)
        circle(floor(ship.x + 0.5), floor(coreY + 0.5), ship.radius + px(3), pull < 0.6 and ring or dimRim)
    else
        circle(x, y, ship.well.radius, palette[2])
    end
end

local function drawBlastShip(item, x, y, r)
    if item.kind == PURSUER then
        disk(x, y, r, colors.blastRed)
        disk(x, y, max(1, r - px(2)), colors.ink)
        local speed = sqrt(item.vx * item.vx + item.vy * item.vy)
        local nx, ny = item.nx, item.ny
        if speed > 0 then nx, ny = item.vx / speed, item.vy / speed end
        local width, tip = px(3), px(4)
        stroke(x - nx * width - ny * width, y - ny * width + nx * width,
            x + nx * tip, y + ny * tip, colors.yellow)
        stroke(x - nx * width + ny * width, y - ny * width - nx * width,
            x + nx * tip, y + ny * tip, colors.yellow)
    else
        fill(x - r, y - r, r * 2 + 1, r * 2 + 1, colors.blastRed)
        local inset = px(2)
        fill(x - r + inset, y - r + inset, (r - inset) * 2 + 1, (r - inset) * 2 + 1, colors.ink)
        stroke(x - px(4), y - px(4), x + px(4), y + px(4), colors.yellow)
        stroke(x + px(4), y - px(4), x - px(4), y + px(4), colors.yellow)
    end
end

local function drawBlastRing(ship, radius)
    local x, y = floor(ship.x), floor(ship.y)
    local inner, edge = radius - px(7), radius - px(1)
    circle(x, y, radius, colors.blastRed)
    circle(x, y, edge, colors.blastRed)
    if x - inner >= left then
        stroke(max(left, x - edge), y, x - inner, y, colors.yellow)
    end
    if x + inner <= right then
        stroke(x + inner, y, min(right, x + edge), y, colors.yellow)
    end
    if y - inner >= top then
        stroke(x, max(top, y - edge), x, y - inner, colors.yellow)
    end
    if y + inner <= bottom then
        stroke(x, y + inner, x, min(bottom, y + edge), colors.yellow)
    end
end

local function drawBlastCountdown(ship)
    local halfWidth, height = max(21, px(25)), max(18, px(26))
    local x = clamp(floor(ship.x), left + halfWidth, right - halfWidth)
    local y = floor(ship.y) - ship.radius - height - px(4)
    if y < top then y = floor(ship.y) + ship.radius + px(4) end
    y = min(y, bottom - height)

    local inset = px(2)
    local urgent = ship.timer <= 40
    local background = urgent and colors.yellow or colors.ink
    local foreground = urgent and colors.ink or colors.yellow
    fill(x - halfWidth, y, halfWidth * 2 + 1, height, colors.blastRed)
    fill(x - halfWidth + inset, y + inset, (halfWidth - inset) * 2 + 1, height - inset * 2, background)
    local tenths = max(0, (ship.timer + 9) // 10)
    text(x, y + inset, string.format("%d.%d", tenths // 10, tenths % 10), foreground + medium + center)
end

local function drawBlastFlash()
    if not game.blastUntil or game.ticks >= game.blastUntil then return end
    local elapsed = blastFlashTicks - (game.blastUntil - game.ticks)
    local radius = game.blastRadius
    local front = min(radius, px(9) + floor(radius * elapsed / 8))
    circle(game.blastX, game.blastY, front, colors.yellow)
    circle(game.blastX, game.blastY, max(px(4), front - px(3)), colors.blastRed)
end

local function flightHeading(item)
    local length = sqrt(item.vx * item.vx + item.vy * item.vy)
    if length > 0 then return item.vx / length, item.vy / length end
    return item.nx or 1, item.ny or 0
end

local function drawAceIntent(item, x, y)
    local phase = item.phase
    if phase ~= "scan" and phase ~= "flank" and phase ~= "charge" then return end
    local tx, ty = floor(item.targetX), floor(item.targetY)
    local color = phase == "scan" and colors.dimAce or colors.ace
    local r, arm = px(5), px(3)
    rect(tx - r, ty - r, r * 2 + 1, r * 2 + 1, color)
    stroke(tx - r - arm, ty, tx - r - 1, ty, color)
    stroke(tx + r + 1, ty, tx + r + arm, ty, color)
    stroke(tx, ty - r - arm, tx, ty - r - 1, color)
    stroke(tx, ty + r + 1, tx, ty + r + arm, color)
    if phase == "scan" then
        local dx, dy = tx - x, ty - y
        local range = sqrt(dx * dx + dy * dy)
        if range > px(26) then
            stroke(x + dx * px(10) / range, y + dy * px(10) / range,
                x + dx * px(26) / range, y + dy * px(26) / range, color)
        end
    elseif phase == "flank" then
        stroke(x, y, item.flankX, item.flankY, colors.dimAce)
        circle(floor(item.flankX), floor(item.flankY), px(4), colors.dimAce)
    end
end

local function drawTriad(item, x, y)
    local phase = item.phase
    if phase == "triadTrack" or phase == "triadLock" then
        local tx, ty = item.targetX, item.targetY
        local color = phase == "triadTrack" and colors.dimTeal or colors.amber
        local mark = px(7)
        if phase == "triadTrack" then mark = mark + floor(px(4) * abs(item.timer % 48 - 24) / 24) end
        circle(floor(tx + 0.5), floor(ty + 0.5), mark, color)
        stroke(tx - mark * 1.6, ty, tx + mark * 1.6, ty, color)
        stroke(tx, ty - mark * 1.6, tx, ty + mark * 1.6, color)
        if phase == "triadLock" then
            for i = 1, 4 do
                local near, far = i / 5, (i + 0.45) / 5
                stroke(x + (tx - x) * near, y + (ty - y) * near,
                    x + (tx - x) * far, y + (ty - y) * far, color)
            end
        end
    end

    local centerVX, centerVY = 0, 0
    if phase ~= "ready" then centerVX, centerVY = item.vx, item.vy end
    local color = phase == "triadDive" and colors.amber or colors.teal
    for craft = 0, 2 do
        local dx, dy, vx, vy = triadPose(item, craft)
        local sx, sy = item.x + dx, item.y + dy
        if sx >= left and sx <= right and sy >= top and sy <= bottom then
            vx, vy = vx + centerVX, vy + centerVY
            local length = sqrt(vx * vx + vy * vy)
            if length > 0 then vx, vy = vx * triadHull / length, vy * triadHull / length end
            facet(sx + vx, sy + vy, sx - vx * 0.52 - vy * 0.76, sy - vy * 0.52 + vx * 0.76,
                sx - vx * 0.52 + vy * 0.76, sy - vy * 0.52 - vx * 0.76, color)
            disk(floor(sx + 0.5), floor(sy + 0.5), px(1), colors.white)
        end
    end
end

local function drawShip(item, x, y, r, color)
    local kind, phase = item.kind, item.phase
    if kind == TRIAD then
        drawTriad(item, x, y)
        return
    elseif kind == GRAVITOR then
        local depth = wellDepth(item)
        if item.well.bends then
            if phase ~= "charge" and phase ~= "active" then drawHorizonCore(item, depth, wellCoreY(item, depth)) end
            return
        end
        local shades = colors.gravityCore
        local tint = shades[1 + floor(depth * (#shades - 1) + 0.5)]
        x, y = floor(item.x + 0.5), floor(wellCoreY(item, depth) + 0.5)
        disk(x, y, r - px(1), colors.ink)
        circle(x, y, r, tint[1])
        disk(x, y, r - px(3), tint[2])
        disk(x, y, px(2), tint[3])
        return
    end
    local nx, ny
    if phase == "charge" then nx, ny = item.aimX, item.aimY
    elseif kind == LANCER and phase == "ready" then nx, ny = bearingToPlayer(item, 0)
    elseif kind == ACE and phase == "scan" then
        local dx, dy = item.targetX - item.x, item.targetY - item.y
        local length = sqrt(dx * dx + dy * dy)
        if length > 0 then nx, ny = dx / length, dy / length end
    end
    if not nx then nx, ny = flightHeading(item) end
    if kind == ACE then drawAceIntent(item, x, y) end
    if phase == "charge" and item.aimX then
        local warning = colors.amber
        local length = px(99)
        if kind == SKIPPER then
            local dx = nx == 0 and math.huge or ((nx > 0 and right or left) - x) / nx
            local dy = ny == 0 and math.huge or ((ny > 0 and bottom or top) - y) / ny
            length = min(dx, dy)
            warning = item.timer > 14 and colors.dimPink or colors.rose
        elseif kind == ACE then
            local dx, dy = item.targetX - item.x, item.targetY - item.y
            length, warning = min(px(146), sqrt(dx * dx + dy * dy)), colors.ace
        end
        if kind == LANCER and item.timer > shipSpecs[LANCER].locked then
            local near, far = r + px(2), px(23)
            stroke(x + nx * near, y + ny * near, x + nx * far, y + ny * far, colors.dimAmber)
        else
            for i = 0, 3 do
                local a = px(16) + (length - px(16)) * i / 4
                local b = a + (length - px(16)) * 0.13
                stroke(clamp(x + nx * a, left, right), clamp(y + ny * a, top, bottom),
                    clamp(x + nx * b, left, right), clamp(y + ny * b, top, bottom), warning)
            end
        end
    end
    if kind == SKIPPER and phase == "active" then
        stroke(clamp(x - item.vx * 8, left, right), clamp(y - item.vy * 8, top, bottom), x, y, colors.rose)
    end
    if kind == ACE and triangle then
        local back, wing = r * 0.46, r * 0.92
        facet(x + nx * r, y + ny * r, x - nx * back - ny * wing, y - ny * back + nx * wing,
            x - nx * back + ny * wing, y - ny * back - nx * wing, color)
        local trim = r * 0.49
        facet(x - nx * r, y - ny * r, x - ny * trim, y + nx * trim, x + ny * trim, y - nx * trim, colors.dimAce)
    elseif triangle then
        local back, wing = r * 0.5, r * 0.85
        if kind == SKIPPER then back, wing = r * 0.82, r * 0.55 end
        facet(x + nx * r, y + ny * r, x - nx * back - ny * wing, y - ny * back + nx * wing,
            x - nx * back + ny * wing, y - ny * back - nx * wing, color)
    else
        disk(x, y, r, color)
    end
    disk(x, y, px(2), colors.white)
end

local rollOffsets = { -0.34, -0.19, 0.02, 0.23, 0.33, 0.09 }

local function drawBendTrail(item, x, y)
    local elapsed = item.trailAt and game.ticks - item.trailAt or trailFade
    if elapsed >= trailFade then return end
    local trail = item.trail
    local shades = item.trailBlue and colors.bendWire or colors.gravityWire
    local shade = 4 - elapsed // 6
    if elapsed <= trailSample then stroke(x, y, trail[1], trail[2], shades[shade]) end
    if trail[3] then stroke(trail[1], trail[2], trail[3], trail[4], shades[max(1, shade - 1)]) end
    if trail[5] then stroke(trail[3], trail[4], trail[5], trail[6], shades[max(1, shade - 2)]) end
end

local function drawBody(item, x, y, r, color)
    if item.trailAt then drawBendTrail(item, x, y) end
    local kind = item.kind
    local nx, ny = flightHeading(item)
    local narrow = kind == LANCE
    local width = r * (narrow and 0.42 or 0.67)
    local length = r * (narrow and 1.34 or 1.12)
    if triangle then
        local crossX, crossY = ny * width, nx * width
        local shade = narrow and item.sourceKind == ACE and colors.dimAce or hazardShade[kind]
        facet(x - nx * length, y - ny * length, x + crossX, y - crossY, x - crossX, y + crossY, shade)
        facet(x + nx * length, y + ny * length, x + crossX, y - crossY, x - crossX, y + crossY, color)
    end
    disk(x, y, max(1, floor(width + 0.3)), color)
    local roll = narrow and 0 or r * rollOffsets[floor(item.age / 7) % #rollOffsets + 1]
    local ax, ay = x - ny * roll, y + nx * roll
    local glint = length * (narrow and 0.64 or 0.42)
    stroke(ax - nx * glint, ay - ny * glint, ax + nx * glint, ay + ny * glint, hazardGlint[kind])
    if narrow and item.age < 9 then
        local originX = floor(clamp(item.x - item.vx * item.age, left, right))
        local originY = floor(clamp(item.y - item.vy * item.age, top, bottom))
        circle(originX, originY, px(item.age < 4 and 6 or 4), color)
    end
end

local function drawHazards()
    for i = 1, game.count do
        local item = game.hazards[i]
        local x, y, r = floor(item.x), floor(item.y), item.radius
        local kind = item.kind
        local color = kind == LANCER and colors.yellow or kind == TRIAD and colors.teal or hazardColor[kind]
        if kind == LANCE and item.sourceKind == ACE then color = colors.ace end
        if item.delay > 0 then
            -- A queued interceptor displays its warning 400 ms before entering.
            if kind ~= GATE or item.delay <= volleyWarning then
                local nx, ny = item.nx, item.ny
                stroke(x - ny * r, y - nx * r, x + ny * r, y + nx * r, color)
                if item.delay < 11 then stroke(x, y, x + nx * r * 2, y + ny * r * 2, color) end
            end
        elseif x >= left and x <= right and y >= top and y <= bottom then
            if shipSpecs[kind] and shipSpecs[kind].blast then
                drawBlastShip(item, x, y, r)
            elseif shipSpecs[kind] then
                drawShip(item, x, y, r, color)
            else
                drawBody(item, x, y, r, color)
            end
        end
    end
end

local function drawHud()
    local strip = top - px(6)
    fill(0, 0, W, strip, colors.panel)
    fill(0, strip, W, 1, colors.blue)
    text(left + px(4), px(4), "LEVEL", colors.muted + small)
    number(left + px(4), px(16), game.level, colors.white + medium)
    text(cx, px(4), "HULL", colors.muted + small + center)
    for i = 1, MAX_LIVES do
        local x = cx + floor((i - 3.5) * px(14))
        local color = i <= game.lives and colors.teal or colors.blue
        fill(x - px(4), px(24), px(8), px(5), color)
    end
    local bombX = floor(W * 0.70)
    bonusGlyph(bombX - px(13), px(22), BOMB, px(7))
    number(bombX - px(1), px(13), game.bombs, colors.yellow + medium)
    text(right - px(4), px(4), "BEST", colors.muted + small + rightAlign)
    number(right - px(4), px(16), game.best, colors.white + medium + rightAlign)

    local barY, barWidth = H - px(8), right - left + 1
    fill(left, barY, barWidth, px(3), colors.blue)
    local progress = floor(barWidth * game.age / LEVEL_TICKS)
    if progress > 0 then fill(left, barY, progress, px(3), colors.teal) end
end

local function drawPlay()
    drawBackdrop(game.ticks)
    starfield(game.ticks)
    local border = colors.blue
    if game.flash > 0 then border = game.flashKind and bonusColor[game.flashKind] or colors.magenta
    elseif game.slow > 0 then border = colors.cold
    elseif game.sectorPulse > 0 then border = colors.teal end
    corners(border)
    if game.sectorPulse > 0 then
        local sweep = floor((right - left) * (28 - game.sectorPulse) / 56)
        fill(left + sweep, top - px(3), px(16), 1, colors.teal)
        fill(right - sweep - px(16), bottom + px(3), px(16), 1, colors.teal)
    end
    local action = game.actionShip
    local blastRadius = action and action.phase == "charge" and action.blastRadius
    if action and action.kind == GRAVITOR then drawGravity(action) end
    if blastRadius then drawBlastRing(action, blastRadius) end
    drawHazards()
    if game.blastUntil then drawBlastFlash() end
    if game.bonusKind and (game.bonusUntil - game.ticks > 85 or game.ticks % 16 < 10) then
        bonusGlyph(floor(game.bonusX), floor(game.bonusY), game.bonusKind, bonusRadius)
    end
    local x, y = floor(game.x), floor(game.y)
    if game.flash > 0 then
        local elapsed = game.flashDuration - game.flash
        local r = px(11) + floor(elapsed * (game.flashWide and 3.2 or 1.05) * scale)
        local fx, fy = floor(game.flashX), floor(game.flashY)
        circle(fx, fy, r, border)
        if game.flashWide then circle(fx, fy, r + px(5), colors.dimTeal) end
    end
    if game.shield then circle(x, y, playerRadius + px(5), colors.teal) end
    if game.grace == 0 or game.grace % 16 < 10 then
        local vx, vy = game.driveX, game.driveY
        if vx * vx + vy * vy > scale * scale then
            stroke(x, y, clamp(x - vx * 4, left, right), clamp(y - vy * 4, top, bottom), colors.dimTeal)
        end
        disk(x, y, playerRadius + px(2), colors.teal)
        disk(x, y, playerRadius, colors.white)
    else
        circle(x, y, playerRadius + px(2), colors.muted)
    end
    local callout = action and action.callout and game.ticks < action.calloutUntil and action.callout
    local calloutY = H - px(8) - 13
    if callout then
        local tint = colors.amber
        if action.kind == GRAVITOR then tint = action.well.bends and colors.amber or colors.gravity
        elseif action.kind == TRIAD then tint = colors.teal end
        text(cx, calloutY, callout, tint + small + center)
    end
    if game.notice and game.ticks < game.noticeUntil then
        local noticeY = bottom - px(16)
        if callout then noticeY = min(noticeY, calloutY - 13) end
        text(cx, noticeY, game.notice, colors.white + small + center)
    end
    if blastRadius then drawBlastCountdown(action) end
    drawHud()
end

-- BEGIN STANDALONE
local function paintScreenArt(scene)
    if game.artScene ~= scene then
        game.artScene, game.artTop = scene, game.screenArt and 0 or nil
        return false
    end
    local top = game.artTop
    if not top then return end
    game.artTop = nil
    local widthExpected, heightExpected = 240, min(18, 160 - top)
    if not game.simulated then
        if not getAvailableMemory then return false end
        local checked, bytes = pcall(getAvailableMemory)
        local bitmapMemory = widthExpected * heightExpected * 6 + 160 * 1024
        if not checked or type(bytes) ~= "number" or bytes < bitmapMemory then return false end
    end
    local path = "/SCRIPTS/UltraDot/" .. scene .. "_band_" .. top .. ".bmp"
    local opened, art = pcall(Bitmap.open, path)
    if not opened or not art then return false end
    local sized, width, height = pcall(Bitmap.getSize, art)
    local painted = sized and width == widthExpected and height == heightExpected
        and pcall(lcd.drawBitmap, art, 0, top * 2, 200)
    art = nil
    -- The framebuffer holds the painted rows. Release this strip before decoding another.
    collectgarbage("collect")
    if painted and top + 16 < 160 then game.artTop = top + 16 end
    return painted
end

local function drawInfoPanel(y, height, accent)
    local width = px(416)
    local x = cx - floor(width / 2)
    fill(x, y, width, height, colors.panel)
    rect(x, y, width, height, colors.blue)
    fill(x, y, px(64), px(2), accent)
    fill(x + width - px(31), y + height - px(2), px(31), px(2), accent)
    return x, width
end

local function drawAbout()
    drawBackdrop(148)
    starfield(148)
    local y = floor(H * 0.23)
    local x, width = drawInfoPanel(y, px(160), colors.teal)
    localization.fit(cx, y + px(15), "ABOUT ULTRA DOT", colors.white + (W >= 420 and large or medium) + center, width - px(24))
    localization.fit(cx, y + px(63), "Based on Ultra Dot,", colors.white + small + center, width - px(24))
    localization.fit(cx, y + px(83), "created by DefyGravityFPV / Variable Gravity.", colors.white + small + center, width - px(24))
    fill(x + px(20), y + px(107), width - px(40), 1, colors.blue)
    text(cx, y + px(118), "Ultra Dot Free Distribution License 1.0", colors.muted + small + center)
    text(cx, y + px(139), "SCRIPTS/UltraDot/LICENSE.txt", colors.muted + small + center)
    fill(cx - px(51), H - px(58), px(102), px(23), colors.panel)
    text(cx, H - px(54), "RTN  BACK", colors.teal + small + center)
end

local function drawRfInstructions(x, y, alignment, width)
    local flags = colors.white + small + alignment
    localization.fit(x, y, "Turn both RF modules off.", flags, width)
    localization.fit(x, y + px(30), "1  Open Model Setup", flags, width)
    localization.fit(x, y + px(51), "2  Set Internal RF to OFF", flags, width)
    localization.fit(x, y + px(72), "3  Set External RF to OFF", flags, width)
end

function scoreStore.drawBlocked()
    drawBackdrop(565)
    starfield(565)
    local y = floor(H * 0.18)
    local x, width = drawInfoPanel(y, px(188), colors.magenta)
    local finished = game.blockKind == "score-reset"
    local banner = finished and "FRESH START READY" or game.scoreConfirm and "START FRESH?" or "SAVE HOLD"
    text(cx, y + px(15), "ULTRA DOT", colors.muted + small + center)
    localization.fit(cx, y + px(38), banner, colors.white + (W >= 420 and large or medium) + center, width - px(24))
    fill(x + px(17), y + px(78), width - px(34), 1, colors.blue)
    if finished then
        text(cx, y + px(94), "The saved best level was reset.", colors.white + small + center)
        text(cx, y + px(128), "Exit and reopen Ultra Dot.", colors.muted + small + center)
    elseif game.scoreConfirm then
        text(cx, y + px(94), "This clears the saved best level.", colors.white + small + center)
        text(cx, y + px(128), "Release OK, then hold OK again.", colors.yellow + small + center)
    else
        local reason = game.scores.reason
        text(cx, y + px(87), "Could not verify the saved best level.", colors.white + small + center)
        if type(reason) == "string" and #reason <= 40 then
            text(cx, y + px(110), reason, colors.muted + small + center)
        end
        if game.scores.canReset == true then
            text(cx, y + px(144), "HOLD OK  FRESH START", colors.yellow + small + center)
        else
            text(cx, y + px(144), "Check the SD card and reopen Ultra Dot.", colors.muted + small + center)
        end
    end
    text(cx, H - px(53), "RTN to exit", colors.magenta + small + center)
end

local function drawBlocked()
    if game.blockFrame == 2 then return end
    if W < 300 or H < 220 or type(lcd.RGB) ~= "function" or not (fill and rect) then
        clear()
        text(6, 12, W < 200 and "Color LCD required" or game.block, small)
        text(6, 33, "RTN to exit", small)
        game.blockFrame = 2
        return
    end
    if not colors then initPalette() end
    if game.blockKind == "score" or game.blockKind == "score-reset" then
        game.blockFrame = 2
        scoreStore.drawBlocked()
        return
    end
    local rf, firmware = game.blockKind == "rf", game.blockKind == "firmware"
    if rf and game.screenArt then
        local art = paintScreenArt("rf-hold")
        if art == nil then game.blockFrame = 2; return end
        local x = px(26)
        if not art then
            drawBackdrop(1130)
            starfield(1130)
            fill(px(13), px(14), px(272), px(242), colors.panel)
            rect(px(13), px(14), px(272), px(242), colors.blue)
            local sx, sy = px(376), px(148)
            circle(sx, sy, px(62), colors.dimAmber)
            circle(sx, sy, px(54), colors.blue)
            circle(sx, sy, px(26), colors.muted)
            circle(sx, sy, px(13), colors.amber)
        end
        text(x, px(28), "RF SAFETY", colors.amber + small)
        localization.fit(x, px(51), "PREFLIGHT HOLD", colors.white + large, px(245))
        fill(x, px(102), px(62), px(2), colors.amber)
        drawRfInstructions(x, px(132), 0, px(245))
        text(x, H - px(34), "RTN to exit", colors.amber + small)
        return
    end

    game.blockFrame = 2
    local fieldTime = firmware and 264 or 1130
    drawBackdrop(fieldTime)
    starfield(fieldTime)
    local y = floor(H * 0.17)
    local accent = firmware and colors.cold or colors.amber
    local x, width = drawInfoPanel(y, px(193), accent)
    text(cx, y + px(15), "ULTRA DOT", colors.muted + small + center)
    local banner = firmware and "FIRMWARE UPDATE" or "PREFLIGHT HOLD"
    localization.fit(cx, y + px(38), banner, accent + (W >= 420 and large or medium) + center, width - px(24))
    fill(x + px(17), y + px(78), width - px(34), 1, colors.blue)
    if firmware then
        localization.fit(cx, y + px(89), "Required  EdgeTX %s", colors.white + small + center, width - px(24), game.requiredFirmware)
        localization.fit(cx, y + px(111), "Detected  %s", colors.white + small + center, width - px(24), game.detectedFirmware)
        text(cx, y + px(142), "Update EdgeTX for this radio.", colors.muted + small + center)
        text(cx, y + px(164), "Reopen Ultra Dot after updating.", colors.muted + small + center)
    elseif rf then
        drawRfInstructions(cx, y + px(89), center, width - px(24))
    else
        text(cx, y + px(103), game.block, colors.white + small + center)
    end
    text(cx, H - px(53), "RTN to exit", accent + small + center)
end

local function drawTitleHelp(y, color)
    local flags = color + small + center
    if game.manualStickMode then
        localization.fit(cx, y, "MODE %d  /  WHEEL OR + / -", flags, W - px(16), game.stickMode)
    elseif throttleOnRight then
        localization.fit(cx, y, "Center right throttle before starting", flags, W - px(16))
    else
        localization.fit(cx, y, "Right stick moves  /  %s bombs", flags, W - px(16), game.actionLabel)
    end
end

local function drawFallbackTitle()
    drawBackdrop(game.clock)
    starfield(game.clock)
    local y = floor(H * 0.43)
    local r = px(37)
    circle(cx, y, px(51), colors.blue)
    circle(cx, y, px(59), colors.spaceGlow[2])
    stroke(cx - px(172), y + px(32), cx - px(19), y + px(9), colors.blue)
    stroke(cx - px(132), y + px(14), cx - px(18), y + px(1), colors.dimTeal)
    stroke(cx - px(113), y + px(20), cx - px(26), y + px(11), colors.cold)
    stroke(cx + px(90), y + px(30), cx + px(154), y + px(48), colors.dimPink)
    stroke(cx + px(97), y - px(18), cx + px(136), y - px(30), colors.violet)
    disk(cx + px(93), y - px(17), px(3), colors.magenta)
    disk(cx, y, r, colors.blue)
    disk(cx - px(2), y - px(2), r - px(4), colors.muted)
    disk(cx - px(4), y - px(5), r - px(9), colors.white)
    stroke(cx - px(28), y - px(6), cx - px(5), y + px(14), colors.muted)
    stroke(cx - px(5), y + px(14), cx + px(21), y + px(16), colors.muted)
    disk(cx + px(12), y - px(3), px(12), colors.blue)
    disk(cx + px(12), y - px(3), px(8), colors.cold)
    disk(cx + px(13), y - px(4), px(4), colors.teal)
    disk(cx + px(15), y - px(6), px(2), colors.white)
    local row = floor(H * 0.64)
    local spread = min(px(115), floor(W * 0.23))
    for i = 1, 3 do
        local x = cx + (i - 2) * spread
        bonusGlyph(x, row, i, px(10))
        local label = i == BOMB and "BOMB" or i == SHIELD and "SHIELD" or "SLOW"
        text(x, row + px(12), label, bonusColor[i] + small + center)
    end
end

local function drawTitleOverlay()
    local reference = W == 480 and H == 320
    local titleY = reference and 11 or px(14)
    text(cx + px(1), titleY + px(2), "ULTRA DOT", colors.dimTeal + titleFont + center)
    text(cx, titleY, "ULTRA DOT", colors.white + titleFont + center)
    text(cx, reference and 61 or px(62), "ALIEN SURVIVAL", colors.teal + small + center)
    local btnY, btnWidth = reference and 259 or floor(H * 0.77), px(190)
    fill(cx - floor(btnWidth / 2), btnY, btnWidth, px(22), colors.teal)
    localization.fit(cx, btnY + px(2), "%s  START", colors.ink + center, btnWidth - px(8), game.actionLabel)
    drawTitleHelp(reference and 284 or btnY + px(27), colors.white)
    localization.fit(left, H - px(19), "BEST %d", colors.white + small, floor(W / 3), game.best)
    text(cx, H - px(19), "HOLD OK  ABOUT", colors.white + small + center)
    text(right, H - px(19), VERSION, colors.muted + small + rightAlign)
end

local function titleCanLoad()
    return W == 480 and H == 320 and type(Bitmap) == "table"
        and type(Bitmap.open) == "function" and type(Bitmap.getSize) == "function" and type(lcd.drawBitmap) == "function"
end

local function drawTitle()
    local art = paintScreenArt("title")
    if art == nil then return end
    if not art then drawFallbackTitle() end
    drawTitleOverlay()
end

local function drawOver(now)
    local art = paintScreenArt("signal-lost")
    local x, y = px(25), floor(H * 0.20)
    if art ~= nil then
        if not art then
            clear(colors.ink)
            starfield(0)
            local sx, sy, r = floor(W * 0.75), floor(H * 0.44), px(58)
            circle(sx, sy, r + px(14), colors.dimPink)
            circle(sx, sy, r + px(18), colors.blue)
            disk(sx, sy, r, colors.blue)
            circle(sx, sy, r, colors.muted)
            stroke(sx - px(51), sy - px(17), sx + px(48), sy - px(27), colors.ink)
            stroke(sx - px(48), sy + px(24), sx + px(52), sy + px(14), colors.ink)
            disk(sx + px(13), sy + px(3), px(27), colors.ink)
            circle(sx + px(13), sy + px(3), px(25), colors.dimTeal)
            circle(sx + px(13), sy + px(3), px(15), colors.cold)
            disk(sx + px(13), sy + px(3), px(6), colors.teal)
        end
        fill(x, y, px(26), px(3), colors.magenta)
        localization.fit(x, y + px(12), "SIGNAL LOST", colors.white + large, px(244))
        fill(x, y + px(52), px(174), px(1), colors.blue)
        localization.fit(x, y + px(65), "LEVEL REACHED", colors.muted + small, px(104))
        local bestX = x + px(110)
        text(bestX, y + px(65), "BEST", colors.muted + small)
        text(x, y + px(79), "" .. game.level, colors.white + large)
        text(bestX, y + px(79), "" .. game.best, colors.teal + large)
        if game.savedBest < game.best then
            text(x, y + px(117), "RECORD NOT SAVED", colors.magenta + small)
        elseif game.newBest then
            text(x, y + px(117), "NEW RECORD", colors.yellow + small)
        end
    end
    local retryReady = now >= game.retryAt
    if art ~= nil or retryReady ~= game.overRetryReady then
        local footer = floor(H * 0.78)
        fill(0, footer, W, H - footer, colors.ink)
        fill(x, footer, W - x * 2, px(1), colors.blue)
        if retryReady then
            fill(x, footer + px(13), px(153), px(24), colors.teal)
            localization.fit(x + floor(px(153) / 2), footer + px(17), "%s  RETRY", colors.ink + small + center,
                px(145), game.actionLabel)
        end
        text(W - x, footer + px(17), "RTN  EXIT", colors.white + small + rightAlign)
        localization.fit(W - x, H - px(18), "LUA DRAW %.1f Hz", colors.muted + small + rightAlign, px(228), game.rate)
    end
    game.overRetryReady = retryReady
end

local function init()
    game = { screen = "blocked", best = 0, clock = 0, screenArt = false, rfConfirmedOff = false }
    local versionOk, _, radio, major, minor, revision, osName = pcall(getVersion)
    radio = type(radio) == "string" and string.lower(radio) or ""
    game.simulated = string.match(radio, "%-simu$") ~= nil
    radio = string.gsub(radio, "%-simu$", "")
    radio = string.gsub(radio, "[^%w]", "")
    if radio == "tx15max" or radio == "tx16smk3max" or radio == "gx15max" or radio == "gx10max" then
        radio = string.sub(radio, 1, -4)
    end
    local profile = radioProfiles[radio]
    local requiredRevision = profile and profile[1] or 3
    local verifiedVersion = versionOk and preflight.versionVerified(major, minor, revision, osName)
    game.requiredFirmware = "2.12." .. requiredRevision
    game.detectedFirmware = verifiedVersion and string.format("%d.%d.%d", major, minor, revision) or "Unavailable"
    if type(lcd.RGB) ~= "function" or not disk or W < 300 or H < 220 then
        game.block = "Ultra Dot requires a color LCD."
    elseif not verifiedVersion or not preflight.firmwareAtLeast(major, minor, revision, requiredRevision) then
        game.blockKind = "firmware"
        game.block = "Use EdgeTX " .. game.requiredFirmware .. " or newer on this radio."
    elseif not profile then
        game.block = "Ultra Dot requires an STM32H7 radio."
    else
        localization.configure()
        game.screenArt = titleCanLoad()
        if not preflight.rfIsOff() then
            preflight.blockForRf()
            return
        end
        game.rfConfirmedOff = true
        local mode = getStickMode and getStickMode()
        game.manualStickMode = mode ~= 1 and mode ~= 2 and mode ~= 3 and mode ~= 4
        if not configureRightStick(game.manualStickMode and 2 or mode) then
            game.block = "Right stick inputs are unavailable."
        else
            configureAction(radio, not preflight.firmwareAtLeast(major, minor, revision, 5), profile[2])
            local record = scoreStore.open()
            if record.status ~= "ready" then
                scoreStore.hold(record)
                return
            end
            game.scores, game.best, game.savedBest = record, record.best, record.best
            allocateHazards()
            game.screen, game.clock, game.last = "title", getTime(), getTime()
            math.randomseed(game.last)
            initSounds()
        end
    end
end

local function actionPressed(event)
    local pressed = EVT_VIRTUAL_ENTER ~= nil and event == EVT_VIRTUAL_ENTER
        or EVT_ENTER_BREAK ~= nil and event == EVT_ENTER_BREAK
    if actionSource then
        local down = axis(actionSource) > 512
        pressed = pressed or down and not actionDown
        actionDown = down
    end
    return pressed
end

local function run(event)
    if game.rfConfirmedOff and not preflight.rfIsOff() then
        game.blockFrame = nil
        preflight.blockForRf()
    end
    if (EVT_VIRTUAL_EXIT ~= nil and event == EVT_VIRTUAL_EXIT) or (EVT_EXIT_BREAK ~= nil and event == EVT_EXIT_BREAK) then
        if game.screen == "about" then
            game.screen, game.artScene = "title", nil
            drawTitle()
            return 0
        end
        if game.screen ~= "blocked" and game.savedBest then saveBest() end
        return 1
    end
    if game.screen == "blocked" then
        if game.blockKind == "score" and game.scores.canReset == true and preflight.isLongOk(event) then
            if game.scoreConfirm then
                scoreStore.reset()
            else
                game.scoreConfirm, game.blockFrame = true, nil
            end
        end
        drawBlocked()
        return 0
    end
    if not colors then initPalette() end
    local now, pressed = getTime(), actionPressed(event)
    game.clock = now
    if game.screen == "title" then
        if preflight.isLongOk(event) then
            game.screen = "about"
            drawAbout()
            return 0
        end
        if game.manualStickMode then
            local nextMode = EVT_VIRTUAL_NEXT ~= nil and event == EVT_VIRTUAL_NEXT
            local previousMode = EVT_VIRTUAL_PREV ~= nil and event == EVT_VIRTUAL_PREV
            if nextMode or previousMode then
                local mode = (game.stickMode + (nextMode and 0 or -2)) % 4 + 1
                if configureRightStick(mode) then
                    game.artScene = nil
                end
                drawTitle()
                return 0
            end
        end
        if not pressed then
            drawTitle()
            return 0
        end
        game.artScene = nil
        start(now)
    elseif game.screen == "about" then
        return 0
    elseif game.screen == "over" then
        if not pressed or now < game.retryAt then
            playSound(now)
            drawOver(now)
            return 0
        end
        game.artScene, game.overRetryReady = nil, nil
        start(now)
    elseif pressed then
        deployBomb()
    end

    local elapsed = game.pendingScoreHold and 0 or clamp(now - game.last, 0, 10)
    game.last = now
    if elapsed > 0 then
        local vx, vy = motion(axis(xSource), -axis(ySource))
        advanceRun(vx, vy, elapsed, now)
    end
    if game.pendingScoreHold then
        scoreStore.hold(game.pendingScoreHold)
        drawBlocked()
        return 0
    end
    if now > game.rateStart then game.rateFrames = game.rateFrames + 1 end
    if now - game.rateStart >= 100 then
        game.rate = game.rateFrames * 100 / (now - game.rateStart)
        game.rateStart, game.rateFrames = now, 0
    end
    playSound(now)
    if game.screen == "play" then drawPlay() else drawOver(now) end
    return 0
end

-- END STANDALONE
return { init = init, run = run, fastRefresh = true }
