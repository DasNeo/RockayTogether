-- Disposable native descriptor probe. capture(api) -> status, reason.
-- api: find(path), first(short), clock()->os.clock seconds, log(string).
-- Optional api.deadline is an absolute time in the same clock, shared by a window.
-- Caller must already be in a scheduled game callback. All wrappers are borrowed
-- and callback-local. No game UFunction, setter, offset or array access occurs.
-- SDK declarations supply candidates; exact reflected fields and owner ancestry
-- gate reads. A qualified candidate is not proof of active-world authority.
-- Missing classes/candidates, other owners, null IDs and soft limits are explicit.
-- Schema/lifetime/read failures log NATIVE_END ERROR and throw to stop the batch.
-- capture_configuration(api) adds lobby enums and qualifies the launch context.
local M = {}
local manager_path = "/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_Quick_JobManagerComponent_C"
local owner_path = "/Game/00_Main/Core/GameModes/BP_GameState_QuickplayMenu.BP_GameState_QuickplayMenu_C"
local instance_path = "/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C"
local database_path = "/Script/Common_Data.QuickMissionsDatabase"
local fields = {
    CurrentMission = "ObjectProperty",
    LastPlayedMission = "ObjectProperty",
    ["FPSMission ID"] = "ClassProperty",
    QPLobbyMissionInfo = "StructProperty"
}
local function valid(object) return object ~= nil and object:IsValid() end
local function name(object)
    local value = object:GetFullName()
    if type(value) ~= "string" or #value > 1024 then error("invalid native descriptor name") end
    if value:find("Default__", 1, true) then error("default native descriptor object rejected") end
    return value:gsub("[%c]", " ")
end

-- Compare borrowed wrappers in the same callback. Addresses never enter logs.
local function same_object(a, b)
    if not valid(a) or not valid(b) then return false end
    local address = a:GetAddress()
    return math.type(address) == "integer" and address ~= 0 and address == b:GetAddress()
end

local function check_fields(declaring_class, expected, limit, expired, log, stop_when_found)
    local found, callbacks, truncated = {}, 0, false
    local remaining = 0
    for _ in pairs(expected) do remaining = remaining + 1 end
    local owner = name(declaring_class):match("^%S+ (.+)$")
    declaring_class:ForEachProperty(function(property)
        callbacks = callbacks + 1
        if callbacks > limit or expired() then truncated = true; return true end
        local field = property:GetFName():ToString()
        if expected[field] then
            if found[field] then error("duplicate native descriptor field: " .. field) end
            local kind = property:GetClass():GetFName():ToString()
            log("NATIVE_FIELD owner=" .. owner .. " name=" .. field .. " base_type=" .. tostring(kind))
            if kind ~= expected[field] then error("native descriptor field type mismatch: " .. field) end
            found[field] = true
            remaining = remaining - 1
            if stop_when_found and remaining == 0 then return true end
        end
        -- The reviewed UE4SS-CB property iterator requires nil to continue.
        return nil
    end)
    if truncated or expired() then return false end
    for field in pairs(expected) do
        if not found[field] then error("native descriptor field missing: " .. field) end
    end
    return true
end

