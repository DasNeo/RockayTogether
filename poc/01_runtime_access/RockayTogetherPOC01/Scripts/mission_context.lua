-- Disposable GameInstance mission-ID probe. capture(api) -> status, reason.
-- api: find(path), first(short), clock()->os.clock seconds, log(string).
-- Optional api.deadline is an absolute time in the same clock, shared by a window.
-- Caller owns scheduling on the game callback. Wrappers remain callback-local.
-- Exact SDK-generated struct key is intentional: no shortened alias or offset.
-- No game UFunctions or setters. Missing/null/other-class IDs are explicit;
-- schema, lifetime and read errors throw after CONTEXT_END ERROR to stop batch.
local M = {}
local instance_path = "/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C"
local id_field = "MissionID_24_490C4A54431B1923E81C1E83DF62EE64"
local function valid(object) return object ~= nil and object:IsValid() end
local function name(object)
    local value = object:GetFullName()
    if type(value) ~= "string" or #value > 1024 then error("invalid mission context name") end
    if value:find("Default__", 1, true) then error("default mission context object rejected") end
    return value:gsub("[%c]", " ")
end
function M.capture(api)
    local started = api.clock()
    local function expired()
        local now = api.clock()
        return (now - started) * 1000 >= 50 or (api.deadline ~= nil and now >= api.deadline)
    end
    local function inspect()
        local classes = {}
        for _, target in ipairs({
            {"instance", instance_path, "BlueprintGeneratedClass"},
            {"engine", "/Script/Engine.GameEngine", "Class"},
            {"fps", "/Script/Common_Data.IGS_BaseMissionObject", "Class"},
            {"campaign", "/Script/PaybackDefinitions.META_MissionID", "Class"}
        }) do
            if expired() then return "PARTIAL", "soft_budget" end
            local object = api.find(target[2])
            if not valid(object) then
                api.log("CONTEXT_MISSING_CLASS path=" .. target[2])
                return "MISSING_CLASS", "required_type_not_loaded"
            end
            if name(object) ~= target[3] .. " " .. target[2] then error("mission context class lookup mismatch") end
            classes[target[1]] = object
        end
        local found, callbacks, truncated = false, 0, false
        classes.instance:ForEachProperty(function(property)
            callbacks = callbacks + 1
            if callbacks > 32 or expired() then truncated = true; return true end
            if property:GetFName():ToString() == "CurrentMission" then
                if found then error("duplicate instance CurrentMission field") end
                if property:GetClass():GetFName():ToString() ~= "StructProperty" then error("instance CurrentMission type mismatch") end
                found = true
                api.log("CONTEXT_FIELD owner=" .. instance_path .. " name=CurrentMission base_type=StructProperty")
                -- Full Blueprint class has more than 32 fields. Stop once this
                -- one declared field is verified; do not scan irrelevant fields.
                return true
            end
            return nil
        end)
        if truncated or expired() then return "PARTIAL", "soft_budget_or_field_limit" end
        if not found then error("instance CurrentMission field missing") end
        local instance = api.first("BP_MultiplayerGameInstance_C")
        if not valid(instance) then return "NO_INSTANCE", "no_valid_first_candidate" end
        if not instance:IsA(classes.instance) then error("mission context instance class mismatch") end
        local instance_name = name(instance)
        local owner = instance:GetOuter()
        if not valid(owner) then error("mission context outer invalid") end
        api.log("CONTEXT_INSTANCE path=" .. instance_name .. " outer=" .. name(owner))
        if not owner:IsA(classes.engine) then return "OTHER_OWNER", "not_game_engine_no_values_read" end
        local function alive()
            if not valid(instance) or not valid(owner) then error("mission context lifetime invalid before read") end
        end
        if expired() then return "PARTIAL", "soft_budget_before_struct" end
        alive()
        local current = instance:GetPropertyValue("CurrentMission")
        if current == nil or current:type() ~= "UScriptStruct" or not current:IsValid()
            or not current:IsMappedToObject() or not current:IsMappedToProperty() then
            error("instance CurrentMission is not a valid mapped UScriptStruct")
        end
        local property = current:GetProperty()
        if property == nil or property:GetFName():ToString() ~= "CurrentMission" then error("instance CurrentMission mapping mismatch") end
        if expired() then return "PARTIAL", "soft_budget_before_id" end
        alive()
        local id = current[id_field]
        if not valid(id) then return "NO_ID", "null_or_invalid_current_mission_id" end
        if not id:IsClass() then error("instance mission ID is not UClass") end
        local family = "OTHER"
        if id:IsChildOf(classes.fps) then
            family = "FPS"
        elseif id:IsChildOf(classes.campaign) then
            family = "CAMPAIGN"
        end
        api.log("CONTEXT_ID source=CurrentMission." .. id_field .. " family=" .. family .. " path=" .. name(id))
        if family == "OTHER" then return "UNCLASSIFIED_ID", "valid_uclass_outside_known_bases" end
        return "OBSERVED", "definition_class_not_launch_authority_or_execution_id"
    end
    api.log("CONTEXT_BEGIN soft_budget_ms=50 max_field_reads=32 timing=lua_os_clock")
    local ok, status, reason = pcall(inspect)
    if not ok then reason = tostring(status):sub(1, 512):gsub("[%c]", " "); status = "ERROR" end
    api.log(string.format("CONTEXT_END status=%s reason=%s reported_ms=%.1f",
        status, reason, (api.clock() - started) * 1000))
    if not ok then error(reason, 0) end
    return status, reason
end
return M
