-- Mock-only tests. Run from repository root with Lua, or tools/test_poc01.py.
local module_path = "poc/01_runtime_access/RockayTogetherPOC01/Scripts/"
local diagnostics = dofile(module_path .. "runtime_access.lua")
local metadata = dofile(module_path .. "metadata.lua")
local instances = dofile(module_path .. "instances.lua")
local passed = 0
local function test(name, fn)
    fn()
    passed = passed + 1
    print("PASS " .. name)
end
local function fixture(names, overrides, custom_limits)
    local lines, queue, reads, tick = {}, {}, 0, 0
    local adapter = {
        log = function(s) lines[#lines + 1] = s end,
        clock = function() return tick end,
        schedule = function(fn) queue[#queue + 1] = fn end,
        each = function(fn) for _, name in ipairs(names) do fn(name) end end,
        read_name = function(name) reads = reads + 1; return name end
    }
    for k, v in pairs(overrides or {}) do adapter[k] = v end
    local probe = diagnostics.new(adapter, custom_limits or {
        offset = 0, max_reads = 10, per_kind = 1, cpu_ms = 200
    })
    return probe, lines, queue, function() return reads end, function(v) tick = v end
end
local function contains(lines, pattern)
    return table.concat(lines, "\n"):find(pattern, 1, true) ~= nil
end

test("queued requests access no objects; busy guard and game-thread callback", function()
    local p, lines, queue, reads = fixture({"Class /Mock/Campaign"})
    p.request(); p.request()
    assert(#queue == 1 and reads() == 0 and contains(lines, "BUSY"))
    queue[1]()
    assert(reads() == 1 and contains(lines, "status=COMPLETE"))
    p.request(); assert(#queue == 2)
end)
test("name filtering, deduplication, quotas and control-character escaping", function()
    local p, lines, queue = fixture({"Class /Mock/Campaign", "Class /Mock/Campaign",
        "Class /Mock/Crew", "Function /Mock/Mission:Start", "Mock /Mock/Lobby\nX", "Unrelated"})
    p.request(); queue[1]()
    assert(contains(lines, "emitted=3") and contains(lines, "status=PARTIAL"))
    assert(contains(lines, "Lobby X") and not contains(lines, "path=Unrelated"))
end)
test("read limit does not pretend to stop native traversal", function()
    local names = {}; for i = 1, 30 do names[i] = "Mock /Mock/Mission" .. i end
    local p, lines, queue, reads = fixture(names)
    p.request(); queue[1]()
    assert(reads() == 10 and contains(lines, "visited=30") and contains(lines, "reason=read_limit"))
end)
test("offset is partial and changes inspected window", function()
    local p, lines, queue, reads = fixture({"Unrelated", "Class /Mock/Campaign"}, nil,
        {offset = 1, max_reads = 10, per_kind = 1, cpu_ms = 200})
    p.request(); queue[1]()
    assert(reads() == 1 and contains(lines, "status=PARTIAL") and contains(lines, "emitted=1"))
end)
test("soft CPU budget stops reads", function()
    local clock_calls = 0
    local p, lines, queue, reads = fixture({"Class /Mock/Campaign"}, {
        clock = function() clock_calls = clock_calls + 1; return clock_calls == 1 and 0 or 1 end
    })
    p.request(); queue[1]()
    assert(reads() == 0 and contains(lines, "reason=cpu_budget"))
end)
test("invalid object is skipped", function()
    local p, lines, queue = fixture({"invalid"}, {read_name = function() return nil end})
    p.request(); queue[1](); assert(contains(lines, "invalid=1") and contains(lines, "status=COMPLETE"))
end)
for _, mode in ipairs({"read", "enumeration", "schedule"}) do
    test(mode .. " errors disable further requests", function()
        local overrides = {}
        overrides[({read = "read_name", enumeration = "each", schedule = "schedule"})[mode]] = function()
            error("mock failure")
        end
        local p, lines, queue = fixture({"Class /Mock/Campaign"}, overrides)
        p.request(); if queue[1] then queue[1]() end
        p.request(); assert(contains(lines, "DISABLED") and contains(lines, "mock failure"))
        assert(#queue <= 1)
    end)
end
test("malformed names fail closed", function()
    for _, name in ipairs({123, string.rep("x", 1025)}) do
        local p, lines, queue = fixture({name})
        p.request(); queue[1]()
        assert(contains(lines, "reason=invalid_name") and contains(lines, "status=ERROR"))
    end
end)
test("entry point missing APIs, conflict and happy path", function()
    for _, mode in ipairs({"missing", "missing_delay", "conflict", "ready"}) do
        local lines, binding = {}, nil
        local env = setmetatable({
            print = function(s) lines[#lines + 1] = s end,
            StaticFindObject = function() end,
            FindFirstOf = function() end,
            ExecuteInGameThread = function(fn) fn() end,
            ExecuteWithDelay = function(_, fn) fn() end,
            RegisterKeyBind = function(_, _, fn) binding = fn end,
            IsKeyBindRegistered = function() return mode == "conflict" end,
            Key = { F8 = 119 }, ModifierKey = {CONTROL = 1, ALT = 2},
            require = function(name) return dofile(module_path .. name .. ".lua") end
        }, { __index = _G })
        env._G = env
        if mode == "missing" then env.StaticFindObject = false end
        if mode == "missing_delay" then env.ExecuteWithDelay = false end
        assert(loadfile(module_path .. "main.lua", "t", env))()
        assert(contains(lines, mode == "ready" and "READY" or "DISABLED"))
        assert((binding ~= nil) == (mode == "ready"))
    end
end)
print(string.format("%d mock tests passed; no game compatibility established", passed))
