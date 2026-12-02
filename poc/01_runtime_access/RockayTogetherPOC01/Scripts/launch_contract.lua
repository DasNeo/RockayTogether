-- Read-only launch metadata, not a hook readiness verdict or call observer.
-- capture(api) -> "OBSERVED" | "PARTIAL"; throws on malformed metadata/errors.
-- Invoke synchronously inside the batch's scheduled game-thread callback.
-- api: find(path)->borrowed UObject|nil, log(string), clock()->seconds,
-- register_hook_type/unregister_hook_type: strings sampled by the entrypoint.
-- Only function identity, wrapper type, declaring owner and raw flags are read.
-- No UFunction invocation, parameter iteration, registration or flag mutation.
-- All UObject references remain local to this call, including on failure.
local M = {}
local framework_start = {
    owner = "/Script/BF_FrameworkBase.IGS_GameInstanceFramework", kind = "Class", name = "StartMission"
}
local prior_targets = {
    framework_start,
    {owner = "/Script/BF_FrameworkBase.IGS_GameInstanceFramework", kind = "Class", name = "StartMissionInternal"},
    {owner = "/Script/Common_Data.META_MissionsDatabase", kind = "Class", name = "GetFPSMissionInfoBP"},
    {owner = "/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C",
        kind = "BlueprintGeneratedClass", name = "HostFromLobby"}
}
local selection_widget = "/Game/00_Main/Maps/MetaGame/MetaMenu/HeisterScreens/"
    .. "UMG_MetaMenu_HeisterSelection.UMG_MetaMenu_HeisterSelection_C"
local kismet = "/Script/Engine.KismetSystemLibrary"
local campaign_targets = {
    {owner = selection_widget, kind = "WidgetBlueprintGeneratedClass", name = "StartMission"},
    framework_start,
    {owner = kismet, kind = "Class", name = "IsStandalone"},
    {owner = kismet, kind = "Class", name = "IsServer"},
    {owner = kismet, kind = "Class", name = "IsDedicatedServer"}
}
local quickplay_manager = "/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_Quick_JobManagerComponent_C"
local quickplay_targets = {}
for _, name in ipairs({
    "SetCurrentJob", "SetCurrentJobDifficulty", "SetMissionConfiguration", "SetCurrentMissionUserData",
    "DEBUG_SetCusomMissionData"
}) do
    quickplay_targets[#quickplay_targets + 1] = {owner = quickplay_manager, kind = "BlueprintGeneratedClass", name = name}
end

local function text(value)
    if type(value) ~= "string" or #value > 1024 then
        error("invalid launch metadata string")
    end
    return value:gsub("[%c]", " ")
end

local function capture(api, targets, report_hook_api)
    local started = api.clock()
    local found, missing, truncated = 0, 0, false
    local status = "OBSERVED"
    local function expired()
        if (api.clock() - started) * 1000 >= 50 then
            truncated = true
            return true
        end
        return false
    end
    api.log("LAUNCH_BEGIN targets=" .. #targets .. " soft_budget_ms=50 observer=BLOCKED")
    local ok, failure = pcall(function()
        if report_hook_api then
            local register_type, unregister_type = text(api.register_hook_type), text(api.unregister_hook_type)
            api.log("LAUNCH_API RegisterHook=" .. register_type .. " UnregisterHook=" .. unregister_type
                .. " registered_by_stage=false")
            if register_type ~= "function" or unregister_type ~= "function" then status = "PARTIAL" end
        end
        for _, target in ipairs(targets) do
            if expired() then break end
            local path = target.owner .. ":" .. target.name
            local object = api.find(path)
            if expired() then break end
            if object == nil or not object:IsValid() then
                missing = missing + 1
                api.log("LAUNCH_MISSING path=" .. path)
            else
                if text(object:GetFullName()) ~= "Function " .. path then error("launch lookup mismatch") end
                if object:type() ~= "UFunction" then error("launch wrapper is not UFunction") end
                if expired() then break end
                if not object:IsValid() then error("launch function expired before owner read") end
                local owner = object:GetOuter()
                if owner == nil or not owner:IsValid() then error("invalid launch declaring owner") end
                local owner_name = text(owner:GetFullName())
                if owner_name ~= target.kind .. " " .. target.owner then error("launch declaring owner mismatch") end
                if expired() then break end
                if not object:IsValid() or not owner:IsValid() then error("launch metadata expired before flags read") end
                local flags = object:GetFunctionFlags()
                if type(flags) ~= "number" or math.type(flags) ~= "integer" or flags < 0 or flags > 0xffffffff then
                    error("launch flags are not an unsigned 32-bit integer")
                end
                found = found + 1
                api.log("LAUNCH_FUNCTION path=" .. path .. " owner=" .. owner_name
                    .. string.format(" flags_hex=0x%08X", flags) .. " signature_source=SDK_NOT_RUNTIME")
            end
        end
    end)
    if not ok then
        status = "ERROR"
        api.log("LAUNCH_ERROR detail=" .. tostring(failure):sub(1, 512):gsub("[%c]", " "))
    elseif missing > 0 or truncated then
        status = "PARTIAL"
    end
    local elapsed = (api.clock() - started) * 1000
    -- Native calls cannot be preempted. Report an overrun even on the final read.
    if ok and elapsed >= 50 then status, truncated = "PARTIAL", true end
    api.log(string.format("LAUNCH_END status=%s found=%d missing=%d truncated=%s errors=%d elapsed_ms=%.1f observer=BLOCKED",
        status, found, missing, tostring(truncated), ok and 0 or 1, elapsed))
    if not ok then error("launch metadata capture failed; see LAUNCH_ERROR", 0) end
    return status
end

function M.capture(api)
    return capture(api, prior_targets, true)
end

-- Same metadata-only contract. Uses the campaign widget and network role
-- candidates from the pinned local SDK without depending on hook APIs.
function M.capture_campaign(api)
    return capture(api, campaign_targets)
end

function M.capture_quickplay(api)
    return capture(api, quickplay_targets)
end

return M
