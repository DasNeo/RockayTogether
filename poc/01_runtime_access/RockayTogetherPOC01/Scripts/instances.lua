-- POC 01 instance candidates, names only. No game fields/UFunctions accessed.
-- new(adapter, targets, limits) -> {request()}. Trusted source constants only.
-- adapter: log, clock, schedule; find_class(path)->borrowed wrapper|nil;
-- class_name(wrapper)->string|nil; first(short_class)->borrowed wrapper|nil;
-- describe(wrapper)->full_name|nil, class_full_name. Native searches have no hard
-- deadline. References remain callback-local; candidate names are not stable IDs.
-- Repeated requests resume target index only. A cycle spans separate timestamps,
-- not an atomic snapshot: keep the same game/UI state until cycle completes.
-- Optional auto_cycle uses adapter.delay(ms, callback) ONLY to enqueue the next
-- game-thread window. It retains numbers/booleans, never object wrappers. One
-- request runs one bounded cycle; duplicate keys remain busy until final summary.
local M = {}
local function clean(value)
    if type(value) ~= "string" or #value > 1024 then
        error("instance metadata string missing or exceeds 1024 bytes")
    end
    return value:gsub("[%c]", " ")
end

function M.new(adapter, targets, limits)
    local pending, disabled, sequence = false, false, 0
    local next_index, cycle = 1, 1
    local generation, windows, totals = 0, 0, nil
    local function capture()
        sequence = sequence + 1
        local started = adapter.clock()
        local first_index, cycle_id = next_index, cycle
        local queried, found, absent, missing, defaults = 0, 0, 0, 0, 0
        local visited, reason = 0, "none"
        local truncated = false
        adapter.log("INSTANCE_BEGIN scan=" .. sequence .. " targets=" .. #targets
            .. " cycle=" .. cycle_id .. " first_index=" .. first_index
            .. " max_targets=" .. (limits.max_targets or #targets)
            .. " cpu_budget_ms=" .. limits.cpu_ms .. " timing=lua_os_clock")
        local ok, failure = pcall(function()
            for index = first_index, #targets do
                if (adapter.clock() - started) * 1000 >= limits.cpu_ms then
                    truncated, reason = true, "cpu_budget"
                    break
                end
                if visited >= (limits.max_targets or #targets) then
                    truncated, reason = true, "target_window"
                    break
                end
                local target = targets[index]
                local query_started = adapter.clock()
                visited = visited + 1
                local class = adapter.find_class(target.path)
                local declared = class and adapter.class_name(class)
                if declared == nil then
                    missing = missing + 1
                    adapter.log("INSTANCE_MISSING_CLASS path=" .. target.path)
                else
                    if declared ~= "Class " .. target.path then
                        error("instance class lookup mismatch: " .. clean(declared))
                    end
                    queried = queried + 1
                    local object = adapter.first(target.short)
                    local name, actual_class = nil, nil
                    if object ~= nil then
                        name, actual_class = adapter.describe(object)
                    end
                    if name == nil then
                        absent = absent + 1
                        adapter.log("INSTANCE_ABSENT query=" .. target.short)
                    else
                        found = found + 1
                        local default_hint = name:find("Default__", 1, true) ~= nil
                        if default_hint then defaults = defaults + 1 end
                        adapter.log("INSTANCE_CANDIDATE query=" .. target.short
                            .. " path=" .. clean(name) .. " actual_class=" .. clean(actual_class)
                            .. " default_name_hint=" .. tostring(default_hint))
                    end
                end
                next_index = index + 1
                adapter.log(string.format("INSTANCE_QUERY index=%d query=%s cpu_ms=%.1f",
                    index, target.short, (adapter.clock() - query_started) * 1000))
            end
        end)
        local complete_cycle = ok and next_index > #targets
        if complete_cycle then
            next_index, cycle = 1, cycle + 1
        end
        local status = "COMPLETE"
        if not ok then
            status, disabled = "ERROR", true
            local detail = type(failure) == "string" and failure:sub(1, 512) or ("non-string error type=" .. type(failure))
            adapter.log("INSTANCE_ERROR detail=" .. detail:gsub("[%c]", " "))
        elseif truncated or missing > 0 or defaults > 0 or first_index > 1 then
            status = "PARTIAL"
        end
        local window_ms = (adapter.clock() - started) * 1000
        adapter.log(string.format(
            "INSTANCE_END scan=%d status=%s queried=%d found=%d absent=%d missing_classes=%d default_hints=%d truncated=%s errors=%d cpu_ms=%.1f cycle=%d complete_cycle=%s next_index=%d reason=%s",
            sequence, status, queried, found, absent, missing, defaults, tostring(truncated),
            ok and 0 or 1, window_ms, cycle_id,
            tostring(complete_cycle), next_index, reason))
        return {complete = complete_cycle, progress = complete_cycle or next_index > first_index,
            visited = visited, queried = queried, found = found, absent = absent,
            missing = missing, defaults = defaults, errors = ok and 0 or 1, work_ms = window_ms}
    end

    local function finish_auto(status, reason)
        pending = false
        adapter.log(string.format(
            "INSTANCE_CYCLE_END cycle=%d status=%s windows=%d checked=%d queried=%d found=%d absent=%d missing_classes=%d default_hints=%d errors=%d work_ms=%.1f reported_elapsed_ms=%.1f reason=%s",
            totals.cycle, status, windows, totals.visited, totals.queried, totals.found,
            totals.absent, totals.missing, totals.defaults, totals.errors, totals.work_ms,
            (adapter.clock() - totals.started) * 1000, reason))
    end

    local function fail(phase, failure)
        disabled = true
        local detail = type(failure) == "string" and failure:sub(1, 512) or ("error type=" .. type(failure))
        adapter.log("DISABLED instance " .. phase .. ": " .. detail:gsub("[%c]", " "))
        if limits.auto_cycle then
            totals.errors = totals.errors + 1
            finish_auto("ERROR", phase)
        else
            pending = false
        end
    end

    local queue_window
    local function run_window()
        local ran, result = pcall(capture)
        if not ran then fail("capture_failure", result); return end
        if not limits.auto_cycle then pending = false; return end
        windows = windows + 1
        for _, key in ipairs({"visited", "queried", "found", "absent", "missing", "defaults", "errors", "work_ms"}) do
            totals[key] = totals[key] + result[key]
        end
        if disabled or result.errors > 0 then
            finish_auto("ERROR", "capture_error")
        elseif result.complete then
            local status = (totals.missing > 0 or totals.defaults > 0) and "PARTIAL" or "COMPLETE"
            finish_auto(status, "complete")
        elseif not result.progress then
            fail("no_progress", "window completed without advancing target index")
        elseif windows >= (limits.max_windows or #targets) then
            fail("window_limit", "cycle did not finish within configured window count")
        else
            local token = generation
            local ok, err = pcall(adapter.delay, limits.delay_ms, function()
                -- Async delay callback never reads Unreal objects. Fresh object
                -- lookups happen only after the next game-thread dispatch.
                if pending and not disabled and generation == token then queue_window() end
            end)
            if not ok then fail("delay_failure", err) end
        end
    end
    queue_window = function()
        local token = generation
        local ok, err = pcall(adapter.schedule, function()
            if pending and not disabled and generation == token then run_window() end
        end)
        if not ok then fail("scheduling_failure", err) end
    end

    local function request()
        if disabled then adapter.log("DISABLED instance request rejected"); return end
        if pending then adapter.log("BUSY instance capture queued/running"); return end
        pending = true
        generation = generation + 1
        if limits.auto_cycle then
            next_index, windows = 1, 0
            totals = {cycle = cycle, started = adapter.clock(), visited = 0, queried = 0,
                found = 0, absent = 0, missing = 0, defaults = 0, errors = 0, work_ms = 0}
            adapter.log("INSTANCE_CYCLE_BEGIN cycle=" .. cycle .. " targets=" .. #targets
                .. " delay_ms=" .. limits.delay_ms .. " max_windows=" .. (limits.max_windows or #targets))
        end
        adapter.log("INSTANCE_QUEUED awaiting game-thread callback")
        queue_window()
    end
    return {request = request}
end
return M
