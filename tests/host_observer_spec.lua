-- Mock-only lifecycle checks. Native registration/marshaling are not simulated.
local module_path = "poc/01_runtime_access/RockayTogetherPOC01/Scripts/"
local module = dofile(module_path .. "host_observer.lua")
local passed = 0
local function test(name, run) run(); passed = passed + 1; print("PASS host_observer " .. name) end
local function fixture(options)
    options = options or {}
    local lines, queue, registers, removes, callback = {}, {}, 0, 0, nil
    local owner_path = "/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C"
    local paths, valid_checks = 0, 0
    local api = {log = function(line) lines[#lines + 1] = line end}
    api.schedule = function(fn)
        queue[#queue + 1] = fn
        if options.schedule_error then error("mock scheduling failure") end
    end
    api.find = function(path)
        paths = paths + 1
        assert(path == owner_path .. ":HostFromLobby")
        if options.find_error then error("mock find failure") end
        if options.missing then return nil end
        return {
            IsValid = function()
                valid_checks = valid_checks + 1
                return not options.invalid and not (options.expired and valid_checks > 1)
            end,
            GetFullName = function() return (options.wrong_name and "Class " or "Function ") .. path end,
            type = function() return options.wrong_wrapper and "UObject" or "UFunction" end,
            GetOuter = function()
                if options.null_owner then return nil end
                return {
                    IsValid = function() return not options.invalid_owner end,
                    GetFullName = function()
                        return "BlueprintGeneratedClass " .. (options.wrong_owner and "/Mock/Other" or owner_path)
                    end
                }
            end,
            GetFunctionFlags = function()
                if options.flags_error then error("mock flags failure") end
                return options.wrong_flags and 0x04022401 or 0x0C000000
            end
        }
    end
    api.register = function(path, fn, post)
        assert(path == owner_path .. ":HostFromLobby" and post == nil)
        registers = registers + 1
        callback = fn
        if options.register_error then error("mock registration uncertainty") end
        if options.bad_handles then return 1, 2 end
        return 19, 19
    end
    api.unregister = function(path, a, b)
        assert(path == owner_path .. ":HostFromLobby" and a == 19 and b == 19)
        removes = removes + 1
        if options.detach_error then error("mock detach failure") end
    end
    local probe = module.new(api)
    return probe, queue, function()
        return table.concat(lines, "\n"), registers, removes, paths, callback
    end, api
end

test("no startup registration; deferred arm; busy and duplicate queue guards", function()
    local p, q, inspect = fixture()
    local _, registers, removes, paths = inspect(); assert(registers == 0 and removes == 0 and paths == 0)
    p.request(); p.request(); assert(#q == 1)
    q[1](); q[1]()
    local log, count = inspect(); assert(count == 1 and log:find("HOST_OBSERVER_ARMED") and log:find("HOST_OBSERVER_BUSY"))
end)
test("callback ignores poison arguments, returns nil and retains no wrappers", function()
    local p, q, inspect = fixture(); p.request(); q[1]()
    local _, _, _, _, callback = inspect()
    local weak = setmetatable({}, {__mode = "v"})
    do
        local argument = setmetatable({}, {__index = function() error("argument read forbidden") end,
            __tostring = function() error("argument conversion forbidden") end})
        weak[1] = argument
        assert(callback(argument, argument, argument, argument) == nil)
    end
    collectgarbage("collect"); assert(weak[1] == nil)
    local log = inspect(); assert(log:find("HOST_OBSERVER_CALL ordinal=1") and log:find("arguments_read=0"))
end)
test("eight logs then one limit marker; callback never unregisters", function()
    local p, q, inspect = fixture(); p.request(); q[1]()
    local _, _, _, _, callback = inspect()
    for _ = 1, 100 do assert(callback() == nil) end
    local log, _, removes = inspect()
    local _, calls = log:gsub("HOST_OBSERVER_CALL", "")
    local _, limits = log:gsub("HOST_OBSERVER_LIMIT", "")
    assert(calls == 8 and limits == 1 and removes == 0)
end)
test("manual detach uses both returned script IDs and prevents rearm", function()
    local p, q, inspect = fixture(); p.request(); q[1](); p.request(); q[2](); p.request(); q[3]()
    local log, registers, removes = inspect()
    assert(registers == 1 and removes == 1 and log:find("confirmed=false") and log:find("HOST_OBSERVER_USED"))
end)
test("unexpected late callback is visible once and reads no arguments", function()
    local p, q, inspect = fixture(); p.request(); q[1]()
    local _, _, _, _, callback = inspect(); p.request(); q[2](); callback(); callback()
    local log = inspect(); local _, late = log:gsub("callback_after_detach_request", ""); assert(late == 1)
end)
for _, option in ipairs({"missing", "invalid", "expired", "wrong_name", "wrong_wrapper", "null_owner",
    "invalid_owner", "wrong_owner", "wrong_flags", "flags_error", "find_error"}) do
    test(option .. " blocks registration", function()
        local p, q, inspect = fixture({[option] = true}); p.request(); q[1](); p.request(); q[2]()
        local log, registers = inspect(); assert(registers == 0 and log:find("HOST_OBSERVER_ERROR"))
    end)
end
for _, option in ipairs({"register_error", "bad_handles"}) do
    test(option .. " requires restart, never guesses cleanup or retries registration", function()
        local p, q, inspect = fixture({[option] = true}); p.request(); q[1](); p.request(); q[2]()
        local log, registers, removes = inspect()
        assert(registers == 1 and removes == 0 and log:find("restart_required=true"))
    end)
end
test("detach failure disables rearm and reports uncertainty", function()
    local p, q, inspect = fixture({detach_error = true}); p.request(); q[1](); p.request(); q[2](); p.request(); q[3]()
    local log, registers, removes = inspect(); assert(registers == 1 and removes == 1 and log:find("reason=detach_failure"))
end)
test("schedule failure makes queued callback inert", function()
    local p, q, inspect = fixture({schedule_error = true}); p.request(); q[1]()
    local log, registers = inspect(); assert(registers == 0 and log:find("reason=schedule_failure"))
end)
test("reentrant detach request cannot remove an executing callback", function()
    local p, q, inspect, api = fixture(); p.request(); q[1]()
    local original = api.log
    api.log = function(line)
        original(line)
        if line:find("HOST_OBSERVER_CALL") then p.request(); q[#q]() end
    end
    local _, _, _, _, callback = inspect(); callback()
    local log, _, removes = inspect(); assert(removes == 0 and log:find("reason=callback_active"))
    p.request(); q[#q](); local _, _, after = inspect(); assert(after == 1)
end)
test("entrypoint F9 batches quickplay metadata and configuration without observers", function()
    for _, mode in ipairs({"ready", "conflict", "missing"}) do
        local lines, bindings, queue, timers, captures = {}, {}, {}, {}, {}
        local function forbidden() error("unexpected hook or object access") end
        local metadata = dofile(module_path .. "batch.lua")
        local env = setmetatable({
            print = function(line) lines[#lines + 1] = line end,
            StaticFindObject = forbidden, FindFirstOf = forbidden,
            ExecuteInGameThread = function(callback) queue[#queue + 1] = callback end,
            ExecuteWithDelay = function(ms, callback) assert(ms == 1000); timers[#timers + 1] = callback end,
            RegisterHook = forbidden, UnregisterHook = forbidden,
            RegisterKeyBind = function(key, _, fn) bindings[key] = fn end,
            IsKeyBindRegistered = function(key) return mode == "conflict" and key == 120 end,
            Key = {F8 = 119, F9 = 120}, ModifierKey = {CONTROL = 1, ALT = 2},
            require = function(name)
                if name == "batch" then return metadata end
                if name == "campaign_state" then return dofile(module_path .. "campaign_state.lua") end
                if name == "launch_contract" then return {capture_quickplay = function(api)
                    assert(api.find == forbidden and api.register_hook_type == nil)
                    captures[#captures + 1] = "metadata"
                end} end
                if name == "quickplay" then return {capture_configuration = function(api)
                    assert(api.first == forbidden)
                    captures[#captures + 1] = "configuration"
                end} end
                assert(name == "owned_job" or name == "identity", "unexpected module " .. name)
                return {}
            end
        }, {__index = _G})
        env._G = env
        if mode == "missing" then env.Key.F9 = nil end
        assert(loadfile(module_path .. "main.lua", "t", env))()
        assert(bindings[119] and #captures == 0 and #queue == 0)
        if mode == "ready" then
            assert(bindings[120] and table.concat(lines, "\n"):find("QUICKPLAY_READY"))
            bindings[120]()
            bindings[120]()
            assert(#captures == 0 and #queue == 1)
            queue[1]()
            assert(table.concat(captures, ",") == "metadata" and #timers == 1)
            timers[1]()
            assert(#captures == 1 and #queue == 2)
            queue[2]()
            assert(table.concat(captures, ",") == "metadata,configuration")
            assert(table.concat(lines, "\n"):find("QUICKPLAY_REQUEST BATCH_END batch=1 status=COMPLETE"))
        else
            assert(not bindings[120] and table.concat(lines, "\n"):find("QUICKPLAY_DISABLED"))
        end
    end
end)
print(passed .. " host-observer mock cases passed; installed script hook NOT_RUN")
