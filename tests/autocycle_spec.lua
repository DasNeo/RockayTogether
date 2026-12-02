-- Mock-only timer/game-thread boundary and one-trigger cycle contract.
local instances = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/instances.lua")
local passed = 0
local function test(name, callback)
    callback(); passed = passed + 1; print("PASS auto cycle " .. name)
end
local function fixture(options)
    options = options or {}
    local state = {game = {}, delays = {}, lines = {}, reads = 0, on_game_thread = false,
        weak_objects = setmetatable({}, {__mode = "v"})}
    local targets = {}
    for i = 1, options.count or 9 do
        targets[i] = {short = "Manager" .. i, path = "/Mock/Manager" .. i}
    end
    local adapter = {
        log = function(line) state.lines[#state.lines + 1] = line end,
        clock = function() return 0 end,
        schedule = function(callback) state.game[#state.game + 1] = callback end,
        delay = function(ms, callback)
            assert(ms == 1000)
            state.delays[#state.delays + 1] = callback
        end,
        find_class = function(path)
            assert(state.on_game_thread, "class access outside game callback")
            return path
        end,
        class_name = function(path) return "Class " .. path end,
        first = function(short)
            assert(state.on_game_thread, "instance access outside game callback")
            state.reads = state.reads + 1
            local object = setmetatable({short = short}, {__call = function() error("game method invoked") end})
            state.weak_objects[state.reads] = object
            return object
        end,
        describe = function(object)
            assert(state.on_game_thread)
            return object.short .. " /Mock/World." .. object.short, "Class /Mock/Manager"
        end
    }
    for key, value in pairs(options.adapter or {}) do adapter[key] = value end
    state.probe = instances.new(adapter, targets, {cpu_ms = 50, max_targets = options.max_targets or 3,
        auto_cycle = true, delay_ms = 1000, max_windows = options.max_windows or #targets})
    state.run_game = function(index)
        state.on_game_thread = true
        state.game[index]()
        state.on_game_thread = false
    end
    state.log = function() return table.concat(state.lines, "\n") end
    return state
end
test("one key completes one cycle; delay only enqueues; busy stays set", function()
    local s = fixture()
    s.probe.request()
    assert(s.reads == 0 and #s.game == 1)
    s.run_game(1)
    assert(s.reads == 3 and #s.delays == 1)
    s.probe.request(); assert(#s.game == 1 and s.log():find("BUSY"))
    s.delays[1](); assert(s.reads == 3 and #s.game == 2)
    s.run_game(2); s.delays[2](); s.run_game(3)
    assert(s.reads == 9 and #s.delays == 2 and #s.game == 3)
    assert(s.log():find("INSTANCE_CYCLE_END cycle=1 status=COMPLETE windows=3 checked=9"))
    s.probe.request(); assert(#s.game == 4)
end)
test("capture error stops without further timers", function()
    local s = fixture({adapter = {describe = function() error("mock capture failed") end}})
    s.probe.request(); s.run_game(1); s.probe.request()
    assert(#s.delays == 0 and #s.game == 1)
    assert(s.log():find("INSTANCE_CYCLE_END cycle=1 status=ERROR") and s.log():find("reason=capture_error"))
end)
test("delay failure disables cycle", function()
    local s = fixture({adapter = {delay = function() error("mock delay failed") end}})
    s.probe.request(); s.run_game(1); s.probe.request()
    assert(#s.game == 1 and s.log():find("reason=delay_failure"))
end)
test("initial scheduling failure reports cycle error", function()
    local s = fixture({adapter = {schedule = function() error("mock schedule failed") end}})
    s.probe.request()
    assert(s.log():find("windows=0") and s.log():find("reason=scheduling_failure"))
end)
test("rescheduling failure stops after successful first window", function()
    local calls, first = 0, nil
    local s = fixture({adapter = {schedule = function(callback)
        calls = calls + 1
        if calls > 1 then error("mock reschedule failed") end
        first = callback
    end}})
    s.probe.request(); s.on_game_thread = true; first(); s.on_game_thread = false
    s.delays[1]()
    assert(s.reads == 3 and #s.delays == 1 and s.log():find("reason=scheduling_failure"))
end)
test("window cap prevents unbounded continuation", function()
    local s = fixture({max_targets = 1, max_windows = 2})
    s.probe.request(); s.run_game(1); s.delays[1](); s.run_game(2)
    assert(s.reads == 2 and #s.delays == 1 and s.log():find("reason=window_limit"))
end)
test("no-progress budget cutoff stops rather than loops", function()
    local calls = 0
    local s = fixture({adapter = {clock = function()
        calls = calls + 1; return calls < 3 and 0 or 1
    end}})
    s.probe.request(); s.run_game(1)
    assert(s.reads == 0 and #s.delays == 0 and s.log():find("reason=no_progress"))
end)
test("missing/default/absent results are aggregated as partial coverage", function()
    local s = fixture({count = 4, adapter = {
        find_class = function(path) if path ~= "/Mock/Manager1" then return path end end,
        first = function(short) if short ~= "Manager2" then return {short = short} end end,
        describe = function(object)
            return object.short == "Manager3" and "Manager /Mock/Default__Manager" or "Manager /Mock/World.Manager",
                "Class /Mock/Manager"
        end
    }})
    s.probe.request(); s.run_game(1); s.delays[1](); s.run_game(2)
    assert(s.log():find("status=PARTIAL windows=2 checked=4 queried=3 found=2 absent=1 missing_classes=1 default_hints=1 errors=0"))
end)
test("old game callback cannot run inside newer requested cycle", function()
    local s = fixture({count = 1})
    s.probe.request(); s.run_game(1); s.probe.request()
    s.run_game(1); assert(s.reads == 1)
    s.run_game(2); assert(s.reads == 2)
end)
test("old delayed callback cannot enqueue inside newer requested cycle", function()
    local s = fixture({count = 2, max_targets = 1})
    s.probe.request(); s.run_game(1); s.delays[1](); s.run_game(2)
    s.probe.request(); s.delays[1]()
    assert(#s.game == 3 and s.reads == 2)
end)
test("object wrappers are collectable while waiting for next window", function()
    local s = fixture()
    s.probe.request(); s.run_game(1)
    collectgarbage("collect")
    assert(next(s.weak_objects) == nil and #s.delays == 1)
end)
print(string.format("%d automatic-cycle mock tests passed; native timer behavior unverified", passed))
