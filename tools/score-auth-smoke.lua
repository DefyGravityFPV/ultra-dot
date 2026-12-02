-- Run with Lua 5.3 from the checkout root. This fixture never touches an SD card.
local source = arg[1] or "SCRIPTS/UltraDot/scores.lua"
local first, second = "/SCRIPTS/UltraDot-best-a.dat", "/SCRIPTS/UltraDot-best-b.dat"
local keyPath = "/SCRIPTS/UltraDot-best.key"

local function fixture(disk)
    local control = { blockedRead = {}, blockedWrite = {}, blockedRename = false }
    local api = {
        getTime = function() return 2397 end,
        getDateTime = function() return { year = 2026, mon = 12, day = 1 } end,
        fstat = function(path) if disk[path] ~= nil then return { size = #disk[path] } end end,
        rename = function(from, to)
            if control.blockedRename or disk[from] == nil or disk[to] ~= nil then return 8 end
            disk[to], disk[from] = disk[from], nil
            return 0
        end,
        io = {
            open = function(path, mode)
                if mode == "w" then
                    if control.blockedWrite[path] then return end
                    disk[path] = ""
                    return path
                end
                if disk[path] ~= nil and not control.blockedRead[path] then return path end
            end,
            read = function(path, bytes) return string.sub(disk[path], 1, bytes) end,
            write = function(path, bytes) disk[path] = bytes end,
            close = function() end,
        },
    }
    setmetatable(api, { __index = _G })
    return assert(loadfile(source, "t", api))(), control
end

local function upvalue(fn, name)
    for i = 1, math.huge do
        local key, value = debug.getupvalue(fn, i)
        if key == name then return value end
        if not key then error("Missing test upvalue " .. name) end
    end
end

local disk = {}
local scores, control = fixture(disk)
local sign = upvalue(upvalue(scores.save, "seal"), "sign")
local hmac = upvalue(sign, "hmac")
assert(hmac(string.rep("\11", 20), "Hi There") ==
    "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7", "RFC 4231 case 1")
assert(hmac(string.rep("\170", 131), "Test Using Larger Than Block-Size Key - Hash Key First") ==
    "60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54", "RFC 4231 case 6")

local state = scores.open()
assert(state.status == "ready" and state.best == 0 and string.match(disk[keyPath], "^UDKEY1 [0-9a-f]+\n$"))
assert(scores.save(state, 1) and state.best == 1 and disk[first] and disk[second] and disk[first] ~= disk[second])
assert(scores.save(state, 7) and state.best == 7 and scores.open().best == 7)
local unchanged = disk[state.slot == 1 and first or second]
assert(scores.save(state, 3) and disk[state.slot == 1 and first or second] == unchanged, "The record never moves backwards")

local newest = state.slot == 1 and first or second
local tampered = string.gsub(disk[newest], " 7 ", " 8 ", 1)
assert(tampered ~= unchanged)
disk[newest] = tampered
local held = scores.open()
assert(held.status == "blocked" and not held.canReset and disk[newest .. ".rejected-1"] == tampered)
assert(scores.reset(held) == held, "A verified backup bars a fresh start")
assert(scores.open().best == 1 and disk[first] and disk[second], "The next visit restores the verified backup")

-- Swapping rows across slots fails even if the authenticated body is otherwise identical.
disk[second] = disk[first]
held = scores.open()
assert(held.status == "blocked" and disk[second .. ".rejected-1"] and scores.open().best == 1)

state = scores.open()
disk[first] = "edited during play"
assert(not scores.save(state, 8) and state.status == "blocked" and not state.canReset)
assert(scores.open().best == 1, "An edit while the game is open blocks the current write")

local legacyDisk = { [first] = "UD1 912\n" }
local legacy = fixture(legacyDisk)
held = legacy.open()
assert(held.status == "blocked" and held.canReset and held.best == 0 and legacyDisk[keyPath] == nil)
assert(legacy.reset(held).status == "ready" and legacyDisk[first .. ".rejected-1"] == "UD1 912\n"
    and legacy.open().best == 0, "Fresh start preserves older unauthenticated records without importing them")

local beforeMissingKey = disk[first]
disk[keyPath] = nil
held = scores.open()
assert(held.status == "blocked" and held.canReset and disk[keyPath] == nil and disk[first] == beforeMissingKey)
assert(scores.reset(held).best == 0 and disk[first] == nil, "Existing sealed data never silently gets a replacement key")

local schemaDisk = {}
local schema = fixture(schemaDisk)
state = schema.open()
for _, body in ipairs({ "UD3 ultra-dot standalone 1 1 10", "UD2 other-game standalone 1 1 10",
    "UD2 ultra-dot cabinet 1 1 10", "UD2 ultra-dot standalone 2 1 10" }) do
    schemaDisk[first] = body .. " " .. sign(state.key, 1, body) .. "\n"
    assert(schema.open().status == "blocked", "Records with authenticated but incompatible identity or schema are rejected")
end

control.blockedRead[keyPath] = true
held = scores.open()
assert(held.status == "blocked" and not held.canReset, "Known unreadable data never looks absent")
control.blockedRead[keyPath] = false
control.blockedWrite[first] = true
state = scores.open()
assert(not scores.save(state, 2) and state.status == "ready" and state.best == 0, "An ordinary failed write leaves the session retryable")
control.blockedWrite[first] = false
assert(scores.save(state, 2))
control.blockedRename = true
disk[first] = string.rep("x", 300)
assert(scores.open().status == "blocked" and #disk[first] == 300 and disk[second],
    "Unavailable quarantine preserves both the rejected file and the trusted backup")

print("PASS Ultra Dot authenticated score vectors, disk identity, tamper hold, backup recovery, and explicit reset")
