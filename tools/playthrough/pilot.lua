-- Reproducible TX-15 pilot. Observe the current arena and send only stick/SF inputs.
local abs, max, min, sqrt = math.abs, math.max, math.min, math.sqrt
local left, right, top, bottom = 13, 466, 50, 298
local centerX, centerY = 240, 174
local playerRadius, playerSpeed = 4, 3.5
local lancer, gravitor, skipper = 3, 5, 7
local samples = { 5, 11, 18, 27, 38 }
local weights = { 0.20, 0.15, 0.08, 0.055, 0.045 }
local decisionTicks = 10

local function clamp(value, low, high)
    return max(low, min(high, value))
end

local moves = {}
for y = -1, 1 do
    for x = -1, 1 do
        local speed = (x == 0 or y == 0) and playerSpeed or playerSpeed / sqrt(2)
        moves[#moves + 1] = { ail = x * 1024, ele = -y * 1024, vx = x * speed, vy = y * speed }
    end
end

local function predictHazard(item, tempo, ticks, shipSpeed)
    local travel = ticks * tempo - max(item.delay, 0)
    if travel < 0 then return end
    local phase = item.shipIndex and item.phase
    if phase == "approach" then
        travel = min(travel, item.timer)
    elseif phase == "ready" or (phase == "active" and item.kind == gravitor) then
        travel = 0
    elseif phase == "charge" then
        travel = max(0, travel - item.timer)
        if item.kind == skipper then
            local speed = 4.05 + 0.11 * shipSpeed
            return item.x + travel * item.aimX * speed, item.y + travel * item.aimY * speed
        end
        if item.kind == gravitor then travel = 0 end
    end
    return item.x + item.vx * travel, item.y + item.vy * travel
end

local function predictBolt(ship, ticks, tempo, shipSpeed)
    if not ship or ship.kind ~= lancer or ship.phase ~= "charge" then return end
    local travel = ticks * tempo - ship.timer
    if travel < 0 then return end
    local offset = ship.radius + 5 + travel * (3.1 + 0.11 * shipSpeed)
    return ship.x + ship.aimX * offset, ship.y + ship.aimY * offset
end

local function predictPlayer(game, move, ticks, tempo)
    local x = clamp(game.x + move.vx * ticks, left, right)
    local y = clamp(game.y + move.vy * ticks, top, bottom)
    local action = game.actionShip
    if not action or action.kind ~= gravitor then return x, y end

    local liveTicks = 0
    if action.phase == "active" then
        liveTicks = min(ticks * tempo, action.timer)
    elseif action.phase == "charge" then
        liveTicks = max(0, ticks * tempo - action.timer)
    end
    if liveTicks == 0 then return x, y end

    local dx, dy = action.x - (game.x + x) / 2, action.y - (game.y + y) / 2
    local distSq = dx * dx + dy * dy
    if distSq > 0 and distSq < 70 * 70 then
        local distance = sqrt(distSq)
        local depth = 1 - distance / 70
        local pull = 1.45 * liveTicks * depth * depth / distance
        x, y = clamp(x + dx * pull, left, right), clamp(y + dy * pull, top, bottom)
    end
    return x, y
end

local function scorePath(game, move, previous, outlook, tempo)
    local penalty = previous == move and 0 or 1.8
    local nearest = math.huge
    local seekingBonus = game.bonusKind and game.bonusUntil - game.ticks >= 24
    local tx = seekingBonus and game.bonusX or centerX
    local ty = seekingBonus and game.bonusY or centerY

    for i = 1, #samples do
        local ticks = samples[i]
        local x, y = predictPlayer(game, move, ticks, tempo)
        local margin = min(x - left, right - x, y - top, bottom - y)
        if margin < 32 then penalty = penalty + (32 - margin) * 0.12 end

        if game.grace < ticks then
            local threats = outlook[i]
            for j = 1, threats.count, 3 do
                local dx, dy, radius = x - threats[j], y - threats[j + 1], threats[j + 2]
                if abs(dx) < radius + 25 and abs(dy) < radius + 25 then
                    local gap = sqrt(dx * dx + dy * dy) - radius
                    if ticks <= 18 then nearest = min(nearest, gap) end
                    if gap < 24 then penalty = penalty + (24 - gap)^2 * weights[i] end
                end
            end
        end
        if i == 4 then
            local dx, dy = x - tx, y - ty
            penalty = penalty + sqrt(dx * dx + dy * dy) * (seekingBonus and 0.20 or 0.09)
        end
    end
    return penalty, nearest
end

return function ()
    local previous, nextDecision = moves[5], 0
    local outlook = {}
    for i = 1, #samples do outlook[i] = {} end

    return function (game)
        if game.ticks < nextDecision then return previous.ail, previous.ele, false end
        local tempo = game.slow > 0 and 0.48 or 1
        for i = 1, #samples do
            local ticks, threats = samples[i], outlook[i]
            local count = 0
            for j = 1, game.count do
                local item = game.hazards[j]
                local x, y = predictHazard(item, tempo, ticks, game.speed)
                if x then
                    threats[count + 1], threats[count + 2], threats[count + 3] = x, y, item.radius + playerRadius
                    count = count + 3
                end
            end
            local x, y = predictBolt(game.actionShip, ticks, tempo, game.speed)
            if x then
                threats[count + 1], threats[count + 2], threats[count + 3] = x, y, 4 + playerRadius
                count = count + 3
            end
            threats.count = count
        end

        local best, bestScore, gap = previous, math.huge, math.huge
        for i = 1, #moves do
            local move = moves[i]
            local score, nearest = scorePath(game, move, previous, outlook, tempo)
            if score < bestScore then best, bestScore, gap = move, score, nearest end
        end
        previous, nextDecision = best, game.ticks + decisionTicks
        local bomb = gap < 2 and game.grace == 0 and game.bombs > 0
        return best.ail, best.ele, bomb
    end
end
