-- Read-only POC 03 world and network-driver evidence. capture(api) -> status.
-- api: first(short), find(path), clock() in seconds, log(string).
-- Run in a scheduled game-thread callback. All wrappers stay callback-local.
-- Absence and budget limits are explicit. Schema/read failures stop the batch.
-- Driver and connection presence alone do not establish ENetMode or joinability.
-- capture_with_standalone(api) adds one guarded read-only Kismet query.
local M = {}
local instance_class = "BlueprintGeneratedClass /Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C"
local engine_path = "/Script/Engine.GameEngine"
local world_path = "/Script/Engine.World"
local driver_path = "/Script/Engine.NetDriver"
local connection_path = "/Script/Engine.NetConnection"
local kismet_path = "/Script/Engine.KismetSystemLibrary"
local default_kismet_path = "/Script/Engine.Default__KismetSystemLibrary"
local standalone_path = kismet_path .. ":IsStandalone"
local budget_exceeded = {}

local function valid(object)
    return object ~= nil and object:IsValid()
end

local function name(object)
    assert(valid(object), "world network object invalid")
    local value = object:GetFullName()
    assert(type(value) == "string" and #value <= 1024 and not value:find("[%c]")
        and not value:find("Default__", 1, true), "invalid world network object name")
    return value
end

local function class(api, path, budget)
    budget()
    local result = api.find(path)
    budget()
    assert(name(result) == "Class " .. path, "world network class mismatch: " .. path)
    return result
end

local function pointers(declaring_class, fields, expired, budget)
    local found, count = {}, 0
    for _ in pairs(fields) do count = count + 1 end
    local checked = 0
    declaring_class:ForEachProperty(function(property)
        if checked >= 64 or expired() then return true end
        checked = checked + 1
        local key = property:GetFName():ToString()
        if fields[key] then
            assert(not found[key], "duplicate world network property: " .. key)
            assert(property:GetClass():GetFName():ToString() == "ObjectProperty",
                "world network property type mismatch: " .. key)
            found[key], count = true, count - 1
            if count == 0 then return true end
        end
        return nil
    end)
    budget()
    assert(count == 0, "world network pointer metadata absent within field limit")
end

local function read(object, field, budget)
    budget()
    assert(valid(object), "world network owner expired before " .. field)
    local result = object:GetPropertyValue(field)
    budget()
    return result
end

local function capture_standalone(api, instance, world, budget)
    budget()
    local fn = api.find(standalone_path)
    budget()
    if not valid(fn) then return "PARTIAL", "standalone_function_unavailable" end
    assert(fn:type() == "UFunction" and name(fn) == "Function " .. standalone_path,
        "standalone function identity mismatch")
    assert(valid(fn), "standalone function expired before owner read")
    local owner = fn:GetOuter()
    assert(name(owner) == "Class " .. kismet_path, "standalone function owner mismatch")
    budget()
    assert(valid(fn) and valid(owner), "standalone function metadata expired")
    assert(fn:GetFunctionFlags() == 0x14022401, "standalone function flags changed")

    -- Look up an existing CDO. GetCDO can construct an object if it is absent.
    budget()
    local cdo = api.find(default_kismet_path)
    budget()
    if not valid(cdo) then return "PARTIAL", "standalone_default_object_unavailable" end
    assert(cdo:GetFullName() == "KismetSystemLibrary " .. default_kismet_path,
        "standalone default object identity mismatch")
    assert(valid(cdo) and name(cdo:GetClass()) == "Class " .. kismet_path,
        "standalone default object class mismatch")

    -- StaticFindObject supplies an unbound UFunction. The first argument is
    -- the calling object. The already-qualified GameInstance is the one input.
    budget()
    assert(valid(fn) and valid(cdo) and valid(instance) and valid(world),
        "standalone query object lifetime changed")
    local standalone = fn(cdo, instance)
    budget()
    assert(type(standalone) == "boolean", "standalone query did not yield a boolean")
    api.log("WORLD_NETWORK_STANDALONE value=" .. tostring(standalone))
    return "OBSERVED", "qualified_world_standalone_query"
