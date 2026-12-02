-- Deferred snapshots triggered by the three quickplay helpers observed in 001-L3.
-- new(api, stages)->{signal(source_path)->status, cancel()}. stages is a trusted
-- source list (one or two {name,run(stage_api)} entries), not external input.
-- api: log(string), clock()->seconds, schedule(callback), plus reader adapters.
-- signal accepts only a source string; no callback argument/UObject is accepted
-- or retained. Reads run only on a later scheduled callback. A burst coalesces;
-- at most one preparation and one StartMission window run, each with one shared
-- soft 50 ms deadline. A pending preparation window can be promoted to launch.
-- cancel invalidates pending work. Errors disable reads, preserving hooks for
-- explicit removal. Stage errors throw or log *_ERROR/status=ERROR.
local M = {}
local owner = "/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_Quick_JobManagerComponent_C:"
local launch_source = owner .. "StartMission"
local allowed = {
    [owner .. "StartMission"] = true,
    [owner .. "LogStartFPSMission"] = true,
    [owner .. "LogStartQuickplayMission"] = true
}

function M.new(api, stages)
    assert(#stages > 0 and #stages <= 2, "event capture stage limit")
    local enabled, generation, windows = true, 0, 0
    local preparation, launch
    local limit_logged, reserve_logged = false, false
    local function cancel()
        enabled = false
        generation = generation + 1
        preparation, launch = nil, nil
        api.log("EVENT_CAPTURE_CANCELLED pending_callbacks_invalidated=true")
    end
    local function fail(reason)
        enabled = false
        generation = generation + 1
        preparation, launch = nil, nil
        api.log("EVENT_CAPTURE_ERROR detail=" .. tostring(reason):sub(1, 256):gsub("[%c]", " ")
            .. " reads_disabled=true hooks_require_explicit_detach=true restart_required=true")
    end
    local function queue_window(record)
        local token, dispatching, active = generation, true, true
        api.log("EVENT_CAPTURE_QUEUED window=" .. (windows + 1) .. " source=" .. record.source
            .. " kind=" .. record.kind .. " awaiting_game_callback=true")
        local ok, failure = pcall(api.schedule, function()
            if not active or token ~= generation or not enabled or record.done then return end
            active = false
            -- ExecuteInGameThread is queued in the matching source. Refuse an
            -- accidental immediate adapter before it can touch any Unreal data.
            if dispatching then fail("inline scheduler rejected; no reads attempted"); return end
            record.running = true
            windows = windows + 1
            local started = api.clock()
            local completed, partial, failed = 0, false, false
            local stage_api = {}
            for key, value in pairs(api) do stage_api[key] = value end
            stage_api.deadline = started + 0.05
            stage_api.log = function(line)
                if line:match("^%S*_ERROR[%s:]") or line:find("status=ERROR", 1, true) then failed = true end
                api.log(line)
            end
            api.log(string.format("EVENT_CAPTURE_BEGIN window=%d sources=%d queue_delay_ms=%.1f soft_budget_ms=50 kind=%s",
                windows, record.source_count, (started - record.queued_at) * 1000, record.kind))
            local ran, err = pcall(function()
                for _, stage in ipairs(stages) do
                    if token ~= generation or not enabled then return end
                    if api.clock() >= stage_api.deadline then partial = true; break end
                    api.log("EVENT_CAPTURE_STAGE_BEGIN window=" .. windows .. " name=" .. stage.name)
                    local status = stage.run(stage_api)
                    completed = completed + 1
                    if status ~= "OBSERVED" then partial = true end
                    api.log("EVENT_CAPTURE_STAGE_END window=" .. windows .. " name=" .. stage.name
                        .. " status=" .. tostring(status))
                    if failed then error("reader logged an error") end
                end
            end)
            if token ~= generation or not enabled then
                record.running, record.done = false, true
                api.log("EVENT_CAPTURE_END window=" .. windows .. " status=CANCELLED stages=" .. completed)
                return
            end
            local elapsed = (api.clock() - started) * 1000
            if elapsed >= 50 or completed < #stages then partial = true end
            local trigger_paths = {}
            for path in pairs(record.sources) do trigger_paths[#trigger_paths + 1] = path end
            table.sort(trigger_paths)
            for _, path in ipairs(trigger_paths) do
                api.log("EVENT_CAPTURE_SOURCE window=" .. windows .. " path=" .. path)
            end
            local status = not ran and "ERROR" or (partial and "PARTIAL" or "COMPLETE")
            api.log(string.format("EVENT_CAPTURE_END window=%d status=%s stages=%d sources=%d elapsed_ms=%.1f kind=%s",
                windows, status, completed, record.source_count, elapsed, record.kind))
            record.running, record.done = false, true
            if not ran then fail(err); return end
        end)
        dispatching = false
        if not ok then
            active = false
            fail(failure)
            return "DISABLED"
        end
        if not enabled then return "DISABLED" end
        return "QUEUED"
    end
    local function coalesce(record, source)
        if not record.sources[source] then
            record.sources[source], record.source_count = true, record.source_count + 1
        end
        return "COALESCED"
    end
    local function record(kind, source)
        return {kind = kind, source = source, queued_at = api.clock(),
            sources = {[source] = true}, source_count = 1, running = false, done = false}
    end
    local function signal(source)
        if not enabled then return "DISABLED" end
        if type(source) ~= "string" or not allowed[source] then return "IGNORED" end
        if launch ~= nil then
            if not launch.done then return coalesce(launch, source) end
            if not limit_logged then
                limit_logged = true
                api.log("EVENT_CAPTURE_LIMIT windows=" .. windows .. " launch_slot_consumed=true")
            end
            return "LIMIT"
        end
        if source == launch_source then
            -- Do not relabel a running pre-launch read as a post-StartMission
            -- snapshot. It needs a distinct queued launch window instead.
            if preparation ~= nil and not preparation.done and not preparation.running then
                launch, preparation = preparation, nil
                launch.kind, launch.source, launch.queued_at = "launch", source, api.clock()
                coalesce(launch, source)
                api.log("EVENT_CAPTURE_PROMOTED window=" .. (windows + 1) .. " kind=launch source=" .. source)
                return "PROMOTED"
            end
            launch = record("launch", source)
            return queue_window(launch)
        end
        if preparation ~= nil then
            if not preparation.done then return coalesce(preparation, source) end
            if not reserve_logged then
                reserve_logged = true
                api.log("EVENT_CAPTURE_RESERVED awaiting=StartMission preparation_slot_consumed=true")
            end
            return "RESERVED"
        end
        preparation = record("preparation", source)
        return queue_window(preparation)
    end
    return {signal = signal, cancel = cancel}
end

return M
