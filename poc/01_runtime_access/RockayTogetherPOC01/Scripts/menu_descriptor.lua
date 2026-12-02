-- Disposable menu descriptor probe. capture(api) -> status, reason.
-- api: find(path), first(short), clock()->os.clock seconds, log(string).
-- Caller schedules the game callback. No wrapper survives this call. Reads only
-- the known GameState.MissionData pointer, not a globally first UMissionData.
-- The object's package is unknown: log its full class path and validate the SDK
-- class name plus exact field schema; never guess a package or use an offset.
-- No game UFunctions/setters. Schema/lifetime/read errors throw after MENU_END
-- ERROR; absence, soft limits and unavailable text conversions are explicit.
local M = {}
local state_path = "/Game/00_Main/Core/GameModes/BP_GameState_QuickplayMenu.BP_GameState_QuickplayMenu_C"
local expected = {MetaMission = "ObjectProperty", Mission = "StructProperty", ["Meta 2FPS Data"] = "StructProperty"}
local function valid(object) return object ~= nil and object:IsValid() end
local function clean(value)
    if type(value) ~= "string" or #value > 1024 then error("invalid menu descriptor string") end
    return value:gsub("[%c]", " ")
end
local function name(object)
    local value = clean(object:GetFullName())
    if value:find("Default__", 1, true) then error("default menu descriptor object rejected") end
    return value
end
local function mapped(value, field)
    if value == nil or value:type() ~= "UScriptStruct" or not value:IsValid()
        or not value:IsMappedToObject() or not value:IsMappedToProperty() then
        error("menu descriptor is not a mapped struct: " .. field)
    end
    local property = value:GetProperty()
    if property == nil or property:GetFName():ToString() ~= field then error("menu descriptor mapping mismatch: " .. field) end
    return value
