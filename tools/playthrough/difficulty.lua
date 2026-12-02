-- Repeatable difficulty sample using the shipped game and limited-information pilot.
local usage = "lua tools/playthrough/difficulty.lua [seeds=16] [level-cap=100] [reaction-ms=170] [game.lua] [cabinet|cabinet20]"
if arg[1] == "--help" then
    print(usage)
    return
end

local function wholeArgument(index, default, lower, upper)
    local number = tonumber(arg[index] or default)
    assert(number and number % 1 == 0 and number >= lower and number <= upper, usage)
    return number
end

local count = wholeArgument(1, 16, 1, 100)
local levelCap = wholeArgument(2, 100, 1, 1000)
local reactionMs = wholeArgument(3, 170, 0, 1400)
local heldInput = arg[5] == "cabinet20"
local cabinetMode = arg[5] == "cabinet" or heldInput
assert(reactionMs % 10 == 0 and (not arg[5] or cabinetMode) and not arg[6], usage)
local directory = string.match(arg[0], "^(.*[/\\])") or "./"
local source = arg[4] or (directory .. "../../SCRIPTS/TOOLS/Ultra Dot.lua")
local newPilot = assert(loadfile(directory .. "human-pilot.lua"))()
local headless = assert(loadfile(directory .. "../headless.lua"))("headless-api")
local arcade = cabinetMode and assert(loadfile(source))()
if arcade then assert(arcade.api == 1 and arcade.id == "ultra-dot", "Expected the Ultra Dot cabinet package") end

local function beginRun(seed)
    if arcade then
        local function ignore() end
        local session = arcade.new({ fill = ignore, line = ignore, tri = ignore, text = ignore, measure = ignore }, seed)
        -- Only the benchmark observes session internals. It supplies ordinary cabinet inputs.
        local index, name, game = 1
        repeat
            name, game = debug.getupvalue(session.step, index)
            index = index + 1
        until name == "game" or name == nil
        assert(game, "Cabinet arena not available to the pilot benchmark")
        return game, function(ail, ele, bomb)
            local level, score, finished = session:step(1 / 60, { x = ail / 1024, y = -ele / 1024, action = bomb })
            assert(level == game.level and score == level and finished == (game.screen == "over"), "Cabinet result diverged")
        end
    end
    local radio = headless.radio({ source = source, seed = seed, countOnly = true })
    headless.tick(radio, 0, headless.enter)
    return radio.game, function(ail, ele, bomb, elapsed)
        radio.input.ail, radio.input.ele = ail, ele
        headless.tick(radio, elapsed, bomb and headless.enter)
    end
end

local function activeField(game, defaultReach)
    local ship = game.actionShip
    if ship and ship.kind == 5 and ship.phase == "active" then
        local dx, dy = game.x - ship.x, game.y - ship.y
        local distance = dx * dx + dy * dy
        local reach = ship.well and ship.well.reach or defaultReach
        return ship, distance, distance <= reach * reach
    end
    return nil, math.huge, false
end

