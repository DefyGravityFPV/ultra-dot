-- Standalone native benchmark. Change one tiny patch per draw callback.
local started, frames, written
local palette = {}

local function run()
    local now = getTime()
    if not started then
        started, frames = now, 0
        for i = 1, 31 do palette[i] = lcd.RGB(i * 8, 64, 248) end
        lcd.clear(lcd.RGB(0, 0, 0))
    end

    frames = frames + 1
    lcd.drawFilledRectangle(18, 18, 8, 8, palette[(frames - 1) % #palette + 1])

    if not written and now - started >= 500 then
        local file = assert(io.open("/SCRIPTS/cadence.txt", "w"))
        local elapsed = now - started
        io.write(file, string.format("%d Lua callback intervals / %d firmware centiseconds = %.2f Hz\n",
            frames - 1, elapsed, (frames - 1) * 100 / elapsed))
        io.close(file)
        written = true
    end
    return 0
end

return { run = run }
