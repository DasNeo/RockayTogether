-- Disposable, opt-in observation of the known void Blueprint HostFromLobby event.
-- new(api) -> {request()}. First request arms; second requests detach. No rearm.
-- api: log(string), schedule(callback), find(path)->borrowed UObject|nil,
-- register(path, callback)->pre_id, post_id; unregister(path, pre_id, post_id).
-- Registration/metadata/removal run only in the scheduled callback. The event
-- callback reads no arguments or UObjects and returns nil. It never schedules,
-- removes hooks, calls game functions or retains borrowed argument storage.
-- At most eight calls and one truncation marker are logged. Missing/wrong metadata
-- fails before registration; uncertain registration/removal requires a restart.
local M = {}
local owner_path = "/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C"
local path = owner_path .. ":HostFromLobby"

function M.new(api)
    local pending, attempted, armed, terminal = false, false, false, false
    local inside, calls, limited, late = 0, 0, false, false
    local pre_id, post_id
    local function callback()
        if not armed then
            if terminal and not late then
                late = true
                api.log("HOST_OBSERVER_ERROR reason=callback_after_detach_request restart_required=true")
            end
            return nil
        end
        inside = inside + 1
        local ok, failure = pcall(function()
            if calls < 8 then
                calls = calls + 1
                api.log("HOST_OBSERVER_CALL ordinal=" .. calls .. " phase=script_callback arguments_read=0")
            elseif not limited then
                limited = true
                api.log("HOST_OBSERVER_LIMIT logged=8 further_calls_omitted=true hook_still_registered=true")
            end
        end)
        inside = inside - 1
        if not ok then
            armed = false
            api.log("HOST_OBSERVER_ERROR reason=callback_failure detail="
                .. tostring(failure):sub(1, 256):gsub("[%c]", " ") .. " restart_required=true")
        end
        return nil
    end

    local function run()
        if terminal then
            api.log("HOST_OBSERVER_USED restart_required_for_rearm=true")
            return
        end
        if attempted then
            if inside > 0 then
                api.log("HOST_OBSERVER_BUSY reason=callback_active detach_not_attempted=true")
                return
            end
            -- A registration exception may leave unknown framework state. Never
            -- guess handles or repeatedly register while trying to recover.
            if pre_id == nil or post_id == nil then
                terminal = true
                api.log("HOST_OBSERVER_DISABLED reason=unknown_handles restart_required=true")
                return
            end
            local ok, failure = pcall(api.unregister, path, pre_id, post_id)
            armed, terminal = false, true
            if not ok then
                api.log("HOST_OBSERVER_ERROR reason=detach_failure detail="
                    .. tostring(failure):sub(1, 256):gsub("[%c]", " ") .. " restart_required=true")
            else
                -- The API has no confirmation return. Do not claim that runtime
                -- detachment was verified merely because it returned normally.
                api.log("HOST_OBSERVER_DETACH_REQUESTED calls_logged=" .. calls
                    .. " truncated=" .. tostring(limited) .. " confirmed=false rearm=false")
            end
            return
        end
        local object = api.find(path)
        if object == nil or not object:IsValid() then error("HostFromLobby is not loaded") end
        if object:GetFullName() ~= "Function " .. path or object:type() ~= "UFunction" then
            error("HostFromLobby lookup/wrapper mismatch")
        end
        if not object:IsValid() then error("HostFromLobby expired before owner read") end
        local owner = object:GetOuter()
        if owner == nil or not owner:IsValid()
            or owner:GetFullName() ~= "BlueprintGeneratedClass " .. owner_path then
            error("HostFromLobby declaring owner mismatch")
        end
        if not object:IsValid() or not owner:IsValid() then error("HostFromLobby metadata expired") end
        if object:GetFunctionFlags() ~= 0x0C000000 then error("HostFromLobby flags differ from 001-L1") end
        attempted = true
        local a, b = api.register(path, callback)
        if math.type(a) ~= "integer" or math.type(b) ~= "integer"
            or a < 1 or a > 0x7fffffff or a ~= b then
            error("unexpected script hook handles; restart required")
        end
        pre_id, post_id, armed = a, b, true
        api.log("HOST_OBSERVER_ARMED path=" .. path .. " max_logged_calls=8 arguments_read=0")
    end

    local function request()
        if pending then api.log("HOST_OBSERVER_BUSY reason=request_pending"); return end
        pending = true
        local active = true
        local ok, failure = pcall(api.schedule, function()
            if not active then return end
            active = false
            local ran, err = pcall(run)
            pending = false
            if not ran then
                terminal, armed = true, false
                api.log("HOST_OBSERVER_ERROR detail=" .. tostring(err):sub(1, 256):gsub("[%c]", " ")
                    .. " registration_attempted=" .. tostring(attempted) .. " restart_required=true")
            end
        end)
        if not ok then
            active, pending, terminal, armed = false, false, true, false
            api.log("HOST_OBSERVER_ERROR reason=schedule_failure detail="
                .. tostring(failure):sub(1, 256):gsub("[%c]", " ") .. " restart_required=true")
        end
    end
    return {request = request}
end

return M
