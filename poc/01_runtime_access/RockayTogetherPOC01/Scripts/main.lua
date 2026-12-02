-- Disposable POC 03, 0.0.3-poc03.5. Inspect private quickplay launch context.
-- Install only after reading docs/installation.md. Restart game for any change.
local function log(message)
    print("[RTPOC01] " .. message .. "\n")
end

log("BOOT version=0.0.3-poc03.5 mode=batch lua=" .. tostring(_VERSION))
for _, name in ipairs({ "StaticFindObject", "FindFirstOf", "ExecuteInGameThread", "ExecuteWithDelay", "RegisterKeyBind", "IsKeyBindRegistered" }) do
    if type(_G[name]) ~= "function" then
        log("DISABLED missing API=" .. name)
        return {}
    end
end
if type(Key) ~= "table" or Key.F8 == nil or type(ModifierKey) ~= "table"
    or ModifierKey.CONTROL == nil or ModifierKey.ALT == nil
    or type(os) ~= "table" or type(os.clock) ~= "function" then
    log("DISABLED missing key enums or CPU clock")
    return {}
end

local modules = {}
for _, name in ipairs({ "owned_job", "identity", "batch", "campaign_state" }) do
    local ok, module = pcall(require, name)
    if not ok then log("DISABLED module load failure=" .. tostring(module)); return {} end
    modules[name] = module
end
local owned_state = {name="owned_state", run=function(api) modules.owned_job.new(api).request() end}
local preparation_slots = {name="preparation_slots", run=modules.campaign_state.capture_preparation}
local probe = modules.batch.new({
    log = log, clock = os.clock, schedule = ExecuteInGameThread,
    delay = ExecuteWithDelay, find = StaticFindObject, first = FindFirstOf
}, {
    {name="campaign_state", run=modules.campaign_state.capture},
    owned_state,
    {name="crew_counts", run=modules.campaign_state.capture_crew},
    {name="career_cache", run=modules.campaign_state.capture_career},
    {name="mission_identity", run=function(api)
        modules.owned_job.new(api, {inspect_job=modules.identity.capture, include_selection=true}).request()
    end},
    preparation_slots
}, {preparation_slots, owned_state})

local modifiers = { ModifierKey.CONTROL, ModifierKey.ALT }
local registered, failure = pcall(function()
    if IsKeyBindRegistered(Key.F8, modifiers) then
        error("CTRL+ALT+F8 already registered; restart with conflicting mod disabled")
    end
    RegisterKeyBind(Key.F8, modifiers, probe.request)
end)
if not registered then
    log("DISABLED registration failure=" .. tostring(failure))
    return {}
end
if Key.F7 ~= nil then
    local ok, focus_failure = pcall(function()
        if IsKeyBindRegistered(Key.F7, modifiers) then error("CTRL+ALT+F7 already registered") end
        RegisterKeyBind(Key.F7, modifiers, probe.request_focused)
    end)
    if ok then
        log("FOCUSED_READY CTRL+ALT+F7 captures preparation slots then selection; hold state until BATCH_END")
    else
        log("FOCUSED_DISABLED registration_failure=" .. tostring(focus_failure):sub(1, 256):gsub("[%c]", " "))
    end
else
    log("FOCUSED_DISABLED missing F7 enum")
end
-- The prior observer could not remove three quickplay hooks after campaign
-- travel. Keep F9 opt-in and metadata/property only while cleanup is open.
if Key.F9 ~= nil then
    local ok, failure = pcall(function()
        if IsKeyBindRegistered(Key.F9, modifiers) then error("CTRL+ALT+F9 already registered") end
        local descriptor = require("quickplay").capture_configuration
        local declarations = require("launch_contract").capture_quickplay
        assert(type(descriptor) == "function" and type(declarations) == "function", "quickplay capture missing")
        local quickplay_probe = modules.batch.new({
            log = function(line)
                if line:match("^BATCH_") then line = "QUICKPLAY_REQUEST " .. line end
                log(line)
            end,
            clock = os.clock, schedule = ExecuteInGameThread, delay = ExecuteWithDelay,
            find = StaticFindObject, first = FindFirstOf
        }, {
            {name = "quickplay_launch_metadata", run = declarations},
            {name = "quickplay_lobby_configuration", run = descriptor}
        })
        RegisterKeyBind(Key.F9, modifiers, quickplay_probe.request)
    end)
    if ok then
        log("QUICKPLAY_READY CTRL+ALT+F9 captures private lobby configuration, launch context and metadata")
    else
        log("QUICKPLAY_DISABLED registration_setup_failure=" .. tostring(failure):sub(1, 256):gsub("[%c]", " "))
    end
else
    log("QUICKPLAY_DISABLED missing F9 enum; campaign batch remains available")
end
log("READY press CTRL+ALT+F8 once for all checks; keep same UI state until BATCH_END")
return probe
