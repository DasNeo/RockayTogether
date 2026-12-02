-- Mock-only all-target preflight, rollback and count-only lifecycle contracts.
local module = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/script_observer.lua")
local passed = 0
local function test(name, run) run(); passed = passed + 1; print("PASS script_observer " .. name) end
local function fixture(options)
    options = options or {}
    local lines, queue, callbacks, registered, removed = {}, {}, {}, {}, {}
    local time, finds = 0, 0
    local wrappers = setmetatable({}, {__mode = "v"})
    local api = {clock = function() return time end, log = function(s) lines[#lines + 1] = s end}
    api.schedule = function(fn)
        queue[#queue + 1] = fn
        if options.schedule_error then error("mock dispatch failure") end
    end
    api.find = function(path)
        finds = finds + 1
        local ordinal = finds
        if options.lookup_budget and ordinal == 3 then time = 0.05 end
        if options.missing and ordinal == 3 then return nil end
        local owner_path = path:match("^(.*):")
        local validity_checks = 0
        local owner = {
            IsValid = function() return not options.invalid_owner end,
            GetFullName = function()
                return "BlueprintGeneratedClass " .. (options.wrong_owner and "/Mock/Other" or owner_path)
            end
        }
        local object = {
            IsValid = function()
                validity_checks = validity_checks + 1
                return not options.invalid and not (options.expired and validity_checks > 1)
            end,
            GetFullName = function() return (options.wrong_name and "Class " or "Function ") .. path end,
            type = function() return options.wrong_wrapper and "UObject" or "UFunction" end,
            GetOuter = function() if not options.null_owner then return owner end end,
            GetFunctionFlags = function()
                if options.flags_error then error("mock flags failure") end
                if ordinal == 3 and options.flags ~= nil then return options.flags end
                if ordinal == 1 and options.changed_host then return 0x08000000 end
                return 0x0C000000
            end
        }
        wrappers[#wrappers + 1] = object
        return object
    end
    api.register = function(path, callback)
        local index = #registered + 1
        registered[index] = path
        callbacks[index] = callback
        if options.register_error and index == 3 then error("mock registration exception") end
        if options.register_budget and index == 3 then time = 0.05 end
        if options.unusable_ids and index == 3 then return nil, nil end
        if options.non_script_ids and index == 3 then return 30, 31 end
        return index, index
    end
    api.unregister = function(path, a, b)
        assert(type(path) == "string" and type(a) == "number" and type(b) == "number")
        removed[#removed + 1] = {path = path, a = a, b = b}
        if options.cleanup_error and a == 2 then error("mock cleanup failure") end
    end
    local p = module.new(api)
    return p, queue, function()
        return table.concat(lines, "\n"), finds, registered, removed, callbacks, wrappers
    end, api
end

test("five exact candidates preflight before opt-in registration", function()
    local p, q, inspect = fixture(); local _, finds, registered = inspect(); assert(finds == 0 and #registered == 0)
    p.request(); p.request(); assert(#q == 1); q[1](); q[1]()
    local log, count, paths = inspect(); assert(count == 5 and #paths == 5 and log:find("SCRIPT_OBSERVER_ARMED targets=5"))
    assert(paths[1] == "/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C:HostFromLobby")
    assert(paths[2] == "/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C:ServerTravelToMap")
    local manager = "/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_Quick_JobManagerComponent_C:"
    assert(paths[3] == manager .. "StartMission" and paths[4] == manager .. "LogStartFPSMission"
        and paths[5] == manager .. "LogStartQuickplayMission")
end)
test("all metadata lookups finish before the first registration", function()
    local p, q, inspect, api = fixture(); local register = api.register
    api.register = function(...)
        local _, finds = inspect(); assert(finds == 5)
        return register(...)
    end
    p.request(); q[1](); local log = inspect(); assert(log:find("SCRIPT_OBSERVER_ARMED"))
end)
for _, option in ipairs({"missing", "invalid", "expired", "wrong_name", "wrong_wrapper", "null_owner", "invalid_owner",
    "wrong_owner", "changed_host", "flags_error", "lookup_budget"}) do
    test(option .. " blocks every registration", function()
        local p, q, inspect = fixture({[option] = true}); p.request(); q[1]()
        local log, finds, registered, removed = inspect()
        assert(#registered == 0 and #removed == 0 and log:find("reason=arm_failure"))
        if option == "missing" then assert(finds == 5 and log:find("SCRIPT_OBSERVER_METADATA")) end
        p.request(); q[2](); local later = inspect(); assert(later:find("SCRIPT_OBSERVER_USED"))
    end)
end
for _, flags in ipairs({0x0C000400, 0x0C100000, 0x0C010000, -1, 0x100000000, 0.5, "flags"}) do
    test("unsafe/invalid flags " .. tostring(flags) .. " block registration", function()
        local p, q, inspect = fixture({flags = flags}); p.request(); q[1]()
        local log, _, registered = inspect(); assert(#registered == 0 and log:find("reason=arm_failure"))
    end)
end
for _, case in ipairs({{"register_error", 2, "true"}, {"unusable_ids", 2, "true"},
    {"non_script_ids", 3, "false"}, {"register_budget", 3, "false"}}) do
    test(case[1] .. " rolls back known handles in reverse and stops", function()
        local p, q, inspect = fixture({[case[1]] = true}); p.request(); q[1]()
        local log, _, registered, removed = inspect()
        assert(#registered == 3 and #removed == case[2] and removed[#removed].a == 1)
        assert(log:find("unknown_partial_registration=" .. case[3]) and not log:find("SCRIPT_OBSERVER_ARMED"))
        if case[1] == "non_script_ids" then assert(removed[1].a == 30 and removed[1].b == 31) end
        p.request(); q[2](); local _, _, unchanged = inspect(); assert(#unchanged == 3)
    end)
end
test("rollback cleanup failure is reported while other known pairs are attempted", function()
    local p, q, inspect = fixture({register_error = true, cleanup_error = true}); p.request(); q[1]()
    local log, _, _, removed = inspect(); assert(#removed == 2 and log:find("SCRIPT_OBSERVER_CLEANUP_ERROR")
        and log:find("cleanup_errors=1"))
end)
test("callbacks ignore poison wrappers, return nil and retain no objects", function()
    local p, q, inspect = fixture(); p.request(); q[1]()
    local _, _, _, _, callbacks, wrappers = inspect()
    do
        local poison = setmetatable({}, {__index = function() error("argument read forbidden") end,
            __tostring = function() error("argument conversion forbidden") end})
        wrappers[99] = poison
        for _, callback in ipairs(callbacks) do assert(callback(poison, poison, poison, poison) == nil) end
    end
    collectgarbage("collect"); assert(next(wrappers) == nil)
    local log = inspect(); assert(log:find("arguments_read=0"))
end)
test("global cap is eight call rows plus one limit; all target summaries survive", function()
    local p, q, inspect = fixture(); p.request(); q[1]()
    local _, _, _, _, callbacks = inspect()
    for _ = 1, 20 do for _, callback in ipairs(callbacks) do callback() end end
    p.request(); q[2]()
    local log, _, _, removed = inspect()
    local _, calls = log:gsub("SCRIPT_OBSERVER_CALL ", "")
    local _, limits = log:gsub("SCRIPT_OBSERVER_LIMIT ", "")
    local _, summaries = log:gsub("SCRIPT_OBSERVER_TARGET_SUMMARY ", "")
    assert(calls == 8 and limits == 1 and summaries == 5 and #removed == 5 and log:find("calls_capped=9 cap=9"))
end)
test("manual detach uses all exact pairs in reverse, no rearm or automatic removal", function()
    local p, q, inspect = fixture(); p.request(); q[1]()
    local _, _, _, removed, callbacks = inspect(); callbacks[1](); assert(#removed == 0)
    p.request(); q[2](); p.request(); q[3]()
    local log, _, registered, all_removed = inspect()
    assert(#registered == 5 and #all_removed == 5 and all_removed[1].a == 5 and all_removed[5].a == 1)
    assert(log:find("confirmed=false") and log:find("SCRIPT_OBSERVER_USED"))
end)
test("detach errors still attempt every pair and report restart required", function()
    local p, q, inspect = fixture({cleanup_error = true}); p.request(); q[1](); p.request(); q[2]()
    local log, _, _, removed = inspect(); assert(#removed == 5 and log:find("errors=1 confirmed=false restart_required=true"))
end)
test("unexpected late callbacks report once per target without argument reads", function()
    local p, q, inspect = fixture(); p.request(); q[1](); p.request(); q[2]()
    local _, _, _, _, callbacks = inspect()
    for _ = 1, 3 do for _, callback in ipairs(callbacks) do callback() end end
    local log = inspect(); local _, late = log:gsub("reason=late_callback", ""); assert(late == 5)
end)
test("callback-active guard rejects reentrant detach and permits a later request", function()
    local p, q, inspect, api = fixture(); p.request(); q[1]()
    local log = api.log
    api.log = function(line)
        log(line)
        if line:find("SCRIPT_OBSERVER_CALL ") then p.request(); q[#q]() end
    end
    local _, _, _, _, callbacks = inspect(); callbacks[1]()
    local text, _, _, removed = inspect(); assert(#removed == 0 and text:find("reason=callback_active"))
    p.request(); q[#q](); local _, _, _, later = inspect(); assert(#later == 5)
end)
test("scheduling failure leaves any queued callback inert", function()
    local p, q, inspect = fixture({schedule_error = true}); p.request(); q[1]()
    local log, _, registered = inspect(); assert(#registered == 0 and log:find("reason=schedule_failure"))
end)
test("event handoff receives only source strings and continues beyond call output cap", function()
    local p, q, inspect, api = fixture()
    local signals, closed = 0, 0
    api.on_event = function(...)
        assert(select("#", ...) == 1 and type((...)) == "string")
        signals = signals + 1
    end
    api.on_close = function() closed = closed + 1 end
    local unregister = api.unregister
    api.unregister = function(...) assert(closed == 1); return unregister(...) end
    p.request(); q[1](); local _, _, _, _, callbacks = inspect()
    for _ = 1, 12 do callbacks[3]({get = function() error("borrowed argument read") end}) end
    assert(signals == 12 and closed == 0)
    p.request(); q[2](); assert(closed == 1)
end)
test("partial arm failure invalidates capture before rolling back known pairs", function()
    local p, q, inspect, api = fixture({register_error = true})
    local closed = false
    api.on_close = function() closed = true end
    local unregister = api.unregister
    api.unregister = function(...) assert(closed); return unregister(...) end
    p.request(); q[1](); local _, _, _, removed = inspect(); assert(closed and #removed == 2)
end)
test("capture cancellation failure is visible and does not suppress hook cleanup", function()
    local p, q, inspect, api = fixture()
    api.on_close = function() error("mock cancellation failure") end
    p.request(); q[1](); p.request(); q[2]()
    local log, _, _, removed = inspect(); assert(#removed == 5 and log:find("reason=capture_cancel_failure")
        and log:find("errors=1 confirmed=false restart_required=true"))
end)
test("failed event handoff disables observation and invalidates pending capture", function()
    local p, q, inspect, api = fixture()
    local closed = 0
    api.on_event = function() error("mock event handoff failure") end
    api.on_close = function() closed = closed + 1 end
    p.request(); q[1](); local _, _, _, _, callbacks = inspect(); callbacks[3]()
    local log = inspect(); assert(closed == 1 and log:find("reason=callback_failure"))
end)
test("dispatch failure closes capture without attempting off-thread hook removal", function()
    local p, q, inspect, api = fixture({schedule_error = true})
    local closed = false; api.on_close = function() closed = true end
    p.request(); q[1](); local _, _, _, removed = inspect(); assert(closed and #removed == 0)
end)
print(passed .. " script-observer mock cases passed; installed callback delivery NOT_RUN")