local function play(seed, rate)
    local decide = newPilot({ latency = reactionMs // 10 })
    local game, drive = beginRun(seed)
    assert(game.screen == "play", "Fresh game failed to start")
    local fieldReach = game.gravityReach or 116
    local stats = { fields = 0, innerEntries = 0, influenceTicks = 0, nearDamage = 0,
        bendingFields = 0, bolts = 0, maxBolts = 0, overlapTicks = 0, pursuers = 0, mines = 0,
        aceScans = 0, aceFlanks = 0, aceLocks = 0, aceBolts = 0 }
    local previousField, entered = nil, false
    local previousAce, previousAcePhase
    local chargeSeen, boltSeen = {}, {}
    local ail, ele = 0, 0
    for frame = 1, levelCap * 11 * rate do
        local bomb = false
        if not heldInput or (frame - 1) % 3 == 0 then
            ail, ele, bomb = decide(game)
            -- Match a stick sampled at 20 Hz and rounded to 1/16 of full throw.
            if heldInput then
                ail = math.floor(ail / 64 + 0.5) * 64
                ele = math.floor(ele / 64 + 0.5) * 64
            end
        end
        local elapsed = frame * 100 // rate - (frame - 1) * 100 // rate
        local _, _, priorInfluence = activeField(game, fieldReach)
        local lives, shield, ticks = game.lives, game.shield, game.ticks
        drive(ail, ele, bomb, elapsed)
        local field, distance, influenced = activeField(game, fieldReach)
        if field and field ~= previousField then
            stats.fields, entered = stats.fields + 1, false
            if field.well and field.well.bends then stats.bendingFields = stats.bendingFields + 1 end
        end
        if field and not entered and distance <= 70^2 then
            stats.innerEntries, entered = stats.innerEntries + 1, true
        end
        if priorInfluence or influenced then
            stats.influenceTicks = stats.influenceTicks + game.ticks - ticks
            if game.lives < lives or shield and not game.shield then stats.nearDamage = stats.nearDamage + 1 end
        end
        local ace = game.actionShip and game.actionShip.kind == 10 and game.actionShip
        local phase = ace and ace.phase
        if ace and (ace ~= previousAce or phase ~= previousAcePhase) then
            if phase == "scan" then
                stats.aceScans = stats.aceScans + 1
            elseif phase == "flank" then
                stats.aceFlanks = stats.aceFlanks + 1
            elseif phase == "charge" then
                stats.aceLocks = stats.aceLocks + 1
            end
        end
        previousAce, previousAcePhase = ace, phase
        local bolts = 0
        for i = 1, game.count do
            local item = game.hazards[i]
            if item.kind == 6 then
                bolts = bolts + 1
                if boltSeen[item] ~= frame - 1 then
                    stats.bolts = stats.bolts + 1
                    if item.sourceKind == 10 then stats.aceBolts = stats.aceBolts + 1 end
                end
                boltSeen[item] = frame
            elseif (item.kind == 8 or item.kind == 9) and item.phase == "charge" then
                if chargeSeen[item] ~= frame - 1 then
                    if item.kind == 8 then stats.pursuers = stats.pursuers + 1 else stats.mines = stats.mines + 1 end
                end
                chargeSeen[item] = frame
            end
        end
        stats.maxBolts = math.max(stats.maxBolts, bolts)
        if bolts >= 2 then stats.overlapTicks = stats.overlapTicks + game.ticks - ticks end
        previousField = field
        if game.screen == "over" then break end
    end
    if not arcade then assert(game.level == game.savedBest, "Sandbox score write failed") end
    return game.level, game.screen == "play", game.lives, game.ticks, stats, fieldReach, game.gravityMajorReach
end

local function quantile(sorted, proportion)
    local position = 1 + (#sorted - 1) * proportion
    local lo, hi = math.floor(position), math.ceil(position)
    return sorted[lo] + (sorted[hi] - sorted[lo]) * (position - lo)
end

local mode = heldInput and "Cabinet, 20 Hz held and rounded input" or arcade and "Cabinet" or "Standalone"
print(string.format("%s | %.0f ms visual delay | 120 ms stick slew | %d seeds | cap after level %d",
    mode, reactionMs, count, levelCap))
print("rate_hz seed level lives elapsed_s result gravity_fields inner_entries influence_s near_damage bend_fields bolts peak_bolts overlap_s pursuers mines ace_scans ace_flanks ace_locks ace_bolts")
for _, rate in ipairs(arcade and { 60 } or { 20, 40 }) do
    local levels, capped, reached20, reached30 = {}, 0, 0, 0
    local fieldReach, majorReach
    local totals = { fields = 0, innerEntries = 0, influenceTicks = 0, nearDamage = 0,
        bendingFields = 0, bolts = 0, maxBolts = 0, overlapTicks = 0, pursuers = 0, mines = 0,
        aceScans = 0, aceFlanks = 0, aceLocks = 0, aceBolts = 0 }
    for index = 1, count do
        local seed = 1013 + (index - 1) * 1009
        local level, reachedCap, lives, ticks, stats, reach, major = play(seed, rate)
        fieldReach, majorReach = reach, major
        levels[index] = level
        if reachedCap then capped = capped + 1 end
        if level >= 20 then reached20 = reached20 + 1 end
        if level >= 30 then reached30 = reached30 + 1 end
        for name, n in pairs(stats) do
            totals[name] = name == "maxBolts" and math.max(totals[name], n) or totals[name] + n
        end
        print(string.format("%2d %5d %5d %5d %8.2f %-9s %5d %5d %8.2f %5d %5d %5d %5d %8.2f %5d %5d %5d %5d %5d %5d",
            rate, seed, level, lives, ticks / 100, reachedCap and "time-cap" or "game-over",
            stats.fields, stats.innerEntries, stats.influenceTicks / 100, stats.nearDamage, stats.bendingFields,
            stats.bolts, stats.maxBolts, stats.overlapTicks / 100, stats.pursuers, stats.mines,
            stats.aceScans, stats.aceFlanks, stats.aceLocks, stats.aceBolts))
    end
    table.sort(levels)
    print(string.format(
        "%d Hz | median %.1f | middle 50%% %.1f–%.1f | range %d–%d | %d/%d reached level 20 | %d/%d reached level 30 | %d/%d at cap",
        rate, quantile(levels, 0.5), quantile(levels, 0.25), quantile(levels, 0.75), levels[1], levels[#levels],
        reached20, count, reached30, count, capped, count))
    local reachText = majorReach and string.format("%d/%d px", fieldReach, majorReach) or string.format("%d px", fieldReach)
    print(string.format("      | %d gravity activations | %d fields entered within 70 px | %.2f s inside active reach (%s) | %d nearby damage events",
        totals.fields, totals.innerEntries, totals.influenceTicks / 100, reachText, totals.nearDamage))
    print(string.format("      | %d bending fields | %d aimed bolts, peak %d | %.2f s with overlapping bolts | %d pursuers | %d mines",
        totals.bendingFields, totals.bolts, totals.maxBolts, totals.overlapTicks / 100, totals.pursuers, totals.mines))
    print(string.format("      | %d Ace scans | %d flanks | %d locked aim lines | %d Ace bolts",
        totals.aceScans, totals.aceFlanks, totals.aceLocks, totals.aceBolts))
    if capped > 0 then print("Cap results are lower bounds on survival.") end
end
