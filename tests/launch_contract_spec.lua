-- Mock-only metadata/lifetime/error contracts; no native hook behavior modeled.
local module = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/launch_contract.lua")
local batch = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/batch.lua")
local passed = 0
local function test(label, run)
    run()
    passed = passed + 1
    print("PASS launch_contract " .. label)
end

local function fixture(options)
    options = options or {}
    local lines, paths, flags_reads, owner_reads, time = {}, {}, 0, 0, 0
    local wrappers = setmetatable({}, {__mode = "v"})
    local api = {
        log = function(line) lines[#lines + 1] = line end,
        clock = function() return time end,
        register_hook_type = options.missing_api and "nil" or "function",
        unregister_hook_type = "function"
    }
    local function forbidden() error("forbidden hook/call/iteration/mutation") end
    api.register_hook, api.unregister_hook = forbidden, forbidden
    api.find = function(path)
        paths[#paths + 1] = path
        if options.find_error then error("mock find failure\nsecond line") end
        if options.lookup_budget then time = 0.05 end
        if options.missing then return nil end
        local owner_path = path:match("^(.*):")
        local owner = {
            IsValid = function() return not options.invalid_owner and not (options.expired_owner and owner_reads > 0) end,
            GetFullName = function()
                owner_reads = owner_reads + 1
                if options.owner_budget then time = 0.05 end
                local kind = "Class "
                if owner_path:find("UMG_MetaMenu_HeisterSelection", 1, true) then
                    kind = "WidgetBlueprintGeneratedClass "
                elseif owner_path:sub(1, 6) == "/Game/" then
                    kind = "BlueprintGeneratedClass "
                end
                return kind
                    .. (options.wrong_owner and "/Mock/Other" or owner_path)
            end
        }
        local validity_reads = 0
        local object = {
            IsValid = function()
                validity_reads = validity_reads + 1
                return not options.invalid_function and not (options.expired_function and validity_reads > 1)
            end,
            GetFullName = function()
                if options.name_error then error("mock name failure") end
                if options.name_budget then time = 0.05 end
                if options.long_name then return string.rep("X", 1025) end
                if options.nonstring_name then return 42 end
                return (options.wrong_kind and "Class " or "Function ") .. path
            end,
            type = function() return options.wrong_wrapper and "UObject" or "UFunction" end,
            GetOuter = function()
                if options.null_owner then return nil end
                return owner
            end,
            GetFunctionFlags = function()
                flags_reads = flags_reads + 1
                if options.flags_error then error("mock flags failure") end
                if options.flags_budget then time = 0.06 end
                return options.flags ~= nil and options.flags or 0x04020400
            end,
            SetFunctionFlags = forbidden,
            ForEachProperty = forbidden
        }
        if options.missing_method then object.GetFunctionFlags = nil end
        setmetatable(object, {__call = forbidden})
        wrappers[#paths] = object
        return object
    end
    if options.initial_budget then
        local calls = 0
        api.clock = function() calls = calls + 1; return calls == 1 and 0 or 0.05 end
    end
    return function() return module.capture(api) end, function()
        return table.concat(lines, "\n"), #paths, flags_reads, wrappers, paths
    end, api
end

test("four exact declarations, raw flags and no hooks/calls/iteration", function()
    local run, inspect = fixture()
    assert(run() == "OBSERVED")
    local log, finds, reads, _, paths = inspect()
    assert(finds == 4 and reads == 4 and log:find("flags_hex=0x04020400"))
    assert(paths[1] == "/Script/BF_FrameworkBase.IGS_GameInstanceFramework:StartMission")
    assert(paths[2] == "/Script/BF_FrameworkBase.IGS_GameInstanceFramework:StartMissionInternal")
    assert(paths[3] == "/Script/Common_Data.META_MissionsDatabase:GetFPSMissionInfoBP")
    assert(paths[4] == "/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C:HostFromLobby")
    assert(log:find("observer=BLOCKED") and log:find("registered_by_stage=false") and log:find("signature_source=SDK_NOT_RUNTIME"))
end)

test("campaign capture checks the widget, framework and three network roles without hook APIs", function()
    local _, inspect, api = fixture()
    api.register_hook_type, api.unregister_hook_type = nil, nil
    assert(module.capture_campaign(api) == "OBSERVED")
    local log, finds, reads, _, paths = inspect()
    assert(finds == 5 and reads == 5 and log:find("WidgetBlueprintGeneratedClass", 1, true))
    assert(paths[1] == "/Game/00_Main/Maps/MetaGame/MetaMenu/HeisterScreens/"
        .. "UMG_MetaMenu_HeisterSelection.UMG_MetaMenu_HeisterSelection_C:StartMission")
    assert(paths[2] == "/Script/BF_FrameworkBase.IGS_GameInstanceFramework:StartMission")
    assert(paths[3] == "/Script/Engine.KismetSystemLibrary:IsStandalone")
    assert(paths[4] == "/Script/Engine.KismetSystemLibrary:IsServer")
    assert(paths[5] == "/Script/Engine.KismetSystemLibrary:IsDedicatedServer")
    assert(not log:find("LAUNCH_API", 1, true))
end)

test("quickplay metadata checks five exact declarations without hooks or invocation", function()
    local _, inspect, api = fixture()
    api.register_hook_type, api.unregister_hook_type = nil, nil
    assert(module.capture_quickplay(api) == "OBSERVED")
    local log, finds, reads, _, paths = inspect()
    assert(finds == 5 and reads == 5 and not log:find("LAUNCH_API", 1, true))
    local manager = "/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_Quick_JobManagerComponent_C:"
    assert(table.concat(paths, ",") == table.concat({
        manager .. "SetCurrentJob", manager .. "SetCurrentJobDifficulty", manager .. "SetMissionConfiguration",
        manager .. "SetCurrentMissionUserData", manager .. "DEBUG_SetCusomMissionData"
    }, ","))
end)

for _, option in ipairs({"missing", "invalid_function", "missing_api"}) do
    test(option .. " is partial, never hook readiness", function()
        local run, inspect = fixture({[option] = true})
        assert(run() == "PARTIAL")
        local log, finds, reads = inspect()
        assert(finds == 4 and reads == (option == "missing_api" and 4 or 0))
        assert(log:find("observer=BLOCKED"))
    end)
end

for _, option in ipairs({"wrong_kind", "wrong_wrapper", "null_owner", "invalid_owner", "wrong_owner",
    "expired_function", "expired_owner", "long_name", "nonstring_name", "name_error", "find_error"}) do
    test(option .. " fails before flags", function()
        local run, inspect = fixture({[option] = true})
        assert(not pcall(run))
        local log, _, reads = inspect()
        assert(reads == 0 and log:find("LAUNCH_END status=ERROR") and log:find("errors=1"))
    end)
end

for _, flags in ipairs({-1, 0x100000000, 1.25, "1024", math.huge, 0/0}) do
    test("invalid flags " .. tostring(flags), function()
        local run, inspect = fixture({flags = flags})
        assert(not pcall(run))
        local log, _, reads = inspect()
        assert(reads == 1 and not log:find("LAUNCH_FUNCTION"))
    end)
end
for _, flags in ipairs({0, 0xffffffff}) do
    test("unsigned flag boundary " .. flags, function()
        local run = fixture({flags = flags}); assert(run() == "OBSERVED")
    end)
end

for _, option in ipairs({"flags_error", "missing_method"}) do
    test(option .. " throws instead of fake success", function()
        local run, inspect = fixture({[option] = true})
        assert(not pcall(run))
        local log = inspect(); assert(log:find("LAUNCH_END status=ERROR"))
    end)
end
for _, option in ipairs({"initial_budget", "lookup_budget", "name_budget", "owner_budget", "flags_budget"}) do
    test(option .. " stops further native reads", function()
        local run, inspect = fixture({[option] = true})
        assert(run() == "PARTIAL")
        local log, finds, reads = inspect()
        assert(finds <= 1 and reads == (option == "flags_budget" and 1 or 0))
        assert(log:find("truncated=true"))
    end)
end
test("final native flags overrun remains partial", function()
    local run, inspect, api = fixture()
    local calls = 0
    local find = api.find
    api.find = function(path)
        calls = calls + 1
        local object = find(path)
        if calls == 4 then
            local read = object.GetFunctionFlags
            object.GetFunctionFlags = function()
                local value = read()
                api.clock = function() return 0.06 end
                return value
            end
        end
        return object
    end
    assert(run() == "PARTIAL")
    local log, finds, reads = inspect()
    assert(finds == 4 and reads == 4 and log:find("truncated=true"))
end)
test("metadata wrappers are collectable after capture", function()
    local run, inspect = fixture(); run()
    collectgarbage("collect")
    local _, _, _, wrappers = inspect(); assert(next(wrappers) == nil)
end)
test("failure stops and disables batch", function()
    local run, inspect, api = fixture({wrong_owner = true})
    api.schedule = function(fn) fn() end
    local after = false
    local probe = batch.new(api, {{name = "launch_contract", run = run},
        {name = "after", run = function() after = true end}})
    probe.request(); probe.request()
    local log = inspect()
    assert(not after and log:find("BATCH_END batch=1 status=ERROR") and log:find("DISABLED batch"))
end)
print(passed .. " launch-contract mock cases passed; native flags/hook support NOT_RUN")
