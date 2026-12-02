-- Appended only to the isolated simulator copy. Gameplay still uses its ordinary run() entry point.
local chooseInput = makePlaythroughPilot()
local radioInput = readSource
local inputX, inputY = 0, 0
local playthroughFrames, reported = 0, false
local freeze = false

readSource = function(id)
    if id == xSource then return inputX end
    if id == ySource then return inputY end
    return radioInput(id)
end

local function writeResult(reason)
    local path = "/SCRIPTS/UltraDot-playthrough-done.txt"
    local file = assert(io.open(path, "w"))
    io.write(file, string.format("reason=%s\nlevel=%d\nticks=%d\nlives=%d\n", reason, game.level, game.ticks, game.lives))
    io.close(file)
end

local function recordFrame(event)
    if freeze then return 0 end
    if game.screen == "play" or game.screen == "over" then
        playthroughFrames = playthroughFrames + 1
        -- Stock callbacks are five physics ticks apart. Fast refresh alternates two and three.
        local elapsed = playthroughRate == 20 and 5 or 3 - playthroughFrames % 2
        playthroughClock = playthroughClock + elapsed
    end
    if game.screen == "play" then
        local bomb
        inputX, inputY, bomb = chooseInput(game)
        if bomb then event = EVT_VIRTUAL_ENTER end
    end

    local result = run(event)
    if not reported and (game.screen == "over" or game.screen == "play" and game.ticks >= playthroughLimit) then
        freeze = game.screen == "play"
        writeResult(freeze and "time-limit" or "game-over")
        reported = true
    end
    return result
end

return { init = init, run = recordFrame, fastRefresh = playthroughRate == 40 }
