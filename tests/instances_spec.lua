local instances = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/instances.lua")
local passed = 0
local function test(name, callback)
    callback(); passed = passed + 1; print("PASS instances " .. name)
end
local function fixture(options, targets, limits)
    options = options or {}
    local queue, lines, touches = {}, {}, 0
    local object = setmetatable({}, {__call = function() error("game function called") end})
    local adapter = {
        log = function(line) lines[#lines + 1] = line end,
        clock = function() return 0 end,
        schedule = function(callback) queue[#queue + 1] = callback end,
        find_class = function() touches = touches + 1; return object end,
        class_name = function() return "Class /Mock/Manager" end,
        first = function() touches = touches + 1; return object end,
        describe = function() return "Manager /Mock/World.Manager_1", "Class /Mock/DerivedManager" end
    }
    for key, value in pairs(options) do adapter[key] = value end
    local probe = instances.new(adapter, targets or {{short = "Manager", path = "/Mock/Manager"}}, limits or {cpu_ms = 50})
    return probe, queue, function() return table.concat(lines, "\n") end, function() return touches end
end
test("deferred query, busy guard and no object invocation", function()
    local probe, queue, log, touches = fixture()
    probe.request(); probe.request()
    assert(touches() == 0 and #queue == 1 and log():find("BUSY"))
    queue[1]()
    assert(touches() == 2 and log():find("status=COMPLETE") and log():find("found=1"))
    assert(log():find("actual_class=Class /Mock/DerivedManager"))
    probe.request(); assert(#queue == 2)
end)
test("missing class prevents instance query", function()
    local probe, queue, log = fixture({find_class = function() return nil end,
        first = function() error("must not query missing class") end})
    probe.request(); queue[1]()
    assert(log():find("missing_classes=1") and log():find("status=PARTIAL") and log():find("errors=0"))
end)
test("absent instance is reported without claiming object access", function()
    local probe, queue, log = fixture({first = function() return nil end})
    probe.request(); queue[1]()
    assert(log():find("absent=1") and log():find("found=0") and log():find("errors=0"))
end)
test("default object name is a hint and partial coverage", function()
    local probe, queue, log = fixture({describe = function()
        return "Manager /Mock/Default__Manager", "Class /Mock/Manager"
    end})
    probe.request(); queue[1]()
    assert(log():find("default_name_hint=true") and log():find("default_hints=1") and log():find("status=PARTIAL"))
end)
test("wrong class lookup fails closed", function()
    local probe, queue, log = fixture({class_name = function() return "Function /Mock/Manager" end})
    probe.request(); queue[1](); probe.request()
    assert(#queue == 1 and log():find("status=ERROR") and log():find("DISABLED"))
end)
test("CPU budget prevents query", function()
    local calls = 0
    local probe, queue, log, touches = fixture({clock = function()
        calls = calls + 1; return calls == 1 and 0 or 1
    end})
    probe.request(); queue[1]()
    assert(touches() == 0 and log():find("truncated=true") and log():find("status=PARTIAL"))
end)
for _, operation in ipairs({"find_class", "class_name", "first", "describe", "schedule"}) do
    test(operation .. " failure disables further requests", function()
        local probe, queue, log = fixture({[operation] = function() error("mock instance failure") end})
        probe.request(); if queue[1] then queue[1]() end
        probe.request()
        assert(log():find("DISABLED") and #queue <= 1)
    end)
end
test("malformed names fail closed; non-string errors are explicit", function()
    local probe, queue, log = fixture({describe = function() return 5, "Class /Mock/Manager" end})
    probe.request(); queue[1]()
    assert(log():find("status=ERROR"))
    probe, queue, log = fixture({first = function() error(function() end) end})
    probe.request(); queue[1]()
    assert(log():find("non%-string error type=function") and log():find("status=ERROR"))
end)
test("bounded windows resume and roll over only after final target", function()
    local targets = {}
    for i = 1, 5 do targets[i] = {short = "Manager", path = "/Mock/Manager"} end
    local probe, queue, log, touches = fixture(nil, targets, {cpu_ms = 50, max_targets = 2})
    probe.request(); queue[1]()
    assert(touches() == 4 and log():find("next_index=3"))
    probe.request(); queue[2]()
    assert(touches() == 8 and log():find("first_index=3") and log():find("next_index=5"))
    probe.request(); queue[3]()
    assert(touches() == 10 and log():find("complete_cycle=true next_index=1"))
    probe.request(); queue[4]()
    assert(touches() == 14 and log():find("cycle=2 first_index=1"))
end)
test("CPU truncation resumes after last completed query", function()
    local tick = 0
    local targets = {}
    for i = 1, 4 do targets[i] = {short = "Manager", path = "/Mock/Manager"} end
    local probe, queue, log = fixture({clock = function() return tick end,
        first = function() tick = tick + 0.04; return {} end
    }, targets, {cpu_ms = 50, max_targets = 3})
    probe.request(); queue[1]()
    assert(log():find("next_index=3 reason=cpu_budget") and log():find("INSTANCE_QUERY index=2"))
    probe.request(); queue[2]()
    assert(log():find("first_index=3") and log():find("complete_cycle=true next_index=1"))
end)
test("missing classes advance window without claiming instances absent", function()
    local targets = {}
    for i = 1, 3 do targets[i] = {short = "Manager", path = "/Mock/Manager"} end
    local probe, queue, log = fixture({find_class = function() return nil end}, targets,
        {cpu_ms = 50, max_targets = 2})
    probe.request(); queue[1]()
    assert(log():find("missing_classes=2") and log():find("next_index=3"))
    probe.request(); queue[2]()
    assert(log():find("complete_cycle=true") and not log():find("INSTANCE_ABSENT"))
end)
print(string.format("%d instance mock tests passed; installed-fork searches unverified", passed))
