-- Sanitized mock-only contracts. No game data or native memory behavior modeled.
local module = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/quickplay.lua")
local batch = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/batch.lua")
local passed = 0
local function test(label, fn) fn(); passed = passed + 1; print("PASS quickplay " .. label) end
local function fixture(options)
    options = options or {}
    local lines, reads, id_reads, time, finds = {}, {}, 0, 0, 0
    local actor_path = "/Script/Engine.Actor"
    local world_path = "/Script/Engine.World"
    local owner_path = "/Game/00_Main/Core/GameModes/BP_GameState_QuickplayMenu.BP_GameState_QuickplayMenu_C"
    local next_address = 0
    local function fname(s) return {ToString = function() return s end} end
    local function object(path)
        next_address = next_address + 1
        local address = next_address
        return {
            IsValid = function() return true end, GetFullName = function() return path end,
            GetAddress = function() return address end
        }
    end
    local function properties(entries, callback)
        for _, entry in ipairs(entries) do
            local property = {
                GetFName = function() return fname(entry[1]) end,
                GetClass = function() return {GetFName = function()
                    return fname(options.wrong_field and "IntProperty" or entry[2])
                end} end
            }
            local stop = callback(property)
            assert(stop ~= false)
            if stop then break end
        end
    end
    local function id(path, expected, wrong)
        local result = object(path)
        result.IsClass = function() return not options.not_class end
        result.IsChildOf = function(_, base)
            assert(base:GetFullName() == "Class " .. expected)
            return not options[wrong]
        end
        return result
    end
    local fps = id("BlueprintGeneratedClass /Mock/FPS.FPS_C", "/Script/Common_Data.IGS_BaseMissionObject", "wrong_fps_base")
    local mission_id = id("BlueprintGeneratedClass /Mock/ID.ID_C", "/Script/PaybackDefinitions.META_MissionID", "wrong_id_base")
    local owner = object(options.default_owner and "Mock Default__Owner" or "Mock /Mock/Owner")
    owner.IsA = function() return not options.other_owner end
    local world, database, instance = object("Mock /Mock/World"), object("Mock /Mock/Database"), object("Mock /Mock/GI")
    local world_class = object("Class " .. world_path)
    world_class.ForEachProperty = function(_, callback)
        properties({{"GameState", "ObjectProperty"}, {"OwningGameInstance", "ObjectProperty"}}, callback)
    end
    world.GetClass = function() return world_class end
    owner.GetWorld = function() return world end
    instance.GetWorld = function() return options.other_world and object("Mock /Mock/OldWorld") or world end
    instance.GetClass = function()
        return object("BlueprintGeneratedClass /Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C")
    end
    database.GetClass = function()
        return object(options.wrong_database and "Class /Mock/SharedDatabase" or "Class /Script/Common_Data.QuickMissionsDatabase")
    end
    database.GetOuter = function() return instance end
    local info = setmetatable({
        type = function() return options.wrong_wrapper and "UObject" or "UScriptStruct" end,
        IsValid = function() return not options.invalid_struct end,
        IsMappedToObject = function() return not options.unmapped end,
        IsMappedToProperty = function() return not options.no_property end,
        GetProperty = function()
            return {GetFName = function() return fname(options.wrong_mapping and "Other" or "QPLobbyMissionInfo") end}
        end
    }, {__index = function(_, key)
        if options.configuration and key ~= "MissionID" then
            local values = options.values or {Difficulty = 1, UserDifficulty = 2, LobbyVisibility = 2}
            if options.configuration_overrun and key == "LobbyVisibility" then time = 1 end
            return values[key]
        end
        assert(key == "MissionID"); id_reads = id_reads + 1
        if options.id_error then error("mock nested read failure") end
        if not options.null_ids then return mission_id end
    end})
    local manager = object(options.default_manager and "Mock Default__Manager" or "Mock /Mock/Manager")
    manager.IsA = function() return not options.wrong_manager end
    manager.GetOuter = function() if not options.invalid_owner then return owner end end
    manager.IsValid = function() return not (options.dead_after_first and #reads > 0) end
    owner.GetPropertyValue = function(_, field)
        if field == "JobManager" then return options.stale_manager and object(manager:GetFullName()) or manager end
        assert(field == "Role")
        return options.role or 3
    end
    world.GetPropertyValue = function(_, field)
        if field == "GameState" then
            if not options.stale_world then return owner end
            return nil
        end
        assert(field == "OwningGameInstance")
        return instance
    end
    local flags = {StartingMission = false, ForceSinglePlayer = false, DEBUG_CustomMission = false}
    manager.GetPropertyValue = function(_, field)
        reads[#reads + 1] = field
        if options.read_error then error("mock value read failure") end
        if options.budget_after_first then time = 1 end
        if field == "FPSMission ID" then
            if not options.null_ids then return fps end
        elseif field == "QPLobbyMissionInfo" then
            return info
        elseif flags[field] ~= nil then
            if options.overrun_on_flag then time = 1 end
            if options.flags and options.flags[field] ~= nil then return options.flags[field] end
            return flags[field]
        else
            assert(field == "CurrentMission" or field == "LastPlayedMission")
            if not options.null_objects then
                local result = object("Mock /Mock/" .. field)
                result.IsA = function(_, base)
                    local candidate = base:GetFullName():match("^Class /Script/Common_Data%.(.+)$")
                    assert(candidate == "META_BaseFPSMission" or (field == "CurrentMission" and candidate == "META_BaseMission"))
                    return not options.wrong_mission
                end
                result.GetOuter = function() return database end
                return result
            end
        end
    end
    local api = {
        log = function(s) lines[#lines + 1] = s end,
        clock = function() return time end,
        first = function(short)
            assert(short == "BP_Quick_JobManagerComponent_C")
            if not options.no_manager then return manager end
        end,
        find = function(path)
            finds = finds + 1
            if options.budget_lookup then time = 1 end
            if options.missing_class or (options.missing_required and finds == 2) then return nil end
            local kind = path:sub(1, 5) == "/Game" and "BlueprintGeneratedClass" or "Class"
            local class = object(options.lookup_mismatch and "Class /Mock/Wrong" or kind .. " " .. path)
            class.ForEachProperty = function(_, callback)
                local entries = {{"CurrentMission", "ObjectProperty"}, {"LastPlayedMission", "ObjectProperty"},
                    {"FPSMission ID", "ClassProperty"}, {"QPLobbyMissionInfo", "StructProperty"}}
                if path == owner_path then
                    entries = {{"JobManager", "ObjectProperty"}}
                elseif path == actor_path then
                    entries = {{"Role", options.wrong_role_type and "IntProperty" or "ByteProperty"}}
                end
                if options.configuration and path ~= owner_path and path ~= actor_path then
                    entries[#entries + 1] = {"StartingMission", "BoolProperty"}
                    entries[#entries + 1] = {"ForceSinglePlayer", "BoolProperty"}
                    entries[#entries + 1] = {"DEBUG_CustomMission", "BoolProperty"}
                end
                if options.field_limit then
                    entries = {}; for i = 1, 33 do entries[i] = {"Other" .. i, "IntProperty"} end
                end
                if options.duplicate then entries[#entries + 1] = entries[1] end
                if options.normalized_name then
                    entries[3] = {"FPSMissionID", "ClassProperty"}
                end
                properties(entries, callback)
            end
            return class
        end
    }
    return function()
        if options.configuration then return module.capture_configuration(api) end
        return module.capture(api)
    end,
        function() return reads, id_reads, table.concat(lines, "\n") end, api
end
test("exact reflected fields precede five bounded reads", function()
    local run, counts = fixture(); assert(run() == "OBSERVED")
    local reads, ids, log = counts()
    assert(#reads == 4 and reads[3] == "FPSMission ID" and ids == 1)
    assert(log:find("NATIVE_FIELD") < log:find("NATIVE_MANAGER"))
    assert(log:find("QPLobbyMissionInfo.MissionID") and log:find("NATIVE_END status=OBSERVED"))
end)
for _, case in ipairs({{"no_manager", "NO_MANAGER"}, {"other_owner", "OTHER_OWNER"},
    {"missing_class", "MISSING_CLASS"}, {"missing_required", "MISSING_CLASS"},
    {"field_limit", "PARTIAL"}, {"budget_lookup", "PARTIAL"}}) do
    test(case[1] .. " skips all values", function()
        local run, counts = fixture({[case[1]] = true}); assert(run() == case[2])
        local reads, ids = counts(); assert(#reads == 0 and ids == 0)
    end)
end
for _, option in ipairs({"normalized_name", "wrong_field", "duplicate", "lookup_mismatch",
    "wrong_manager", "invalid_owner", "default_manager", "default_owner"}) do
    test(option .. " rejects before values", function()
        local run, counts = fixture({[option] = true}); assert(not pcall(run))
        local reads, ids, log = counts(); assert(#reads == 0 and ids == 0 and log:find("NATIVE_END status=ERROR"))
    end)
end
for _, option in ipairs({"wrong_mission", "wrong_fps_base", "wrong_id_base", "not_class",
    "wrong_wrapper", "invalid_struct", "unmapped", "no_property", "wrong_mapping",
    "read_error", "id_error", "dead_after_first"}) do
    test(option .. " fails explicitly", function()
        local run, counts = fixture({[option] = true}); assert(not pcall(run))
        local _, ids, log = counts(); assert(log:find("NATIVE_END status=ERROR"))
        if option == "wrong_wrapper" or option == "invalid_struct" or option == "unmapped"
            or option == "no_property" or option == "wrong_mapping" then assert(ids == 0) end
    end)
end
test("null fields are observations, not fabricated IDs", function()
    local run, counts = fixture({null_ids = true, null_objects = true}); assert(run() == "OBSERVED")
    local _, _, log = counts(); assert(log:find("NATIVE_NULL") and not log:find("NATIVE_ID"))
end)
test("lobby enum sample follows a qualified definition", function()
    local run, counts = fixture({configuration = true})
    assert(run() == "OBSERVED")
    local _, _, log = counts()
    local config = log:find("NATIVE_LOBBY_CONFIGURATION scenario_difficulty=1 user_difficulty=2 visibility=2", 1, true)
    assert(config and log:find("QPLobbyMissionInfo.MissionID", 1, true) < config)
end)
test("private launch context requires live backlinks and reports actual role and flags", function()
    local run, counts = fixture({configuration = true, role = 2, flags = {StartingMission = true}})
    assert(run() == "OBSERVED")
    local reads, _, log = counts()
    assert(reads[5] == "StartingMission" and #reads == 7)
    assert(log:find("gamestate_role=2 starting=true force_single_player=false custom_mission=false", 1, true))
end)
for _, option in ipairs({"stale_manager", "stale_world", "other_world", "wrong_database"}) do
    test(option .. " prevents reading launch flags", function()
        local run, counts = fixture({configuration = true, [option] = true})
        assert(run() == "OTHER_OWNER")
        local reads, _, log = counts()
        assert(#reads == 4 and not log:find("NATIVE_LAUNCH_CONTEXT", 1, true))
    end)
end
test("public lobby records only configuration", function()
    local run, counts = fixture({configuration = true, values = {Difficulty = 1, UserDifficulty = 2, LobbyVisibility = 1}})
    assert(run() == "OBSERVED")
    local reads, _, log = counts()
    assert(#reads == 4 and not log:find("NATIVE_LAUNCH_CONTEXT", 1, true))
end)
test("unrecognized role schema and invalid flags fail closed", function()
    for _, options in ipairs({{wrong_role_type = true}, {role = 4}, {flags = {StartingMission = 1}}}) do
        options.configuration = true
        local run, counts = fixture(options)
        assert(not pcall(run))
        local _, _, log = counts()
        assert(log:find("NATIVE_END status=ERROR", 1, true) and not log:find("NATIVE_LAUNCH_CONTEXT", 1, true))
    end
end)
test("overrun during launch flags suppresses context and later reads", function()
    local run, counts = fixture({configuration = true, overrun_on_flag = true})
    assert(run() == "PARTIAL")
    local reads, _, log = counts()
    assert(#reads == 5 and not log:find("NATIVE_LAUNCH_CONTEXT", 1, true))
end)
test("no lobby definition suppresses configuration", function()
    local run, counts = fixture({configuration = true, null_ids = true})
    assert(run() == "OBSERVED")
    local _, _, log = counts()
    assert(not log:find("NATIVE_LOBBY_CONFIGURATION", 1, true))
end)
test("out-of-range lobby enum rejects the sample", function()
    local run, counts = fixture({configuration = true, values = {Difficulty = 1, UserDifficulty = 2, LobbyVisibility = 3}})
    assert(not pcall(run))
    local _, _, log = counts()
    assert(log:find("native lobby enum invalid: LobbyVisibility", 1, true))
    assert(not log:find("NATIVE_LOBBY_CONFIGURATION", 1, true))
end)
test("the final configuration read can exhaust the soft budget", function()
    local run, counts = fixture({configuration = true, configuration_overrun = true})
    assert(run() == "PARTIAL")
    local _, _, log = counts()
    assert(log:find("soft_budget_after_lobby_configuration", 1, true))
    assert(not log:find("NATIVE_LOBBY_CONFIGURATION", 1, true))
end)
test("budget stops later native reads", function()
    local run, counts = fixture({budget_after_first = true}); assert(run() == "PARTIAL")
    local reads, ids = counts(); assert(#reads == 1 and ids == 0)
end)
test("native error stops batch and disables later requests", function()
    local run, counts, api = fixture({wrong_field = true})
    api.schedule = function(fn) fn() end
    local after = false
    local probe = batch.new(api, {{name = "native", run = run}, {name = "after", run = function() after = true end}})
    probe.request(); probe.request()
    local _, _, log = counts()
    assert(not after and log:find("BATCH_END batch=1 status=ERROR") and log:find("DISABLED batch"))
end)
test("entrypoint dispatches both full and focused stages with one shared pending batch", function()
    local queue, timers, stages, lines, bindings = {}, {}, {}, {}, {}
    local context = "outside"
    local function stage(label) assert(context == "game"); stages[#stages + 1] = label end
    local env = setmetatable({
        print = function(s) lines[#lines + 1] = s end,
        StaticFindObject = function() error("unexpected mock object access") end,
        FindFirstOf = function() error("unexpected mock object access") end,
        ExecuteInGameThread = function(fn) queue[#queue + 1] = fn end,
        ExecuteWithDelay = function(ms, fn) assert(ms == 1000); timers[#timers + 1] = fn end,
        RegisterKeyBind = function(key, _, fn) bindings[key] = fn end,
        IsKeyBindRegistered = function() return false end,
        Key = {F7 = 118, F8 = 119}, ModifierKey = {CONTROL = 1, ALT = 2},
        require = function(key)
            if key == "batch" then return batch end
            if key == "identity" then return {capture = function() end} end
            if key == "quickplay" then return {capture = function() stage("native_descriptor") end} end
            if key == "campaign_state" then return {
                capture = function() stage("campaign_state") end,
                capture_crew = function() stage("crew_counts") end,
                capture_preparation = function() stage("preparation_slots") end,
                capture_career = function() stage("career_cache") end
            } end
            if key == "owned_job" then return {new = function(_, options)
                if options then assert(options.include_selection and type(options.inspect_job) == "function") end
                return {request = function() stage(options and "mission_identity" or "owned_state") end}
            end} end
            return {new = function()
                return {request = function() stage(key) end}
            end}
        end
    }, {__index = _G})
    env._G = env
    assert(loadfile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/main.lua", "t", env))()
    bindings[119](); assert(#queue == 1 and #stages == 0)
    bindings[118](); assert(#queue == 1)
    for i = 1, 6 do
        context = "game"; queue[i](); context = "outside"
        if i < 6 then context = "delay"; timers[i](); context = "outside" end
    end
    assert(table.concat(stages, ",") == "campaign_state,owned_state,crew_counts,career_cache,mission_identity,preparation_slots")
    assert(#timers == 5)
    bindings[118](); assert(#queue == 7)
    context = "game"; queue[7](); context = "outside"
    assert(stages[7] == "preparation_slots" and #timers == 6)
    bindings[119](); assert(#queue == 7)
    context = "delay"; timers[6](); context = "game"; queue[8](); context = "outside"
    local log = table.concat(lines, "\n")
    assert(#stages == 8 and stages[8] == "owned_state" and #timers == 6)
    assert(log:find("BOOT version=0%.0%.3%-poc03%.5") and log:find("BATCH_END batch=1 status=COMPLETE"))
    assert(log:find("BATCH_BEGIN batch=2 stages=2") and log:find("BATCH_END batch=2 status=COMPLETE"))
end)
test("shared expired deadline blocks even the first native lookup", function()
    local run, counts, api = fixture()
    api.deadline = 0
    api.find = function() error("lookup after deadline") end
    assert(run() == "PARTIAL")
    local reads, ids = counts(); assert(#reads == 0 and ids == 0)
end)
print(passed .. " quickplay mock cases passed; native descriptor access NOT_RUN")
