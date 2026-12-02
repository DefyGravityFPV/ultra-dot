-- Standalone Ultra Dot score authentication and recoverable storage.
local Scores = {}
local slots = { "/SCRIPTS/UltraDot-best-a.dat", "/SCRIPTS/UltraDot-best-b.dat" }
local keyPath = "/SCRIPTS/UltraDot-best.key"
local integerLimit, fileLimit = 999999, 256
local mask = 0xffffffff
local rounds = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}

local function rotateRight(value, amount)
    return ((value >> amount) | (value << (32 - amount))) & mask
end

local function bigEndian(value)
    return string.char((value >> 24) & 255, (value >> 16) & 255, (value >> 8) & 255, value & 255)
end

local function sha256(bytes)
    local hash = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
    local length = #bytes
    bytes = bytes .. "\128" .. string.rep("\0", (55 - length) % 64) .. "\0\0\0\0" .. bigEndian(length * 8)
    local schedule = {}
    for offset = 1, #bytes, 64 do
        for word = 0, 15 do
            local start = offset + word * 4
            local a, b, c, d = string.byte(bytes, start, start + 3)
            schedule[word + 1] = (a << 24) | (b << 16) | (c << 8) | d
        end
        for word = 17, 64 do
            local previous, recent = schedule[word - 15], schedule[word - 2]
            local low = rotateRight(previous, 7) ~ rotateRight(previous, 18) ~ (previous >> 3)
            local high = rotateRight(recent, 17) ~ rotateRight(recent, 19) ~ (recent >> 10)
            schedule[word] = (schedule[word - 16] + low + schedule[word - 7] + high) & mask
        end

        local a, b, c, d, e, f, g, h = table.unpack(hash)
        for i, constant in ipairs(rounds) do
            local high = rotateRight(e, 6) ~ rotateRight(e, 11) ~ rotateRight(e, 25)
            local choose = (e & f) ~ (~e & g)
            local message = (h + high + choose + constant + schedule[i]) & mask
            local low = rotateRight(a, 2) ~ rotateRight(a, 13) ~ rotateRight(a, 22)
            local majority = (a & b) ~ (a & c) ~ (b & c)
            a, b, c, d, e, f, g, h = (message + low + majority) & mask, a, b, c, (d + message) & mask, e, f, g
        end
        for i, word in ipairs({ a, b, c, d, e, f, g, h }) do hash[i] = (hash[i] + word) & mask end
    end
    for i, word in ipairs(hash) do hash[i] = bigEndian(word) end
    return table.concat(hash)
end

local function hex(bytes)
    return (string.gsub(bytes, ".", function(byte) return string.format("%02x", string.byte(byte)) end))
end

local function hmac(key, body)
    if #key > 64 then key = sha256(key) end
    local inner, outer = {}, {}
    for i = 1, 64 do
        local value = string.byte(key, i) or 0
        inner[i], outer[i] = string.char(value ~ 0x36), string.char(value ~ 0x5c)
    end
    return hex(sha256(table.concat(outer) .. sha256(table.concat(inner) .. body)))
end

-- Absent files are nil. A file that may exist but cannot be read is false.
local function read(path)
    local opened, file = pcall(io.open, path, "r")
    if not opened then return false end
    if not file then
        local checked, info = pcall(fstat, path)
        if not checked or info ~= nil then return false end
        return nil
    end
    local readOK, content = pcall(io.read, file, fileLimit + 1)
    local closed = pcall(io.close, file)
    if not readOK or not closed or type(content) ~= "string" then return false end
    return content
end

local function writeVerified(path, content)
    local opened, file = pcall(io.open, path, "w")
    if not opened or not file then return false end
    local written = pcall(io.write, file, content)
    local closed = pcall(io.close, file)
    return written and closed and read(path) == content
end

local function reject(path)
    for index = 1, 64 do
        local destination = path .. ".rejected-" .. index
        if read(destination) == nil then
            local moved, result = pcall(rename, path, destination)
            return moved and result == 0 and read(path) == nil and read(destination) ~= nil
        end
    end
    return false
end

local function snapshot()
    return { read(slots[1]), read(slots[2]), read(keyPath) }
end

local function same(left, right)
    return left and right and left[1] == right[1] and left[2] == right[2] and left[3] == right[3]
end

local function decodeKey(content)
    if type(content) ~= "string" then return end
    local encoded = string.match(content, "^UDKEY1 ([0-9a-f]+)\n$")
    if not encoded or #encoded ~= 64 then return end
    return (string.gsub(encoded, "..", function(pair) return string.char(tonumber(pair, 16)) end))
end