end

local function capture(api, standalone_query)
    local started = api.clock()
    local function expired()
        return (api.clock() - started) * 1000 >= 50
    end
    local function budget()
        if expired() then error(budget_exceeded, 0) end
    end

    local function inspect()
        budget()
        local instance = api.first("BP_MultiplayerGameInstance_C")
        budget()
        if not valid(instance) then return "NO_INSTANCE", "no_valid_first_candidate" end
        assert(name(instance:GetClass()) == instance_class, "world network instance class mismatch")
        local instance_name = name(instance)
        local engine_type = class(api, engine_path, budget)
        assert(valid(instance), "world network instance expired before outer read")
        local engine = instance:GetOuter()
        if not valid(engine) or not engine:IsA(engine_type) then
            return "OTHER_OWNER", "instance_outer_is_not_game_engine"
        end
        pointers(engine_type, {GameInstance = true}, expired, budget)
        local current = read(engine, "GameInstance", budget)
        if not valid(current) or name(current) ~= instance_name then
            return "OTHER_OWNER", "game_engine_instance_mismatch"
        end

        budget()
        assert(valid(instance), "world network instance expired before world lookup")
        local world = instance:GetWorld()
        budget()
        if not valid(world) then return "NO_WORLD", "game_instance_has_no_valid_world" end
        local world_name = name(world)
        local world_type = world:GetClass()
        assert(name(world_type) == "Class " .. world_path, "world network world class mismatch")
        pointers(world_type, {OwningGameInstance = true, NetDriver = true}, expired, budget)
        local owner = read(world, "OwningGameInstance", budget)
        if not valid(owner) or name(owner) ~= instance_name then
            return "OTHER_OWNER", "world_instance_mismatch"
        end
        local driver = read(world, "NetDriver", budget)
        if not valid(driver) then
            budget()
            api.log("WORLD_NETWORK_SAMPLE world=" .. world_name .. " driver=null_or_invalid")
            if standalone_query then return capture_standalone(api, instance, world, budget) end
            return "OBSERVED", "qualified_world_driver_unavailable"
        end

        local driver_type = class(api, driver_path, budget)
        assert(valid(driver) and driver:IsA(driver_type), "world network driver class mismatch")
        local driver_class_name = name(driver:GetClass())
        pointers(driver_type, {World = true, ServerConnection = true}, expired, budget)
        local driver_world = read(driver, "World", budget)
        if not valid(driver_world) or name(driver_world) ~= world_name then
            return "OTHER_OWNER", "driver_world_mismatch"
        end
        local connection = read(driver, "ServerConnection", budget)
        local connected = valid(connection)
        if connected then
            local connection_type = class(api, connection_path, budget)
            assert(valid(connection) and connection:IsA(connection_type), "world network connection class mismatch")
        end
        budget()
        api.log("WORLD_NETWORK_SAMPLE world=" .. world_name .. " driver_class=" .. driver_class_name
            .. " server_connection=" .. (connected and "present" or "null_or_invalid"))
        if standalone_query then return capture_standalone(api, instance, world, budget) end
        return "OBSERVED", "qualified_world_and_driver"
    end

    local ok, status, reason = pcall(inspect)
    if not ok then
        if status == budget_exceeded then
            status, reason = "PARTIAL", "soft_budget"
        else
            reason = type(status) == "string" and status:sub(1, 512):gsub("[%c]", " ")
                or ("non_string_error_" .. type(status))
            status = "ERROR"
        end
    end
    api.log(string.format("WORLD_NETWORK_END status=%s reason=%s reported_ms=%.1f",
        status, reason, (api.clock() - started) * 1000))
    if status == "ERROR" then error(reason, 0) end
    return status
end

function M.capture(api)
    return capture(api, false)
end

function M.capture_with_standalone(api)
    return capture(api, true)
end

return M
