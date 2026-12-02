-- Fixed, opt-in count-only comparison of five SDK-declared void Blueprint helpers.
-- new(api)->{request()}: arm once, then request detach; no rearm or game invocation.
-- api: log(string), clock()->seconds, schedule(callback), find(path)->UObject|nil,
-- register(path, callback)->pre_id,post_id; unregister(path,pre_id,post_id).
-- Optional on_event(path) only signals deferred work, never reads arguments;
-- optional on_close() invalidates that work without Unreal access.
-- Metadata and registration/removal run in the scheduled callback. Script event
-- callbacks ignore all arguments/UObjects, return nil, and never remove hooks.
-- All targets preflight before any registration. Known handles roll back on arm
-- failure; unknown partial registration/removal requires a full process restart.
local M = {}
local instance = "/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C"
local manager = "/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_Quick_JobManagerComponent_C"
local targets = {
    {owner = instance, name = "HostFromLobby", flags = 0x0C000000},
    {owner = instance, name = "ServerTravelToMap"},
    {owner = manager, name = "StartMission"},
    {owner = manager, name = "LogStartFPSMission"},
    {owner = manager, name = "LogStartQuickplayMission"}
}

local function detail(value)
    return tostring(value):sub(1, 256):gsub("[%c]", " ")
end
local function valid_id(value)
    return math.type(value) == "integer" and value > 0 and value <= 0x7fffffff
end

