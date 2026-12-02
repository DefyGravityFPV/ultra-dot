-- The desktop test host supplies the real cabinet session. Its runtime API need
-- not expose pilot instrumentation; the staged source retains its upvalue names.
local function observe(run)
    assert(debug and debug.getupvalue, "Ultra Dot's test pilot requires Lua's debug library")
    local index = 1
    while true do
        local name, value = debug.getupvalue(run.step, index)
        if name == "game" then return value end
        assert(name, "Ultra Dot's cabinet step no longer exposes the game upvalue")
        index = index + 1
    end
end

return {
    api = 1,
    id = "ultra-dot",
    source_sha256 = "@ARCADE_SHA256@",
    seed = 1013,
    sample_hz = 20,
    max_seconds = 90,
    new = function(run)
        local game = observe(run)
        local decide = newPilot({ latency = 32 })
        return function()
            local ail, ele, bomb = decide(game)
            return {
                x = math.floor(ail / 64 + 0.5) / 16,
                y = -math.floor(ele / 64 + 0.5) / 16,
                throttle = 0.5,
                action = bomb,
            }
        end
    end,
}
