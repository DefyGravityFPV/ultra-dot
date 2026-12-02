local function cabinetLcd(host)
    local width, height = 480, 320
    local maxX, maxY = width - 1, height - 1
    local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt
    local fonts = { [0] = "small", [4] = "tiny", [8] = "normal", [12] = "heading" }
    local arcX, arcY = {}, {}
    for i = 0, 48 do
        local angle = i * math.pi / 24
        arcX[i], arcY[i] = math.cos(angle), math.sin(angle)
    end
    local diskRuns = {}

    local function rgb(red, green, blue)
        return ((red << 16) | (green << 8) | blue) << 5
    end

    local function filledRectangle(x, y, w, h, color)
        local left, top = max(0, x), max(0, y)
        local right, bottom = min(width, x + w), min(height, y + h)
        if right > left and bottom > top then
            host.fill(left, top, right - left, bottom - top, color)
        end
    end

    local function drawSegment(x, y, x2, y2, color)
        if min(x, x2) >= 0 and max(x, x2) <= maxX and min(y, y2) >= 0 and max(y, y2) <= maxY then
            host.line(x, y, x2, y2, color)
            return
        end
        if max(x, x2) < 0 or min(x, x2) > maxX or max(y, y2) < 0 or min(y, y2) > maxY then return end

        local dx, dy = x2 - x, y2 - y
        local first, last = 0, 1
        if dx ~= 0 then
            local a, b = -x / dx, (maxX - x) / dx
            first, last = max(first, min(a, b)), min(last, max(a, b))
        end
        if dy ~= 0 then
            local a, b = -y / dy, (maxY - y) / dy
            first, last = max(first, min(a, b)), min(last, max(a, b))
        end
        if first <= last then
            host.line(floor(x + dx * first + 0.5), floor(y + dy * first + 0.5),
                floor(x + dx * last + 0.5), floor(y + dy * last + 0.5), color)
        end
    end

    local function clipPolygon(points, axis, boundary, sign)
        local clipped = {}
        local previous = points[#points]
        local distance = (previous[axis] - boundary) * sign
        for _, point in ipairs(points) do
            local nextDistance = (point[axis] - boundary) * sign
            if (distance >= 0) ~= (nextDistance >= 0) then
                local t = distance / (distance - nextDistance)
                local crossAxis = 3 - axis
                local intersection = {}
                intersection[axis] = boundary
                intersection[crossAxis] = previous[crossAxis] + (point[crossAxis] - previous[crossAxis]) * t
                clipped[#clipped + 1] = intersection
            end
            if nextDistance >= 0 then clipped[#clipped + 1] = point end
            previous, distance = point, nextDistance
        end
        return clipped
    end

    local function drawTriangle(x, y, x2, y2, x3, y3, flags)
        local left, top = min(x, x2, x3), min(y, y2, y3)
        local right, bottom = max(x, x2, x3), max(y, y2, y3)
        if right < 0 or bottom < 0 or left > maxX or top > maxY then return end
        local color = flags >> 5
        if left >= 0 and top >= 0 and right <= maxX and bottom <= maxY then
            host.tri(x, y, x2, y2, x3, y3, color)
            return
        end

        local points = { { x, y }, { x2, y2 }, { x3, y3 } }
        if left < 0 then points = clipPolygon(points, 1, 0, 1) end
        if right > maxX and #points > 0 then points = clipPolygon(points, 1, maxX, -1) end
        if top < 0 and #points > 0 then points = clipPolygon(points, 2, 0, 1) end
        if bottom > maxY and #points > 0 then points = clipPolygon(points, 2, maxY, -1) end
        for i = 2, #points - 1 do
            local a, b, c = points[1], points[i], points[i + 1]
            host.tri(floor(a[1] + 0.5), floor(a[2] + 0.5), floor(b[1] + 0.5), floor(b[2] + 0.5),
                floor(c[1] + 0.5), floor(c[2] + 0.5), color)
        end
    end

    local function drawCircle(x, y, radius, flags)
        if x + radius < 0 or y + radius < 0 or x - radius > maxX or y - radius > maxY then return end
        local color = flags >> 5
        local step = radius <= 8 and 4 or radius <= 24 and 2 or 1
        local lastX, lastY = x + radius, y
        for i = step, 48, step do
            local nextX, nextY = floor(x + arcX[i] * radius + 0.5), floor(y + arcY[i] * radius + 0.5)
            drawSegment(lastX, lastY, nextX, nextY, color)
            lastX, lastY = nextX, nextY
        end
    end

    local function drawFilledCircle(x, y, radius, flags)
        if x + radius < 0 or y + radius < 0 or x - radius > maxX or y - radius > maxY then return end
        local runs = diskRuns[radius]
        if not runs then
            runs = {}
            local previous, height, start
            for row = -radius, radius do
                local span = floor(sqrt(radius * radius - row * row))
                if span == previous then
                    height = height + 1
                else
                    if previous then runs[#runs + 1] = { start, previous, height } end
                    previous, height, start = span, 1, row
                end
            end
            runs[#runs + 1] = { start, previous, height }
            diskRuns[radius] = runs
        end
        local color = flags >> 5
        for _, run in ipairs(runs) do
            filledRectangle(x - run[2], y + run[1], 2 * run[2] + 1, run[3], color)
        end
    end

    local function drawText(x, y, value, flags)
        local size = fonts[flags & 28] or "heading"
        if flags & 3 ~= 0 then
            local textWidth = host.measure(value, size)
            x = x - (flags & 1 ~= 0 and textWidth / 2 or textWidth)
        end
        if x <= maxX and y <= maxY then
            host.text(floor(x + 0.5), floor(y + 0.5), value, flags >> 5, size)
        end
    end

    return {
        RGB = rgb,
        clear = function(flags) host.fill(0, 0, width, height, (flags or 0) >> 5) end,
        drawFilledRectangle = function(x, y, w, h, flags) filledRectangle(x, y, w, h, flags >> 5) end,
        drawRectangle = function(x, y, w, h, flags)
            local color = flags >> 5
            filledRectangle(x, y, w, 1, color)
            filledRectangle(x, y + h - 1, w, 1, color)
            filledRectangle(x, y + 1, 1, h - 2, color)
            filledRectangle(x + w - 1, y + 1, 1, h - 2, color)
        end,
        drawLine = function(x, y, x2, y2, _, flags) drawSegment(x, y, x2, y2, flags >> 5) end,
        drawFilledTriangle = drawTriangle,
        drawCircle = drawCircle,
        drawFilledCircle = drawFilledCircle,
        drawText = drawText,
        drawNumber = function(x, y, value, flags) drawText(x, y, tostring(value), flags) end,
    }
end
