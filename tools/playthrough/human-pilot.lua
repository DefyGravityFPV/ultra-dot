-- A delayed, limited-attention controller for the stock TX-15 display and gimbal.
local abs, floor, max, min, sqrt = math.abs, math.floor, math.max, math.min, math.sqrt
local left, right, top, bottom = 13, 466, 50, 298
local centerX, centerY = 240, 174
local samples = { 5, 12, 20, 30, 41 }
local weights = { 0.21, 0.16, 0.10, 0.065, 0.043 }
local ion, comet, lancer, gate, gravitor, skipper = 1, 2, 3, 4, 5, 7
local pursuer, mine, ace = 8, 9, 10
local legacyFieldReach = 116

local function clamp(value, low, high)
    return max(low, min(high, value))
end

local function quantize(value)
    return floor(value / 4 + 0.5) * 4
end

local neutral = { ail = 0, ele = 0 }
local moves = { neutral }
for i = 0, 15 do
    local angle = i * math.pi / 8
    moves[#moves + 1] = { ail = floor(math.cos(angle) * 1024 + 0.5), ele = floor(math.sin(angle) * 1024 + 0.5) }
end

-- Return the rounded direction of a visible warning, without its time-to-fire.
local function warning(item, x, y)
    if item.delay > 0 then
        -- The small second stroke shows the actual direction only in the bright final warning.
        if item.delay < 11 then
            local dx, dy = quantize(item.x + item.nx * item.radius * 2) - x,
                quantize(item.y + item.ny * item.radius * 2) - y
            local distance = sqrt(dx * dx + dy * dy)
            if distance > 0 then return dx / distance, dy / distance, 100 end
        end
        if x <= 9 then return 1, 0, 100 end
        if x >= 468 then return -1, 0, 100 end
        if y <= 48 then return 0, 1, 100 end
        if y >= 300 then return 0, -1, 100 end
    elseif item.phase == "charge" and item.aimX and (item.kind == lancer or item.kind == skipper or item.kind == ace) then
        -- Read the short tracking pointer or the locked dashes at the display's coarser precision.
        local tracking = item.kind == lancer and item.timer > 52
        local reach = tracking and 23 or 72
        local dx = quantize(clamp(item.x + item.aimX * reach, 9, 470)) - x
        local dy = quantize(clamp(item.y + item.aimY * reach, 46, 302)) - y
        local distance = sqrt(dx * dx + dy * dy)
        if distance > 0 then return dx / distance, dy / distance, tracking and 52 or 490 end
    end
    return 0, 0, 0
end

local function blastWarning(item)
    if item.phase ~= "charge" then return 0, 0 end
    if item.kind ~= pursuer and item.kind ~= mine then return 0, 0 end
    -- The display rounds the fuse up to tenths. Use that reading, including its uncertainty.
    local radius = item.blastRadius or (item.kind == pursuer and 32 or 60)
    return radius, (item.timer + 9) // 10 * 10
end

local function record(frame, game, attention, travelX, travelY)
    local x, y = quantize(game.x), quantize(game.y)
    frame.tick, frame.x, frame.y, frame.bombs = game.ticks, x, y, game.bombs
    frame.travelX, frame.travelY = travelX, travelY
    frame.bonusX = game.bonusKind and quantize(game.bonusX)
    frame.bonusY = game.bonusKind and quantize(game.bonusY)
    local action = game.actionShip
    local field = action and action.kind == gravitor and (action.phase == "charge" or action.phase == "active")
    local well = field and action.well
    frame.fieldX = field and quantize(action.x)
    frame.fieldY = field and quantize(action.y)
    frame.fieldCoreY = field and quantize(action.coreY or action.y)
    frame.fieldActive = field and action.phase == "active"
    frame.fieldReach = well and well.reach or game.gravityReach or legacyFieldReach
    frame.fieldCoreReach = well and well.coreReach
    frame.fieldTailWeight = well and well.tailWeight
    frame.extendedField = game.gravityReach ~= nil
    frame.fieldSurge = well and well.surge
    -- The well's visual profile signals stronger curvature for the major variant.
    frame.fieldCurve = well and (well.bends and 0.005 or well.hazardTurn and 0.0035)
    local count = 0
    local threats = frame.threats
    for i = 1, game.count do
        local item = game.hazards[i]
        local visible = item.kind ~= gate or item.delay <= 40
        local visibleY = item.kind == gravitor and item.coreY or item.y
        if visible and item.x >= 9 and item.x < 471 and visibleY >= 46 and visibleY < 303 then
            local hx, hy = quantize(item.x), quantize(visibleY)
            local dx, dy = hx - x, hy - y
            local range = dx * dx + dy * dy
            local nx, ny, length = warning(item, hx, hy)
            local blast, fuse = blastWarning(item)
            local tx, ty, reticle
            if item.kind == ace and item.targetX and item.targetY
                and (item.phase == "scan" or item.phase == "flank" or item.phase == "charge") then
                -- The green brackets are a visible forecast. They can move before the alien commits.
                tx, ty = quantize(item.targetX), quantize(item.targetY)
                reticle = item.phase == "scan" and 0.027 or 0.053
                local aimDx, aimDy = tx - x, ty - y
                range = min(range, aimDx * aimDx + aimDy * aimDy + 900)
            end
            if blast > 0 then
                local ringGap = max(0, sqrt(range) - blast)
                range = min(range, ringGap * ringGap + 625)
            end
            if length > 0 then
                local offset = clamp(-dx * nx - dy * ny, 0, length)
                local alongX, alongY = dx + nx * offset, dy + ny * offset
                range = min(range, alongX * alongX + alongY * alongY + 625)
            end
            local insert = count + 1
            while insert > 1 and threats[insert - 1].range > range do insert = insert - 1 end
            if insert <= attention then
                count = min(count + 1, attention)
                for j = count, insert + 1, -1 do
                    local dest, prev = threats[j], threats[j - 1]
                    dest.x, dest.y, dest.kind, dest.radius, dest.range = prev.x, prev.y, prev.kind, prev.radius, prev.range
                    dest.nx, dest.ny, dest.lane, dest.marker = prev.nx, prev.ny, prev.lane, prev.marker
                    dest.blast, dest.fuse = prev.blast, prev.fuse
                    dest.tx, dest.ty, dest.reticle = prev.tx, prev.ty, prev.reticle
                end
                local dest = threats[insert]
                dest.x, dest.y, dest.kind, dest.radius, dest.range = hx, hy, item.kind, item.radius, range
                dest.nx, dest.ny, dest.lane, dest.marker = nx, ny, length, item.delay > 0
                dest.blast, dest.fuse = blast, fuse
                dest.tx, dest.ty, dest.reticle = tx, ty, reticle
            end
        end
    end
    frame.count = count
end

local function findFrame(frames, cursor, latest)
    if cursor == 0 then return end
    for i = 0, #frames - 1 do
        local frame = frames[(cursor - i - 1) % #frames + 1]
        if frame.tick and frame.tick <= latest then return frame end
    end
end

local function inferVelocity(frame, old)
    local olderCount = old and old.count or 0
    local dt = old and frame.tick - old.tick or 1
    for i = 1, olderCount do old.threats[i].matched = false end
    for i = 1, frame.count do
        local threat = frame.threats[i]
        local match, best = nil, (dt * 5.2 + 4)^2
        for j = 1, olderCount do
            local prev = old.threats[j]
            if prev.kind == threat.kind and not prev.marker and not prev.matched then
                local dx, dy = prev.x - threat.x, prev.y - threat.y
                local distance = dx * dx + dy * dy
                if distance < best then match, best = prev, distance end
            end
        end
        threat.vx, threat.vy = 0, 0
        if match and not threat.marker then
            threat.vx, threat.vy = (threat.x - match.x) / dt, (threat.y - match.y) / dt
            match.matched = true
        end
    end
end

local function stickVelocity(x, y)
    local magnitude = sqrt(x * x + y * y)
    if magnitude <= 72 then return 0, 0 end
    local amount = (min(1024, magnitude) - 72) / 952
    local gain = 3.5 * amount * (0.5 + 0.5 * amount) / magnitude
    return x * gain, -y * gain
end

local function fieldDepth(frame, distance)
    local remaining = 1 - distance / frame.fieldReach
    if not frame.extendedField then return remaining end
    local weight = frame.fieldTailWeight
    local core = weight and max(0, 1 - distance / frame.fieldCoreReach) or remaining
    local depth = core * (0.47 + 0.53 * core)
    if weight then depth = depth * (1 - weight) + remaining * weight end
    return depth
end

local function assessField(frame, x, y, span)
    if not frame.fieldX then return x, y, 0 end
    local dx, dy = frame.fieldX - x, frame.fieldY - y
    local distance = sqrt(dx * dx + dy * dy)
    if distance >= frame.fieldReach then return x, y, 0 end
    local depth = fieldDepth(frame, distance)
    local surge = frame.fieldSurge and 1.22 or 1
    if frame.fieldActive then
        -- Estimate the field from its visible reach and core.
        dy = frame.fieldCoreY - y
        local coreDistance = sqrt(dx * dx + dy * dy)
        if coreDistance > 0 then
            local pull = min(coreDistance, (0.35 + depth * 1.8) * depth * span * surge) / coreDistance
            x, y = clamp(x + dx * pull, left, right), clamp(y + dy * pull, top, bottom)
        end
    end
    return x, y, depth * depth * (frame.fieldActive and 32 or 17) * surge
end

local function blastPenalty(threat, x, y, hx, hy, lookAhead)
    local remaining = threat.fuse - lookAhead
    if remaining < -10 then return 0, math.huge end
    local dx, dy = x - hx, y - hy
    local gap = sqrt(dx * dx + dy * dy) - threat.blast
    local overlap = max(0, 12 - gap)
    if remaining > 30 then return overlap * overlap * 0.018, math.huge end
    return overlap * overlap * (remaining < 12 and 0.17 or 0.085), gap
end

local function projectThreat(frame, threat, lookAhead)
    local x, y, vx, vy = threat.x, threat.y, threat.vx, threat.vy
    local kind = threat.kind
    if frame.fieldActive and frame.fieldCurve and (kind == ion or kind == comet or kind == gate) then
        -- Forecast a slight turn from the field and the measured object motion.
        local dx, dy = frame.fieldX - x, frame.fieldY - y
        local distance = sqrt(dx * dx + dy * dy)
        if distance < frame.fieldReach then
            dy = frame.fieldCoreY - y
            local coreDistance = sqrt(dx * dx + dy * dy)
            local speed = sqrt(vx * vx + vy * vy)
            if coreDistance > 0 then
                local bend = min(lookAhead * frame.fieldCurve, 0.24) * fieldDepth(frame, distance)
                vx, vy = vx * (1 - bend) + dx * bend * speed / coreDistance, vy * (1 - bend) + dy * bend * speed / coreDistance
            end
        end
    end
    return x + vx * lookAhead, y + vy * lookAhead
end

local function score(frame, previous, move, estimateX, estimateY, age, xStick, yStick, slew)
    local penalty = previous == move and 0 or 2.2
    local nearGap = math.huge
    local x, y, lastSample = estimateX, estimateY, 0
    for i = 1, #samples do
        local ticks = samples[i]
        local span = ticks - lastSample
        local maxSlew = (lastSample + span / 2) * 1024 / slew
        local vx, vy = stickVelocity(xStick + clamp(move.ail - xStick, -maxSlew, maxSlew),
            yStick + clamp(move.ele - yStick, -maxSlew, maxSlew))
        local fieldPenalty
        x, y, fieldPenalty = assessField(frame, clamp(x + vx * span, left, right), clamp(y + vy * span, top, bottom), span)
        penalty = penalty + fieldPenalty
        lastSample = ticks
        local margin = min(x - left, right - x, y - top, bottom - y)
        if margin < 30 then penalty = penalty + (30 - margin) * 0.15 end
        for j = 1, frame.count do
            local threat = frame.threats[j]
            local dt = age + ticks
            local hx, hy = projectThreat(frame, threat, dt)
            if threat.blast > 0 then
                local risk, gap = blastPenalty(threat, x, y, hx, hy, dt)
                penalty = penalty + risk
                if ticks <= 12 then nearGap = min(nearGap, gap) end
            elseif threat.kind ~= pursuer and threat.kind ~= mine and not threat.marker
                and hx >= 0 and hx <= 480 and hy >= 38 and hy <= 310 then
                local dx, dy = x - hx, y - hy
                local reach = threat.radius + 4
                if abs(dx) < reach + 25 and abs(dy) < reach + 25 then
                    local gap = sqrt(dx * dx + dy * dy) - reach
                    if ticks <= 12 then nearGap = min(nearGap, gap) end
                    if gap < 24 then penalty = penalty + (24 - gap)^2 * weights[i] end
                end
            end
            if threat.lane > 0 then
                local dx, dy = x - threat.x, y - threat.y
                local along = dx * threat.nx + dy * threat.ny
                local across = abs(dx * threat.ny - dy * threat.nx)
                if along >= 0 and along <= threat.lane and across < 16 then
                    -- Avoid the marked approach/lane without predicting when it will activate.
                    penalty = penalty + (16 - across)^2 * (threat.marker and 0.022 or 0.053)
                end
            end
            if threat.reticle then
                local dx, dy = x - threat.tx, y - threat.ty
                local approach = max(0, 28 - sqrt(dx * dx + dy * dy))
                penalty = penalty + approach * approach * threat.reticle
            end
        end
        if i == #samples then
            local dx, dy = x - (frame.bonusX or centerX), y - (frame.bonusY or centerY)
            penalty = penalty + sqrt(dx * dx + dy * dy) * (frame.bonusX and 0.20 or 0.10)
        end
    end
    return penalty, nearGap
end

return function (options)
    options = options or {}
    local latency = options.latency or 17
    local attention = options.attention or 10
    local decisionTicks = options.decisionTicks or 9
    local slew = options.slew or 12
    local observations = max(32, (latency + 9) // 4 + 3)
    local frames = {}
    for i = 1, observations do
        local threats = {}
        for j = 1, attention do threats[j] = {} end
        frames[i] = { threats = threats }
    end
    local cursor, nextObservation, nextDecision, nextBomb = 0, 0, 0, 0
    local previous, xStick, yStick, lastTick = neutral, 0, 0, 0
    local travelX, travelY = 0, 0

    return function (game)
        local tick = game.ticks
        local elapsed = tick - lastTick
        local vx, vy = stickVelocity(xStick, yStick)
        travelX, travelY = travelX + vx * elapsed, travelY + vy * elapsed
        if tick >= nextObservation then
            cursor = cursor % observations + 1
            record(frames[cursor], game, attention, travelX, travelY)
            nextObservation = tick + 4
        end

        local bomb = false
        if tick >= nextDecision then
            local seen = findFrame(frames, cursor, tick - latency)
            if seen then
                local old = findFrame(frames, cursor, seen.tick - 9)
                inferVelocity(seen, old)
                local age = tick - seen.tick
                -- Estimate the dot since the delayed view from stick movements already made.
                local estimateX = clamp(seen.x + travelX - seen.travelX, left, right)
                local estimateY = clamp(seen.y + travelY - seen.travelY, top, bottom)
                local best, bestScore, gap = previous, math.huge, math.huge
                for i = 1, #moves do
                    local move = moves[i]
                    local rating, nearest = score(seen, previous, move, estimateX, estimateY, age, xStick, yStick, slew)
                    if rating < bestScore then best, bestScore, gap = move, rating, nearest end
                end
                previous, nextDecision = best, tick + decisionTicks
                if gap < 3 and seen.bombs > 0 and tick >= nextBomb then
                    bomb, nextBomb = true, tick + 62
                end
            end
        end

        local maxChange = elapsed * 1024 / slew
        xStick = xStick + clamp(previous.ail - xStick, -maxChange, maxChange)
        yStick = yStick + clamp(previous.ele - yStick, -maxChange, maxChange)
        lastTick = tick
        return floor(xStick + 0.5), floor(yStick + 0.5), bomb
    end
end