function M.new(api)
    local phase, pending, armed, inside = "IDLE", false, false, 0
    local registrations, logged, limited, unknown = {}, 0, false, false

    local function close_capture()
        if api.on_close == nil then return 0 end
        local ok, failure = pcall(api.on_close)
        if not ok then
            api.log("SCRIPT_OBSERVER_ERROR reason=capture_cancel_failure detail=" .. detail(failure)
                .. " restart_required=true")
            return 1
        end
        return 0
    end

    local function cleanup()
        local failures = 0
        for index = #registrations, 1, -1 do
            local item = registrations[index]
            local ok, failure = pcall(api.unregister, item.path, item.pre, item.post)
            if not ok then
                failures = failures + 1
                api.log("SCRIPT_OBSERVER_CLEANUP_ERROR target=" .. item.path .. " detail=" .. detail(failure))
            end
        end
        return failures
    end

    local function callback_for(item)
        return function()
            if not armed then
                if phase == "TERMINAL" and not item.late then
                    item.late = true
                    api.log("SCRIPT_OBSERVER_ERROR reason=late_callback target=" .. item.path .. " restart_required=true")
                end
                return nil
            end
            inside = inside + 1
            local ok, failure = pcall(function()
                item.calls = math.min(item.calls + 1, 9)
                if logged < 8 then
                    logged = logged + 1
                    api.log("SCRIPT_OBSERVER_CALL ordinal=" .. logged .. " target=" .. item.path .. " arguments_read=0")
                elseif not limited then
                    limited = true
                    api.log("SCRIPT_OBSERVER_LIMIT logged=8 further_calls_omitted=true hooks_still_registered=true")
                end
                if api.on_event ~= nil then api.on_event(item.path) end
            end)
            inside = inside - 1
            if not ok then
                armed = false
                close_capture()
                api.log("SCRIPT_OBSERVER_ERROR reason=callback_failure detail=" .. detail(failure) .. " restart_required=true")
            end
            return nil
        end
    end

    local function inspect(target, budget)
        budget()
        local path = target.owner .. ":" .. target.name
        local object = api.find(path)
        budget()
        if object == nil or not object:IsValid() then error("missing helper: " .. path) end
        if object:GetFullName() ~= "Function " .. path or object:type() ~= "UFunction" then
            error("helper lookup/wrapper mismatch: " .. path)
        end
        if not object:IsValid() then error("helper expired before owner read") end
        local owner = object:GetOuter()
        if owner == nil or not owner:IsValid()
            or owner:GetFullName() ~= "BlueprintGeneratedClass " .. target.owner then
            error("helper declaring owner mismatch: " .. path)
        end
        budget()
        if not object:IsValid() or not owner:IsValid() then error("helper metadata expired") end
        local flags = object:GetFunctionFlags()
        if math.type(flags) ~= "integer" or flags < 0 or flags > 0xffffffff then error("invalid helper flags") end
        api.log("SCRIPT_OBSERVER_METADATA target=" .. path .. string.format(" flags_hex=0x%08X", flags)
            .. " signature_source=SDK_NOT_RUNTIME")
        -- Standard EFunctionFlags: Native, Delegate and MulticastDelegate are not
        -- supported by this experiment. RegisterHook also checks its own backend;
        -- equal returned IDs qualify only the reviewed script branch.
        if (flags & 0x00110400) ~= 0 then error("native/delegate helper rejected: " .. path) end
        if target.flags ~= nil and flags ~= target.flags then error("HostFromLobby flags changed since 001-L1") end
        budget()
        return {path = path, calls = 0, late = false}
    end

    local function run()
        if phase == "TERMINAL" then
            api.log("SCRIPT_OBSERVER_USED restart_required_for_rearm=true")
            return
        end
        if phase == "ARMED" then
            if inside > 0 then api.log("SCRIPT_OBSERVER_BUSY reason=callback_active detach_not_attempted=true"); return end
            armed = false
            local failures = close_capture()
            failures = failures + cleanup()
            phase = "TERMINAL"
            for _, item in ipairs(registrations) do
                api.log("SCRIPT_OBSERVER_TARGET_SUMMARY target=" .. item.path .. " calls_capped=" .. item.calls .. " cap=9")
            end
            api.log("SCRIPT_OBSERVER_DETACH_REQUESTED targets=" .. #registrations .. " calls_logged=" .. logged
                .. " truncated=" .. tostring(limited) .. " errors=" .. failures
                .. " confirmed=false restart_required=" .. tostring(failures > 0) .. " rearm=false")
            return
        end
        local started = api.clock()
        local function budget()
            if (api.clock() - started) * 1000 >= 50 then error("soft 50 ms arm budget exceeded") end
        end
        local candidates = {}
        local ok, failure = pcall(function()
            local rejected = 0
            -- Collect independent metadata even when one helper is absent or
            -- unsuitable. Registration still requires the entire fixed set.
            for _, target in ipairs(targets) do
                local inspected, candidate = pcall(inspect, target, budget)
                if inspected then
                    candidates[#candidates + 1] = candidate
                else
                    rejected = rejected + 1
                    api.log("SCRIPT_OBSERVER_PREFLIGHT_ERROR target=" .. target.owner .. ":" .. target.name
                        .. " detail=" .. detail(candidate))
                end
            end
            if rejected > 0 then error("helper preflight rejected " .. rejected .. " targets; none registered") end
            for _, item in ipairs(candidates) do
                budget()
                -- An exception before valid handles return leaves ownership
                -- uncertain. Roll back earlier known pairs, never invent this pair.
                unknown = true
                local a, b = api.register(item.path, callback_for(item))
                if not valid_id(a) or not valid_id(b) then error("unusable helper hook handles") end
                item.pre, item.post = a, b
                registrations[#registrations + 1] = item
                unknown = false
                if a ~= b then error("unexpected non-script hook handles") end
                budget()
            end
        end)
        if not ok then
            phase, armed = "TERMINAL", false
            local failures = close_capture()
            failures = failures + cleanup()
            api.log("SCRIPT_OBSERVER_ERROR reason=arm_failure detail=" .. detail(failure)
                .. " known_handles=" .. #registrations .. " cleanup_errors=" .. failures
                .. " unknown_partial_registration=" .. tostring(unknown) .. " restart_required=true")
            return
        end
        phase, armed = "ARMED", true
        api.log("SCRIPT_OBSERVER_ARMED targets=5 max_logged_calls=8 arguments_read=0"
            .. string.format(" reported_ms=%.1f", (api.clock() - started) * 1000))
    end

    local function request()
        if pending then api.log("SCRIPT_OBSERVER_BUSY reason=request_pending"); return end
        pending = true
        local active = true
        local ok, failure = pcall(api.schedule, function()
            if not active then return end
            active = false
            local ran, err = pcall(run)
            pending = false
            if not ran then
                phase, armed = "TERMINAL", false
                close_capture()
                api.log("SCRIPT_OBSERVER_ERROR reason=unexpected_failure detail=" .. detail(err) .. " restart_required=true")
            end
        end)
        if not ok then
            active, pending, armed, phase = false, false, false, "TERMINAL"
            close_capture()
            api.log("SCRIPT_OBSERVER_ERROR reason=schedule_failure detail=" .. detail(failure) .. " restart_required=true")
        end
    end
    return {request = request}
end

return M
