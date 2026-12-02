-- capture(job, api, expired, selected?) -> status, reason.
-- Called only on scheduled game callback with freshly validated owned job. No
-- wrapper escapes. SDK supplies schema; reflected StructProperty and returned
-- UClass ancestry are checked. A true flag sampled from this job in the same
-- callback enables the selected MoneyMaking mission descriptor.
local M = {}
local money_path = "/Script/Common_Data.META_MoneyMaking"
local id_path = "/Script/PaybackDefinitions.META_MissionID"
local save_field = "m_MoneyMakingMissionSave"
local scalar_fields = {
    {field = "Difficulty", key = "scenario_difficulty", kind = "byte"},
    {field = "UserDifficulty", key = "user_difficulty", kind = "byte"},
    {field = "GangsterTier", key = "gangster_tier", kind = "byte"},
    {field = "SWATTier", key = "swat_tier", kind = "byte"},
    {field = "WantedStars", key = "wanted_stars", kind = "int32"},
    {field = "CurrentIntelMultiplier", key = "intel_multiplier", kind = "float"}
}
local function name(object)
    local value = object:GetFullName()
    if type(value) ~= "string" or #value > 1024 then error("invalid identity name") end
    if value:find("Default__", 1, true) then error("default identity rejected") end
    return value:gsub("[%c]", " ")
end
local function valid(object) return object ~= nil and object:IsValid() end
local function mapped(value, field)
    assert(value ~= nil and value:type() == "UScriptStruct" and value:IsValid()
        and value:IsMappedToObject() and value:IsMappedToProperty(), "unmapped mission struct: " .. field)
    local property = value:GetProperty()
    assert(property ~= nil and property:GetFName():ToString() == field, "mission struct mapping mismatch: " .. field)
    return value
end

local function encode_number(value, target)
    if target.kind == "float" then
        assert(type(value) == "number" and value == value and math.abs(value) < math.huge,
            "invalid mission float: " .. target.field)
        return (string.format("%.9g", value):gsub(",", "."))
    end
    local minimum = target.kind == "byte" and 0 or -2147483648
    local maximum = target.kind == "byte" and 255 or 2147483647
    assert(math.type(value) == "integer" and value >= minimum and value <= maximum,
        "invalid mission integer: " .. target.field)
    return tostring(value)
end

