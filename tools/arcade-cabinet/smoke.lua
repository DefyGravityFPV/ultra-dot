-- Exercise the generated cabinet module without radio APIs or a real host.
local path = arg[1] or "dist/arcade-cabinet/ultra-dot/arcade.lua"
local directory = string.match(path, "^(.*[/\\])") or "./"
local sandbox = setmetatable({
    math = math, string = string, pairs = pairs, ipairs = ipairs, tostring = tostring,
}, {
    __index = function(_, key) error("Unexpected cabinet global: " .. key) end,
    __newindex = function(_, key) error("Cabinet wrote a global: " .. key) end,
})
local arcade = assert(loadfile(path, "t", sandbox))()
assert(arcade.api == 1 and arcade.id == "ultra-dot" and arcade.title == "Ultra Dot")

local function newHost(drawBitmap)
    local host, commands, cues, bitmapRequests = {}, {}, {}, {}
    local function add(kind, ...)
        local parts = { kind, ... }
        for i = 2, #parts do parts[i] = tostring(parts[i]) end
        commands[#commands + 1] = table.concat(parts, " ")
    end
    local function point(x, y)
        assert(x >= 0 and x < 480 and y >= 0 and y < 320, "Unclipped drawing point")
    end
    function host.fill(x, y, w, h, rgb)
        point(x, y)
        assert(w > 0 and h > 0 and x + w <= 480 and y + h <= 320)
        add("fill", x, y, w, h, rgb)
    end
    function host.line(x, y, x2, y2, rgb)
        point(x, y)
        point(x2, y2)
        add("line", x, y, x2, y2, rgb)
    end
    function host.tri(x, y, x2, y2, x3, y3, rgb)
        point(x, y)
        point(x2, y2)
        point(x3, y3)
        add("tri", x, y, x2, y2, x3, y3, rgb)
    end
    function host.text(x, y, value, rgb, size)
        assert(type(value) == "string")
        add("text", x, y, value, rgb, size)
    end
    function host.measure(value, size)
        assert(size == "tiny" or size == "small" or size == "normal" or size == "heading")
        return #value * (size == "heading" and 15 or 8)
    end
    function host.play(key)
        local file = assert(io.open(directory .. "media/" .. key .. ".wav", "rb"), "Missing cabinet cue " .. key)
        assert(file:read(4) == "RIFF")
        file:close()
        cues[#cues + 1] = key
    end
    if drawBitmap ~= nil then
        function host.bitmap(key, x, y)
            assert(key == "marquee" and x == 76 and y == 4, "Marquee must stay in the reserved HUD area")
            bitmapRequests[#bitmapRequests + 1] = key
            if drawBitmap then add("bitmap", key, x, y) end
            return drawBitmap
        end
    end
    local function frame(session, minCommands)
        commands = {}
        session:draw()
        local paintedRows = 0
        for _, command in ipairs(commands) do
            local y, height = string.match(command, "^fill 0 (%d+) 480 (%d+) ")
            if tonumber(y) ~= paintedRows then break end
            paintedRows = paintedRows + tonumber(height)
            if paintedRows == 320 then break end
        end
        assert(paintedRows == 320, "A cabinet draw must begin by painting the full frame")
        assert(#commands >= (minCommands or 41))
        return table.concat(commands, "\n")
    end
    return host, frame, cues, bitmapRequests
end

if arg[2] == "--require-credits" or arcade.credits or arcade.drawCredits then
    assert(table.concat(arcade.credits, " ") == "Based on Ultra Dot, created by DefyGravityFPV / Variable Gravity.")
    local creditHost, creditFrame, creditCues = newHost()
    local screen = creditFrame({ draw = function() arcade.drawCredits(creditHost) end }, 5)
    assert(string.find(screen, "ABOUT ULTRA DOT", 1, true)
        and string.find(screen, arcade.credits[1], 1, true)
        and string.find(screen, arcade.credits[2], 1, true), "Cabinet About displays both credit lines")
    assert(#creditCues == 0, "Drawing credits cannot emit gameplay cues")
end

local host, frame, cues = newHost()
local independentHost, independentFrame, independentCues = newHost()
local first = arcade.new(host, 7067)
local second = arcade.new(independentHost, 7067)
assert(frame(first) == independentFrame(second))
assert(#cues == 0 and #independentCues == 0, "Drawing cannot play sound")

local neutral = { x = 0, y = 0, throttle = 0.5, action = false }

do
    local inputHost, inputFrame = newHost()
    local inputRun = arcade.new(inputHost, 7067)
    local arena
    for i = 1, math.huge do
        local name, value = debug.getupvalue(inputRun.step, i)
        if not name then break end
        if name == "game" then arena = value; break end
    end
    assert(arena, "Controls fixture could not inspect the arena")
    local x, y = arena.x, arena.y
    inputRun:step(1 / 60, neutral)
    assert(arena.x == x and arena.y == y, "Neutral cabinet controls keep the ship still")
    local full = { x = 1, y = 1, throttle = 1, action = false }
    for _ = 1, 6 do inputRun:step(1 / 60, full) end
    assert(arena.x > x + 10 and arena.y > y + 10, "Positive normalized axes move right and down")
    local lowerX, lowerY = arena.x, arena.y
    full.x, full.y, full.throttle = -1, -1, 0
    for _ = 1, 6 do inputRun:step(1 / 60, full) end
    assert(arena.x < lowerX - 10 and arena.y < lowerY - 10, "Negative normalized axes move left and up")
    arena.bombs = 2
    inputRun:step(1 / 60, { x = 0, y = 0, throttle = 0.5, action = true })
    for _ = 1, 4 do inputRun:step(1 / 60, neutral) end
    assert(arena.bombs == 1, "One normalized action edge consumes one bomb")
    local pausedAt = arena.ticks
    assert(inputFrame(inputRun) == inputFrame(inputRun) and arena.ticks == pausedAt,
        "The host pauses gameplay by withholding steps")
    inputHost.bestLevel = 29
    local newRun = arcade.new(inputHost, 7067)
    assert(arena.ticks == pausedAt and string.find(inputFrame(newRun), " 16 29 ", 1, true),
        "The host can leave a paused run and create an independent run with the saved best")
end

local level, score, finished, elapsed
for tick = 1, 60 * 120 do
    if tick % 29 == 0 then
        assert(frame(first) == frame(first), "Repeated draws changed the frame")
    end
    level, score, finished = first:step(1 / 60, neutral)
    local nextLevel, nextScore, otherFinished = second:step(1 / 60, neutral)
    assert(level == nextLevel and score == nextScore and finished == otherFinished, "Drawing changed gameplay")
    assert(level == math.floor(level) and level >= 1 and level <= 1000000 and score == level)
    if finished then elapsed = tick / 60 break end
end
assert(finished and elapsed, "Ordinary unattended play must reach game over")
assert(frame(first) == independentFrame(second), "Equal seeds and sampled inputs produce the same final frame")
assert(cues[1] == "start" and table.concat(cues, ",") == table.concat(independentCues, ","),
    "Sound state is deterministic and session-local")
local afterLevel, afterScore, done = first:step(1 / 60, { x = 1, y = -1, action = true })
assert(done and afterLevel == level and afterScore == score, "Terminating score changed after game over")

host.bestLevel = 37
local restart = arcade.new(host, 7067)
local restarted, freshScore, freshFinished = restart:step(1 / 60, neutral)
assert(restarted == 1 and freshScore == 1 and not freshFinished, "A fresh session must reset to level 1")
local replay = frame(restart)
assert(string.match(replay, "\ntext %d+ 16 37 %d+ normal"), "The HUD uses the cabinet's saved best on retry")
assert(not string.find(replay, "SIGNAL LOST", 1, true), "The cabinet owns its game-over screen")

local bmp = assert(io.open(directory .. "media/marquee.bmp", "rb"), "Missing cabinet marquee")
local header = bmp:read(54)
bmp:close()
assert(string.sub(header, 1, 2) == "BM")
local width, height, planes, bits, compression = string.unpack("<i4i4I2I2I4", header, 19)
assert(width == 120 and height == 32 and planes == 1 and bits == 24 and compression == 0)

local baseHost, baseFrame = newHost()
local expectedHud = baseFrame(arcade.new(baseHost, 7067))
local artHost, artFrame, artCues, artRequests = newHost(true)
local artSession = arcade.new(artHost, 7067)
assert(artFrame(artSession) == expectedHud .. "\nbitmap marquee 76 4")
assert(artFrame(artSession) == expectedHud .. "\nbitmap marquee 76 4")
assert(#artRequests == 2 and #artCues == 0, "Marquee draws have no audio side effects")
local missingHost, missingFrame, _, missingRequests = newHost(false)
assert(missingFrame(arcade.new(missingHost, 7067)) == expectedHud and #missingRequests == 1,
    "The full procedural HUD draws when the cabinet cannot load the bitmap")
print(string.format("PASS  ultra-dot v1 sandbox, clipping, normalized controls, action edge, host pause/back, marquee and fallback, audio, game over L%d at %.2fs, and clean restart with saved best",
    level, elapsed))
