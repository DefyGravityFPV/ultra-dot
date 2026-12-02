-- Opening of the cabinet factory. The exporter inserts the shared game after this.
local function new(host, seed)
local LCD_W, LCD_H = 480, 320
local SOLID, CENTER, RIGHT = 0, 1, 2
local SMLSIZE, MIDSIZE, DBLSIZE = 4, 8, 12
local lcd = cabinetLcd(host)
local playFile = host.play
local playTone = nil

-- CABINET AUDIO DURATIONS

-- Schrage's form of Park-Miller keeps all integer intermediates in the radio's range.
local rngState = seed == 2147483647 and 1 or seed
local function random(first, last)
    if last == nil then first, last = 1, first end
    rngState = 16807 * (rngState % 127773) - 2836 * (rngState // 127773)
    if rngState <= 0 then rngState = rngState + 2147483647 end
    return first + rngState % (last - first + 1)
end

local function saveBest()
    -- The cabinet reports its result to the host. The host owns persistence.
end
