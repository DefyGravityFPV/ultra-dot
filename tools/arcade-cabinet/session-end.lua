-- Closing adapter. The cabinet controls time, input, and the surrounding lifecycle.
game = { best = host.bestLevel or 0 }
allocateHazards()
initPalette()
if playFile then
    for name, ticks in pairs(cabinetSampleTicks) do
        sounds[name].path, sounds[name].sampleTicks = name, ticks
    end
end
nextSoundAt = 0
start(0)

local clock, budget = 0, 0
return {
    step = function(_, dt, input)
        if game.screen == "play" then
            if input.action then deployBomb() end
            -- A 300 Hz integer timebase keeps 60 Hz input and 100 Hz physics in step.
            budget = budget + floor(dt * 300 + 0.5)
            local elapsed = budget // 3
            budget = budget % 3
            clock = clock + elapsed
            local vx, vy = motion(input.x * 1024, input.y * 1024)
            advanceRun(vx, vy, elapsed, clock)
            playSound(clock)
        end
        local level = min(game.level, 1000000)
        return level, level, game.screen == "over"
    end,
    draw = function()
        drawPlay()
        if host.bitmap then host.bitmap("marquee", 76, 4) end
    end,
}
end

local credits = { "Based on Ultra Dot,", "created by DefyGravityFPV / Variable Gravity." }

local function drawCredits(host)
    local function centered(y, value, color, size)
        local x = math.max(8, math.floor((480 - host.measure(value, size)) / 2))
        host.text(x, y, value, color, size)
    end
    host.fill(0, 0, 480, 320, 0x070a17)
    host.fill(28, 66, 424, 184, 0x0f172b)
    host.fill(28, 66, 424, 1, 0x1b2f4f)
    host.fill(28, 66, 64, 2, 0x30ffd9)
    host.fill(421, 248, 31, 2, 0x30ffd9)
    host.fill(52, 184, 376, 1, 0x1b2f4f)
    centered(86, "ABOUT ULTRA DOT", 0xe8f8ff, "heading")
    centered(128, credits[1], 0xe8f8ff, "normal")
    centered(152, credits[2], 0xe8f8ff, "small")
    centered(204, "Ultra Dot Free Distribution License 1.0", 0x7797b7, "small")
end

return { api = 1, id = "ultra-dot", title = "Ultra Dot", new = new, credits = credits, drawCredits = drawCredits }
