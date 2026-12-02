-- Exercise the shipped Lua entry point without a desktop window or a radio.
local command = arg[1] or "test"
local source = arg[2] or "SCRIPTS/TOOLS/Ultra Dot.lua"
local frames = tonumber(arg[3] or "6000")
local rates = { 20, 30, 40, 60 }
local ENTER, EXIT, LONG_ENTER, CENTER = 1, 2, 3, 4
local NEXT, PREV = 5, 6
local SLOT_A, SLOT_B = "/SCRIPTS/UltraDot-best-a.dat", "/SCRIPTS/UltraDot-best-b.dat"
local SCORE_KEY = "/SCRIPTS/UltraDot-best.key"

assert(_VERSION == "Lua 5.3" or _VERSION == "Lua 5.4", "Use Lua 5.3 or 5.4 for headless tests.")

local function upvalue(fn, name)
    for i = 1, math.huge do
        local key, value = debug.getupvalue(fn, i)
        if key == name then return value end
        if key == nil then error("Missing Lua upvalue: " .. name) end
    end
end

local function radio(options)
    local r = { clock = options.seed or 1000, calls = 0, text = {}, disk = options.disk or {}, input = {} }
    local launcher = options.source or source
    local scoreSource = string.gsub(launcher, "[/\\]TOOLS[/\\][^/\\]+$", "/UltraDot/scores.lua")
    if scoreSource == launcher then scoreSource = "SCRIPTS/UltraDot/scores.lua" end
    local localeDirectory = string.gsub(scoreSource, "scores%.lua$", "locales/")
    r.localeLoads = {}
    r.scoreLoads = 0
    if options.captureAudio then r.audio = {} end
    local switches = options.switches or { sf = 1 }
    local sourceIds = { ail = 1, ele = 2, rud = 3, thr = 4 }
    for name in pairs(switches) do
        sourceIds[name] = 40 + string.byte(name, 2) - string.byte("a")
        r.input[name] = -1024
    end
    for name, value in pairs(options.input or {}) do r.input[name] = value end
    if options.missingSource then sourceIds[options.missingSource] = nil end
    local sources = {}
    for name, id in pairs(sourceIds) do sources[id] = name end
    local major, minor, revision = options.major or 2, options.minor or 12, options.revision or 5
    local function draw() r.calls = r.calls + 1 end
    local function drawText(_, _, value, flags)
        draw()
        if not options.countOnly then r.text[value] = flags end
    end

    local env = {
        assert = assert, collectgarbage = collectgarbage, math = math, pairs = pairs, pcall = pcall,
        string = string, table = table, tonumber = tonumber, tostring = tostring, type = type, ipairs = ipairs,
        LCD_W = options.width or 480, LCD_H = options.height or 320, CENTER = CENTER,
        EVT_VIRTUAL_ENTER = ENTER, EVT_VIRTUAL_EXIT = EXIT, EVT_VIRTUAL_ENTER_LONG = LONG_ENTER,
        EVT_VIRTUAL_NEXT = NEXT, EVT_VIRTUAL_PREV = PREV,
        getTime = function() return r.clock end,
        getVersion = function()
            return string.format("%d.%d.%d", major, minor, revision), options.target or "tx15-simu", major, minor, revision
        end,
        getStickMode = function() return options.mode or 2 end,
        getFieldInfo = function(name)
            if type(name) == "number" then name = sources[name] else name = string.lower(name) end
            if sourceIds[name] then
                local description = switches[name] ~= nil and ("Switch " .. string.upper(string.sub(name, 2))) or name
                return { id = sourceIds[name], name = name, desc = description }
            end
        end,
        getValue = function(id) return r.input[sources[id]] or 0 end,
        fstat = function(path)
            if r.disk[path] ~= nil then return { size = #r.disk[path] } end
            if options.soundPack and string.match(path, "^/SCRIPTS/UltraDot/sfx/%a+%.wav$") then
                return { size = 16044 }
            end
        end,
        playFile = function(path) if r.audio then r.audio[#r.audio + 1] = path end end,
        playTone = function(frequency) if r.audio then r.audio[#r.audio + 1] = frequency end end,
        model = { getModule = function(slot) return { Type = slot == options.rfSlot and 1 or 0 } end },
        lcd = {
            RGB = function(red, green, blue) return ((red << 16 | green << 8 | blue) << 8) & 0x7FFFFFFF end,
            clear = draw, drawFilledRectangle = draw, drawRectangle = draw, drawLine = draw,
            drawFilledCircle = draw, drawCircle = draw, drawText = drawText, drawNumber = draw, drawFilledTriangle = draw,
        },
        io = {
            open = function(path, mode) if mode == "w" or r.disk[path] then return path end end,
            read = function(file, length) return string.sub(r.disk[file], 1, length) end,
            write = function(file, value) r.disk[file] = value return file end,
            close = function() end,
        },
        rename = function(original, destination)
            if r.disk[original] == nil or r.disk[destination] ~= nil then return 8 end
            r.disk[destination], r.disk[original] = r.disk[original], nil
            return 0
        end,
    }
    env.loadScript = function(path, mode)
        assert(mode == "tx", "Only packaged source is loaded")
        local locale = string.match(path, "^/SCRIPTS/UltraDot/locales/([a-z]+[%d%-]*)%.lua$")
        if locale then
            r.localeLoads[#r.localeLoads + 1] = locale
            if options.missingLocale == locale then return end
            return loadfile(localeDirectory .. locale .. ".lua", "t", env)
        end
        assert(path == "/SCRIPTS/UltraDot/scores.lua", "Only the standalone asset paths are loaded")
        r.scoreLoads = r.scoreLoads + 1
        if options.missingScoreModule then return nil end
        return loadfile(scoreSource, "t", env)
    end
    if options.settings then env.getGeneralSettings = options.settings end
    if options.versionAPI ~= nil then env.getVersion = options.versionAPI or nil end
    if options.modelAPI ~= nil then env.model = options.modelAPI or nil end
    if options.observeSafety then
        local activity = { input = 0, storage = 0, audioProbe = 0 }
        local function observe(api, name, counter)
            local original = api[name]
            api[name] = function(...)
                activity[counter] = activity[counter] + 1
                return original(...)
            end
        end
        observe(env, "getValue", "input")
        observe(env.io, "open", "storage")
        observe(env, "fstat", "audioProbe")
        r.activity = activity
    end
    if options.mixSources ~= false then
        for name, id in pairs(sourceIds) do env["MIXSRC_" .. string.upper(name)] = id end
    end
    if options.sourceIndex ~= false then
        env.getSourceIndex = function(name) return sourceIds[string.lower(name)] end
    end
    if options.switchInfo ~= false then
        env.getSwitchInfo = function(id)
            local name = sources[id]
            local kind = switches[name]
            if kind ~= nil then return { name = string.upper(name), type = kind } end
        end
    end
    if options.stickMode == false then env.getStickMode = nil end
    if options.captureDraw then
        r.draws = {}
        for _, name in ipairs({ "drawFilledCircle", "drawCircle", "drawFilledRectangle", "drawLine", "drawText" }) do
            local original = env.lcd[name]
            env.lcd[name] = function(...)
                r.draws[#r.draws + 1] = {name, ...}
                original(...)
            end
        end
    end
    if options.art then
        r.opens, r.blits, r.memory, r.artPaths = 0, 0, options.memory, {}
        local liveBitmap = setmetatable({}, { __mode = "v" })
        env.getAvailableMemory = function()
            if options.memoryError then error("Memory metric unavailable") end
            return r.memory
        end
        env.Bitmap = {
            open = function(path)
                assert(not liveBitmap[1], "The previous band is released before decoding another")
                local scene, top = string.match(path, "^/SCRIPTS/UltraDot/([%a%-]+)_band_(%d+)%.bmp$")
                top = tonumber(top)
                assert((scene == "title" or scene == "signal-lost" or scene == "rf-hold")
                    and top and top < 160 and top % 16 == 0, "Only strip assets are decoded")
                r.opens = r.opens + 1
                r.artPaths[r.opens] = path
                local variant, badBand = options.art, options.titleBand
                if scene == "signal-lost" then variant, badBand = options.resultArt or options.art, options.resultBand end
                if scene == "rf-hold" then variant, badBand = options.rfArt or options.art, options.rfBand end
                if badBand and top ~= badBand then variant = "valid" end
                if variant == "missing" then error("Missing bitmap") end
                local art = { variant = variant, top = top }
                liveBitmap[1] = art
                return art
            end,
            getSize = function(art)
                if art.variant == "invalid" then return 0, 0 end
                return 240, math.min(18, 160 - art.top)
            end,
        }
        env.lcd.drawBitmap = function(art, x, y, scale)
            r.blits = r.blits + 1
            assert(x == 0 and y == art.top * 2 and scale == 200, "A band paints exactly its framebuffer rows")
            if art.variant == "draw-error" then error("Bitmap blit failed") end
            draw()
        end
    end
    if options.mono then env.lcd.RGB = nil end
    r.tool = assert(loadfile(launcher, "t", env))()
    r.tool.init()
    r.game = upvalue(r.tool.run, "game")
    return r
end

local function tick(r, elapsed, event)
    r.clock, r.calls = r.clock + elapsed, 0
    if r.draws then r.draws = {} end
    return r.tool.run(event or 0)
end

local function testLocaleSelection()
    local function settings(menu, voice)
        return function() return { language = menu, voice = voice } end
    end
    local fr = radio({ settings = settings("FR", "de") })
    tick(fr, 0)
    assert(fr.localeLoads[1] == "fr" and #fr.localeLoads == 1 and not fr.text["ALIEN SURVIVAL"],
        "The text setting wins over a different voice pack, with one locale loaded")
    assert(tick(fr, 0, ENTER) == 0 and fr.game.screen == "play" and tick(fr, 0, EXIT) == 1,
        "Localized title still starts, plays and exits")

    for _, case in ipairs({
        { "CN", "cn", 480, 320, "cn-13" }, { "zh_Hant", "tw", 320, 240, "tw-10" },
        { "zh-HK", "tw", 480, 320, "tw-13" }, { "ja-JP", "jp", 480, 320, "jp-13" },
        { "pt-BR", "pt", 480, 320 }, { "uk", "ua", 480, 320, "ua-13" },
    }) do
        local menu, locale, width, height, glyphPack = table.unpack(case)
        local r = radio({ width = width, height = height, settings = settings(menu, "en"), captureDraw = true })
        tick(r, 0)
        assert(r.localeLoads[1] == locale and r.localeLoads[2] == glyphPack
            and #r.localeLoads == (glyphPack and 2 or 1), "Only the active catalog and matching glyph size are loaded")
        assert(not r.text["ALIEN SURVIVAL"], "Localized title appears for " .. menu)
        if glyphPack then
            local glyphRects = 0
            for _, draw in ipairs(r.draws) do
                if draw[1] == "drawFilledRectangle" and draw[3] >= math.floor(60 * width / 480)
                    and draw[3] <= math.ceil(70 * width / 480) and draw[4] <= 13 and draw[5] <= 14 then
                    glyphRects = glyphRects + 1
                end
            end
            assert(glyphRects > 6, "The localized subtitle draws its glyphs, including on the small screen")
        end
    end

    for _, options in ipairs({
        { settings = settings("EN", "fr") }, { settings = settings("xx", "fr") },
        { settings = function() error("radio setting unavailable") end },
        { settings = settings("TW"), missingLocale = "tw-13" },
        { settings = settings("ES"), missingLocale = "es" },
    }) do
        local fallback = radio(options)
        tick(fallback, 0)
        assert(fallback.text["ALIEN SURVIVAL"] and fallback.game.screen == "title", "English remains playable on fallback")
    end

    local blocked = radio({ settings = settings("CN"), revision = 2, observeSafety = true })
    tick(blocked, 0)
    assert(#blocked.localeLoads == 0 and blocked.scoreLoads == 0 and blocked.text["FIRMWARE UPDATE"],
        "Incompatible firmware still reaches the built-in warning without a locale or storage access")
    local rf = radio({ settings = settings("ES"), rfSlot = 0 })
    tick(rf, 0)
    assert(rf.game.screen == "blocked" and not rf.text["Turn both RF modules off."]
        and rf.scoreLoads == 0 and tick(rf, 0, EXIT) == 1,
        "The supported-firmware RF hold is localized and still closes with RTN")
end

local function testRightGimbal()
    local sticks = { { "ail", "thr" }, { "ail", "ele" }, { "rud", "thr" }, { "rud", "ele" } }
    for mode, axes in ipairs(sticks) do
        local r = radio({ mode = mode, revision = 3 })
        assert(tick(r, 0) == 0 and (r.text["ULTRA DOT"] or 0) & CENTER ~= 0, "Native CENTER title flag")
        assert(tick(r, 0, ENTER) == 0 and r.game.lives == 3, "OK starts a three-life run")
        local x, y = r.game.x, r.game.y
        for _, stick in ipairs({ "ail", "ele", "rud", "thr" }) do r.input[stick] = 1024 end
        r.input[axes[1]], r.input[axes[2]] = 0, 0
        tick(r, 5)
        assert(r.game.x == x and r.game.y == y, "Left gimbal is ignored in mode " .. mode)
        r.input[axes[1]], r.input[axes[2]] = 700, 700
        tick(r, 5)
        assert(r.game.x > x and r.game.y < y, "Right gimbal mapping for mode " .. mode)
        assert(tick(r, 0, EXIT) == 1, "RTN exits")
    end

    local manual = radio({ stickMode = false, revision = 3 })
    tick(manual, 0)
    assert(manual.text["MODE 2  /  WHEEL OR + / -"], "Title shows the manual stick-mode chooser and its default")
    tick(manual, 0, PREV)
    tick(manual, 0, NEXT)
    tick(manual, 0, NEXT)
    assert(manual.game.screen == "title" and manual.text["MODE 3  /  WHEEL OR + / -"],
        "Manual Mode 3 is shown without starting play")
    tick(manual, 0, ENTER)
    local x, y = manual.game.x, manual.game.y
    manual.input.ail, manual.input.ele = 1024, 1024
    tick(manual, 5)
    assert(manual.game.x == x and manual.game.y == y, "Manual Mode 3 ignores its left axes")
    manual.input.rud, manual.input.thr = 700, 700
    tick(manual, 5)
    assert(manual.game.x > x and manual.game.y < y, "Manual Mode 3 steers with rudder and throttle")
end

local function testActionButton(options, name)
    local label = options.target .. " " .. string.upper(name)
    options.input = { [name] = 1024 }
    local r = radio(options)
    tick(r, 5)
    assert(r.game.screen == "title" and not r.disk[SLOT_A] and not r.disk[SLOT_B],
        label .. " already held at launch is ignored")
    r.input[name] = -1024
    tick(r, 5)
    assert(r.game.screen == "title", label .. " release at launch is ignored")
    r.input[name] = 1024
    tick(r, 5)
    assert(r.game.screen == "play" and r.game.lives == 3, label .. " fresh press starts play")

    r.game.bombs = 2
    tick(r, 5)
    assert(r.game.bombs == 2, label .. " hold cannot spend a bomb")
    r.input[name] = 0
    tick(r, 5)
    assert(r.game.bombs == 2, label .. " neutral release cannot spend a bomb")
    r.input[name] = -1024
    tick(r, 5)
    assert(r.game.bombs == 2, label .. " release cannot spend a bomb")
    r.input[name] = 1024
    tick(r, 5, ENTER)
    tick(r, 5)
    assert(r.game.bombs == 1, label .. " fresh press and simultaneous OK spend one bomb")

    r.game.screen, r.game.retryAt = "over", r.clock + 40
    tick(r, 45)
    assert(r.game.screen == "over", label .. " held from previous run cannot retry")
    r.input[name] = -1024
    tick(r, 5)
    assert(r.game.screen == "over", label .. " release cannot retry")
    r.input[name] = 1024
    tick(r, 5)
    assert(r.game.screen == "play" and r.game.lives == 3, label .. " fresh press retries")
end

local function testActionButtons()
    -- The v2.12.6 hardware table reports 2POS for the physically sprung TX16S MK3 SH.
    -- EdgeTX 2.12.5 corrected the earlier 2POS default for the T15 Pro SF.
    local profiles = {
        { "tx15-simu", "sf", 1, 3 }, { "TX15 MAX-simu", "sf", 1, 3 },
        { "tx16smk3-simu", "sh", 2, 3 }, { "TX16S MK3 MAX-simu", "sh", 2, 3 },
        { "gx15-simu", "sh", 1, 3 }, { "GX15 MAX-simu", "sh", 1, 3 },
        { "gx10-simu", "sh", 1, 6 }, { "GX10 MAX-simu", "sh", 1, 6 },
        { "t15pro-simu", "sf", 2, 3 }, { "t15pro-simu", "sf", 1, 5 },
        { "t15h7-simu", "sf", 1, 5 }, { "t18h7-simu", "sh", 1, 5 },
        { "pa01-simu", "sf", 1, 3 }, { "st16-simu", "sh", 1, 3 },
        { "t22-simu", "sg", 1, 3 }, { "v12-simu", "sd", 1, 3 },
        { "v15-simu", "sf", 1, 5 }, { "h17-simu", "sg", 1, 5 },
    }
    for _, profile in ipairs(profiles) do
        local target, button, kind, revision = table.unpack(profile)
        local switches = { sd = 3, sf = 2, sg = 2, sh = 2 }
        switches[button] = kind
        testActionButton({ target = target, revision = revision, switches = switches }, button)
    end

    testActionButton({ target = "tx15-simu", switches = { sf = 0, sh = 1 }, mixSources = false }, "sh")
    testActionButton({ target = "tx15-simu", switches = { sf = 2, sh = 1 }, mixSources = false, sourceIndex = false }, "sh")
    testActionButton({ target = "tx15-simu", revision = 3, switches = { sf = 1 }, switchInfo = false }, "sf")
    for _, options in ipairs({
        { target = "tx15-simu", switches = { sf = 0 } },
        { target = "tx15-simu", switches = { sf = 2 } },
        { target = "tx16smk3-simu", switches = { sh = 3 } },
        { target = "c14-simu", width = 320, height = 240, revision = 3, switches = { sf = 2, sd = 3 } },
    }) do
        local r = radio(options)
        for name in pairs(options.switches) do r.input[name] = 1024 end
        tick(r, 5)
        assert(r.game.screen == "title", options.target .. " falls back safely to OK")
        assert(tick(r, 0, ENTER) == 0 and r.game.screen == "play" and r.game.bombs == 0,
            options.target .. " OK starts without a phantom bomb")
        r.game.bombs = 2
        for name in pairs(options.switches) do r.input[name] = -1024 end
        tick(r, 5)
        for name in pairs(options.switches) do r.input[name] = 1024 end
        tick(r, 5)
        assert(r.game.bombs == 2, options.target .. " disabled or maintained switches cannot spend a bomb")
        tick(r, 0, ENTER)
        assert(r.game.bombs == 1, options.target .. " OK spends one bomb")
        r.game.screen, r.game.retryAt = "over", r.clock + 40
        tick(r, 5, ENTER)
        assert(r.game.screen == "over", "Retry delay applies to OK")
        tick(r, 40, ENTER)
        assert(r.game.screen == "play" and tick(r, 0, EXIT) == 1, "OK retries and RTN exits")
    end
end

local function testControls()
    testRightGimbal()
    testActionButtons()
    for _, options in ipairs({
        { rfSlot = 0 }, { rfSlot = 1 }, { mono = true }, { width = 299 }, { height = 219 },
        { target = "tx16s-simu" }, { missingSource = "ail" }, { revision = 2 },
        { target = "t15h7-simu", revision = 4 }, { target = "t18h7-simu", revision = 4 },
        { target = "v15-simu", revision = 4 }, { target = "h17-simu", revision = 4 },
        { target = "gx10-simu", revision = 5 },
    }) do
        local r = radio(options)
        assert(tick(r, 0, ENTER) == 0 and r.game.screen == "blocked" and r.text["RTN to exit"],
            "The hardware, firmware, stick and RF guard keeps the tools panel usable")
        assert(tick(r, 0, EXIT) == 1 and not next(r.disk), "RTN exits a blocked screen without writing a score")
    end
end

local function testPreflightSafety()
    local function quiet(r, input, storage, audioProbe, audio)
        local activity = r.activity
        assert(activity.input == input and activity.storage == storage and activity.audioProbe == audioProbe
            and #r.audio == audio, "Blocked states must avoid input, score storage and audio")
    end
    local function version(major, minor, revision, target, osName)
        return function() return "9.9.9", target or "tx15-simu", major, minor, revision, osName end
    end
    for _, fixture in ipairs({
        { false, "2.12.3", "Unavailable" },
        { function() error("Version unavailable") end, "2.12.3", "Unavailable" },
        { version(nil, 12, 12), "2.12.3", "Unavailable" },
        { version(2, "12", 12), "2.12.3", "Unavailable" },
        { version(2, 12, nil, "gx10-simu"), "2.12.6", "Unavailable" },
        { version(2, 12, 3.5), "2.12.3", "Unavailable" },
        { version(2, 12, math.huge), "2.12.3", "Unavailable" },
        { version(2, 12, 5, nil, "OpenTX"), "2.12.3", "Unavailable" },
        { version(2, 11, 103), "2.12.3", "2.11.103" },
        { version(2, 12, 5, "gx10-simu"), "2.12.6", "2.12.5" },
    }) do
        local r = radio({ versionAPI = fixture[1], observeSafety = true, captureAudio = true, soundPack = true })
        local g = r.game
        assert(g.screen == "blocked" and g.blockKind == "firmware" and not g.screenArt
            and g.requiredFirmware == fixture[2] and g.detectedFirmware == fixture[3],
            "Unverified firmware closes the gate and names the verified per-target threshold")
        assert(tick(r, 0, ENTER) == 0 and tick(r, 0, EXIT) == 1, "Firmware block ignores OK and allows RTN")
        quiet(r, 0, 0, 0, 0)
    end

    for _, fixture in ipairs({
        { rfSlot = 0 }, { rfSlot = 1 }, { modelAPI = false }, { modelAPI = {} },
        { modelAPI = { getModule = function(slot) return slot == 0 and { Type = 0 } or nil end } },
        { modelAPI = { getModule = function(slot) return { Type = slot == 0 and 0 or "0" } end } },
        { modelAPI = { getModule = function(slot) if slot == 1 then error("RF unavailable") end return { Type = 0 } end } },
    }) do
        fixture.observeSafety, fixture.captureAudio, fixture.soundPack = true, true, true
        local r = radio(fixture)
        assert(r.game.screen == "blocked" and r.game.blockKind == "rf" and not r.game.rfConfirmedOff,
            "Both module states must explicitly report numeric Off")
        assert(tick(r, 0, ENTER) == 0 and tick(r, 0, EXIT) == 1, "RF block ignores OK and allows RTN")
        quiet(r, 0, 0, 0, 0)
    end

    local modules = { [0] = 0, [1] = 0 }
    local reads = { [0] = 0, [1] = 0 }
    local r = radio({ observeSafety = true, captureAudio = true, soundPack = true,
        modelAPI = { getModule = function(slot)
            reads[slot] = reads[slot] + 1
            if modules[slot] == nil then error("RF unavailable") end
            return { Type = modules[slot] }
        end },
    })
    assert(reads[0] == 1 and reads[1] == 1 and r.game.rfConfirmedOff, "Startup verifies both modules before normal game setup")
    tick(r, 0, ENTER)
    local g = r.game
    assert(g.screen == "play" and reads[0] == 2 and reads[1] == 2, "Starting play rechecks both modules")
    local x, time = g.x, g.ticks
    local input, storage, audioProbe, audio = r.activity.input, r.activity.storage, r.activity.audioProbe, #r.audio
    modules[1], g.bombs, g.best, r.input.ail = nil, 1, 7, 1024
    tick(r, 5, ENTER)
    assert(g.screen == "blocked" and g.blockKind == "rf" and g.x == x and g.ticks == time and g.bombs == 1,
        "Loss of RF verification interrupts play before movement or a bomb press")
    modules[1] = 0
    tick(r, 5, ENTER)
    assert(g.screen == "blocked" and tick(r, 0, EXIT) == 1, "The live RF interruption stays latched until reopen")
    quiet(r, input, storage, audioProbe, audio)
    r.tool.init()
    r.game = upvalue(r.tool.run, "game")
    assert(r.game.screen == "title" and r.game.rfConfirmedOff, "Reopening rechecks both modules and restores normal play")

    for _, event in ipairs({ LONG_ENTER, ENTER }) do
        local options = { observeSafety = true, captureAudio = true, soundPack = true }
        r = radio(options)
        tick(r, 0, event)
        if event == ENTER then r.game.screen, r.game.retryAt = "over", r.clock end
        local slots = r.activity.storage
        r.game.best, options.rfSlot = 7, 0
        assert(tick(r, 0, EXIT) == 1 and r.game.blockKind == "rf" and r.activity.storage == slots,
            "RTN after RF changes neither repaints the title from About nor writes a result score")
    end
end

local function testRecords()
    local r = radio({})
    assert(r.game.screen == "title" and r.scoreLoads == 1 and string.match(r.disk[SCORE_KEY], "^UDKEY1 "),
        "Score preflight creates the first local key before showing a fresh title")
    r.input.sf = 1024
    tick(r, 0)
    assert(r.game.level == 1 and r.game.savedBest == 1 and string.match(r.disk[SLOT_A], "^UD2 ")
        and string.match(r.disk[SLOT_B], "^UD2 "), "SF starts and authenticates level 1 in both slots")
    for level = 2, 5 do
        r.game.age = 1099
        tick(r, 1)
        assert(r.game.level == level and r.game.savedBest == level, "Save each newly reached level")
    end
    assert(r.game.lives == 4, "Level 5 still awards a life")
    local fresh = radio({ disk = r.disk })
    tick(fresh, 0)
    assert(fresh.game.best == 5 and fresh.text["BEST 5"], "Verified best shown after reloading")
    local latest = r.game.scores.slot == 1 and SLOT_A or SLOT_B
    local rejected = "UD1 99\n"
    r.disk[latest] = rejected
    local held = radio({ disk = r.disk })
    tick(held, 0, ENTER)
    assert(held.game.screen == "blocked" and held.text["SAVE HOLD"] and not held.text["BEST 99"]
        and r.disk[latest .. ".rejected-1"] == rejected and not held.game.scores.canReset,
        "Tampering is quarantined and the current launch stays blocked even with a verified backup")
    assert(tick(held, 0, EXIT) == 1, "Recovered scores require a new launch")
    local recovered = radio({ disk = r.disk })
    tick(recovered, 0)
    assert(recovered.game.best == 4 and recovered.text["BEST 4"] and not recovered.text["BEST 99"],
        "Only the verified backup is displayed on the next launch")
end

local function testScoreResetHold()
    local rejected = "UD1 42\n"
    local disk = { [SLOT_A] = rejected }
    local r = radio({ disk = disk, width = 320, height = 240, art = "valid" })
    r.input.sf, r.input.ail = 1024, 1024
    tick(r, 5, ENTER)
    assert(r.game.screen == "blocked" and r.game.blockKind == "score" and r.text["SAVE HOLD"]
        and r.text["HOLD OK  FRESH START"] and not r.text["BEST 42"] and not r.game.ticks and r.opens == 0,
        "Unverified saves never reach the title, gameplay, or bitmap path")

    tick(r, 5, LONG_ENTER)
    assert(r.game.scoreConfirm and r.text["START FRESH?"] and r.text["This clears the saved best level."],
        "Long OK opens a confirmation naming the saved best level")
    tick(r, 1, ENTER)
    tick(r, 1)
    assert(r.game.scoreConfirm and r.game.blockKind == "score" and disk[SLOT_A] == rejected and not disk[SCORE_KEY],
        "A release, short OK, or held SF cannot confirm a reset")
    assert(tick(r, 0, EXIT) == 1 and disk[SLOT_A] == rejected, "RTN cancels without resetting scores")

    r = radio({ disk = disk })
    tick(r, 5, LONG_ENTER)
    tick(r, 5, ENTER)
    tick(r, 5, LONG_ENTER)
    assert(r.game.screen == "blocked" and r.game.blockKind == "score-reset" and r.text["FRESH START READY"]
        and r.text["Exit and reopen Ultra Dot."] and not disk[SLOT_A] and disk[SLOT_A .. ".rejected-1"] == rejected
        and disk[SCORE_KEY], "The second hold preserves rejected data and prepares a new local key")
    tick(r, 1, ENTER)
    assert(r.game.screen == "blocked" and tick(r, 0, EXIT) == 1, "Reset completion cannot start a run")
    r = radio({ disk = disk })
    tick(r, 0)
    assert(r.game.screen == "title" and r.text["BEST 0"], "Fresh start returns to a verified empty best after reopening")

    local options = { disk = { [SLOT_A] = rejected } }
    r = radio(options)
    tick(r, 0, LONG_ENTER)
    options.rfSlot = 1
    tick(r, 5, LONG_ENTER)
    assert(r.game.blockKind == "rf" and r.text["PREFLIGHT HOLD"] and options.disk[SLOT_A] == rejected,
        "Loss of RF verification outranks an open reset confirmation")

    r = radio({ missingScoreModule = true })
    tick(r, 0, LONG_ENTER)
    assert(r.game.blockKind == "score" and r.text["Score module is unavailable."] and not r.game.scoreConfirm,
        "A missing score module fails closed with no reset option")
    for _, unsafe in ipairs({ { rfSlot = 0 }, { revision = 2 } }) do
        r = radio(unsafe)
        assert(r.game.screen == "blocked" and r.scoreLoads == 0 and not next(r.disk),
            "Firmware and RF preflight run before the score module loads")
    end

    r = radio({ captureAudio = true, soundPack = true })
    tick(r, 0, ENTER)
    r.disk[SLOT_B], r.game.age = rejected, 1099
    r.text = {}
    tick(r, 1)
    assert(r.game.screen == "blocked" and r.game.blockKind == "score" and r.text["SAVE HOLD"]
        and #r.audio == 1, "A failed new-record verification interrupts the run before displaying or sounding the record")
    local ticks = r.game.ticks
    r.input.sf, r.input.ail = 1024, 1024
    tick(r, 5, ENTER)
    assert(r.game.ticks == ticks and tick(r, 0, EXIT) == 1, "The live hold blocks play and still allows RTN")
end

local function assertBands(r, scene, offset, count)
    for i = 1, count do
        local path = "/SCRIPTS/UltraDot/" .. scene .. "_band_" .. (i - 1) * 16 .. ".bmp"
        assert(r.artPaths[offset + i] == path, "Strips are read once in source-row order")
    end
end

local function testTitleArt()
    local valid = radio({ art = "valid", target = "tx15", memory = 190000 })
    tick(valid, 0)
    assert(valid.opens == 0 and valid.text["ULTRA DOT"], "First callback paints the vector title immediately")
    for i = 1, 10 do
        if i == 10 then valid.memory = 188000 end
        valid.text = {}
        tick(valid, 2)
        assert(valid.opens == i and valid.blits == i and valid.text["ULTRA DOT"] and valid.text["SF / OK  START"],
            "Each callback paints one strip and keeps the title and controls visible")
    end
    assertBands(valid, "title", 0, 10)
    tick(valid, 2)
    assert(valid.calls == 0 and valid.opens == 10, "Completed title reuses the framebuffer")
    assert(valid.text["HOLD OK  ABOUT"], "Title advertises the About shortcut")
    assert(tick(valid, 0, LONG_ENTER) == 0 and valid.game.screen == "about", "Holding OK opens About")
    assert(valid.text["Based on Ultra Dot,"] and valid.text["created by DefyGravityFPV / Variable Gravity."],
        "About identifies the original title and creator")
    tick(valid, 0, ENTER)
    assert(valid.game.screen == "about" and not valid.disk[SLOT_A] and not valid.disk[SLOT_B],
        "Releasing OK does not start a run from About")
    assert(tick(valid, 0, EXIT) == 0 and valid.game.screen == "title" and valid.blits == 10,
        "RTN returns from About and first paints the built-in title")
    valid.memory = 190000
    tick(valid, 2)
    assertBands(valid, "title", 10, 1)
    tick(valid, 0, ENTER)
    assert(valid.game.screen == "play" and valid.opens == 11, "Starting play interrupts an unfinished title image")

    local interrupted = radio({ art = "valid" })
    tick(interrupted, 0)
    tick(interrupted, 2)
    assert(tick(interrupted, 2, EXIT) == 1 and interrupted.opens == 1,
        "RTN leaves a title whose artwork is still streaming")

    local obsolete = radio({ art = "valid", revision = 2 })
    tick(obsolete, 0)
    tick(obsolete, 2)
    assert(obsolete.game.screen == "blocked" and obsolete.opens == 0 and obsolete.blits == 0,
        "Firmware below the supported minimum is blocked before title art decoding")

    for _, options in ipairs({
        { art = "missing" }, { art = "invalid" },
        { art = "valid", target = "tx15", memory = 180000 },
        { art = "valid", width = 400 },
    }) do
        local r = radio(options)
        tick(r, 0)
        tick(r, 2)
        tick(r, 2)
        local expected = (options.art == "missing" or options.art == "invalid") and 1 or 0
        assert(r.opens == expected and r.blits == 0 and r.text["ULTRA DOT"], "Rejected art keeps the vector title")
        assert(r.calls == 0, "Rejected title preserves its drawn framebuffer")
    end

    local interruptedMemory = radio({ art = "valid", target = "tx15", memory = 190000, captureDraw = true })
    tick(interruptedMemory, 0)
    tick(interruptedMemory, 2)
    interruptedMemory.memory = 180000
    tick(interruptedMemory, 2)
    local first = interruptedMemory.draws[1]
    assert(interruptedMemory.opens == 1 and first[1] == "drawFilledRectangle" and first[4] == 480 and first[5] == 320,
        "The guard runs again for each band and repaints the full fallback if memory drops")
end

local function testResultsArt()
    local function lose(r)
        local game = r.game
        local hazard = game.hazards[1]
        hazard.kind, hazard.radius, hazard.delay, hazard.age, hazard.vx, hazard.vy = 1, 4, 0, 0, 0, 0
        hazard.x, hazard.y, game.count, game.lives = game.x, game.y, 1, 1
        r.text = {}
        tick(r, 1)
        assert(game.screen == "over" and r.text["SIGNAL LOST"] and not r.text["SF / OK  RETRY"],
            "Vector results paint immediately, with retry still locked")
    end

    for _, options in ipairs({
        { art = "valid", target = "tx15", memory = 190000, opens = 11, blits = 11 },
        { art = "valid", resultArt = "missing", resultBand = 32, opens = 4, blits = 3 },
        { art = "valid", resultArt = "invalid", opens = 2, blits = 1 },
        { art = "valid", target = "tx15", memory = 190000, lowMemory = true, opens = 1, blits = 1 },
        { art = "valid", width = 320, height = 240, opens = 0, blits = 0 },
        { art = "valid", width = 800, height = 480, opens = 0, blits = 0 },
    }) do
        local r = radio(options)
        tick(r, 0)
        tick(r, 2)
        tick(r, 0, ENTER)
        if options.lowMemory then r.memory = 180000 end
        local opensOnTitle = r.opens
        lose(r)
        assert(r.opens == opensOnTitle, "No bitmap opens on the first results callback")
        for _ = 1, 10 do
            local before = r.opens
            tick(r, 2, ENTER)
            assert(r.opens <= before + 1 and r.text["SIGNAL LOST"], "The result text stays visible during streaming")
        end
        assert(r.game.screen == "over" and r.opens == options.opens and r.blits == options.blits,
            "Results stream their own artwork within display and memory bounds")
        assertBands(r, "signal-lost", opensOnTitle, r.opens - opensOnTitle)
        tick(r, 2)
        assert(r.calls == 0 and r.opens == options.opens, "Results reuse the framebuffer")
        tick(r, 40)
        assert(r.text["SF / OK  RETRY"] and r.calls > 0 and r.opens == options.opens,
            "Unlocking retry redraws just the controls without opening the bitmap again")
        tick(r, 0, ENTER)
        assert(r.game.screen == "play" and r.game.lives == 3, "Retry starts a new run")
        lose(r)
        assert(r.opens == options.opens, "Retry resets the first results frame")
    end

    local early = radio({ art = "valid" })
    tick(early, 0, ENTER)
    lose(early)
    for _ = 1, 8 do tick(early, 5) end
    assert(early.opens == 8 and early.text["SF / OK  RETRY"], "Retry becomes available during the stream")
    tick(early, 1, ENTER)
    assert(early.game.screen == "play" and early.opens == 8, "Retry interrupts the unfinished result image")
end

local function testBlockedArt()
    local function assertRfInstructions(r)
        assert(r.text["PREFLIGHT HOLD"] and r.text["Turn both RF modules off."]
            and r.text["1  Open Model Setup"] and r.text["2  Set Internal RF to OFF"]
            and r.text["3  Set External RF to OFF"] and r.text["RTN to exit"],
            "The RF hold shows its reason, recovery steps, and exit")
    end

    for _, options in ipairs({
        { target = "tx15", memory = 190000, opens = 10, blits = 10 },
        { target = "tx15", memory = 180000, opens = 0, blits = 0 },
        { target = "tx15", memoryError = true, opens = 0, blits = 0 },
        { rfArt = "missing", rfBand = 32, opens = 3, blits = 2 },
        { rfArt = "invalid", opens = 1, blits = 0 },
        { rfArt = "draw-error", opens = 1, blits = 1 },
        { width = 320, height = 240, opens = 0, blits = 0 },
        { width = 800, height = 480, opens = 0, blits = 0 },
    }) do
        options.art, options.rfSlot = "valid", 0
        local r = radio(options)
        tick(r, 0, ENTER)
        assert(r.game.screen == "blocked" and r.opens == 0, "RF hold paints its drawn warning first")
        assertRfInstructions(r)
        for _ = 1, 10 do
            local before = r.opens
            tick(r, 2, ENTER)
            assert(r.opens <= before + 1, "The RF hold admits at most one decoder per callback")
            assertRfInstructions(r)
        end
        assert(r.game.screen == "blocked" and r.opens == options.opens and r.blits == options.blits,
            "Only a compatible screen streams the guarded RF artwork")
        assertBands(r, "rf-hold", 0, r.opens)
        tick(r, 2)
        assert(r.calls == 0 and r.opens == options.opens, "The blocked framebuffer is reused")
        assert(tick(r, 0, EXIT) == 1, "RTN leaves preflight")
    end

    for _, size in ipairs({ { 320, 240 }, { 480, 320 }, { 800, 480 } }) do
        local r = radio({ art = "valid", target = "gx10-simu", revision = 5, width = size[1], height = size[2] })
        tick(r, 0, ENTER)
        assert(r.game.screen == "blocked" and r.text["FIRMWARE UPDATE"] and r.text["Required  EdgeTX 2.12.6"]
            and r.text["Detected  2.12.5"] and r.text["Update EdgeTX for this radio."]
            and r.text["Reopen Ultra Dot after updating."] and r.text["RTN to exit"],
            "Incompatible firmware shows both versions and update steps")
        tick(r, 2, ENTER)
        assert(r.game.screen == "blocked" and r.opens == 0 and r.blits == 0,
            "Firmware warning never attempts art or starts a run")
    end

    local scoreHold = radio({ art = "valid", missingScoreModule = true })
    tick(scoreHold, 0)
    tick(scoreHold, 2)
    assert(scoreHold.game.screenArt and scoreHold.text["SAVE HOLD"] and scoreHold.opens == 0,
        "Even an artwork-capable receiver never opens a strip for the score hold")
end

local function testCombat()
    local r = radio({})
    tick(r, 0, ENTER)
    local game = r.game
    for kind = 1, 3 do
        game.bonusKind, game.bonusX, game.bonusY, game.bonusUntil = kind, game.x, game.y, game.ticks + 5
        tick(r, 1)
        assert(game.bonusKind == nil, "Flying through a pickup collects it")
    end
    assert(game.bombs == 1 and game.shield and game.slow > 0, "All three powerups applied")
    local hazard = game.hazards[1]
    hazard.kind, hazard.radius, hazard.delay, hazard.age, hazard.vx, hazard.vy = 1, 4, 0, 0, 0, 0
    hazard.x, hazard.y, game.count = game.x, game.y, 1
    tick(r, 1)
    assert(game.count == 0 and not game.shield and game.lives == 3, "Shield absorbs one collision")
    game.count = 1
    tick(r, 0, ENTER)
    assert(game.bombs == 0 and game.count == 0, "OK clears the arena with a collected bomb")

    for lives = 2, 0, -1 do
        hazard.x, hazard.y, game.count, game.grace = game.x, game.y, 1, 0
        tick(r, 1)
        assert(game.lives == lives, "A collision takes one life")
    end
    assert(game.screen == "over", "Zero lives ends the game")
    tick(r, 40, ENTER)
    assert(game.screen == "play" and game.level == 1 and game.lives == 3, "OK retries after game over")
end

local function testCadence()
    local baseline
    for _, rate in ipairs(rates) do
        local r = radio({ countOnly = true })
        tick(r, 0, ENTER)
        r.game.grace = 2201
        for frame = 1, 22 * rate do
            local before = (frame - 1) * 100 // rate
            local after = frame * 100 // rate
            r.input.ail = before < 1100 and 300 or -300
            tick(r, after - before)
        end
        local game = r.game
        local snapshot = { game.ticks, game.level, game.lives, game.x, game.y, game.count, game.savedBest }
        assert(game.ticks == 2200 and game.level == 3 and game.age == 0, "Fixed 100 Hz physics")
        if baseline then
            for i, value in ipairs(snapshot) do assert(value == baseline[i], "Callback rate changed gameplay timing") end
        end
        baseline = snapshot
    end
end

local function shipFixture(options)
    local r = radio(options or {})
    tick(r, 0, ENTER)
    local game = r.game
    local step = upvalue(upvalue(r.tool.run, "advanceRun"), "step")
    local spawn = upvalue(upvalue(step, "sendShip"), "spawn")
    game.level = 8
    game.spawnIn, game.volleyIn, game.shipIn, game.nextBonus = 10000, 10000, 10000, 10000
    local function ready(kind, distance)
        spawn(kind, 1, 0.5, 0, 0, 1)
        local ship = game.ships[game.shipCount]
        ship.x, ship.y = game.x - distance, game.y
        ship.phase, ship.timer = "ready", 205
        return ship
    end
    return r, game, ready
end

local function testShipWeapons()
    local r, game, ready = shipFixture()
    local lancer, other = ready(3, 130), ready(5, 42)
    tick(r, 1)
    assert(game.actionShip == lancer and lancer.aimX == 1 and lancer.aimY == 0, "Lancer starts by facing the player")
    assert(not game.projectile and other.phase == "ready", "Only one ship can start an action at a time")
    game.y = game.y + 32
    for _ = 1, 4 do tick(r, 10) end
    local dx, dy = lancer.aimX, lancer.aimY
    assert(dy > 0 and lancer.timer == 52 and not game.projectile, "Lancer tracks movement before its final warning")
    game.y = game.y + 32
    tick(r, 10)
    assert(lancer.aimX == dx and lancer.aimY == dy and not game.projectile, "Lancer holds its aim through the dodge window")
    for _ = 1, 5 do tick(r, 10) end
    local bolt = game.projectile
    assert(game.count == 3 and bolt.kind == 6 and bolt.vx > 0 and bolt.vy > 0
        and math.abs(bolt.vx * dy - bolt.vy * dx) < 0.001, "The single bolt follows the locked aim")
    game.volleyIn = 1
    for _ = 1, 4 do tick(r, 10) end
    assert(game.count == 3 and game.projectile == bolt and lancer.phase == "exit" and other.phase == "ready",
        "A live bolt blocks another shot, ship ability, or new formation")
    game.bombs = 1
    tick(r, 0, ENTER)
    assert(game.shipCount == 0 and game.count == 0 and not game.projectile, "Bomb removes ships and projectiles together")

    r, game, ready = shipFixture()
    lancer = ready(3, 100)
    tick(r, 1)
    assert(lancer.aimX == 1, "Lancer lines up a single shot")
    game.x = game.x - 65
    for _ = 1, 10 do tick(r, 10) end
    assert(game.count == 1 and lancer.phase == "exit", "Lancer aborts if the player is too close to its muzzle")
end

local function testShipAbilities()
    local r, game, ready = shipFixture({ captureAudio = true, soundPack = true })
    game.level = 6
    local gravitor = ready(5, 45)
    local x, y = game.x, game.y
    tick(r, 1)
    assert(gravitor.phase == "charge" and game.actionShip == gravitor and r.text["GRAVITOR"],
        "Gravitor parks and warns first")
    for _ = 1, 6 do tick(r, 10) end
    tick(r, 8)
    assert(gravitor.phase == "active" and game.x == x, "Gravity begins after the full 680 ms warning")
    assert(string.match(r.audio[2], "/gravwarn%.wav$") and string.match(r.audio[3], "/gravity%.wav$"),
        "Charge and activation play separate gravity cues")
    tick(r, 10)
    assert(game.x < x - 3 and game.y > y, "Gravity pulls a centered stick toward the dropped core")
    local nearPull = x - game.x
    game.x, game.y = gravitor.x + 95, gravitor.y
    x = game.x
    tick(r, 10)
    assert(game.x < x and game.x > x - nearPull, "The outer field pulls more gently than the area near the core")
    assert(game.gravityReach == 212 and gravitor.well.radius == 156, "The regular well reports its mesh and force radii")
    game.x, game.y = gravitor.x + 178, gravitor.y
    x = game.x
    tick(r, 1)
    assert(game.x < x and game.x > x - 0.2 and game.y > gravitor.y,
        "The soft fringe pulls toward the dropped core beyond the 156 px mesh")
    game.x, game.y = gravitor.x + 211, gravitor.y
    x = game.x
    tick(r, 1)
    assert(game.x < x, "The pull reaches just inside the outer halo")
    game.x, game.y = gravitor.x + 212, gravitor.y
    x = game.x
    tick(r, 1)
    assert(game.x == x and game.y == gravitor.y, "Pull is zero at the outer halo")
    game.x = gravitor.x + 30
    x = game.x
    r.input.ail = 1024
    tick(r, 10)
    assert(game.x > x + 12 and game.x < x + 30, "The well cuts thrust, and full stick still moves outward")
    local steadyDuration = gravitor.well.duration
    r.input.ail = 0
    game.x, game.y, game.shield = gravitor.x, gravitor.y, true
    tick(r, 1)
    assert(game.shield and game.actionShip == gravitor, "The old core position no longer causes contact damage")
    game.x, game.y = gravitor.x + 14, gravitor.coreY
    tick(r, 1)
    assert(not game.shield and game.lives == 3 and not game.actionShip, "Contact with the visible core breaks armor")

    local surge = ready(5, 45)
    assert(surge.well.surge and surge.well.duration > steadyDuration,
        "The next Gravitor uses the stronger pulse profile")
    game.patternWait = 0
    tick(r, 1)
    for _ = 1, 7 do tick(r, 10) end
    assert(game.actionShip == surge and surge.phase == "active", "The pulsing field activates through the same warning")
    game.bombs = 1
    tick(r, 0, ENTER)
    assert(not game.actionShip and game.count == 0, "Bomb breaks an active gravity well")

    r, game, ready = shipFixture()
    local skipper = ready(7, 130)
    x, y = skipper.x, skipper.y
    tick(r, 1)
    game.y = game.y + 30
    for _ = 1, 6 do tick(r, 10) end
    assert(skipper.phase == "charge" and skipper.x == x and skipper.y == y, "Skipper holds still during its warning")
    tick(r, 6)
    tick(r, 10)
    assert(skipper.phase == "active" and skipper.x > x + 40 and skipper.y == y and not game.projectile,
        "The Skipper hull dashes along the fixed warning lane")
end

local function testAce()
    for _, direction in ipairs({ -1, 1 }) do
        local r, game, ready = shipFixture()
        local ship = ready(10, 130)
        local originY = ship.y
        tick(r, 1)
        assert(game.actionShip == ship and ship.phase == "scan", "The Ace watches before committing")
        r.input.ele = direction * 600
        for _ = 1, 5 do tick(r, 10) end
        tick(r, 4)
        assert(ship.phase == "flank", "The Ace moves to a flank after scanning")
        local targetX, targetY = ship.targetX, ship.targetY
        assert((targetY - originY) * direction < -40 and (ship.flankY - originY) * direction < -25,
            "Opposite player movements produce opposite leads and flank choices")
        r.input.ele = -direction * 600
        for _ = 1, 3 do tick(r, 10) end
        tick(r, 6)
        assert(ship.phase == "charge" and ship.targetX == targetX and ship.targetY == targetY,
            "Reversing baited the Ace into a fixed lane")
        local aimX, aimY = ship.aimX, ship.aimY
        for _ = 1, 6 do tick(r, 10) end
        tick(r, 2)
        assert(game.projectile and game.projectile.sourceKind == 10 and game.projectile.vx * aimX > 0
            and math.abs(game.projectile.vx * aimY - game.projectile.vy * aimX) < 0.001,
            "The Ace fires exactly one straight bolt on the advertised lane")
    end
end

local function testTriad()
    local r, game, ready = shipFixture()
    game.level = 9
    local ship = ready(11, 135)
    local step = upvalue(upvalue(r.tool.run, "advanceRun"), "step")
    local contact = upvalue(upvalue(step, "advanceHazards"), "triadContact")
    local pose = upvalue(contact, "triadPose")
    local period = upvalue(pose, "triadPeriod")
    local nextX, nextY = pose(ship, 1)
    ship.age = period / 3
    local phaseX, phaseY = pose(ship, 0)
    assert(math.abs(phaseX - nextX) + math.abs(phaseY - nextY) < 0.001, "The craft share one path a third of a lap apart")

    local nearest, furthest = math.huge, 0
    local centerOccupied, centerClear = false, false
    for age = 0, period do
        ship.age = age
        local ax, ay = pose(ship, 0)
        local bx, by = pose(ship, 1)
        local cx, cy = pose(ship, 2)
        assert(math.abs(ax + bx + cx) + math.abs(ay + by + cy) < 0.01, "The natural orbit stays centered on the formation")
        assert(contact(ship, ship.x + ax, ship.y + ay) and contact(ship, ship.x + bx, ship.y + by)
            and contact(ship, ship.x + cx, ship.y + cy), "Each rendered hull has contact throughout the orbit")
        local separation = (ax - bx) ^ 2 + (ay - by) ^ 2
        nearest, furthest = math.min(nearest, separation), math.max(furthest, separation)
        local centralContact = contact(ship, ship.x, ship.y)
        centerOccupied, centerClear = centerOccupied or centralContact, centerClear or not centralContact
    end
    ship.age = 0
    assert(nearest > 16 ^ 2 and furthest > nearest * 2, "The natural orbit varies separation without overlapping hulls")
    assert(centerOccupied and centerClear, "The orbit's crossing can be occupied or clear")

    tick(r, 1)
    assert(r.text["THREE BODY ENTITY"] and ship.phase == "triadTrack" and game.actionShip == ship,
        "The Three Body Entity announces its hunt")
    local startX, startY = ship.x - game.x, ship.y - game.y
    for _ = 1, 13 do tick(r, 10) end
    local huntX, huntY = ship.x - game.x, ship.y - game.y
    assert(ship.phase == "triadTrack" and huntX * startX + huntY * startY < 0
        and huntX * huntX + huntY * huntY > 85 ^ 2, "The formation stalks around the player before committing")
    r.input.ele = 520
    for _ = 1, 3 do tick(r, 10) end
    tick(r, 8)
    local tx, ty, sx, sy = ship.targetX, ship.targetY, ship.x, ship.y
    assert(ship.phase == "triadLock" and ty < game.y - 12, "The Triad visibly leads player motion")
    local aimX, aimY = ship.aimX, ship.aimY
    r.input.ele = -520
    for _ = 1, 5 do tick(r, 10) end
    assert(ship.x == sx and ship.y == sy and ship.targetX == tx and ship.targetY == ty
        and ship.phase == "triadLock", "Reversing during the warning baits the fixed charge")
    tick(r, 7)
    tick(r, 10)
    local diveX, diveY = ship.x - sx, ship.y - sy
    assert(ship.phase == "triadDive" and diveX * aimX + diveY * aimY > 20
        and math.abs(diveX * aimY - diveY * aimX) < 0.001 and not game.projectile,
        "The formation crosses its marked lane without firing")
end

local function testAdvancedGravity()
    local purpleTurns, blueTurn = {}
    for i = 1, 3 do
        local r, game, ready = shipFixture({ captureDraw = true })
        game.level, game.wellLaunches = i == 3 and 8 or 6, i == 2 and 1 or 0
        local gravitor = ready(5, 65)
        local well = gravitor.well
        assert(not not well.bends == (i == 3), "Only Dead Horizon uses the major-well profile")
        gravitor.x, gravitor.y = 240, 170
        game.x, game.y = 430, 260
        tick(r, 1)
        assert(r.text[i == 3 and "DEAD HORIZON" or "GRAVITOR"], "The callout identifies which well is arming")
        for _ = 1, 7 do tick(r, 10) end
        assert(gravitor.phase == "active", "The Gravitor opens its field after warning")

        local movePlayer = upvalue(upvalue(upvalue(r.tool.run, "advanceRun"), "step"), "movePlayer")
        local coreY, timer = gravitor.coreY, gravitor.timer
        gravitor.coreY, gravitor.timer = gravitor.y, 84
        game.x, game.y = gravitor.x + 85, gravitor.y
        local x = game.x
        movePlayer(0, 0, 1)
        assert(x - game.x > (i == 3 and 1.0 or 0.70), "The field pulls at a meaningful distance from its core")
        game.x = gravitor.x + 3
        x = game.x
        movePlayer(3.5, 0, 1)
        assert(game.x - x >= 0.49, "Full outward stick can still overcome the well at its peak")
        gravitor.coreY, gravitor.timer = coreY, timer
        game.x, game.y = 430, 260

        for j, kind in ipairs({ 1, 6 }) do
            local item = game.hazards[j + 1]
            item.x, item.y = gravitor.x - 212, gravitor.y
            item.vx, item.vy, item.kind, item.radius, item.delay, item.age = 2.8, 0, kind, 4, 0, 0
        end
        game.count = 3
        local plasma, bolt = game.hazards[2], game.hazards[3]
        if not well.bends then
            local x = plasma.x
            tick(r, 1)
            assert(plasma.vx == 2.8 and plasma.vy == 0 and math.abs(plasma.x - x - 2.8) < 0.001,
                "Passing plasma is untouched at the regular well's outer halo")
        end
        plasma.x, plasma.y = gravitor.x + 178, gravitor.y - 18
        tick(r, 1)
        assert(plasma.vy > 0 and plasma.turnUsed > 0, "Passing plasma deflects between the mesh and the outer halo")
        for _, item in ipairs({ plasma, bolt }) do
            item.x, item.y, item.vx, item.vy, item.turnUsed = 177, 185, 2.8, 0, nil
        end
        local drawHazards = upvalue(upvalue(r.tool.run, "drawPlay"), "drawHazards")
        local drawTrail = upvalue(upvalue(drawHazards, "drawBody"), "drawBendTrail")
        local minSpeed, mostSegments = 2.8, 0
        for _ = 1, 86 do
            if game.count < 3 then break end
            local x, y = plasma.x, plasma.y
            local previousSample = plasma.trailAt
            tick(r, 1)
            local moved = math.sqrt((plasma.x - x)^2 + (plasma.y - y)^2)
            assert(math.abs(math.sqrt(plasma.vx^2 + plasma.vy^2) - 2.8) < 0.001,
                "Bending preserves nominal hazard velocity magnitude")
            assert(bolt.vx == 2.8 and bolt.vy == 0 and not bolt.trailAt, "Aimed bolts keep their advertised line")
            minSpeed = math.min(minSpeed, moved)
            if plasma.trailAt and plasma.trailAt ~= previousSample then
                assert(plasma.trail[1] == math.floor(x) and plasma.trail[2] == math.floor(y),
                    "Trail samples use actual past positions")
                r.draws = {}
                drawTrail(plasma, math.floor(plasma.x), math.floor(plasma.y))
                assert(#r.draws <= 3, "Trail draw uses at most three segments")
                mostSegments = math.max(mostSegments, #r.draws)
            end
        end
        assert(mostSegments == 3, "The hazard visibly bends with a bounded trail")
        assert(plasma.vy > 0.25, "Passing plasma visibly curves toward the dropped core")
        game.ticks = plasma.trailAt + 20
        r.draws = {}
        drawTrail(plasma, math.floor(plasma.x), math.floor(plasma.y))
        assert(#r.draws == 0, "The old trail fades out within two tenths of a second")
        if i == 3 then
            assert(math.abs(minSpeed - 2.8) < 0.001, "Blue bends at full travel speed")
            blueTurn = plasma.turnUsed
        else
            assert(minSpeed < 2.4 and minSpeed > 1.7, "Purple temporarily slows passing hazards")
            purpleTurns[i] = plasma.turnUsed
        end
    end
    assert(blueTurn > purpleTurns[1] and blueTurn > purpleTurns[2], "Blue bends more sharply than either purple well")
end

local function testGravityLifetime()
    for _, profile in ipairs({
        { level = 6, launches = 0, duration = 170 },
        { level = 6, launches = 1, duration = 194 },
        { level = 8, launches = 0, duration = 250 },
    }) do
        local r, game, ready = shipFixture({ countOnly = true })
        game.level, game.wellLaunches = profile.level, profile.launches
        local ship = ready(5, 140)
        game.x, game.y = 450, 265
        tick(r, 1)
        for _ = 1, 6 do tick(r, 10) end
        tick(r, 8)
        assert(game.actionShip == ship and ship.phase == "active" and ship.timer == profile.duration,
            "Each well gets its full active time after the warning")

        ship.age = 580
        for _ = 1, (profile.duration - 1) // 10 do tick(r, 10) end
        tick(r, (profile.duration - 1) % 10)
        assert(game.actionShip == ship and ship.timer == 1,
            "The active field survives the general object-age cutoff")
        tick(r, 1)
        assert(not game.actionShip and ship.phase == "exit" and game.patternWait == 50,
            "The field ends on schedule and releases its pattern slot")
        tick(r, 1)
        assert(game.count == 0, "The age limit still cleans up the expired ship")
    end
end

local function testMajorGravityReach()
    local r, game, ready = shipFixture()
    game.level = 8
    local ship = ready(5, 65)
    assert(game.gravityMajorReach == 464 and ship.well.reach == 464 and ship.well.radius == 172,
        "Dead Horizon reports a reach across most of the arena")
    ship.x, ship.y = 24, 51
    game.x, game.y = 324, 51
    tick(r, 1)
    for _ = 1, 6 do tick(r, 10) end
    tick(r, 8)
    assert(ship.phase == "active" and game.x == 324, "Dead Horizon has a full warning before the distant pull")
    tick(r, 10)
    local farDrift = 324 - game.x
    assert(farDrift > 1.0 and farDrift < 2.0 and game.y > ship.y,
        "A player 300 px away feels a wider, gentler pull than near the core")

    game.x, game.y = 433, 281
    local plasma = game.hazards[2]
    plasma.x, plasma.y = 324, 75
    plasma.vx, plasma.vy, plasma.kind, plasma.radius, plasma.delay, plasma.age = 0, 2.8, 1, 4, 0, 0
    game.count = 2
    tick(r, 1)
    assert(game.x == 433 and game.y == 281, "The opposite corner can lie outside the major well's reach")
    assert(plasma.vx < 0 and math.abs(math.sqrt(plasma.vx^2 + plasma.vy^2) - 2.8) < 0.001,
        "Passing plasma 300 px away bends at full speed")

    game.x, game.y = ship.x + 30, ship.y + 8
    local x = game.x
    r.input.ail = 1024
    tick(r, 10)
    assert(game.x > x + 13 and game.x < x + 30, "Full stick pulls away even near Dead Horizon's core")
end

local function testGravityGridBounds()
    local r, game, ready = shipFixture({ captureDraw = true })
    local drawGravity = upvalue(upvalue(r.tool.run, "drawPlay"), "drawGravity")
    local wellCoreY, wellDepth = upvalue(drawGravity, "wellCoreY"), upvalue(drawGravity, "wellDepth")
    game.level = 6
    local steady, surge = ready(5, 65), ready(5, 65)
    for _, ship in ipairs({ steady, surge }) do
        local radius, reach = ship.well.radius, ship.well.reach
        for _, position in ipairs({ { 240, 174 }, { 25, 62 }, { 451, 287 } }) do
            ship.x, ship.y = position[1], position[2]
            for _, stage in ipairs({ { "charge", 68 }, { "charge", 51 }, { "charge", 34 }, { "charge", 17 },
                { "charge", 1 }, { "active", ship.well.duration }, { "active", 28 }, { "active", 1 } }) do
                ship.phase, ship.timer = stage[1], stage[2]
                local active = ship.phase == "active"
                r.draws = {}
                drawGravity(ship)
                local spans, gridRim, pullRim, coreRim = 0, false, false, false
                for _, draw in ipairs(r.draws) do
                    if draw[1] == "drawLine" then
                        spans = spans + 1
                        for i = 2, 4, 2 do
                            local dx, dy = draw[i] - ship.x, draw[i + 1] - ship.y
                            assert(dx * dx + dy * dy < radius ^ 2, "Every mesh endpoint stays inside its rim")
                            assert(draw[i] >= 9 and draw[i] <= 470 and draw[i + 1] >= 46 and draw[i + 1] <= 302,
                                "The mesh is clipped to the arena at its edges")
                        end
                    elseif draw[1] == "drawCircle" then
                        assert(draw[4] == radius or draw[4] == reach or draw[4] == 13,
                            "Outlines indicate the mesh, the pull halo, or the core")
                        local y = draw[4] == 13 and math.floor(wellCoreY(ship, wellDepth(ship)) + 0.5) or ship.y
                        assert(draw[2] == ship.x and draw[3] == y,
                            "The outer outlines stay fixed and only the danger outline follows the core")
                        gridRim = gridRim or draw[4] == radius
                        pullRim = pullRim or draw[4] == reach
                        coreRim = coreRim or draw[4] == 13
                    end
                end
                assert(spans > 0 and pullRim and gridRim == (not active) and coreRim == active,
                    "The halo stays visible as the circular grid rim gives way to the active contour and danger ring")
            end
        end
    end
end

local function testGravityGridProjection()
    local r, game, ready = shipFixture({ captureDraw = true })
    local drawPlay = upvalue(r.tool.run, "drawPlay")
    local drawGravity = upvalue(drawPlay, "drawGravity")
    local drawShip = upvalue(upvalue(drawPlay, "drawHazards"), "drawShip")
    local vertices = upvalue(upvalue(drawGravity, "projectGravityMesh"), "wellVertices")
    game.level = 6
    local ship = ready(5, 65)
    local radius = ship.well.radius - 1
    ship.x, ship.y = 240, 174
    local function pose(phase, timer, flat)
        ship.phase, ship.timer = phase, timer
        drawGravity(ship)
        local anchors, shifted, centerY, interiorTurn = 0, 0, nil, nil
        for _, vertex in ipairs(vertices) do
            local x, y = vertex[4] - ship.x, vertex[5] - ship.y
            local restX, restY = vertex[1] * radius, vertex[2] * radius
            if flat or phase == "charge" and vertex[6] == 1 then
                assert(math.abs(x - restX) < 0.001 and math.abs(y - restY) < 0.001,
                    "Charging anchors hold the rim circular while the interior twists")
            end
            if vertex[6] == 1 then
                anchors = anchors + 1
                local radius = math.sqrt(x * x + y * y)
                assert(radius <= ship.well.radius - 0.999, "The projected anchors stay within the original disk")
                if radius < ship.well.radius - 2 then shifted = shifted + 1 end
            end
            if vertex[6] == 0 then centerY = y end
            if vertex[1] == 0.48 and vertex[2] == 0 then interiorTurn = restX - x end
        end
        assert(anchors >= 24, "The lattice starts at the perimeter around the full circle")
        if phase == "active" and timer == ship.well.duration then
            assert(shifted >= 3, "Several mesh anchors visibly shift inward on activation")
        end
        r.draws = {}
        drawShip(ship, ship.x, ship.y, ship.radius)
        local centerMark = r.draws[#r.draws]
        assert(centerMark[1] == "drawFilledCircle" and centerMark[2] == ship.x
            and centerMark[3] == math.floor(ship.y + centerY + 0.5),
            "The rendered ship is centered at the projected origin")
        return centerY, interiorTurn, centerMark[5]
    end
    local flatY, flatTurn, flatLight = pose("charge", 68, true)
    local midY, midTurn = pose("charge", 34)
    local activeY, activeTurn, activeLight = pose("active", ship.well.duration)
    assert(flatY < midY and midY < activeY and activeY > 45, "The interior sinks as the well opens")
    assert(flatTurn < midTurn and midTurn < activeTurn and activeTurn > 7, "The interior winds toward the throat")
    assert(activeLight < flatLight, "The center light dims as the Gravitor sinks")
    assert(pose("active", 1) < 1, "The Gravitor returns to the plane before leaving")
end

local function testGravityRimRipple()
    local r, game, ready = shipFixture({ captureDraw = true })
    local drawGravity = upvalue(upvalue(r.tool.run, "drawPlay"), "drawGravity")
    local rim = upvalue(upvalue(drawGravity, "drawWellRipple"), "wellRim")
    game.level = 6
    local ship = ready(5, 65)
    ship.x, ship.y, ship.phase = 240, 174, "active"
    local function sample(elapsed)
        ship.timer = ship.well.duration - elapsed
        r.draws = {}
        drawGravity(ship)
        local halo = false
        for _, draw in ipairs(r.draws) do
            if draw[1] == "drawCircle" and draw[4] == ship.well.reach then
                halo = draw[2] == ship.x and draw[3] == ship.y
            end
        end
        assert(halo, "The force boundary halo stays centered as the bright rim moves")
        local points, nearest, farthest = {}, math.huge, 0
        for i, point in ipairs(rim) do
            local dx, dy = point[4] - ship.x, point[5] - ship.y
            local radius = math.sqrt(dx * dx + dy * dy)
            points[i] = radius
            nearest, farthest = math.min(nearest, radius), math.max(farthest, radius)
            assert(radius < ship.well.radius, "The rippling mesh stays inside its resting rim")
        end
        return points, nearest, farthest
    end
    local opening, nearest, farthest = sample(1)
    local turning = sample(11)
    local _, steadyNearest, steadyFarthest = sample(57)
    local _, closingNearest = sample(ship.well.duration - 1)
    assert(nearest < ship.well.radius - 29 and farthest - nearest > 20, "Activation pulls the rim down in large traveling lobes")
    assert(math.abs(turning[1] - opening[1]) > 7, "The activation wave travels at stock tick spacing")
    assert(steadyFarthest - steadyNearest > 4, "The mesh keeps flexing while the well pulls")
    assert(closingNearest > ship.well.radius - 2, "The mesh relaxes as the well closes")
end

local function testDeadHorizonDrawing()
    local r, game, ready = shipFixture({ captureDraw = true })
    local drawPlay = upvalue(r.tool.run, "drawPlay")
    local colors = upvalue(drawPlay, "colors")
    local drawGravity = upvalue(drawPlay, "drawGravity")
    local mesh = upvalue(upvalue(drawGravity, "drawHorizonMesh"), "horizonGrid")
    game.level = 8
    local ship = ready(5, 65)
    ship.x, ship.y, ship.phase, ship.timer = 240, 174, "charge", 68
    drawGravity(ship)
    local highColumn = mesh[22][5]
    ship.phase, ship.timer, ship.age = "active", 28, 51
    game.actionShip = ship
    r.draws = {}
    drawPlay()
    local leftEdge, rightEdge, topEdge, bottomEdge = false, false, false, false
    local grid, shadow, violet, amber, white, player = 0
    for i, draw in ipairs(r.draws) do
        if draw[1] == "drawLine" then
            local color = draw[7]
            for _, shade in ipairs(colors.horizonWire) do
                if color == shade then
                    grid = grid + 1
                    for k = 2, 4, 2 do
                        local x, y = draw[k], draw[k + 1]
                        assert(x >= 9 and x <= 470 and y >= 46 and y <= 302, "Lensing never enters the HUD")
                        leftEdge, rightEdge = leftEdge or x == 9, rightEdge or x == 470
                        topEdge, bottomEdge = topEdge or y == 46, bottomEdge or y == 302
                    end
                end
            end
            violet = violet or color == colors.horizonRing[2]
            amber = amber or color == colors.horizonRing[3]
            white = white or color == colors.horizonRing[4]
        elseif draw[1] == "drawFilledCircle" then
            if draw[5] == colors.horizonBlack then
                assert(not shadow and draw[2] == 240 and draw[3] == 229, "One dark shadow follows the sunken core")
                shadow = i
            elseif draw[5] == colors.teal and draw[2] == game.x and draw[3] == game.y then
                player = i
            end
        end
    end
    assert(grid == 82 and leftEdge and rightEdge and topEdge and bottomEdge,
        "A low-cost backdrop spans all four edges of the arena")
    assert(math.abs(mesh[22][5] - highColumn) > 10, "The lens bends the grid away from the visible core")
    assert(shadow and player and shadow < player and violet and amber and white,
        "Accretion shines outside the black shadow, with the player on top")
end

local function testDeadHorizonRoundness()
    for _, size in ipairs({ { 320, 240 }, { 480, 320 }, { 800, 480 } }) do
        local r, game, ready = shipFixture({ captureDraw = true, width = size[1], height = size[2] })
        local drawPlay = upvalue(r.tool.run, "drawPlay")
        local colors = upvalue(drawPlay, "colors")
        local drawHorizonCore = upvalue(upvalue(drawPlay, "drawGravity"), "drawHorizonCore")
        local px = upvalue(drawHorizonCore, "px")
        game.level = 8
        local ship = ready(5, 65)
        local x, y = math.floor(size[1] / 2), math.floor(size[2] / 2)
        ship.x, ship.y = x, y

        local function sample(age, depth)
            ship.age, r.draws = age, {}
            drawHorizonCore(ship, depth, y)
            local shadow = ship.radius + px(1)
            local radius = shadow + px(8 + 6 * depth)
            local segments, whiteSegment = 0
            for _, draw in ipairs(r.draws) do
                if draw[1] == "drawLine" then
                    segments = segments + 1
                    for i = 2, 4, 2 do
                        local dx, dy = draw[i] - x, draw[i + 1] - y
                        assert(math.abs(math.sqrt(dx * dx + dy * dy) - radius) <= 0.75,
                            "Accretion endpoints stay on their circle, within integer rounding")
                    end
                    if draw[7] == colors.horizonRing[4] then whiteSegment = segments end
                elseif draw[1] == "drawCircle" or draw[1] == "drawFilledCircle" then
                    assert(draw[2] == x and draw[3] == y, "The halo, inner rim, and black shadow share the same center")
                end
            end
            assert(segments == 18 and whiteSegment, "The rim closes with a white highlight at the existing draw budget")
            return whiteSegment
        end

        assert(sample(0, 1) ~= sample(40, 1), "The highlight rotates around a circular rim")
        sample(40, 0.35)
    end
end

local function testBackdrop()
    for _, size in ipairs({ { 320, 240 }, { 480, 320 }, { 800, 480 } }) do
        local width, height = size[1], size[2]
        local r = radio({ captureDraw = true, width = width, height = height })
        tick(r, 0, ENTER)
        local drawBackdrop = upvalue(upvalue(r.tool.run, "drawPlay"), "drawBackdrop")
        local colors = upvalue(drawBackdrop, "colors")
        local outer, spine = colors.spaceGlow[1], colors.spaceGlow[2]
        local function paintingAt(ticks)
            r.draws = {}
            drawBackdrop(ticks)
            local base = r.draws[1]
            assert(base[2] == 0 and base[3] == 0 and base[4] == width and base[5] == height and base[6] == colors.ink,
                "A single opaque fill covers the background")
            assert(#r.draws <= 29, "The ribbon stays within the strip budget")
            local area, xSum, ySum, cross = 0, 0, 0, 0
            local minX, maxX, minY, maxY, spineArea = width, 0, height, 0, 0
            local middleY, thickness
            for _, band in ipairs(r.draws) do
                local x, y, w, h = band[2], band[3], band[4], band[5]
                assert(band[1] == "drawFilledRectangle" and x >= 0 and y >= 0 and w > 0 and h > 0
                    and x + w <= width and y + h <= height, "Each backdrop strip stays on the canvas")
                if band[6] == outer then
                    minX, maxX, minY, maxY = math.min(minX, x), math.max(maxX, x + w), math.min(minY, y), math.max(maxY, y + h)
                    local weight, mx, my = w * h, x + w / 2, y + h / 2
                    area, xSum, ySum, cross = area + weight, xSum + mx * weight, ySum + my * weight,
                        cross + mx * my * weight
                    if x <= width / 2 and x + w > width / 2 then middleY, thickness = my, h end
                elseif band[6] == spine then
                    spineArea = spineArea + w * h
                end
            end
            assert(spineArea > 0 and spineArea < area * 0.6, "The dim skirt is wider than the spine")
            return { xSpan = maxX - minX, ySpan = maxY - minY, tilt = cross / area - (xSum / area) * (ySum / area),
                middleY = middleY, thickness = thickness }
        end
        local initial, turned = paintingAt(0), paintingAt(875)
        assert(initial.xSpan >= width * 0.92 and turned.ySpan >= height * 0.75, "The ribbon spans the arena as it turns")
        assert(initial.tilt < -100 and turned.tilt > 100, "The ribbon turns through opposite tilts")

        local drifted = paintingAt(3600)
        assert(drifted.middleY - initial.middleY > height * 0.05, "The ribbon drifts across its axis")
        -- 46800 ticks repeats both the rotation and drift phase, isolating the breath.
        local narrow, wide = paintingAt(46800), paintingAt(140400)
        assert(narrow.thickness < initial.thickness * 0.85 and wide.thickness > initial.thickness * 1.10,
            "The ribbon changes thickness independently of drift and rotation")
    end
end

local function testCountdownEnemies()
    local r, game, ready = shipFixture()
    local pursuer = ready(8, 90)
    tick(r, 1)
    assert(game.actionShip == pursuer and pursuer.timer == 205 and r.text["2.1"] and r.text["FUSE WRAITH"],
        "Pursuer announces itself and shows the countdown as soon as it arms")
    local x, y = pursuer.x, pursuer.y
    tick(r, 10)
    assert(math.abs(pursuer.x - x - 14.4) < 0.001 and pursuer.y == y and pursuer.timer == 195,
        "Fuse Wraith keeps a steady slower pace toward the player while counting down")
    game.y, game.slow = game.y + 60, 20
    tick(r, 10)
    assert(pursuer.y > y and pursuer.timer == 185, "Pursuer changes heading and Slow leaves the deadline intact")
    game.x, game.y, pursuer.timer = pursuer.x + 3, pursuer.y, 2
    tick(r, 1)
    assert(game.count == 1 and game.lives == 3 and r.text["0.1"], "Touching the armed ship before zero is safe")
    tick(r, 1)
    assert(game.count == 0 and not game.actionShip and game.lives == 2 and game.blastRadius == 42,
        "Fuse Wraith resolves one 42 px blast at zero")

    r, game, ready = shipFixture()
    local mine = ready(9, 40)
    game.shield = true
    x, y = mine.x, mine.y
    tick(r, 1)
    assert(game.actionShip == mine and mine.timer == 212 and r.text["2.2"] and r.text["NOVA HUSK"],
        "The bomber announces itself and shows its warning before exploding")
    game.x, game.y = mine.x, mine.y
    tick(r, 10)
    assert(mine.x == x and mine.y == y and game.shield, "The armed mine holds its position without damaging the player")
    mine.timer = 1
    tick(r, 1)
    assert(game.count == 0 and not game.shield and game.lives == 3 and game.blastRadius == 136,
        "The larger mine burst consumes one shield")
    game.grace = 0
    tick(r, 10)
    assert(game.lives == 3, "Remaining in the old blast area causes no further damage")
end

local function testBlastEscape()
    for _, fixture in ipairs({
        { kind = 8, radius = 42, lastStep = 0.56, escapeTime = 30 },
        { kind = 9, radius = 136, lastStep = 0, escapeTime = 40 },
    }) do
        for offset = 0, 1 do
            local r, game, ready = shipFixture()
            local ship = ready(fixture.kind, fixture.radius)
            tick(r, 1)
            game.x = ship.x + fixture.lastStep + fixture.radius + offset
            ship.timer = 1
            tick(r, 1)
            assert(game.count == 0 and game.blastRadius == fixture.radius and game.lives == (offset == 0 and 2 or 3),
                "The marked radius hits at its edge and leaves the next pixel safe")
        end

        local r, game, ready = shipFixture()
        local ship = ready(fixture.kind, 40)
        tick(r, 1)
        game.x, ship.timer, r.input.ail = ship.x + 5, fixture.escapeTime, 1024
        for _ = 1, fixture.escapeTime // 10 do tick(r, 10) end
        assert(game.count == 0 and game.lives == 3 and game.x > ship.x + fixture.radius,
            "The displayed warning gives enough time to escape from beside either bomber")
    end
end

local function testAttackCallouts()
    local r, game, ready = shipFixture({ captureDraw = true, width = 320, height = 240 })
    local bomber = ready(9, 90)
    game.notice, game.noticeUntil = "SHIELD ON", 120
    local function position(text)
        for _, draw in ipairs(r.draws) do
            if draw[1] == "drawText" and draw[4] == text then return draw[3] end
        end
    end
    tick(r, 1)
    assert(bomber.blastRadius == 91, "Nova Husk's danger zone scales with the small screen")
    local attackY, noticeY = position("NOVA HUSK"), position("SHIELD ON")
    assert(attackY and noticeY and attackY - noticeY >= 13 and attackY < 235,
        "Attack and pickup messages use separate lines on the small screen")
    for _ = 1, 10 do tick(r, 10) end
    assert(bomber.phase == "charge" and position("SHIELD ON") and not position("NOVA HUSK"),
        "A callout expires while the underlying attack and pickup message continue")
end

local function testBlastWarnings()
    local red, yellow, ink = 0x7F393000, 0x7FD55900, 0x070A1700
    for _, fixture in ipairs({ { 8, 9, 46, 42, "2.1" }, { 9, 470, 302, 136, "2.2" } }) do
        local r, game, ready = shipFixture({captureDraw = true})
        local ship = ready(fixture[1], 70)
        ship.x, ship.y = fixture[2], fixture[3]
        tick(r, 1)

        local ring, player, countdown
        for i, draw in ipairs(r.draws) do
            if draw[1] == "drawCircle" and draw[2] == ship.x and draw[3] == ship.y
                and draw[4] == fixture[4] and draw[5] == red then
                ring = i
            elseif draw[1] == "drawFilledCircle" and draw[2] == game.x and draw[3] == game.y then
                player = i
            elseif draw[1] == "drawText" and draw[4] == fixture[5] then
                assert(draw[2] > 30 and draw[2] < 455 and draw[3] >= 46 and draw[3] < 282,
                    "The countdown badge stays inside the arena at either corner")
                countdown = i
            end
        end
        assert(ring and player and countdown and ring < player and player < countdown,
            "The red blast footprint sits behind the player and the countdown stays above the action")
        assert(r.text[fixture[5]] == yellow + CENTER, "Both fuses have a yellow face for the main countdown")
        ship.timer = 40
        tick(r, 0)
        assert(r.text["0.4"] == ink + CENTER, "The last four tenths invert the yellow badge")
    end
end

local function testStaggeredWave()
    local r, game = shipFixture()
    local step = upvalue(upvalue(r.tool.run, "advanceRun"), "step")
    local volley = upvalue(step, "volley")
    volley()
    assert(game.count == 3, "Late waves are three separate interceptors")
    local edges = {}
    for i = 1, game.count do
        local item = game.hazards[i]
        local edge = item.x == 9 and "left" or item.x == 470 and "right" or item.y == 46 and "top" or "bottom"
        assert(not edges[edge] and item.delay == 40 + 28 * (i - 1), "Launches use separate edges and staggered warnings")
        edges[edge] = true
        local miss = math.abs((game.x - item.x) * item.ny - (game.y - item.y) * item.nx)
        assert(miss >= 20 and miss <= 45, "Locked aim passes near the starting player")
    end
    local x, y = game.hazards[1].vx, game.hazards[1].vy
    r.input.ail = 1024
    for _ = 1, 5 do tick(r, 10) end
    assert(game.hazards[1].vx == x and game.hazards[1].vy == y, "Interceptors never retarget")
end

local function testSounds()
    local r = radio({ captureAudio = true, soundPack = true })
    tick(r, 0, ENTER)
    local game = r.game
    local path = "/SCRIPTS/UltraDot/sfx/"
    assert(r.audio[1] == path .. "start.wav", "Start plays the packaged WAV")
    game.age = 1099
    tick(r, 1)
    game.bonusKind, game.bonusX, game.bonusY, game.bonusUntil = 2, game.x, game.y, game.ticks + 5
    tick(r, 1)
    assert(#r.audio == 1, "Rapid events wait while the current sample plays")
    tick(r, 28)
    assert(#r.audio == 2 and r.audio[2] == path .. "shield.wav", "Pickup supersedes a queued level cue")

    game.bombs = 1
    tick(r, 0, ENTER)
    tick(r, 30)
    assert(r.audio[3] == path .. "bomb.wav", "OK plays the bomb sound")
    local hazard = game.hazards[1]
    hazard.kind, hazard.radius, hazard.delay, hazard.age, hazard.vx, hazard.vy = 1, 4, 0, 0, 0, 0
    hazard.x, hazard.y, game.count, game.lives, game.shield = game.x, game.y, 1, 1, false
    tick(r, 1)
    tick(r, 30)
    assert(r.audio[4] == path .. "over.wav", "Game-over screen drains the final cue")

    local legacy = radio({ captureAudio = true })
    tick(legacy, 0, ENTER)
    assert(legacy.audio[1] == 830, "A source-only installation falls back to a radio tone")
end

local function test()
    testLocaleSelection()
    testControls()
    testPreflightSafety()
    testRecords()
    testScoreResetHold()
    testTitleArt()
    testResultsArt()
    testBlockedArt()
    testCombat()
    testCadence()
    testShipWeapons()
    testAce()
    testTriad()
    testShipAbilities()
    testAdvancedGravity()
    testGravityLifetime()
    testMajorGravityReach()
    testGravityGridBounds()
    testGravityGridProjection()
    testGravityRimRipple()
    testDeadHorizonDrawing()
    testDeadHorizonRoundness()
    testBackdrop()
    testCountdownEnemies()
    testBlastEscape()
    testAttackCallouts()
    testBlastWarnings()
    testStaggeredWave()
    testSounds()
    print("PASS  controls, hardware guards, title art and fallback, staggered waves, single shots, gravity, dash, powerups, saves, sound cues, and timing at 20/30/40/60 Hz")
end

local function bench()
    assert(frames and frames >= 60 and frames == math.floor(frames), "Use an integer benchmark frame count >= 60.")
    print("64 visible plasma hazards | Desktop Lua + LCD call counters | Driven callback rate")
    print(" Hz   mean CPU/frame   mean Lua VM ops/frame*   peak LCD calls")
    for _, rate in ipairs(rates) do
        local r = radio({ countOnly = true })
        tick(r, 0, ENTER)
        local game = r.game
        game.x, game.y, game.grace = 240, 174, 1000000
        game.spawnIn, game.volleyIn, game.nextBonus = 1000000, 1000000, 1000000
        game.count = 64
        for i, item in ipairs(game.hazards) do
            item.kind, item.radius, item.delay = 1, 4, 0
            item.y = 63 + (i % 13) * 16
            item.vx, item.vy = i % 2 == 0 and 3.9 or -3.9, 0
        end

        local peak = 0
        local function run(count)
            for frame = 1, count do
                local delta = frame * 100 // rate - (frame - 1) * 100 // rate
                -- Keep the synthetic load in frame without altering the game entry point.
                game.age = 712
                for i, item in ipairs(game.hazards) do
                    item.x, item.age = 40 + (i % 11) * 38, 0
                end
                tick(r, delta)
                peak = math.max(peak, r.calls)
            end
        end
        run(60)
        local start = os.clock()
        run(frames)
        local elapsed = os.clock() - start
        assert(game.count == 64 and game.screen == "play", "Dense benchmark did not keep its load")
        local samples = 0
        debug.sethook(function() samples = samples + 1 end, "", 100)
        run(60)
        debug.sethook()
        print(string.format("%3d       %6.3f ms             %6.0f              %3d", rate, elapsed * 1000 / frames,
            samples * 100 / 60, peak))
    end
    print("* Includes fixture reset and Lua LCD stubs. Excludes native drawing, presentation, and the RF mixer.")
end

local function memory()
    collectgarbage("collect")
    local baseline = collectgarbage("count")
    local r = radio({ countOnly = true, soundPack = true })
    tick(r, 0, ENTER)
    local game = r.game
    game.grace = 60000
    collectgarbage("collect")
    local start = collectgarbage("count") - baseline
    local peak, hazards = start, 0
    for frame = 1, 4800 do
        local delta = frame * 5 // 2 - (frame - 1) * 5 // 2
        tick(r, delta)
        peak = math.max(peak, collectgarbage("count") - baseline)
        hazards = math.max(hazards, game.count)
    end
    collectgarbage("collect")
    local play = collectgarbage("count") - baseline

    game.count, game.shipCount, game.actionShip, game.projectile = #game.hazards, 0, nil, nil
    for i, item in ipairs(game.hazards) do
        item.x, item.y, item.vx, item.vy = 35 + (i % 11) * 39, 63 + (i % 13) * 16, 3.9, 0
        item.kind, item.radius, item.delay, item.age = 1, 4, 0, 0
        item.speed, item.nx, item.ny = 3.9, 1, 0
        item.shipIndex, item.trailAt = nil, nil
    end
    tick(r, 0)
    collectgarbage("collect")
    local dense = collectgarbage("count") - baseline
    assert(game.screen == "play" and game.level == 11 and game.count == 64)
    print(string.format("Lua heap above test baseline: %.1f KiB at start; %.1f KiB live after 120 simulated seconds; peak %.1f KiB, %d hazards.",
        start, play, peak, hazards))
    print(string.format("Fully populated 64-hazard pool: %.1f KiB live. Includes Lua API mock; excludes native canvas, audio buffers and firmware.", dense))
end

-- EdgeTX exposes string.* but older radio runtimes have no string methods.
debug.setmetatable("", nil)
if ... == "headless-api" then
    return { radio = radio, tick = tick, enter = ENTER }
end
if command == "test" then test()
elseif command == "bench" then bench()
elseif command == "memory" then memory()
else error("Usage: lua tools/headless.lua [test|bench|memory] [tool Lua path] [benchmark frames]") end
