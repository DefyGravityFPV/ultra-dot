-- Exercise the generated developer policy through Cabinet API v1.
local pilotPath = assert(arg[1], "Usage: lua tools/arcade-cabinet/pilot-smoke.lua TEST_PILOT [SEED_COUNT]")
local count = tonumber(arg[2] or 1)
assert(count and count % 1 == 0 and count >= 1 and count <= 100 and not arg[3], "Choose between 1 and 100 seeds")
local directory = string.match(pilotPath, "^(.*[/\\])") or "./"
local pilot = assert(loadfile(pilotPath))()
local arcade = assert(loadfile(directory .. "../arcade.lua"))()
assert(pilot.api == 1 and pilot.id == "ultra-dot" and arcade.api == 1 and arcade.id == pilot.id)
assert(pilot.sample_hz == 20 and pilot.max_seconds >= 66 and #pilot.source_sha256 == 64)

local function ignore() end
local host = { fill = ignore, line = ignore, tri = ignore, text = ignore, measure = ignore }

local function play(seed)
    local run = arcade.new(host, seed)
    local choose = pilot.new(run, seed)
    local level, score, finished, step, entered = 1, 1, false, 0, nil
    local stepsPerSample = 60 // pilot.sample_hz
    for _ = 1, pilot.max_seconds * pilot.sample_hz do
        local input = choose(1 / pilot.sample_hz)
        assert(input.x >= -1 and input.x <= 1 and input.x * 16 % 1 == 0)
        assert(input.y >= -1 and input.y <= 1 and input.y * 16 % 1 == 0)
        assert(input.throttle >= 0 and input.throttle <= 1 and type(input.action) == "boolean")
        local held = { x = input.x, y = input.y, throttle = input.throttle, action = false }
        for index = 1, stepsPerSample do
            level, score, finished = run:step(1 / 60, index == 1 and input or held)
            assert(level == score and type(finished) == "boolean")
            step = step + 1
            if level >= 7 and not entered then entered = step end
            if finished then break end
        end
        if finished then break end
    end
    return level, step / 60, finished, entered and entered / 60
end

local passed = 0
for i = 1, count do
    local seed = pilot.seed + (i - 1) * 1009
    local level, elapsed, finished, entered = play(seed)
    print(string.format("seed=%d level=%d elapsed=%.2fs result=%s entered_level_7=%s",
        seed, level, elapsed, finished and "game-over" or "time-limit",
        entered and string.format("%.2fs", entered) or "no"))
    if i == 1 then assert(entered, "The representative pilot seed missed level 7") end
    if entered then passed = passed + 1 end
end
print(string.format("%d/%d reached level 7 at %d Hz input over 60 Hz cabinet steps (source %s)",
    passed, count, pilot.sample_hz, pilot.source_sha256))
