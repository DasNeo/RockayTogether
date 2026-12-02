-- POC 02 probe. Each capture function returns status, reason.
-- api: first(short), find(path), clock() in seconds, log(string).
-- Call from a scheduled game-thread stage. Wrappers stay callback-local.
-- Day/balance emits JSON. Crew logs lengths. Preparation logs cached and paperdoll character IDs.
-- Career cache emits presence and equality only. The revisit probe temporarily
-- retains one private Lua string within this process. It writes no identifiers.
-- Absence and budget limits return status. Schema, ownership and read errors
-- log an ERROR and throw to stop the batch. No game UFunctions or state writes.
local M = {}
local owner_short = "BP_MetaGameMode_C"
local owner_class = "BlueprintGeneratedClass /Game/CrimeBossMeta/Core/MainMenu/BP_MetaGameMode.BP_MetaGameMode_C"
local meta_level = "/Game/00_Main/Maps/MetaGame/MetaMenu/MetaMenu.MetaMenu:PersistentLevel."
local owner_prefix = owner_short .. " " .. meta_level
local component_package = "BlueprintGeneratedClass /Game/CrimeBossMeta/Core/MainMenu/Managers/"
local finance_base = "/Script/CrimeBossMeta.META_FinancialManagerComponent"
local crew_target = {component = "BP_CrewManagerComponent", base = "/Script/CrimeBossMeta.META_CrewManagerComponent"}
local crew_fields = {"CrewHeisters", "HeistersOnJob"}
local state_short = "BP_GameState_MetaMenu_C"
local state_class = "BlueprintGeneratedClass /Game/00_Main/Core/GameModes/BP_GameState_MetaMenu.BP_GameState_MetaMenu_C"
local game_instance_class = "BlueprintGeneratedClass /Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C"
local save_manager_class = "Class /Script/Common_Save.IGS_SaveManager"
local career_cache = {
    pointer = "CachedCareerSave", class = "Class /Script/Common_Save.IGS_PaybackSaveGameCareer", field = "SaveData_Career"
}
local comparison_caches = {
    {family = "account", pointer = "CachedAccountSave", class = "Class /Script/Common_Save.IGS_PaybackSaveGameAccount",
        field = "SaveData_Account"},
    {family = "quickplay", pointer = "CachedQuickplaySave", class = "Class /Script/Common_Save.IGS_PaybackSaveGameQuickplay",
        field = "SaveData_Quickplay"}
}
-- The cooked UI exports use the UMG metaclass. The game state uses the Engine metaclass.
local menu_class = "WidgetBlueprintGeneratedClass /Game/00_Main/Maps/MetaGame/MetaMenu/Base/UMG_MetaMenuBase.UMG_MetaMenuBase_C"
local selection_field = "UMG_MetaMenu_HeisterSelection"
local prep_class = "WidgetBlueprintGeneratedClass /Game/00_Main/Maps/MetaGame/MetaMenu/HeisterScreens/UMG_MetaMenu_HeisterSelection.UMG_MetaMenu_HeisterSelection_C"
local slot_class = "WidgetBlueprintGeneratedClass /Game/00_Main/Maps/Menu/UMG_PlayerSlotWidget.UMG_PlayerSlotWidget_C"
local menu_slot_class = "BlueprintGeneratedClass /Game/00_Main/Maps/Menu/BP_MenuSlot.BP_MenuSlot_C"
local paperdoll_base_path = "/Game/00_Main/Blueprints/PaperDolls/BP_MenuPaperdollSlot.BP_MenuPaperdollSlot_C"
local paperdoll_base_class = "BlueprintGeneratedClass " .. paperdoll_base_path
local paperdoll_campaign_class = "BlueprintGeneratedClass /Game/00_Main/Blueprints/PaperDolls/BP_MetaMenuPaperdollSlot.BP_MetaMenuPaperdollSlot_C"
local unknown_character_id = 255
local slot_fields = {"PlayerSlotWidget1", "PlayerSlotWidget2", "PlayerSlotWidget3", "PlayerSlotWidget4"}
local slot_types = {
    PlayerSlotWidget1 = "ObjectProperty", PlayerSlotWidget2 = "ObjectProperty",
    PlayerSlotWidget3 = "ObjectProperty", PlayerSlotWidget4 = "ObjectProperty"
}
local targets = {
    {component = "BP_DailyManagerComponent", field = "CurrentDay", key = "day"},
    {component = "BP_FinanceManagerComponent", field = "Balance", key = "balance", base = finance_base}
}
local owner_fields = {
    BP_DailyManagerComponent = "ObjectProperty",
    BP_FinanceManagerComponent = "ObjectProperty"
}