local function capture(api, with_configuration)
    local started = api.clock()
    local function expired()
        local now = api.clock()
        return (now - started) * 1000 >= 50 or (api.deadline ~= nil and now >= api.deadline)
    end
    local function inspect()
        if expired() then return "PARTIAL", "soft_budget" end
        local function class(path, kind)
            local object = api.find(path)
            if not valid(object) then
                api.log("NATIVE_MISSING_CLASS path=" .. path)
                return nil
            end
            if name(object) ~= kind .. " " .. path then error("native class lookup mismatch: " .. path) end
            return object
        end
        local manager_class = class(manager_path, "BlueprintGeneratedClass")
        if manager_class == nil then return "MISSING_CLASS", "quickplay_class_not_loaded" end
        if expired() then return "PARTIAL", "soft_budget" end
        local manager_fields = fields
        if with_configuration then
            manager_fields = {
                CurrentMission = fields.CurrentMission, LastPlayedMission = fields.LastPlayedMission,
                ["FPSMission ID"] = fields["FPSMission ID"], QPLobbyMissionInfo = fields.QPLobbyMissionInfo,
                StartingMission = "BoolProperty", ForceSinglePlayer = "BoolProperty",
                DEBUG_CustomMission = "BoolProperty"
            }
        end
        if not check_fields(manager_class, manager_fields, 32, expired, api.log) then
            return "PARTIAL", "soft_budget_or_field_limit"
        end
        local classes = {}
        for _, target in ipairs({
            {"owner", owner_path, "BlueprintGeneratedClass"},
            {"mission", "/Script/Common_Data.META_BaseMission", "Class"},
            {"last", "/Script/Common_Data.META_BaseFPSMission", "Class"},
            {"fps", "/Script/Common_Data.IGS_BaseMissionObject", "Class"},
            {"id", "/Script/PaybackDefinitions.META_MissionID", "Class"}
        }) do
            if expired() then return "PARTIAL", "soft_budget" end
            classes[target[1]] = class(target[2], target[3])
            if classes[target[1]] == nil then return "MISSING_CLASS", "required_type_not_loaded" end
        end
        if expired() then return "PARTIAL", "soft_budget_before_candidate" end
        local manager = api.first("BP_Quick_JobManagerComponent_C")
        if not valid(manager) then return "NO_MANAGER", "no_valid_first_candidate" end
        if not manager:IsA(manager_class) then error("native manager class mismatch") end
        local manager_name = name(manager)
        local owner = manager:GetOuter()
        if not valid(owner) then error("native manager outer invalid") end
        local owner_name = name(owner)
        api.log("NATIVE_MANAGER path=" .. manager_name .. " outer=" .. owner_name)
        if not owner:IsA(classes.owner) then return "OTHER_OWNER", "not_quickplay_menu_gamestate_no_values_read" end
        local function alive()
            if not valid(manager) or not valid(owner) then error("native owner lifetime invalid before read") end
        end
        local function class_id(value, base, source)
            if not valid(value) then api.log("NATIVE_NULL source=" .. source); return false end
            if not value:IsClass() or not value:IsChildOf(base) then error("native ID subclass mismatch: " .. source) end
            api.log("NATIVE_ID source=" .. source .. " path=" .. name(value))
            return true
        end
        local current
        for _, target in ipairs({{"CurrentMission", classes.mission}, {"LastPlayedMission", classes.last}}) do
            if expired() then return "PARTIAL", "soft_budget_before_" .. target[1] end
            alive()
            local value = manager:GetPropertyValue(target[1])
            if valid(value) then
                if not value:IsA(target[2]) then error("native mission class mismatch: " .. target[1]) end
                api.log("NATIVE_OBJECT source=" .. target[1] .. " path=" .. name(value))
                local outer = value:GetOuter()
                if valid(outer) then api.log("NATIVE_OBJECT_OUTER source=" .. target[1] .. " path=" .. name(outer)) end
                if target[1] == "CurrentMission" then current = value end
            else
                api.log("NATIVE_NULL source=" .. target[1])
            end
        end
        if expired() then return "PARTIAL", "soft_budget_before_fps_id" end
        alive()
        -- The space is intentional. Never normalize this reflected field name.
        class_id(manager:GetPropertyValue("FPSMission ID"), classes.fps, "FPSMission ID")
        if expired() then return "PARTIAL", "soft_budget_before_lobby_info" end
        alive()
        local info = manager:GetPropertyValue("QPLobbyMissionInfo")
        if info == nil or info:type() ~= "UScriptStruct" or not info:IsValid()
            or not info:IsMappedToObject() or not info:IsMappedToProperty() then
            error("native lobby info is not a valid mapped UScriptStruct")
        end
        local property = info:GetProperty()
        if property == nil or property:GetFName():ToString() ~= "QPLobbyMissionInfo" then
            error("native lobby info mapped property mismatch")
        end
        if expired() then return "PARTIAL", "soft_budget_before_lobby_id" end
        alive()
        -- Same mapped field-index binding as .9 identity. No UObject methods on
        -- the struct wrapper. Returned ancestry checks the SDK's nested ID type.
        local selected = class_id(info.MissionID, classes.id, "QPLobbyMissionInfo.MissionID")
        if with_configuration and selected then
            local values = {}
            for _, entry in ipairs({{"Difficulty", 3}, {"UserDifficulty", 3}, {"LobbyVisibility", 2}}) do
                if expired() then return "PARTIAL", "soft_budget_before_lobby_configuration" end
                alive()
                local value = info[entry[1]]
                if math.type(value) ~= "integer" or value < 0 or value > entry[2] then
                    error("native lobby enum invalid: " .. entry[1])
                end
                values[#values + 1] = value
            end
            if expired() then return "PARTIAL", "soft_budget_after_lobby_configuration" end
            api.log(string.format("NATIVE_LOBBY_CONFIGURATION scenario_difficulty=%d user_difficulty=%d visibility=%d",
                values[1], values[2], values[3]))
            if values[3] ~= 2 then return "OBSERVED", "launch_context_requires_private_lobby" end
            if not valid(current) or not current:IsA(classes.last) then
                return "PARTIAL", "current_mission_not_a_valid_fps_mission"
            end
            local database = current:GetOuter()
            if not valid(database) or name(database:GetClass()) ~= "Class " .. database_path then
                return "OTHER_OWNER", "current_mission_outer_is_not_quickplay_database"
            end
            local instance = database:GetOuter()
            if not valid(instance) or name(instance:GetClass()) ~= "BlueprintGeneratedClass " .. instance_path then
                return "OTHER_OWNER", "quickplay_database_outer_is_not_game_instance"
            end
            if expired() then return "PARTIAL", "soft_budget_before_world" end
            alive()
            local world = owner:GetWorld()
            if not valid(world) or not same_object(world, instance:GetWorld()) then
                return "OTHER_OWNER", "gamestate_and_database_world_mismatch"
            end
            local world_class = world:GetClass()
            if not valid(world_class) or name(world_class) ~= "Class /Script/Engine.World" then
                return "OTHER_OWNER", "quickplay_world_class_mismatch"
            end
            local actor_class = class("/Script/Engine.Actor", "Class")
            if not actor_class then return "MISSING_CLASS", "actor_class_unavailable" end
            if not check_fields(classes.owner, {JobManager = "ObjectProperty"}, 80, expired, api.log, true)
                or not check_fields(world_class, {GameState = "ObjectProperty", OwningGameInstance = "ObjectProperty"},
                    64, expired, api.log, true)
                or not check_fields(actor_class, {Role = "ByteProperty"}, 128, expired, api.log, true) then
                return "PARTIAL", "launch_context_budget_or_field_limit"
            end
            alive()
            if not valid(world) or not same_object(world:GetPropertyValue("GameState"), owner)
                or not same_object(world:GetPropertyValue("OwningGameInstance"), instance)
                or not same_object(owner:GetPropertyValue("JobManager"), manager) then
                return "OTHER_OWNER", "launch_context_backlink_mismatch"
            end
            local role = owner:GetPropertyValue("Role")
            if math.type(role) ~= "integer" or role < 0 or role > 3 then error("invalid quickplay GameState Role") end
            local flags = {}
            for _, field in ipairs({"StartingMission", "ForceSinglePlayer", "DEBUG_CustomMission"}) do
                if expired() then return "PARTIAL", "soft_budget_before_launch_flags" end
                alive()
                flags[field] = manager:GetPropertyValue(field)
                if type(flags[field]) ~= "boolean" then error("invalid quickplay manager flag: " .. field) end
            end
            if expired() then return "PARTIAL", "soft_budget_after_launch_flags" end
            api.log("NATIVE_LAUNCH_CONTEXT world_and_manager=matched mission_outer=quickplay_database"
                .. " gamestate_role=" .. role .. " starting=" .. tostring(flags.StartingMission)
                .. " force_single_player=" .. tostring(flags.ForceSinglePlayer)
                .. " custom_mission=" .. tostring(flags.DEBUG_CustomMission))
        end
        return "OBSERVED", "descriptor_sample_complete"
    end
    api.log("NATIVE_BEGIN soft_budget_ms=50 max_field_callbacks=32 timing=lua_os_clock")
    local ok, status, reason = pcall(inspect)
    if not ok then
        reason = tostring(status):sub(1, 512):gsub("[%c]", " ")
        status = "ERROR"
    end
    api.log(string.format("NATIVE_END status=%s reason=%s reported_ms=%.1f",
        status, reason, (api.clock() - started) * 1000))
    if not ok then error(reason, 0) end
    return status, reason
end

function M.capture(api)
    return capture(api, false)
end

function M.capture_configuration(api)
    return capture(api, true)
end

return M