end
function M.capture(api)
    local started = api.clock()
    local function expired() return (api.clock() - started) * 1000 >= 50 end
    local function inspect()
        local classes = {}
        for _, target in ipairs({
            {"state", state_path, "BlueprintGeneratedClass"},
            {"fps", "/Script/Common_Data.IGS_BaseMissionObject", "Class"},
            {"meta", "/Script/Common_Data.META_BaseFPSMission", "Class"}
        }) do
            if expired() then return "PARTIAL", "soft_budget" end
            local object = api.find(target[2])
            if not valid(object) then
                api.log("MENU_MISSING_CLASS path=" .. target[2])
                return "MISSING_CLASS", "required_type_not_loaded"
            end
            if name(object) ~= target[3] .. " " .. target[2] then error("menu class lookup mismatch") end
            classes[target[1]] = object
        end
        local found, callbacks, truncated = false, 0, false
        classes.state:ForEachProperty(function(property)
            callbacks = callbacks + 1
            if callbacks > 64 or expired() then truncated = true; return true end
            if property:GetFName():ToString() == "MissionData" then
                if found then error("duplicate menu MissionData") end
                if property:GetClass():GetFName():ToString() ~= "ObjectProperty" then error("menu MissionData type mismatch") end
                found = true
                api.log("MENU_FIELD owner=" .. state_path .. " name=MissionData base_type=ObjectProperty")
                return true
            end
            return nil
        end)
        if truncated or expired() then return "PARTIAL", "soft_budget_or_root_field_limit" end
        if not found then error("menu MissionData field missing") end
        local state = api.first("BP_GameState_QuickplayMenu_C")
        if not valid(state) then return "NO_STATE", "no_valid_first_candidate" end
        if not state:IsA(classes.state) then error("menu GameState class mismatch") end
        local state_name = name(state)
        local state_outer = state:GetOuter()
        if not valid(state_outer) then error("menu GameState outer invalid") end
        api.log("MENU_STATE path=" .. state_name .. " outer=" .. name(state_outer))
        if expired() then return "PARTIAL", "soft_budget_before_pointer" end
        if not valid(state) then error("menu GameState invalid before pointer") end
        local data = state:GetPropertyValue("MissionData")
        if not valid(data) then return "NO_DATA", "null_or_invalid_owned_pointer" end
        local data_name = name(data)
        local data_class = data:GetClass()
        if not valid(data_class) then error("menu descriptor class invalid") end
        local class_name = name(data_class)
        api.log("MENU_DATA path=" .. data_name .. " actual_class=" .. class_name)
        if data_class:GetFName():ToString() ~= "UMissionData_C"
            or not class_name:match("^BlueprintGeneratedClass /Game/.+%.UMissionData_C$") then
            error("menu descriptor SDK class name mismatch")
        end
        local data_outer = data:GetOuter()
        if not valid(data_outer) then error("menu descriptor outer invalid") end
        api.log("MENU_DATA_OUTER path=" .. name(data_outer))
        local fields, count, reads, limited = {}, 0, 0, false
        data_class:ForEachProperty(function(property)
            reads = reads + 1
            if reads > 16 or expired() then limited = true; return true end
            local field = property:GetFName():ToString()
            if expected[field] then
                if fields[field] then error("duplicate menu descriptor field") end
                local kind = property:GetClass():GetFName():ToString()
                api.log("MENU_FIELD owner=" .. class_name .. " name=" .. field .. " base_type=" .. tostring(kind))
                if kind ~= expected[field] then error("menu descriptor field type mismatch: " .. field) end
                fields[field], count = true, count + 1
                if count == 3 then return true end
            end
            return nil
        end)
        if limited or expired() then return "PARTIAL", "soft_budget_or_descriptor_field_limit" end
        for field in pairs(expected) do if not fields[field] then error("menu descriptor field missing: " .. field) end end
        local function alive()
            if not valid(state) or not valid(state_outer) or not valid(data) or not valid(data_outer) then
                error("menu descriptor lifetime invalid before read")
            end
        end
        if expired() then return "PARTIAL", "soft_budget_before_meta" end
        alive()
        local meta = data:GetPropertyValue("MetaMission")
        if valid(meta) then
            if not meta:IsA(classes.meta) then error("menu MetaMission class mismatch") end
            api.log("MENU_META path=" .. name(meta))
            local outer = meta:GetOuter()
            if valid(outer) then api.log("MENU_META_OUTER path=" .. name(outer)) end
        else
            api.log("MENU_NULL source=MetaMission")
        end
        if expired() then return "PARTIAL", "soft_budget_before_mission" end
        alive()
        local mission = mapped(data:GetPropertyValue("Mission"), "Mission")
        if expired() then return "PARTIAL", "soft_budget_before_id" end
        alive()
        local id = mission.ID
        local has_id = valid(id)
        if has_id then
            if not id:IsClass() or not id:IsChildOf(classes.fps) then error("menu FPS ID subclass mismatch") end
            api.log("MENU_FPS_ID source=Mission.ID path=" .. name(id))
        else
            api.log("MENU_NULL source=Mission.ID")
        end
        local skipped = false
        local function text(value, source, kinds)
            if value == nil then api.log("MENU_NULL source=" .. source); skipped = true; return end
            local kind = value:type()
            if not kinds[kind] then
                api.log("MENU_SKIP_TEXT source=" .. source .. " wrapper_type=" .. clean(kind))
                skipped = true
                return
            end
            -- Source-reviewed wrapper conversion, never a UObject/game getter.
            alive()
            api.log("MENU_TEXT source=" .. source .. " value=" .. string.format("%q", clean(value:ToString())))
        end
        if expired() then return "PARTIAL", "soft_budget_before_map" end
        alive()
        text(mission.Map, "Mission.Map", {FName = true, FNameUserdata = true})
        if expired() then return "PARTIAL", "soft_budget_before_transfer" end
        alive()
        local transfer = mapped(data:GetPropertyValue("Meta 2FPS Data"), "Meta 2FPS Data")
        if expired() then return "PARTIAL", "soft_budget_before_transfer_map" end
        alive()
        text(transfer.MapName, "Meta 2FPS Data.MapName", {FString = true})
        if not has_id then return "NO_FPS_ID", "context_attempted_no_valid_fps_class" end
        if skipped then return "PARTIAL", "fps_class_read_some_text_unavailable" end
        return "OBSERVED", "fps_definition_and_map_not_mapping_or_launch_authority"
    end
    api.log("MENU_BEGIN soft_budget_ms=50 root_field_reads=64 data_field_reads=16 timing=lua_os_clock")
    local ok, status, reason = pcall(inspect)
    if not ok then reason = tostring(status):sub(1, 512):gsub("[%c]", " "); status = "ERROR" end
    api.log(string.format("MENU_END status=%s reason=%s reported_ms=%.1f", status, reason, (api.clock() - started) * 1000))
    if not ok then error(reason, 0) end
    return status, reason
end
return M
