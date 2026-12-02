-- Disposable POC 01 ownership/property probe. new(api) -> { request() }.
-- api: find(path), first(short), schedule(callback), clock()->os.clock seconds,
-- log(string). Optional inspect_job(job, api, expired, selected?) returns
-- status, reason. With include_selection it receives the validated flag from
-- the same callback. All wrappers stay callback-local.
-- Reads reflected CurrentJob and bIsSelected after metadata/type/outer guards. No UFunctions,
-- setters, arrays, polling or reference retention. Errors disable future requests.
local M = {}
local manager_path = "/Script/CrimeBossMeta.META_JobManagerComponent"
local owner_path = "/Script/CrimeBossMeta.META_BaseGameMode"
local mission_path = "/Script/Common_Data.META_BaseMission"

local function text(value)
    if type(value) ~= "string" or #value > 1024 then error("invalid diagnostic name") end
    return value:gsub("[%c]", " ")
end
local function valid(object)
    return object ~= nil and object:IsValid()
end
local function describe(object)
    local name = text(object:GetFullName())
    if name:find("Default__", 1, true) then error("default object rejected") end
    return name
end

function M.new(api, options)
    options = options or {}
    local pending, disabled, sequence = false, false, 0
    local function capture()
        sequence = sequence + 1
        local started = api.clock()
        local function expired() return (api.clock() - started) * 1000 >= 50 end
        local function inspect()
            local function class(path)
                if expired() then return nil end
                local object = api.find(path)
                if not valid(object) then error("missing class " .. path) end
                if describe(object) ~= "Class " .. path then error("class lookup mismatch") end
                return object
            end
            local manager_class = class(manager_path)
            if manager_class == nil then return "PARTIAL", "soft_budget" end
            local field_found, callbacks, truncated = false, 0, false
            manager_class:ForEachProperty(function(property)
                callbacks = callbacks + 1
                if callbacks > 32 or expired() then truncated = true; return true end
                local name = text(property:GetFName():ToString())
                if name == "CurrentJob" then
                    local kind = text(property:GetClass():GetFName():ToString())
                    if field_found then error("duplicate CurrentJob property") end
                    if kind ~= "ObjectProperty" then error("CurrentJob type mismatch: " .. kind) end
                    field_found = true
                    api.log("OWNED_FIELD owner=" .. manager_path .. " name=CurrentJob base_type=" .. kind)
                end
                -- Nil continuation avoids the reviewed 3.0.1 false-return stack bug.
                return nil
            end)
            if truncated or expired() then return "PARTIAL", "soft_budget_or_field_limit" end
            if not field_found then error("CurrentJob property missing") end
            local owner_class = class(owner_path)
            local mission_class = class(mission_path)
            if owner_class == nil or mission_class == nil or expired() then
                return "PARTIAL", "soft_budget"
            end
            local manager = api.first("META_JobManagerComponent")
            if not valid(manager) then return "NO_MANAGER", "no_valid_first_candidate" end
            if expired() then return "PARTIAL", "soft_budget" end
            if not manager:IsA(manager_class) then error("manager class mismatch") end
            local manager_name = describe(manager)
            local owner = manager:GetOuter()
            if not valid(owner) then error("manager outer invalid") end
            if not owner:IsA(owner_class) then error("manager outer class mismatch") end
            local owner_name = describe(owner)
            api.log("OWNED_MANAGER path=" .. manager_name .. " outer=" .. owner_name)
            -- Outer type/context qualifies a candidate, not active-world authority.
            if expired() then return "PARTIAL", "soft_budget" end
            if not valid(manager) or not valid(owner) then error("lifetime invalid before read") end
            local job = manager:GetPropertyValue("CurrentJob")
            if not valid(job) then return "NO_CURRENT_JOB", "null_or_invalid_property_result" end
            if not job:IsA(mission_class) then error("CurrentJob result class mismatch") end
            local job_class = job:GetClass()
            if not valid(job_class) then error("CurrentJob class invalid") end
            api.log("OWNED_JOB path=" .. describe(job) .. " actual_class=" .. describe(job_class))
            local job_outer = job:GetOuter()
            if valid(job_outer) then api.log("OWNED_JOB_OUTER path=" .. describe(job_outer)) end
            -- Batch identity stage reacquires the job in its own callback. Nothing
            -- from the earlier selection stage survives the delay.
            if options.inspect_job ~= nil and not options.include_selection then
                if expired() then return "PARTIAL", "soft_budget_before_identity" end
                return options.inspect_job(job, api, expired)
            end
            -- CurrentJob can remain populated after cancellation. Read the declared
            -- flag directly instead of treating pointer presence as selection.
            if expired() then return "PARTIAL", "soft_budget_before_selection" end
            local selection_field, selection_callbacks, selection_truncated = false, 0, false
            mission_class:ForEachProperty(function(property)
                selection_callbacks = selection_callbacks + 1
                if selection_callbacks > 32 or expired() then
                    selection_truncated = true
                    return true
                end
                if text(property:GetFName():ToString()) == "bIsSelected" then
                    local kind = text(property:GetClass():GetFName():ToString())
                    if selection_field then error("duplicate bIsSelected property") end
                    if kind ~= "BoolProperty" then error("bIsSelected type mismatch: " .. kind) end
                    selection_field = true
                    api.log("OWNED_FIELD owner=" .. mission_path .. " name=bIsSelected base_type=" .. kind)
                end
                return nil
            end)
            if selection_truncated or expired() then return "PARTIAL", "soft_budget_or_selection_limit" end
            if not selection_field then error("bIsSelected property missing") end
            if not valid(job) then error("job lifetime invalid before selection read") end
            local selected = job:GetPropertyValue("bIsSelected")
            if type(selected) ~= "boolean" then error("bIsSelected result is not boolean") end
            api.log("OWNED_SELECTION value=" .. tostring(selected) .. " semantics=unverified")
            if options.inspect_job ~= nil then
                if expired() then return "PARTIAL", "soft_budget_before_identity" end
                return options.inspect_job(job, api, expired, selected)
            end
            return "OBSERVED", "pointer_and_flag_read_not_selection_authority_proof"
        end
        api.log("OWNED_BEGIN scan=" .. sequence .. " soft_budget_ms=50 timing=lua_os_clock")
        local ok, status, reason = pcall(inspect)
        if not ok then
            disabled = true
            api.log("OWNED_ERROR detail=" .. text(tostring(status):sub(1, 512)))
            status, reason = "ERROR", "disabled_until_restart"
        end
        api.log(string.format("OWNED_END scan=%d status=%s reason=%s reported_ms=%.1f",
            sequence, status, reason, (api.clock() - started) * 1000))
    end
    local function request()
        if disabled then api.log("DISABLED owned-job request rejected"); return end
        if pending then api.log("BUSY owned-job capture pending"); return end
        pending = true
        api.log("OWNED_QUEUED awaiting game-thread callback")
        -- A token prevents duplicate callbacks from repeating a property read.
        local active = true
        local ok, failure = pcall(api.schedule, function()
            if not active then return end
            active = false
            local ran, err = pcall(capture)
            pending = false
            if not ran then
                disabled = true
                api.log("DISABLED owned-job failure=" .. text(tostring(err):sub(1, 512)))
            end
        end)
        if not ok then
            active, pending, disabled = false, false, true
            api.log("DISABLED owned-job schedule failure=" .. text(tostring(failure):sub(1, 512)))
        end
    end
    return { request = request }
end
return M
