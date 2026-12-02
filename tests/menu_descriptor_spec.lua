-- Synthetic owned-pointer fixtures; no native memory or game data simulated.
local module = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/menu_descriptor.lua")
local batch = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/batch.lua")
local passed = 0
local function test(label, fn) fn(); passed = passed + 1; print("PASS menu_descriptor " .. label) end
local function fixture(options)
    options = options or {}
    local lines, root_reads, data_reads, leaves, conversions, tick = {}, 0, 0, 0, 0, 0
    local function fname(s) return {ToString = function() return s end} end
    local function object(path)
        return {IsValid = function() return true end, GetFullName = function() return path end}
    end
    local function property(field, kind)
        return {GetFName = function() return fname(field) end,
            GetClass = function() return {GetFName = function() return fname(kind) end} end}
    end
    local function wrapper(kind, value)
        return {type = function() return options.unknown_text and "UObject" or kind end,
            ToString = function()
                conversions = conversions + 1
                if options.text_error then error("mock conversion failure") end
                return options.long_text and string.rep("x", 1025) or value
            end}
    end
    local fps = object("BlueprintGeneratedClass /Game/Mock/FPS.FPS_C")
    fps.IsClass = function() return not options.not_class end
    fps.IsChildOf = function(_, base)
        assert(base:GetFullName() == "Class /Script/Common_Data.IGS_BaseMissionObject")
        return not options.wrong_fps
    end
    local function struct(field)
        return setmetatable({
            type = function() return options.wrong_wrapper and "UObject" or "UScriptStruct" end,
            IsValid = function() return not options.invalid_struct end,
            IsMappedToObject = function() return not options.unmapped end,
            IsMappedToProperty = function() return not options.no_property end,
            GetProperty = function() return property(options.wrong_mapping and "Other" or field, "StructProperty") end
        }, {__index = function(_, key)
            leaves = leaves + 1
            if options.leaf_error then error("mock nested read failure") end
            if key == "ID" then
                if not options.null_id then return fps end
            elseif key == "Map" then
                if not options.null_text then return wrapper("FName", "MockMap") end
            else
                assert(key == "MapName")
                if not options.null_text then return wrapper("FString", "MockTransferMap") end
            end
        end})
    end
    local meta = object("META_StoryMission /Mock/Database.Mission")
    meta.IsA = function(_, base)
        assert(base:GetFullName() == "Class /Script/Common_Data.META_BaseFPSMission")
        return not options.wrong_meta
    end
    meta.GetOuter = function() return object("Mock /Mock/Database") end
    local data_class = object(options.wrong_class_path and "Class /Script/Mock.UMissionData_C"
        or "BlueprintGeneratedClass /Game/Mock/UMissionData.UMissionData_C")
    data_class.GetFName = function() return fname(options.wrong_data_class and "Other_C" or "UMissionData_C") end
    data_class.ForEachProperty = function(_, callback)
        local entries = {{"MetaMission", "ObjectProperty"}, {"Mission", "StructProperty"}, {"Meta 2FPS Data", "StructProperty"}}
        if options.data_limit then entries = {}; for i = 1, 17 do entries[i] = {"Other" .. i, "IntProperty"} end end
        for _, row in ipairs(entries) do
            local field = options.missing_data_field and "Other" or row[1]
            local stop = callback(property(field, options.wrong_data_field and "IntProperty" or row[2]))
            assert(stop ~= false); if stop then break end
        end
    end
    local data = object(options.default_data and "Mock Default__Descriptor" or "Mock /Mock/Descriptor")
    data.GetClass = function() return data_class end
    data.GetOuter = function() if not options.invalid_data_outer then return object("Mock /Mock/DescriptorOwner") end end
    data.IsValid = function() return not (options.dead_data and data_reads > 0) end
    data.GetPropertyValue = function(_, field)
        data_reads = data_reads + 1
        if options.data_error then error("mock data read failure") end
        if options.expire_after_meta then tick = 1 end
        if field == "MetaMission" then
            if not options.null_meta then return meta end
        else
            assert(field == "Mission" or field == "Meta 2FPS Data")
            return struct(field)
        end
    end
    local state = object(options.default_state and "Mock Default__State" or "Mock /Mock/State")
    state.IsA = function() return not options.wrong_state end
    state.GetOuter = function() if not options.invalid_state_outer then return object("Mock /Mock/Level") end end
    state.IsValid = function() return not (options.dead_state and root_reads > 0) end
    state.GetPropertyValue = function(_, field)
        assert(field == "MissionData"); root_reads = root_reads + 1
        if options.root_error then error("mock root read failure") end
        if not options.no_data then return data end
    end
    local api = {
        log = function(s) lines[#lines + 1] = s end,
        clock = function() return tick end,
        first = function(short)
            assert(short == "BP_GameState_QuickplayMenu_C")
            if not options.no_state then return state end
        end,
        find = function(path)
            if options.expire_lookup then tick = 1 end
            if options.missing_class then return nil end
            local kind = path:sub(1, 5) == "/Game" and "BlueprintGeneratedClass" or "Class"
            local class = object(options.wrong_lookup and "Class /Mock/Other" or kind .. " " .. path)
            class.ForEachProperty = function(_, callback)
                -- MissionData is beyond the old 32-field cap in this fixture.
                local limit = options.root_limit and 65 or 43
                for i = 1, limit do
                    local field = (i == 43 and not options.root_limit and not options.missing_root) and "MissionData" or "Other" .. i
                    local stop = callback(property(field, options.wrong_root and "StructProperty" or "ObjectProperty"))
                    assert(stop ~= false); if stop then break end
                end
            end
            return class
        end
    }
    return function() return module.capture(api) end,
        function() return root_reads, data_reads, leaves, conversions, table.concat(lines, "\n") end, api
end
test("owned pointer identifies runtime class, reads FPS class/map/transfer/meta together", function()
    local run, counts = fixture(); assert(run() == "OBSERVED")
    local roots, values, leaves, conversions, log = counts()
    assert(roots == 1 and values == 3 and leaves == 3 and conversions == 2)
    assert(log:find("actual_class=BlueprintGeneratedClass /Game/Mock/") and log:find("MENU_FPS_ID")
        and log:find("MENU_META") and log:find('value="MockMap"') and log:find('value="MockTransferMap"'))
end)
for _, case in ipairs({{"missing_class", "MISSING_CLASS"}, {"no_state", "NO_STATE"},
    {"expire_lookup", "PARTIAL"}, {"root_limit", "PARTIAL"}}) do
    test(case[1] .. " reads no values", function()
        local run, counts = fixture({[case[1]] = true}); assert(run() == case[2])
        local roots, values, leaves = counts(); assert(roots == 0 and values == 0 and leaves == 0)
    end)
end
test("null owned pointer does not fall back to a global descriptor", function()
    local run, counts = fixture({no_data = true}); assert(run() == "NO_DATA")
    local roots, values, leaves = counts(); assert(roots == 1 and values == 0 and leaves == 0)
end)
for _, option in ipairs({"wrong_lookup", "missing_root", "wrong_root", "wrong_state", "invalid_state_outer", "default_state"}) do
    test(option .. " rejects before root value", function()
        local run, counts = fixture({[option] = true}); assert(not pcall(run))
        local roots, values, leaves = counts(); assert(roots == 0 and values == 0 and leaves == 0)
    end)
end
for _, option in ipairs({"wrong_data_class", "wrong_class_path", "default_data", "invalid_data_outer", "missing_data_field", "wrong_data_field"}) do
    test(option .. " rejects before descriptor values", function()
        local run, counts = fixture({[option] = true}); assert(not pcall(run))
        local roots, values, leaves = counts(); assert(roots == 1 and values == 0 and leaves == 0)
    end)
end
test("descriptor metadata limit is explicit", function()
    local run, counts = fixture({data_limit = true}); assert(run() == "PARTIAL")
    local _, values, leaves = counts(); assert(values == 0 and leaves == 0)
end)
for _, option in ipairs({"wrong_wrapper", "invalid_struct", "unmapped", "no_property", "wrong_mapping"}) do
    test(option .. " blocks nested fields", function()
        local run, counts = fixture({[option] = true}); assert(not pcall(run))
        local _, _, leaves = counts(); assert(leaves == 0)
    end)
end
for _, option in ipairs({"wrong_meta", "wrong_fps", "not_class", "root_error", "data_error", "leaf_error",
    "text_error", "long_text", "dead_state", "dead_data"}) do
    test(option .. " fails explicitly", function()
        local run, counts = fixture({[option] = true}); assert(not pcall(run))
        local _, _, _, _, log = counts(); assert(log:find("MENU_END status=ERROR"))
    end)
end
for _, case in ipairs({{"null_id", "NO_FPS_ID"}, {"null_meta", "OBSERVED"},
    {"unknown_text", "PARTIAL"}, {"null_text", "PARTIAL"}, {"expire_after_meta", "PARTIAL"}}) do
    test(case[1] .. " is explicit, no fabricated data", function()
        local run, counts = fixture({[case[1]] = true}); assert(run() == case[2])
        local _, _, _, conversions, log = counts()
        if case[1] == "unknown_text" then assert(conversions == 0 and log:find("MENU_SKIP_TEXT")) end
        if case[1] == "null_id" then assert(not log:find("MENU_FPS_ID")) end
    end)
end
test("menu schema error stops and disables batch", function()
    local run, counts, api = fixture({wrong_root = true}); api.schedule = function(fn) fn() end
    local probe = batch.new(api, {{name = "menu", run = run}}); probe.request(); probe.request()
    local _, _, _, _, log = counts(); assert(log:find("BATCH_END batch=1 status=ERROR") and log:find("DISABLED batch"))
end)
print(passed .. " menu-descriptor mock cases passed; native owned descriptor NOT_RUN")