local function valid(object)
    return object ~= nil and object:IsValid()
end

local function object_name(object)
    local name = object:GetFullName()
    assert(type(name) == "string" and #name <= 1024 and not name:find("[%c]"), "invalid campaign object name")
    assert(not name:find("Default__", 1, true), "campaign default object rejected")
    return name
end

local function is_in_meta_level(name, short, prefix)
    return name:sub(1, #prefix) == prefix and name:sub(#prefix + 1):match("^" .. short .. "_%d+$") ~= nil
end

local function class_name(object)
    local class = object:GetClass()
    assert(valid(class), "campaign object class invalid")
    return object_name(class), class
end

local function widget_is_owned_by(widget, parent_name)
    local outer = widget:GetOuter()
    if valid(outer) and class_name(outer) == "Class /Script/UMG.WidgetTree" then
        outer = outer:GetOuter()
    end
    return valid(outer) and object_name(outer) == parent_name
end

local function inspect_fields(class, expected, limit, expired, log, stop_when_found)
    local class_name = object_name(class)
    local found, checked, truncated = {}, 0, false
    class:ForEachProperty(function(property)
        if checked >= limit or expired() then
            truncated = true
            return true
        end
        checked = checked + 1
        local name = property:GetFName():ToString()
        if expected[name] ~= nil then
            local kind = property:GetClass():GetFName():ToString()
            assert(not found[name], "duplicate campaign field: " .. name)
            assert(kind == expected[name], "campaign field type mismatch: " .. name)
            found[name] = true
            log("CAMPAIGN_FIELD class=" .. class_name .. " name=" .. name .. " base_type=" .. kind)
            if stop_when_found then
                -- Large Blueprint classes can exhaust the limit on unrelated
                -- fields after all requested metadata has been qualified.
                for field in pairs(expected) do
                    if not found[field] then return nil end
                end
                return true
            end
        end
        -- The 3.0.1 binding expects nil to continue and true to stop.
        return nil
    end)
    return found, truncated or expired()
end

local function inspect_owner(api, expired, expected)
    if expired() then return nil, "PARTIAL", "soft_budget" end
    local owner = api.first(owner_short)
    if expired() then return nil, "PARTIAL", "soft_budget_after_candidate" end
    if not valid(owner) then return nil, "NO_CAMPAIGN", "no_valid_first_candidate" end
    local name = object_name(owner)
    if not is_in_meta_level(name, owner_short, owner_prefix) then
        return nil, "OTHER_CONTEXT", "candidate_outside_observed_metamenu"
    end
    local class = owner:GetClass()
    assert(valid(class) and object_name(class) == owner_class, "campaign owner class mismatch")
    if expired() then return nil, "PARTIAL", "soft_budget_before_owner_metadata" end
    local fields, truncated = inspect_fields(class, expected, 64, expired, api.log)
    if truncated then return nil, "PARTIAL", "owner_field_limit_or_soft_budget" end
    api.log("CAMPAIGN_OWNER path=" .. name)
    return {object = owner, name = name, fields = fields}
end

local function owned_component(api, expired, root, target)
    local component_name = target.component
    if expired() then return nil, nil, "soft_budget_before_" .. component_name end
    if not root.fields[component_name] then
        api.log("CAMPAIGN_MISSING field=" .. component_name .. " reason=owner_property_absent")
        return nil
    end
    assert(valid(root.object), "campaign owner invalid before component read")
    local component = root.object:GetPropertyValue(component_name)
    if expired() then return nil, nil, "soft_budget_after_" .. component_name end
    if not valid(component) then
        api.log("CAMPAIGN_MISSING field=" .. component_name .. " reason=null_or_invalid_component")
        return nil
    end

    local component_class = component:GetClass()
    local expected_class = component_package .. component_name .. "." .. component_name .. "_C"
    assert(valid(component_class) and object_name(component_class) == expected_class,
        "campaign component class mismatch: " .. component_name)
    local outer = component:GetOuter()
    -- Match the full package/outer chain within this callback. The wrapper and
    -- its object name do not serve as campaign identity across callbacks.
    assert(valid(outer) and object_name(outer) == root.name,
        "campaign component outer mismatch: " .. component_name)

    local declaring_class = component_class
    if target.base ~= nil then
        if expired() then return nil, nil, "soft_budget_before_base_class" end
        declaring_class = api.find(target.base)
        if expired() then return nil, nil, "soft_budget_after_base_class" end
        if not valid(declaring_class) then
            api.log("CAMPAIGN_MISSING field=" .. (target.field or component_name) .. " reason=base_class_absent")
            return nil
        end
        assert(object_name(declaring_class) == "Class " .. target.base and component:IsA(declaring_class),
            "campaign component base class mismatch: " .. component_name)
    end
    return component, declaring_class
end

local function read_scalar(api, expired, root, target)
    local component, declaring_class, reason = owned_component(api, expired, root, target)
    if component == nil then return nil, reason end
    if expired() then return nil, "soft_budget_before_" .. target.field end
    local scalar, truncated = inspect_fields(declaring_class, {[target.field] = "IntProperty"}, 32, expired, api.log)
    if truncated then return nil, "scalar_field_limit_or_soft_budget:" .. target.field end
    if not scalar[target.field] then
        api.log("CAMPAIGN_MISSING field=" .. target.field .. " reason=scalar_property_absent")
        return nil
    end

    assert(valid(root.object) and valid(component), "campaign lifetime invalid before scalar read")
    local value = component:GetPropertyValue(target.field)
    if expired() then return nil, "soft_budget_after_" .. target.field end
    assert(math.type(value) == "integer" and value >= -2147483648 and value <= 2147483647,
        "campaign int32 result mismatch: " .. target.field)
    api.log(string.format("CAMPAIGN_VALUE field=%s value=%d", target.field, value))
    return value
end

local function capture_stage(api, label, inspect)
    local started = api.clock()
    local function expired()
        return (api.clock() - started) * 1000 >= 50
    end

    api.log(label .. "_BEGIN soft_budget_ms=50 owner_field_limit=64 component_field_limit=32 timing=lua_os_clock")
    local ok, status, reason = pcall(inspect, api, expired)
    if not ok then
        reason = tostring(status):sub(1, 512):gsub("[%c]", " ")
        status = "ERROR"
    end
    api.log(string.format("%s_END status=%s reason=%s reported_ms=%.1f",
        label, status, reason, (api.clock() - started) * 1000))
    if not ok then error(reason, 0) end
    return status, reason
end

local function inspect_scalars(api, expired)
    local root, status, reason = inspect_owner(api, expired, owner_fields)
    if root == nil then return status, reason end
    local values = {}
    for _, target in ipairs(targets) do
        local value, budget_limit = read_scalar(api, expired, root, target)
        if budget_limit then return "PARTIAL", budget_limit end
        values[target.key] = value
    end
    if expired() then return "PARTIAL", "soft_budget_before_snapshot" end
    if values.day == nil or values.balance == nil then return "PARTIAL", "missing_day_or_balance" end
    api.log(string.format('CAMPAIGN_JSON {"schema":1,"day":%d,"balance":%d}', values.day, values.balance))
    return "OBSERVED", "day_and_balance_read"
end

local function inspect_crew(api, expired)
    local root, status, reason = inspect_owner(api, expired, {[crew_target.component] = "ObjectProperty"})
    if root == nil then return status, reason end
    local component, class, budget_limit = owned_component(api, expired, root, crew_target)
    if component == nil then return "PARTIAL", budget_limit or "crew_component_unavailable" end
    if expired() then return "PARTIAL", "soft_budget_before_crew_fields" end
    local fields, truncated = inspect_fields(class, {CrewHeisters = "ArrayProperty", HeistersOnJob = "ArrayProperty"},
        32, expired, api.log)
    if truncated then return "PARTIAL", "crew_field_limit_or_soft_budget" end

    local complete = true
    for _, field in ipairs(crew_fields) do
        if expired() then return "PARTIAL", "soft_budget_before_" .. field end
        if fields[field] then
            assert(valid(root.object) and valid(component), "campaign lifetime invalid before array read")
            local array = component:GetPropertyValue(field)
            if expired() then return "PARTIAL", "soft_budget_after_" .. field end
            assert(array ~= nil and array:type() == "TArray" and array:IsValid(), "invalid crew array wrapper: " .. field)
            if expired() then return "PARTIAL", "soft_budget_before_count_" .. field end
            assert(valid(root.object) and valid(component), "campaign lifetime invalid before array count")
            -- Only read the length. The pinned numeric indexing path can grow an
            -- array, and the iterator has an upstream lifetime warning.
            local count = array:GetArrayNum()
            if expired() then return "PARTIAL", "soft_budget_after_count_" .. field end
            assert(math.type(count) == "integer" and count >= 0 and count <= 2147483647,
                "invalid crew array count: " .. field)
            api.log(string.format("CREW_COUNT field=%s value=%d", field, count))
        else
            complete = false
            api.log("CAMPAIGN_MISSING field=" .. field .. " reason=array_property_absent")
        end
    end
    if not complete then return "PARTIAL", "crew_field_missing" end
    return "OBSERVED", "array_lengths_read_pending_ui_comparison"
end

local function read_menu_slot(expired, entry, world_name)
    assert(valid(entry.widget), "preparation slot invalid before reading MenuSlot")
    local actor = entry.widget:GetPropertyValue("MenuSlot")
    if expired() then return nil, "soft_budget_after_menu_slot_read" end
    if not valid(actor) then return nil, "menu_slot_absent" end
    local actor_name = class_name(actor)
    assert(actor_name == menu_slot_class, "preparation menu slot class mismatch: actual=" .. actor_name)
    if expired() then return nil, "soft_budget_before_slot_world" end
    local world = actor:GetWorld()
    if expired() then return nil, "soft_budget_after_slot_world" end
    if not valid(world) or object_name(world) ~= world_name then return nil, "slot_world_mismatch" end
    return actor
end

local function read_paperdoll_id(api, expired, entry, actor, world_name, seen)
    if expired() then return nil, "soft_budget_before_paperdoll" end
    assert(valid(entry.widget), "preparation slot invalid before paperdoll read")
    local paperdoll = entry.widget:GetPropertyValue("PaperdollSlot")
    if expired() then return nil, "soft_budget_after_paperdoll" end
    if not valid(paperdoll) then return nil, "paperdoll_absent" end
    local name = class_name(paperdoll)
    assert(name == paperdoll_campaign_class or name == paperdoll_base_class,
        "preparation paperdoll class mismatch: actual=" .. name)
    if expired() then return nil, "soft_budget_before_paperdoll_world" end
    local world = paperdoll:GetWorld()
    if expired() then return nil, "soft_budget_after_paperdoll_world" end
    if not valid(world) or object_name(world) ~= world_name then return nil, "paperdoll_world_mismatch" end
    local instance_name = object_name(paperdoll)
    assert(not seen[instance_name], "preparation paperdoll reference repeated")
    seen[instance_name] = true
    if expired() then return nil, "soft_budget_before_paperdoll_base" end
    local base = api.find(paperdoll_base_path)
    if expired() then return nil, "soft_budget_after_paperdoll_base" end
    if not valid(base) then return nil, "paperdoll_base_absent" end
    assert(object_name(base) == paperdoll_base_class and valid(paperdoll) and paperdoll:IsA(base),
        "preparation paperdoll base mismatch")
    -- The campaign instance is a Blueprint subclass. Enumerate the declared
    -- fields on the qualified base and read their values from the instance.
    local fields, truncated = inspect_fields(base, {["Menu Slot"] = "ObjectProperty", CurrentHeisterData = "StructProperty"},
        64, expired, api.log, true)
    if truncated then return nil, "paperdoll_field_limit_or_soft_budget" end
    if not fields["Menu Slot"] or not fields.CurrentHeisterData then return nil, "paperdoll_fields_absent" end

    -- The campaign paperdoll may omit this backlink. The owned widget still
    -- supplies the direct reference. Distinguish this from a corroborated link
    -- and skip the candidate if a valid backlink points elsewhere.
    assert(valid(paperdoll) and valid(actor), "preparation lifetime invalid before paperdoll backlink")
    local linked_slot = paperdoll:GetPropertyValue("Menu Slot")
    if expired() then return nil, "soft_budget_after_paperdoll_backlink" end
    local backlink = "unavailable"
    if valid(linked_slot) then
        if object_name(linked_slot) ~= object_name(actor) then return nil, "paperdoll_menu_slot_mismatch" end
        backlink = "matched"
    end
    assert(valid(paperdoll), "preparation paperdoll invalid before heister data read")
    local info = paperdoll:GetPropertyValue("CurrentHeisterData")
    if expired() then return nil, "soft_budget_after_heister_data" end
    assert(info ~= nil and info:type() == "UScriptStruct" and info:IsValid()
        and info:IsMappedToObject() and info:IsMappedToProperty(), "preparation heister data is not mapped")
    local property = info:GetProperty()
    assert(property ~= nil and property:GetFName():ToString() == "CurrentHeisterData", "preparation heister data mapping mismatch")
    if expired() then return nil, "soft_budget_before_character_id" end
    assert(valid(paperdoll), "preparation paperdoll invalid before ID read")
    local id = info.CharacterID
    if expired() then return nil, "soft_budget_after_character_id" end
    assert(math.type(id) == "integer" and id >= 0 and id <= 255, "invalid preparation character ID")
    if id ~= entry.id then return nil, "character_id_cache_mismatch" end
    assert(valid(paperdoll), "preparation paperdoll invalid before generic ID read")
    local generic_id = info.UniqGenericId
    if expired() then return nil, "soft_budget_after_generic_id" end
    assert(math.type(generic_id) == "integer" and generic_id >= -2147483648 and generic_id <= 2147483647,
        "invalid preparation generic ID")
    return generic_id, backlink
end

local function inspect_slot_characters(api, expired, state, slot_type, selected)
    if #selected == 0 then return end
    local fields, truncated = inspect_fields(slot_type, {MenuSlot = "ObjectProperty", PaperdollSlot = "ObjectProperty"},
        32, expired, api.log, true)
    if truncated or not fields.MenuSlot or not fields.PaperdollSlot then
        local reason = truncated and "slot_field_limit_or_soft_budget" or "slot_actor_fields_absent"
        api.log("PREP_CHARACTERS_MISSING reason=" .. reason)
        return
    end
    assert(valid(state), "preparation gamestate invalid before world check")
    local world = state:GetWorld()
    if expired() or not valid(world) then
        api.log("PREP_CHARACTERS_MISSING reason=" .. (expired() and "soft_budget_after_gamestate_world" or "no_gamestate_world"))
        return
    end
    assert(class_name(world) == "Class /Script/Engine.World", "invalid preparation gamestate world class")
    local world_name = object_name(world)
    local seen_paperdolls, candidates = {}, {}
    for _, entry in ipairs(selected) do
        if expired() then api.log("PREP_CHARACTERS_MISSING reason=soft_budget_before_menu_slot"); return end
        local actor, reason = read_menu_slot(expired, entry, world_name)
        local generic_id
        if actor ~= nil then
            generic_id, reason = read_paperdoll_id(api, expired, entry, actor, world_name, seen_paperdolls)
        end
        if generic_id ~= nil then
            candidates[#candidates + 1] = string.format(
                "PREP_CHARACTER slot=%d source=CurrentHeisterData character_id=%d generic_id=%d backlink=%s",
                entry.index, entry.id, generic_id, reason)
        else
            api.log(string.format("PREP_CHARACTER_MISSING slot=%d reason=%s", entry.index, reason))
        end
    end
    -- Hold primitive rows until all populated widgets have been checked for aliases.
    if not expired() then
        for _, candidate in ipairs(candidates) do api.log(candidate) end
    end
end

local function campaign_game_state(api, expired)
    if expired() then return nil, "PARTIAL", "soft_budget" end
    local state = api.first(state_short)
    if expired() then return nil, "PARTIAL", "soft_budget_after_gamestate_lookup" end
    if not valid(state) then return nil, "NO_CAMPAIGN", "no_meta_gamestate" end
    if not is_in_meta_level(object_name(state), state_short, state_short .. " " .. meta_level) then
        return nil, "OTHER_CONTEXT", "gamestate_outside_observed_metamenu"
    end
    local state_name, state_type = class_name(state)
    assert(state_name == state_class, "campaign gamestate class mismatch")
    return state, state_type
end

local function read_private_string(field, read)
    -- Keep execution errors from the value and conversion wrappers out of the log.
    local ok, raw = pcall(function()
        local value = read()
        assert(value ~= nil and value:type() == "FString")
        return value:ToString()
    end)
    assert(ok and type(raw) == "string" and #raw <= 1024 and not raw:find("[%c]"),
        "invalid career string wrapper or value: " .. field)
    return raw
end

local function read_cached_struct(api, expired, manager, target)
    if expired() then return nil, nil, "soft_budget_before_cache" end
    assert(valid(manager), "save manager invalid before cache read")
    local cache = manager:GetPropertyValue(target.pointer)
    if expired() then return nil, nil, "soft_budget_after_cache" end
    if not valid(cache) then return nil, nil, "cache_absent" end
    local cache_name, cache_type = class_name(cache)
    assert(cache_name == target.class, "save cache class mismatch: " .. target.pointer)
    if expired() then return nil, nil, "soft_budget_before_save_fields" end
    local fields, truncated = inspect_fields(cache_type, {[target.field] = "StructProperty"}, 16, expired, api.log, true)
    if truncated then return nil, nil, "cache_field_limit_or_soft_budget" end
    if not fields[target.field] then return nil, nil, "save_struct_field_absent" end
    assert(valid(cache) and valid(manager), "save cache lifetime invalid before struct read")
    local data = cache:GetPropertyValue(target.field)
    if expired() then return nil, nil, "soft_budget_after_save_data" end
    assert(data ~= nil and data:type() == "UScriptStruct" and data:IsValid()
        and data:IsMappedToObject() and data:IsMappedToProperty(), "save data is not mapped: " .. target.field)
    local property = data:GetProperty()
    assert(property ~= nil and property:GetFName():ToString() == target.field, "save data mapping mismatch: " .. target.field)
    return data, cache
end

local function compare_cached_ids(api, expired, manager, manager_type, career_id)
    if career_id == "" then api.log("CAREER_ID_COMPARE status=UNAVAILABLE reason=career_id_empty"); return end
    if expired() then api.log("CAREER_ID_COMPARE status=UNAVAILABLE reason=soft_budget_before_comparison"); return end
    local fields, truncated = inspect_fields(manager_type, {CachedAccountSave = "ObjectProperty", CachedQuickplaySave = "ObjectProperty"},
        32, expired, api.log, true)
    if truncated then api.log("CAREER_ID_COMPARE status=UNAVAILABLE reason=comparison_field_limit_or_soft_budget"); return end
    for _, target in ipairs(comparison_caches) do
        local prefix = "CAREER_ID_COMPARE family=" .. target.family
        if fields[target.pointer] then
            local data, cache, missing = read_cached_struct(api, expired, manager, target)
            if data == nil then
                api.log(prefix .. " status=UNAVAILABLE reason=" .. missing)
            elseif expired() then
                api.log(prefix .. " status=UNAVAILABLE reason=soft_budget_before_comparison_id")
            else
                assert(valid(cache), "save cache invalid before comparison ID read")
                local identifier = read_private_string(target.field .. ".MetaPersistentId", function() return data.MetaPersistentId end)
                if expired() then
                    api.log(prefix .. " status=UNAVAILABLE reason=soft_budget_after_comparison_id")
                elseif identifier == "" then
                    api.log(prefix .. " status=UNAVAILABLE reason=id_empty")
                else
                    api.log(prefix .. " status=" .. (identifier == career_id and "MATCH" or "DIFFERENT"))
                end
            end
        else
            api.log(prefix .. " status=UNAVAILABLE reason=cache_field_absent")
        end
    end
end

local function inspect_career_cache(api, expired, observe)
    local state, status, reason = campaign_game_state(api, expired)
    if state == nil then
        if observe and status == "NO_CAMPAIGN" then observe(api.log, "gap") end
        return status, reason
    end
    if expired() then return "PARTIAL", "soft_budget_before_world" end
    local world = state:GetWorld()
    if expired() then return "PARTIAL", "soft_budget_after_world" end
    if not valid(world) then return "PARTIAL", "world_absent" end
    local world_name, world_type = class_name(world)
    assert(world_name == "Class /Script/Engine.World", "career world class mismatch")
    local fields, truncated = inspect_fields(world_type, {OwningGameInstance = "ObjectProperty"}, 64, expired, api.log, true)
    if truncated then return "PARTIAL", "world_field_limit_or_soft_budget" end
    if not fields.OwningGameInstance then return "PARTIAL", "owning_instance_field_absent" end
    assert(valid(world) and valid(state), "career world lifetime invalid")
    local instance = world:GetPropertyValue("OwningGameInstance")
    if expired() then return "PARTIAL", "soft_budget_after_owning_instance" end
    if not valid(instance) then return "PARTIAL", "owning_instance_absent" end
    assert(class_name(instance) == game_instance_class, "career game instance class mismatch")
    if expired() then return "PARTIAL", "soft_budget_before_save_manager" end
    local manager = api.first("IGS_SaveManager")
    if expired() then return "PARTIAL", "soft_budget_after_save_manager" end
    if not valid(manager) then return "NO_SAVE_MANAGER", "manager_candidate_absent" end
    local manager_name, manager_type = class_name(manager)
    assert(manager_name == save_manager_class, "career save manager class mismatch")
    local owner = manager:GetOuter()
    if not valid(owner) or not valid(instance) or object_name(owner) ~= object_name(instance) then
        return "OTHER_OWNER", "manager_outside_world_game_instance"
    end
    fields, truncated = inspect_fields(manager_type, {CachedCareerSave = "ObjectProperty", CareerSlotName = "StrProperty"},
        32, expired, api.log, true)
    if truncated then return "PARTIAL", "manager_field_limit_or_soft_budget" end
    if not fields.CachedCareerSave or not fields.CareerSlotName then return "PARTIAL", "manager_fields_absent" end
    assert(valid(manager) and valid(instance), "career manager lifetime invalid")
    local data, cache, missing = read_cached_struct(api, expired, manager, career_cache)
    if data == nil then
        if missing == "cache_absent" then return "NO_CAREER_CACHE", "cached_career_absent" end
        return "PARTIAL", missing
    end
    if expired() then return "PARTIAL", "soft_budget_before_career_values" end
    assert(valid(cache) and valid(manager), "career cache invalid before metadata values")
    local filled = data.bIsFilled
    assert(type(filled) == "boolean", "invalid career filled flag")
    if expired() then return "PARTIAL", "soft_budget_after_filled_flag" end
    assert(valid(manager), "career manager invalid before configured slot read")
    local configured_slot = read_private_string("CareerSlotName", function() return manager:GetPropertyValue("CareerSlotName") end)
    if expired() then return "PARTIAL", "soft_budget_after_configured_slot" end
    assert(valid(cache), "career cache invalid before cached slot read")
    local cached_slot = read_private_string("SaveSlot", function() return data.SaveSlot end)
    if expired() then return "PARTIAL", "soft_budget_after_cached_slot" end
    assert(valid(cache), "career cache invalid before persistent ID read")
    local identifier = read_private_string("MetaPersistentId", function() return data.MetaPersistentId end)
    if expired() then return "PARTIAL", "soft_budget_after_persistent_id" end
    local slot_match = configured_slot ~= "" and cached_slot ~= "" and configured_slot == cached_slot
    api.log(string.format('CAREER_JSON {"schema":1,"filled":%s,"configured_slot_present":%s,"cached_slot_present":%s,"slot_match":%s,"persistent_id_present":%s}',
        tostring(filled), tostring(configured_slot ~= ""), tostring(cached_slot ~= ""), tostring(slot_match), tostring(identifier ~= "")))
    compare_cached_ids(api, expired, manager, manager_type, identifier)
    if observe and not expired() then observe(api.log, "career", filled and slot_match and identifier or "") end
    return "OBSERVED", "career_cache_fields_read_freshness_and_identity_unverified"
end

local function inspect_preparation(api, expired)
    local state, state_type, reason = campaign_game_state(api, expired)
    if state == nil then return state_type, reason end
    if expired() then return "PARTIAL", "soft_budget_before_gamestate_fields" end
    local fields, truncated = inspect_fields(state_type, {["Meta Menu Base"] = "ObjectProperty"}, 64, expired, api.log, true)
    if truncated then return "PARTIAL", "gamestate_field_limit_or_soft_budget" end
    if not fields["Meta Menu Base"] then return "PARTIAL", "menu_base_field_absent" end
    assert(valid(state), "preparation gamestate invalid before menu read")
    local menu = state:GetPropertyValue("Meta Menu Base")
    if expired() then return "PARTIAL", "soft_budget_after_menu_read" end
    if not valid(menu) then return "NO_PREPARATION", "no_menu_widget" end
    local menu_name, menu_type = class_name(menu)
    assert(menu_name == menu_class, "preparation menu class mismatch: actual=" .. menu_name)
    if expired() then return "PARTIAL", "soft_budget_before_menu_fields" end
    -- ActiveScreenWidget was invalid in all .5 samples, including preparation.
    -- The dedicated pointer can expose stale cache values outside preparation.
    fields, truncated = inspect_fields(menu_type, {[selection_field] = "ObjectProperty"}, 64, expired, api.log, true)
    if truncated then return "PARTIAL", "menu_field_limit_or_soft_budget" end
    if not fields[selection_field] then return "PARTIAL", "selection_widget_field_absent" end
    assert(valid(state) and valid(menu), "preparation menu lifetime invalid before screen read")
    local screen = menu:GetPropertyValue(selection_field)
    if expired() then return "PARTIAL", "soft_budget_after_selection_widget_read" end
    if not valid(screen) then return "NO_PREPARATION", "no_selection_widget" end
    local screen_name, screen_type = class_name(screen)
    assert(screen_name == prep_class, "preparation screen class mismatch: actual=" .. screen_name)
    assert(widget_is_owned_by(screen, object_name(menu)), "preparation screen outer mismatch")
    api.log("PREP_SCREEN class=" .. screen_name .. " source=" .. selection_field)

    if expired() then return "PARTIAL", "soft_budget_before_slot_fields" end
    fields, truncated = inspect_fields(screen_type, slot_types, 64, expired, api.log, true)
    if truncated then return "PARTIAL", "screen_field_limit_or_soft_budget" end
    for _, field in ipairs(slot_fields) do
        if not fields[field] then return "PARTIAL", "slot_pointer_field_absent:" .. field end
    end
    local expected_screen = object_name(screen)
    local count = 0
    local qualified_slot_type
    local seen_slots = {}
    local selected = {}
    for index, field in ipairs(slot_fields) do
        if expired() then return "PARTIAL", "soft_budget_before_slot_" .. index end
        assert(valid(state) and valid(menu) and valid(screen), "preparation screen lifetime invalid before slot read")
        local slot = screen:GetPropertyValue(field)
        if expired() then return "PARTIAL", "soft_budget_after_slot_" .. index end
        if valid(slot) then
            local actual_name, actual_class = class_name(slot)
            assert(actual_name == slot_class, "preparation slot class mismatch: " .. field .. " actual=" .. actual_name)
            local slot_name = object_name(slot)
            assert(not seen_slots[slot_name], "preparation slot pointer repeated: " .. field)
            seen_slots[slot_name] = true
            assert(widget_is_owned_by(slot, expected_screen), "preparation slot outer mismatch: " .. field)
            if expired() then return "PARTIAL", "soft_budget_before_cached_id_metadata" end
            if qualified_slot_type == nil then
                local id_fields, limited = inspect_fields(actual_class, {CachedCharacterID = "EnumProperty"}, 32,
                    expired, api.log, true)
                if limited then return "PARTIAL", "slot_field_limit_or_soft_budget" end
                if not id_fields.CachedCharacterID then return "PARTIAL", "cached_id_field_absent" end
                qualified_slot_type = actual_class
            end
            assert(valid(state) and valid(menu) and valid(screen) and valid(slot), "preparation slot lifetime invalid before ID read")
            local id = slot:GetPropertyValue("CachedCharacterID")
            if expired() then return "PARTIAL", "soft_budget_after_cached_id_read" end
            assert(math.type(id) == "integer" and id >= 0 and id <= 255, "preparation cached ID is not uint8")
            api.log(string.format("PREP_SLOT slot=%d cached_character_id=%d", index, id))
            if id ~= unknown_character_id then
                selected[#selected + 1] = {widget = slot, index = index, id = id}
            end
            count = count + 1
        else
            api.log("PREP_MISSING field=" .. field .. " reason=null_or_invalid_slot")
        end
    end
    if count < #slot_fields then return "PARTIAL", "missing_slot_widgets" end
    inspect_slot_characters(api, expired, state, qualified_slot_type, selected)
    return "OBSERVED", "cached_slot_ids_read_character_sampling_reported_separately"
end

function M.capture(api)
    return capture_stage(api, "CAMPAIGN", inspect_scalars)
end

function M.capture_crew(api)
    return capture_stage(api, "CREW", inspect_crew)
end

function M.capture_preparation(api)
    return capture_stage(api, "PREP", inspect_preparation)
end

local function capture_career(api, observe)
    return capture_stage(api, "CAREER", function(stage_api, expired)
        return inspect_career_cache(stage_api, expired, observe)
    end)
end

function M.capture_career(api)
    return capture_career(api)
end

-- Return a career stage with one local baseline. Only a qualified career
-- capture after a no-campaign observation can produce a comparison.
function M.new_career_probe()
    local baseline, saw_gap
    local function observe(log, event, identifier)
        if event == "gap" then
            if baseline ~= nil then
                saw_gap = true
                log("CAREER_REVISIT status=GAP_OBSERVED")
            end
            return
        end
        if identifier == "" then
            baseline, saw_gap = nil, false
            log("CAREER_REVISIT status=UNAVAILABLE reason=filled_matching_slot_or_id_missing")
        elseif baseline == nil then
            baseline, saw_gap = identifier, false
            log("CAREER_REVISIT status=BASELINE")
        elseif not saw_gap then
            log("CAREER_REVISIT status=WAITING_FOR_GAP")
        else
            local matches = identifier == baseline
            baseline, saw_gap = nil, false
            log("CAREER_REVISIT status=" .. (matches and "MATCH" or "DIFFERENT"))
        end
    end
    return function(api)
        local status, reason = capture_career(api, observe)
        if status ~= "OBSERVED" and status ~= "NO_CAMPAIGN" then
            baseline, saw_gap = nil, false
        end
        return status, reason
    end
end

return M