local function createKey()
    local date = getDateTime and getDateTime() or {}
    -- The radio exposes local timing and Lua randomness, with no hardware RNG API.
    local context = table.concat({ getTime(), date.year or 0, date.mon or 0, date.day or 0,
        date.hour or 0, date.min or 0, date.sec or 0, tostring({}), math.random(0, 1073741823) }, ":")
    return "UDKEY1 " .. hex(sha256("Ultra Dot install\0" .. context)) .. "\n"
end

local prefix = "UD2 ultra-dot standalone 1 "

local function sign(key, slot, body)
    return hmac(key, slots[slot] .. "\0" .. body)
end

local function seal(key, slot, sequence, best)
    local body = prefix .. sequence .. " " .. best
    return body .. " " .. sign(key, slot, body) .. "\n"
end

local function openSlot(key, slot, content)
    if type(content) ~= "string" then return end
    local body, sequence, best, signature = string.match(content,
        "^(UD2 ultra%-dot standalone 1 ([1-9][0-9]*) ([1-9][0-9]*)) ([0-9a-f]+)\n$")
    if not body or #signature ~= 64 or #sequence > 6 or #best > 6 then return end
    local expected, different = sign(key, slot, body), 0
    for i = 1, 64 do different = different | (string.byte(signature, i) ~ string.byte(expected, i)) end
    if different == 0 then return { slot = slot, sequence = tonumber(sequence), best = tonumber(best) } end
end

local function blocked(reason, canReset, raw)
    return { status = "blocked", best = 0, reason = reason, canReset = canReset, raw = raw }
end

local function ready(raw, key, latest)
    return { status = "ready", best = latest and latest.best or 0, canReset = false, raw = raw, key = key,
        slot = latest and latest.slot or 2, sequence = latest and latest.sequence or 0 }
end

function Scores.open()
    local raw = snapshot()
    local key = decodeKey(raw[3])
    if not key then
        if raw[1] ~= nil or raw[2] ~= nil or raw[3] ~= nil then
            local accessible = raw[1] ~= false and raw[2] ~= false and raw[3] ~= false
            return blocked(accessible and "Score key missing or invalid." or "Score storage unavailable.", accessible, raw)
        end
        local content = createKey()
        if not writeVerified(keyPath, content) then return blocked("Score key could not be saved.", false) end
        raw[3], key = content, decodeKey(content)
    end

    local first, second = openSlot(key, 1, raw[1]), openSlot(key, 2, raw[2])
    if first and second and first.sequence == second.sequence and first.best ~= second.best then
        return blocked("Verified score copies disagree.", false)
    end
    local latest = first and (not second or first.sequence >= second.sequence) and first or second
    local badFirst, badSecond = raw[1] ~= nil and not first, raw[2] ~= nil and not second
    if badFirst or badSecond then
        if not latest then
            return blocked("Score data failed verification.", raw[1] ~= false and raw[2] ~= false, raw)
        end
        local away = reject(slots[badFirst and 1 or 2])
        return blocked(away and "Score rejected. Reopen for backup." or "Score backup could not be restored.", false)
    end

    if latest and not (first and second) then
        local slot = 3 - latest.slot
        local content = seal(key, slot, latest.sequence, latest.best)
        if not writeVerified(slots[slot], content) then return blocked("Score backup could not be saved.", false) end
        raw[slot] = content
    end
    return ready(raw, key, latest)
end

local function refreshBlocked(record)
    local inspection = Scores.open()
    if inspection.status == "ready" then inspection = blocked("Score files changed. Reopen Ultra Dot.", false) end
    record.status, record.reason, record.canReset, record.raw =
        inspection.status, inspection.reason, inspection.canReset, inspection.raw
    record.best, record.key = 0, nil
end

function Scores.save(record, level)
    if record.status ~= "ready" or type(level) ~= "number" or level < 1
        or level > integerLimit or math.tointeger(level) == nil then return false end
    if not same(record.raw, snapshot()) then refreshBlocked(record) return false end
    if level <= record.best then return true end
    local slot, sequence = 3 - record.slot, record.sequence + 1
    if sequence > integerLimit then return false end
    local content = seal(record.key, slot, sequence, math.tointeger(level))
    if not writeVerified(slots[slot], content) then
        if not same(record.raw, snapshot()) then refreshBlocked(record) end
        return false
    end
    record.raw[slot] = content
    if record.sequence == 0 then
        local copy = seal(record.key, record.slot, sequence, math.tointeger(level))
        if not writeVerified(slots[record.slot], copy) then refreshBlocked(record) return false end
        record.raw[record.slot] = copy
    end
    record.slot, record.sequence, record.best = slot, sequence, level
    return true
end

function Scores.reset(record)
    if record.status ~= "blocked" or not record.canReset then return record end
    if not same(record.raw, snapshot()) then return Scores.open() end
    for slot, path in ipairs({ slots[1], slots[2], keyPath }) do
        if record.raw[slot] ~= nil and not reject(path) then return Scores.open() end
    end
    return Scores.open()
end

return Scores
