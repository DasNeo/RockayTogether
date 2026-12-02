-- Mock-only targeted metadata tests; run from repository root with Lua 5.4.
local metadata = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/metadata.lua")
local passed = 0
local function test(name, callback)
    callback()
    passed = passed + 1
    print("PASS metadata " .. name)
end
local function fixture(options)
    options = options or {}
    local lines, queue, lookups, reads = {}, {}, 0, 0
    local object = setmetatable({}, { __call = function() error("Game function invoked") end })
    local adapter = {
        log = function(line) lines[#lines + 1] = line end,
        clock = function() return 0 end,
        schedule = function(callback) queue[#queue + 1] = callback end,
        find = function() lookups = lookups + 1; return options.missing and nil or object end,
        name = function() return options.name or "Class /Mock/Mission" end,
        each_property = function(_, callback)
            for i = 1, options.properties or 1 do
                local stop = callback(i)
                -- Source-matched 3.0.1 binding consumes false in get_bool(), then
                -- discards stack index 2 again. Model rejection, not native safety.
                if stop == false then
                    error("mock 3.0.1 iterator rejects false continuation")
                end
                if stop and not options.ignore_stop then break end
            end
        end,
        field = function(i) reads = reads + 1; return "Field" .. i, "IntProperty" end
    }
    if options.missing then adapter.find = function() lookups = lookups + 1; return nil end end
    for key, value in pairs(options.adapter or {}) do adapter[key] = value end
    local probe = metadata.new(adapter, options.targets or {
        {kind = "Class", path = "/Mock/Mission"}
    }, {per_target = 2, total_fields = options.total_fields or 4, cpu_ms = 50})
    return probe, queue, function() return table.concat(lines, "\n") end,
        function() return lookups, reads end
end
test("queues without accessing objects; busy guard; no game function invocation", function()
    local probe, queue, log, counts = fixture()
    probe.request(); probe.request()
    assert(#queue == 1 and counts() == 0 and log():find("BUSY"))
    queue[1]()
    local lookups, reads = counts()
    assert(lookups == 1 and reads == 1 and log():find("status=COMPLETE"))
    probe.request(); assert(#queue == 2)
end)
test("missing lookup is explicit partial result", function()
    local probe, queue, log, counts = fixture({missing = true})
    probe.request(); queue[1]()
    local _, reads = counts()
    assert(reads == 0 and log():find("META_MISSING") and log():find("status=PARTIAL"))
end)
test("per-target cap holds even if fork ignores early stop", function()
    for _, ignores in ipairs({false, true}) do
        local probe, queue, log, counts = fixture({properties = 12, ignore_stop = ignores})
        probe.request(); queue[1]()
        local _, reads = counts()
        assert(reads == 2 and log():find("truncated=true") and log():find("status=PARTIAL"))
    end
end)
test("total cap prevents later lookups", function()
    local probe, queue, log, counts = fixture({properties = 2, total_fields = 1, targets = {
        {kind = "Class", path = "/Mock/Mission"},
        {kind = "Class", path = "/Mock/Mission"}
    }})
    probe.request(); queue[1]()
    local lookups, reads = counts()
    assert(lookups == 1 and reads == 1 and log():find("status=PARTIAL"))
end)
test("soft CPU cutoff prevents lookup", function()
    local ticks = 0
    local probe, queue, log, counts = fixture({adapter = {clock = function()
        ticks = ticks + 1; return ticks == 1 and 0 or 1
    end}})
    probe.request(); queue[1]()
    assert(counts() == 0 and log():find("status=PARTIAL"))
end)
test("wrong lookup kind disables without reading fields", function()
    local probe, queue, log, counts = fixture({name = "Function /Mock/Mission"})
    probe.request(); queue[1](); probe.request()
    local _, reads = counts()
    assert(reads == 0 and #queue == 1 and log():find("lookup mismatch") and log():find("DISABLED"))
end)
for _, operation in ipairs({"find", "field", "each_property", "schedule"}) do
    test(operation .. " failure disables requests", function()
        local probe, queue, log = fixture({adapter = {[operation] = function() error("mock failure") end}})
        probe.request(); if queue[1] then queue[1]() end
        probe.request()
        assert(log():find("mock failure") and log():find("DISABLED") and #queue <= 1)
    end)
end
test("malformed metadata fails closed and control characters are escaped", function()
    local probe, queue, log = fixture({adapter = {field = function() return 5, "IntProperty" end}})
    probe.request(); queue[1]()
    assert(log():find("status=ERROR"))
    probe, queue, log = fixture({adapter = {field = function() return "A\nB", "IntProperty" end}})
    probe.request(); queue[1]()
    assert(log():find("name=A B") and log():find("status=COMPLETE"))
end)
test("UFunction wrapper is looked up but never property-enumerated or invoked", function()
    local probe, queue, log, counts = fixture({
        name = "Function /Mock/Mission:GetId",
        targets = {{kind = "Function", path = "/Mock/Mission:GetId"}},
        adapter = {each_property = function() error("unsupported UFunction iterator called") end}
    })
    probe.request(); queue[1]()
    local lookups, reads = counts()
    assert(lookups == 1 and reads == 0 and log():find("skipped=1"))
    assert(log():find("status=PARTIAL") and log():find("errors=0"))
    assert(not log():find("META_ERROR"))
end)
print(string.format("%d metadata mock tests passed; fork compatibility unverified", passed))