local function read_tag(container, field, job, expired)
    if expired() then return nil, "mission_descriptor_soft_budget_before_" .. field end
    assert(valid(job), "job invalid before descriptor tag read")
    local tag = mapped(container[field], field)
    if expired() then return nil, "mission_descriptor_soft_budget_after_" .. field end
    assert(valid(job), "job invalid before descriptor tag name read")
    local tag_name = tag.TagName
    assert(tag_name ~= nil and type(tag_name.ToString) == "function", "mission tag name wrapper mismatch: " .. field)
    local name = tag_name:ToString()
    if expired() then return nil, "mission_descriptor_soft_budget_after_" .. field .. "_name" end
    assert(type(name) == "string" and #name <= 256 and name:match("^[A-Za-z0-9_.%-]+$"), "invalid mission tag: " .. field)
    return name == "None" and "null" or ('"' .. name .. '"')
end

local function capture_tile(job, save, path, api, expired)
    if expired() then return "PARTIAL", "mission_descriptor_soft_budget_before_tile" end
    assert(valid(job), "job invalid before mission tile read")
    local tile = mapped(save.MissionOnTileInfo, "MissionOnTileInfo")
    local tag, reason = read_tag(tile, "OwningTileTag", job, expired)
    if tag == nil then return "PARTIAL", reason end
    assert(valid(job), "job invalid before mission tile position read")
    local position = tile.TilePositionIndex
    if expired() then return "PARTIAL", "mission_descriptor_soft_budget_after_tile_position" end
    local index = encode_number(position, {field = "TilePositionIndex", kind = "int32"})
    assert(valid(job), "job invalid before mission tile random-event read")
    local random = tile.IsRandomEvent
    if expired() then return "PARTIAL", "mission_descriptor_soft_budget_after_tile_random_event" end
    assert(type(random) == "boolean", "invalid mission tile random-event flag")
    api.log(string.format(
        'MISSION_TILE_JSON {"schema":1,"definition_path":"%s","tile_tag":%s,"tile_position_index":%s,"is_random_event":%s}',
        path, tag, index, tostring(random)))
    return "OBSERVED", "mission_descriptor_and_tile_read_launch_mapping_unverified"
end

local function capture_descriptor(job, save, definition_name, api, expired)
    local path = definition_name:match("^%S+ (/[A-Za-z0-9_./%-]+)$")
    assert(path ~= nil, "invalid mission definition path for descriptor")
    local fields = {'"schema":1', '"definition_path":"' .. path .. '"'}
    for _, target in ipairs(scalar_fields) do
        if expired() then return "PARTIAL", "mission_descriptor_soft_budget_before_" .. target.field end
        assert(valid(job), "job invalid before descriptor scalar read")
        local value = save[target.field]
        if expired() then return "PARTIAL", "mission_descriptor_soft_budget_after_" .. target.field end
        fields[#fields + 1] = '"' .. target.key .. '":' .. encode_number(value, target)
    end
    local loot, reason = read_tag(save, "SelectedLoot", job, expired)
    if loot == nil then return "PARTIAL", reason end
    fields[#fields + 1] = '"selected_loot_tag":' .. loot
    api.log("MISSION_JSON {" .. table.concat(fields, ",") .. "}")
    return capture_tile(job, save, path, api, expired)
end

function M.capture(job, api, expired, selected)
    local function class(path)
        local result = api.find(path)
        if not valid(result) or name(result) ~= "Class " .. path then error("identity class lookup mismatch: " .. path) end
        return result
    end
    local money = class(money_path)
    if expired() then return "PARTIAL", "identity_soft_budget" end
    if not job:IsA(money) then return "UNSUPPORTED_JOB", "identity_implemented_for_money_making_only" end
    local base_id = class(id_path)
    if expired() then return "PARTIAL", "identity_soft_budget" end
    local found, callbacks, truncated = false, 0, false
    money:ForEachProperty(function(property)
        callbacks = callbacks + 1
        if callbacks > 16 or expired() then truncated = true; return true end
        if property:GetFName():ToString() == save_field then
            if found then error("duplicate identity struct field") end
            if property:GetClass():GetFName():ToString() ~= "StructProperty" then error("identity field is not StructProperty") end
            found = true
            api.log("IDENTITY_FIELD owner=" .. money_path .. " name=" .. save_field .. " base_type=StructProperty")
        end
        return nil
    end)
    if truncated or expired() then return "PARTIAL", "identity_soft_budget_or_field_limit" end
    if not found then error("identity save field missing") end
    if not valid(job) then error("identity job invalid before struct read") end
    local save = mapped(job:GetPropertyValue(save_field), save_field)
    if expired() then return "PARTIAL", "identity_soft_budget_before_id" end
    -- Verified UScriptStruct __index binding; there is no UObject-style getter.
    -- SDK declares inherited MissionID. Do not enumerate inherited UObject/UStruct
    -- methods on the local struct wrapper or attempt native offsets.
    if not valid(job) then error("identity job invalid before ID read") end
    local id = save.MissionID
    if not valid(id) then return "NO_MISSION_ID", "null_or_invalid_id_class" end
    if not id:IsClass() or not id:IsChildOf(base_id) then error("MissionID is not expected subclass UClass") end
    local definition_name = name(id)
    api.log("IDENTITY_ID path=" .. definition_name .. " source=" .. save_field .. ".MissionID")
    if selected == true then return capture_descriptor(job, save, definition_name, api, expired) end
    if selected == false then api.log("MISSION_DESCRIPTOR_SKIPPED reason=job_not_selected") end
    return "OBSERVED", "id_class_read_not_fps_launch_descriptor"
end
return M
