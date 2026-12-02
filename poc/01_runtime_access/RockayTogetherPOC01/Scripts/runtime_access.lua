-- POC-only adapter contract:
-- new(adapter, limits) -> { request = function() }.
-- adapter: log(string), clock() -> CPU seconds, schedule(callback),
-- each(callback), read_name(object) -> string|nil. Adapter failures are logged.
-- request queues at most one scan; it returns no result. Only strings/counters
-- survive a callback. No UObject may be retained by an adapter or this module.
local M = {}
local keywords = {
    "campaign", "rogue", "baker", "mission", "session", "lobby", "gamemode",
    "gamestate", "gameinstance", "playercontroller", "playerstate", "crew",
    "territory", "savegame", "multiplayer", "travel", "online", "heist"
}

local function matches(name)
    local lower = string.lower(name)
    for _, keyword in ipairs(keywords) do
        if string.find(lower, keyword, 1, true) then
            return true
        end
    end
    return false
end

function M.new(adapter, limits)
    local pending, sequence, disabled = false, 0, false

    local function scan()
        sequence = sequence + 1
        local started = adapter.clock()
        local visited, inspected, invalid, errors, emitted, matched = 0, 0, 0, 0, 0, 0
        local counts = { class = 0, func = 0, object = 0 }
        local seen = {}
        local reason = "none"
        adapter.log(string.format(
            "BEGIN scan=%d offset=%d max_reads=%d per_kind=%d cpu_budget_ms=%d",
            sequence, limits.offset, limits.max_reads, limits.per_kind, limits.cpu_ms))
        local ok, err = pcall(function()
            adapter.each(function(object)
                visited = visited + 1
                -- v3.0.1 ForEachUObject ignores callback returns. These guards
                -- bound reads/output, NOT native traversal or total frame time.
                if visited <= limits.offset or reason ~= "none" then
                    return
                end
                if inspected >= limits.max_reads then
                    reason = "read_limit"
                    return
                end
                if (adapter.clock() - started) * 1000 >= limits.cpu_ms then
                    reason = "cpu_budget"
                    return
                end
                inspected = inspected + 1
                local read_ok, name = pcall(adapter.read_name, object)
                if not read_ok then
                    errors = errors + 1
                    reason = "read_error"
                    adapter.log("ERROR read=" .. tostring(name):sub(1, 512):gsub("[%c]", " "))
                    return
                end
                if name == nil then
                    invalid = invalid + 1
                    return
                end
                if type(name) ~= "string" or #name > 1024 then
                    errors = errors + 1
                    reason = "invalid_name"
                    return
                end
                if not matches(name) or seen[name] then
                    return
                end
                matched = matched + 1
                local kind = "object"
                if name:match("^Function ") then
                    kind = "func"
                elseif name:match("^Class ") or name:match("^BlueprintGeneratedClass ") then
                    kind = "class"
                end
                if counts[kind] < limits.per_kind then
                    counts[kind] = counts[kind] + 1
                    emitted = emitted + 1
                    seen[name] = true
                    adapter.log("NAME kind=" .. kind .. " path=" .. name:gsub("[%c]", " "))
                end
            end)
        end)
        if not ok then
            errors = errors + 1
            reason = "enumeration_error"
            adapter.log("ERROR enumeration=" .. tostring(err):sub(1, 512):gsub("[%c]", " "))
        end
        local status = "COMPLETE"
        if errors > 0 then
            status = "ERROR"
            disabled = true
        elseif reason ~= "none" or matched > emitted or limits.offset > 0 then
            status = "PARTIAL"
        end
        adapter.log(string.format(
            "END scan=%d status=%s visited=%d inspected=%d invalid=%d errors=%d emitted=%d matched_callbacks=%d reason=%s cpu_ms=%.1f",
            sequence, status, visited, inspected, invalid, errors, emitted, matched,
            reason, (adapter.clock() - started) * 1000))
        if disabled then
            adapter.log("DISABLED after scan error; exit game and return evidence before retrying")
        end
    end

    local function request()
        if disabled then
            adapter.log("DISABLED scan request rejected")
            return
        end
        if pending then
            adapter.log("BUSY scan already queued/running; no second scan queued")
            return
        end
        pending = true
        adapter.log("QUEUED awaiting game-thread callback; no objects accessed yet")
        local ok, err = pcall(adapter.schedule, function()
            local ran, failure = pcall(scan)
            pending = false
            if not ran then
                disabled = true
                adapter.log("DISABLED unexpected scan failure=" .. tostring(failure):sub(1, 512):gsub("[%c]", " "))
            end
        end)
        if not ok then
            pending = false
            disabled = true
            adapter.log("DISABLED schedule failure=" .. tostring(err):sub(1, 512):gsub("[%c]", " "))
        end
    end

    return { request = request }
end

return M
