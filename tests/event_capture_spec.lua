-- Mock-only deferred queue/coalescing/budget/lifetime contracts; no game access.
local module = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/event_capture.lua")
local owner = "/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_Quick_JobManagerComponent_C:"
local source_a, source_b, source_c = owner .. "LogStartQuickplayMission", owner .. "LogStartFPSMission", owner .. "StartMission"
local passed = 0
local function test(name, run) run(); passed = passed + 1; print("PASS event_capture " .. name) end
local function fixture(options)
    options = options or {}
    local queue, lines, reads, time, context = {}, {}, 0, 0, "outside"
    local wrappers = setmetatable({}, {__mode = "v"})
    local api = {
        clock = function() return time end,
        log = function(line) lines[#lines + 1] = line end,
        schedule = function(fn)
            queue[#queue + 1] = fn
            if options.schedule_error then error("mock schedule failure") end
            if options.inline then fn() end
        end,
        find = function()
            assert(context == "game", "Unreal read outside queued callback")
            reads = reads + 1
            local object = {IsValid = function() return true end}
            wrappers[reads] = object
            return object
        end
    }
    local stages = {}
    for index = 1, 2 do
        stages[index] = {name = "reader" .. index, run = function(stage_api)
            assert(type(stage_api.deadline) == "number" and stage_api.clock() < stage_api.deadline)
            local object = stage_api.find("/Mock/Owner"); assert(object:IsValid())
            if options.throw then error("mock reader failure") end
            if options.logged_error then stage_api.log("READER_END status=ERROR") end
            if options.advance_first and index == 1 then time = 0.02 end
            if options.consume_first and index == 1 then time = 0.05 end
            if options.final_overrun and index == 2 then time = 0.06 end
            return options.absent and "NO_MANAGER" or "OBSERVED"
        end}
    end
    local probe = module.new(api, stages)
    local function game(fn) context = "game"; fn(); context = "outside" end
    return probe, queue, function()
        return table.concat(lines, "\n"), reads, wrappers
    end, game, api, stages
end

test("hook signal reads no objects; unique burst coalesces into one queued window", function()
    local p, q, inspect, game = fixture()
    assert(p.signal(source_a) == "QUEUED")
    assert(p.signal(source_b) == "COALESCED" and p.signal(source_c) == "PROMOTED")
    assert(p.signal(source_a) == "COALESCED" and #q == 1)
    local queued_log, reads = inspect(); assert(reads == 0 and queued_log:find("EVENT_CAPTURE_QUEUED window=1"))
    game(q[1]); local log, after = inspect()
    assert(after == 2 and log:find("sources=3") and log:find("status=COMPLETE"))
    local _, sources = log:gsub("EVENT_CAPTURE_SOURCE ", ""); assert(sources == 3)
end)
test("unknown and poison source values are ignored without conversion or retention", function()
    local p, q, inspect = fixture()
    local weak = setmetatable({}, {__mode = "v"})
    do
        local poison = setmetatable({}, {__index = function() error("argument read") end,
            __tostring = function() error("argument conversion") end})
        weak[1] = poison
        assert(p.signal(poison) == "IGNORED")
    end
    assert(p.signal("/Mock/Other") == "IGNORED" and #q == 0)
    collectgarbage("collect"); assert(next(weak) == nil)
    local _, reads = inspect(); assert(reads == 0)
end)
test("at most two natural windows, then one limit marker", function()
    local p, q, inspect, game = fixture()
    p.signal(source_a); game(q[1]); p.signal(source_c); game(q[2])
    for _ = 1, 50 do assert(p.signal(source_c) == "LIMIT") end
    local log, reads = inspect(); local _, limits = log:gsub("EVENT_CAPTURE_LIMIT", "")
    assert(#q == 2 and reads == 4 and limits == 1)
end)
test("duplicate old queue callbacks are inert even during a later window", function()
    local p, q, inspect, game = fixture()
    p.signal(source_a); game(q[1]); p.signal(source_c); game(q[1]); game(q[2]); game(q[2])
    local _, reads = inspect(); assert(reads == 4)
end)
test("cancel before dispatch invalidates pending work and future signals", function()
    local p, q, inspect, game = fixture()
    p.signal(source_a); p.cancel(); game(q[1]); assert(p.signal(source_b) == "DISABLED")
    local log, reads = inspect(); assert(reads == 0 and not log:find("EVENT_CAPTURE_BEGIN"))
end)
test("inline scheduler is refused before Unreal access", function()
    local p, _, inspect = fixture({inline = true}); assert(p.signal(source_a) == "DISABLED")
    local log, reads = inspect(); assert(reads == 0 and log:find("inline scheduler rejected"))
end)
test("scheduler exception disables reads and queued callbacks remain inert", function()
    local p, q, inspect, game = fixture({schedule_error = true})
    assert(p.signal(source_a) == "DISABLED"); game(q[1]); assert(p.signal(source_b) == "DISABLED")
    local log, reads = inspect(); assert(reads == 0 and log:find("EVENT_CAPTURE_ERROR"))
end)
for _, option in ipairs({"throw", "logged_error"}) do
    test(option .. " stops later readers and disables future windows", function()
        local p, q, inspect, game = fixture({[option] = true})
        p.signal(source_a); game(q[1]); assert(p.signal(source_b) == "DISABLED")
        local log, reads = inspect(); assert(reads == 1 and log:find("status=ERROR") and log:find("reads_disabled=true"))
    end)
end
test("absence remains partial while an independent later reader still runs", function()
    local p, q, inspect, game = fixture({absent = true}); p.signal(source_a); game(q[1])
    local log, reads = inspect(); assert(reads == 2 and log:find("EVENT_CAPTURE_END window=1 status=PARTIAL"))
    assert(p.signal(source_c) == "QUEUED")
end)
test("both stages share one absolute deadline rather than a fresh 50 ms each", function()
    local p, q, inspect, game, _, stages = fixture({advance_first = true})
    local first, second = stages[1].run, stages[2].run
    local deadline
    stages[1].run = function(api) deadline = api.deadline; return first(api) end
    stages[2].run = function(api) assert(api.deadline == deadline); return second(api) end
    p.signal(source_a); game(q[1]); local _, reads = inspect(); assert(reads == 2)
end)
test("exhausted first reader budget skips the second reader", function()
    local p, q, inspect, game = fixture({consume_first = true}); p.signal(source_a); game(q[1])
    local log, reads = inspect(); assert(reads == 1 and log:find("status=PARTIAL stages=1"))
end)
test("final native overrun reports partial even when both readers returned observed", function()
    local p, q, inspect, game = fixture({final_overrun = true}); p.signal(source_a); game(q[1])
    local log, reads = inspect(); assert(reads == 2 and log:find("status=PARTIAL stages=2"))
end)
test("queue delay is measured from signal to dispatch, not called CPU usage", function()
    local p, q, inspect, game, api = fixture()
    p.signal(source_a); api.clock = function() return 0.1 end
    game(q[1]); local log, reads = inspect()
    assert(log:find("queue_delay_ms=100.0") and log:find("status=COMPLETE") and reads == 2)
end)
test("reader wrappers are collectable after a window while observer remains active", function()
    local p, q, inspect, game = fixture(); p.signal(source_a); game(q[1])
    collectgarbage("collect"); local _, _, wrappers = inspect(); assert(next(wrappers) == nil)
    assert(p.signal(source_c) == "QUEUED")
end)
test("cancel during a reader prevents later stages and balances the window marker", function()
    local p, q, inspect, game, _, stages = fixture()
    local run = stages[1].run
    stages[1].run = function(api) local status = run(api); p.cancel(); return status end
    p.signal(source_a); game(q[1]); local log, reads = inspect()
    assert(reads == 1 and log:find("EVENT_CAPTURE_END window=1 status=CANCELLED"))
end)
test("reentrant signal coalesces rather than reading inline or recursively scheduling", function()
    local p, q, inspect, game, _, stages = fixture()
    local run = stages[1].run
    stages[1].run = function(api) assert(p.signal(source_b) == "COALESCED"); return run(api) end
    p.signal(source_a); game(q[1]); local log, reads = inspect()
    assert(#q == 1 and reads == 2 and log:find("sources=2"))
end)
test("empty or oversized stage lists are rejected", function()
    assert(not pcall(module.new, {}, {})); assert(not pcall(module.new, {}, {{}, {}, {}}))
end)
test("observed early-helper sequence cannot spend the StartMission slot", function()
    local p, q, inspect, game = fixture()
    assert(p.signal(source_a) == "QUEUED"); game(q[1])
    for _ = 1, 50 do assert(p.signal(source_b) == "RESERVED") end
    assert(#q == 1 and p.signal(source_c) == "QUEUED"); game(q[2])
    local log, reads = inspect(); local _, reserved = log:gsub("EVENT_CAPTURE_RESERVED", "")
    assert(reads == 4 and #q == 2 and reserved == 1 and log:find("EVENT_CAPTURE_SOURCE window=2 path=" .. source_c, 1, true))
    assert(log:find("soft_budget_ms=50 kind=launch", 1, true))
end)
test("StartMission arriving first consumes only the launch window", function()
    local p, q, inspect, game = fixture()
    assert(p.signal(source_c) == "QUEUED"); game(q[1])
    assert(p.signal(source_a) == "LIMIT" and p.signal(source_b) == "LIMIT")
    local log, reads = inspect(); assert(#q == 1 and reads == 2 and log:find("kind=launch"))
end)
test("pending preparation promotes to launch without another queued read", function()
    local p, q, inspect, game = fixture()
    p.signal(source_a); p.signal(source_b); assert(p.signal(source_c) == "PROMOTED")
    assert(#q == 1); game(q[1]); assert(p.signal(source_a) == "LIMIT")
    local log, reads = inspect(); assert(reads == 2 and log:find("EVENT_CAPTURE_PROMOTED window=1")
        and log:find("soft_budget_ms=50 kind=launch", 1, true))
end)
test("StartMission during running preparation gets its own deferred window", function()
    local p, q, inspect, game, _, stages = fixture()
    local run, signaled = stages[1].run, false
    stages[1].run = function(api)
        local result = run(api)
        if not signaled then signaled = true; assert(p.signal(source_c) == "QUEUED") end
        return result
    end
    p.signal(source_a); game(q[1]); assert(#q == 2)
    collectgarbage("collect"); local _, _, wrappers = inspect(); assert(next(wrappers) == nil)
    game(q[2]); local log, reads = inspect()
    assert(reads == 4 and log:find("EVENT_CAPTURE_SOURCE window=2 path=" .. source_c, 1, true))
end)
test("cancel invalidates a separately reserved launch queued during preparation", function()
    local p, q, inspect, game, _, stages = fixture()
    local run = stages[1].run
    stages[1].run = function(api)
        local result = run(api)
        assert(p.signal(source_c) == "QUEUED"); p.cancel()
        return result
    end
    p.signal(source_a); game(q[1]); assert(#q == 2); game(q[2])
    local log, reads = inspect(); assert(reads == 1 and log:find("status=CANCELLED"))
    assert(not log:find("EVENT_CAPTURE_BEGIN window=2") and p.signal(source_c) == "DISABLED")
end)
print(passed .. " event-capture mock cases passed; event-timed native state reads NOT_RUN")
