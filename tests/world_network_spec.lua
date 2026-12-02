-- Mock-only coverage for world ownership, pointer reads and the capture budget.
local probe = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/world_network.lua")
local passed = 0
local function test(label, run)
    run()
    passed = passed + 1
    print("PASS world_network " .. label)
end

local function fixture(options)
    options = options or {}
    local lines, reads, time = {}, {}, 0
    local function fname(value)
        return {ToString = function() return value end}
    end
    local function make_class(path, declared)
        return {
            IsValid = function() return true end,
            GetFullName = function() return "Class " .. path end,
            ForEachProperty = function(_, visit)
                for _, field in ipairs(declared or {}) do
                    local property = {
                        GetFName = function() return fname(field) end,
                        GetClass = function()
                            local kind = options.wrong_field == field and "BoolProperty" or "ObjectProperty"
                            return {GetFName = function() return fname(kind) end}
                        end
                    }
                    if visit(property) == true then return end
                end
            end
        }
    end
    local classes = {
        ["/Script/Engine.GameEngine"] = make_class("/Script/Engine.GameEngine", {"GameInstance"}),
        ["/Script/Engine.NetDriver"] = make_class("/Script/Engine.NetDriver", {"World", "ServerConnection"}),
        ["/Script/Engine.NetConnection"] = make_class("/Script/Engine.NetConnection")
    }
    local no_name = options.missing_world_field and "Unknown" or "NetDriver"
    local world_type = make_class("/Script/Engine.World", {no_name, "OwningGameInstance"})
    local instance_type = make_class("/Mock/Instance")
    instance_type.GetFullName = function()
        return "BlueprintGeneratedClass /Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C"
    end
    local function object(value, kind)
        return {
            values = {},
            IsValid = function(self) return not self.invalid end,
            IsA = function(_, expected) return kind == expected end,
            GetFullName = function() return value end,
            GetClass = function() return kind end,
            GetPropertyValue = function(self, field)
                reads[#reads + 1] = field
                if options.read_error == field then error("mock property read failed") end
                if options.overrun == field then time = 0.051 end
                return self.values[field]
            end
        }
    end
    local instance = object("/Mock/GameInstance.Current", instance_type)
    local foreign = object("/Mock/GameInstance.Foreign", instance_type)
    local engine = object("/Mock/GameEngine", classes["/Script/Engine.GameEngine"])
    local world = object("World /Mock/CurrentWorld", world_type)
    local foreign_world = object("World /Mock/ForeignWorld", world_type)
    local driver = object("/Mock/Driver", classes["/Script/Engine.NetDriver"])
    local connection_class = classes["/Script/Engine.NetConnection"]
    if options.wrong_connection then connection_class = classes["/Script/Engine.NetDriver"] end
    local connection = object("/Mock/Connection.Private", connection_class)
    local kismet_name = "/Script/Engine.KismetSystemLibrary"
    local method = kismet_name .. ":IsStandalone"
    local default_path = "/Script/Engine.Default__KismetSystemLibrary"
    local kismet = make_class(kismet_name)
    local cdo_class = options.other_default_class and world_type or kismet
    local cdo = object("KismetSystemLibrary " .. default_path, cdo_class)
    local calls = 0
    if not options.no_standalone then
        local fn = object("Function " .. method, make_class("/Script/CoreUObject.Function"))
        function fn:type() return "UFunction" end
        function fn:GetOuter() return options.other_function_owner and world_type or kismet end
        function fn:GetFunctionFlags() return options.flags or 0x14022401 end
        classes[method] = setmetatable(fn, {__call = function(_, calling_object, context)
            assert(calling_object == cdo and context == instance)
            calls = calls + 1
            if options.call_overrun then time = 0.051 end
            if options.bad_result then return 1 end
            return options.standalone == true
        end})
    end
    if not options.no_cdo then classes[default_path] = cdo end
    engine.values.GameInstance = options.foreign_instance and foreign or instance
    world.values.OwningGameInstance = options.foreign_owner and foreign or instance
    if not options.no_driver then world.values.NetDriver = driver end
    driver.values.World = options.foreign_driver and foreign_world or world
    if options.connection then driver.values.ServerConnection = connection end
    function instance:GetOuter() return engine end
    function instance:GetWorld()
        reads[#reads + 1] = "GetWorld"
        if not options.no_world then return world end
    end
    local api = {
        log = function(line) lines[#lines + 1] = line end,
        clock = function() return time end,
        first = function(short)
            assert(short == "BP_MultiplayerGameInstance_C")
            return instance
        end,
        find = function(path) return classes[path] end
    }
    return function()
        if options.query then return probe.capture_with_standalone(api) end
        return probe.capture(api)
    end, function()
        return table.concat(lines, "\n"), table.concat(reads, ","), calls
    end
end

test("reports a qualified driver and connection presence without connection identity", function()
    local run, inspect = fixture({connection = true})
    assert(run() == "OBSERVED")
    local log, reads = inspect()
    assert(reads == "GameInstance,GetWorld,OwningGameInstance,NetDriver,World,ServerConnection")
    assert(log:find("server_connection=present", 1, true) and not log:find("Private", 1, true))
end)

test("null driver has a world sample and no connection read", function()
    local run, inspect = fixture({no_driver = true})
    assert(run() == "OBSERVED")
    local log, reads = inspect()
    assert(log:find("driver=null_or_invalid", 1, true))
    assert(reads == "GameInstance,GetWorld,OwningGameInstance,NetDriver")
end)

for _, entry in ipairs({
    {"foreign_instance", "GameInstance"},
    {"foreign_owner", "GameInstance,GetWorld,OwningGameInstance"},
    {"foreign_driver", "GameInstance,GetWorld,OwningGameInstance,NetDriver,World"}
}) do
    test(entry[1] .. " blocks downstream property reads and sample", function()
        local run, inspect = fixture({[entry[1]] = true})
        assert(run() == "OTHER_OWNER")
        local log, reads = inspect()
        assert(reads == entry[2] and not log:find("WORLD_NETWORK_SAMPLE", 1, true))
    end)
end

test("missing world stays explicit", function()
    local run, inspect = fixture({no_world = true})
    assert(run() == "NO_WORLD")
    local _, reads = inspect()
    assert(reads == "GameInstance,GetWorld")
end)

for _, options in ipairs({{missing_world_field = true}, {wrong_field = "NetDriver"}}) do
    test("unqualified metadata disallows property reads", function()
        local run, inspect = fixture(options)
        assert(not pcall(run))
        local log, reads = inspect()
        assert(reads == "GameInstance,GetWorld" and log:find("status=ERROR", 1, true))
    end)
end

test("connection ancestry and read failures suppress a sample", function()
    for _, options in ipairs({{connection = true, wrong_connection = true}, {read_error = "NetDriver"}}) do
        local run, inspect = fixture(options)
        assert(not pcall(run))
        local log = inspect()
        assert(log:find("status=ERROR", 1, true) and not log:find("WORLD_NETWORK_SAMPLE", 1, true))
    end
end)

test("final property overrun reports partial without a stale sample", function()
    local run, inspect = fixture({overrun = "ServerConnection"})
    assert(run() == "PARTIAL")
    local log = inspect()
    assert(log:find("reason=soft_budget", 1, true) and not log:find("WORLD_NETWORK_SAMPLE", 1, true))
end)

for _, standalone in ipairs({true, false}) do
    test("qualified standalone query accepts " .. tostring(standalone), function()
        local run, inspect = fixture({query = true, standalone = standalone})
        assert(run() == "OBSERVED")
        local log, _, calls = inspect()
        assert(calls == 1 and log:find("WORLD_NETWORK_STANDALONE value=" .. tostring(standalone), 1, true))
    end)
end

test("missing function or default object retains driver evidence as partial", function()
    for _, key in ipairs({"no_standalone", "no_cdo"}) do
        local run, inspect = fixture({query = true, [key] = true})
        assert(run() == "PARTIAL")
        local log, _, calls = inspect()
        assert(calls == 0 and log:find("WORLD_NETWORK_SAMPLE", 1, true))
        assert(not log:find("WORLD_NETWORK_STANDALONE", 1, true))
    end
end)

test("standalone query refuses different flags, owner or calling class", function()
    for _, options in ipairs({{flags = 0x04022401}, {other_function_owner = true}, {other_default_class = true}}) do
        options.query = true
        local run, inspect = fixture(options)
        assert(not pcall(run))
        local log, _, calls = inspect()
        assert(calls == 0 and log:find("status=ERROR", 1, true))
    end
end)

test("foreign world ownership prevents the standalone query", function()
    local run, inspect = fixture({query = true, foreign_owner = true})
    assert(run() == "OTHER_OWNER")
    local _, _, calls = inspect()
    assert(calls == 0)
end)

test("standalone query rejects non-boolean values and drops an overrun result", function()
    local invalid, inspect_invalid = fixture({query = true, bad_result = true})
    assert(not pcall(invalid))
    local invalid_log, _, invalid_calls = inspect_invalid()
    assert(invalid_calls == 1 and not invalid_log:find("WORLD_NETWORK_STANDALONE", 1, true))
    local slow, inspect_slow = fixture({query = true, call_overrun = true})
    assert(slow() == "PARTIAL")
    local slow_log, _, slow_calls = inspect_slow()
    assert(slow_calls == 1 and not slow_log:find("WORLD_NETWORK_STANDALONE", 1, true))
end)

print(passed .. " world-network mock cases passed; native property reads NOT_RUN")
