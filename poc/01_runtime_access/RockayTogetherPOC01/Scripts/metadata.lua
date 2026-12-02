-- Disposable POC 01 metadata-only capture. No field values or UFunctions invoked.
-- new(adapter, targets, limits) -> { request() }; all inputs are trusted source
-- constants, not external payloads. Adapter owns Unreal access on queued callback:
-- find(path)->borrowed UObject|nil; name(object)->string|nil;
-- each_property(class_object, callback(property)); field(property)->name, base_type.
-- Only Class targets are enumerated: this fork's UFunction wrapper does not
-- inherit the UStruct Lua iterator. Other kinds are explicit coverage skips.
-- log(string), clock()->CPU seconds, schedule(callback). Errors disable requests.
-- All borrowed objects/properties are used immediately, never retained across calls.
local M = {}

local function text(value)
    if type(value) ~= "string" or #value > 1024 then
        error("metadata string missing or exceeds 1024 bytes")
    end
    return value:gsub("[%c]", " ")
end

function M.new(adapter, targets, limits)
    local pending, disabled, sequence = false, false, 0
    local function capture()
        sequence = sequence + 1
        local started = adapter.clock()
        local found, missing, fields, truncated, callbacks, skipped = 0, 0, 0, false, 0, 0
        adapter.log("META_BEGIN scan=" .. sequence .. " targets=" .. #targets
            .. " per_target=" .. limits.per_target .. " total_fields=" .. limits.total_fields
            .. " cpu_budget_ms=" .. limits.cpu_ms)
        local function expired()
            return (adapter.clock() - started) * 1000 >= limits.cpu_ms
        end
        local ok, failure = pcall(function()
            for _, target in ipairs(targets) do
                if expired() or fields >= limits.total_fields then
                    truncated = true
                    break
                end
                local object = adapter.find(target.path)
                local name = object and adapter.name(object)
                if name == nil then
                    missing = missing + 1
                    adapter.log("META_MISSING path=" .. target.path)
                else
                    -- Reject wrong-kind or unexpected lookup results before treating
                    -- the object as UStruct/UFunction and touching its metadata.
                    if name ~= target.kind .. " " .. target.path then
                        error("lookup mismatch: " .. text(name))
                    end
                    found = found + 1
                    adapter.log("META_TARGET path=" .. name)
                    if target.kind ~= "Class" then
                        skipped = skipped + 1
                        adapter.log("META_SKIP_FIELDS path=" .. target.path
                            .. " reason=wrapper_has_no_verified_property_iterator")
                    else
                        local count = 0
                        adapter.each_property(object, function(property)
                            callbacks = callbacks + 1
                            -- Upstream 3.0.1 supports true = stop for this iterator.
                            -- Retain guards if fork ignores it; no further field reads.
                            if count >= limits.per_target or fields >= limits.total_fields or expired() then
                                truncated = true
                                return true
                            end
                            local field_name, base_type = adapter.field(property)
                            adapter.log("META_FIELD owner=" .. target.path .. " name="
                                .. text(field_name) .. " base_type=" .. text(base_type))
                            count = count + 1
                            fields = fields + 1
                            -- 3.0.1 consumes a boolean in get_bool(), then discards
                            -- index 2 again on false. Nil avoids that continuation
                            -- path; true remains reserved for stopping the iterator.
                            return nil
                        end)
                    end
                end
            end
        end)
        local status = "COMPLETE"
        if not ok then
            status = "ERROR"
            disabled = true
            adapter.log("META_ERROR detail=" .. tostring(failure):sub(1, 512):gsub("[%c]", " "))
        elseif truncated or missing > 0 or skipped > 0 then
            status = "PARTIAL"
        end
        adapter.log(string.format(
            "META_END scan=%d status=%s found=%d missing=%d fields=%d callbacks=%d skipped=%d truncated=%s errors=%d cpu_ms=%.1f",
            sequence, status, found, missing, fields, callbacks, skipped, tostring(truncated),
            ok and 0 or 1, (adapter.clock() - started) * 1000))
    end

    local function request()
        if disabled then
            adapter.log("DISABLED metadata request rejected; restart after evidence review")
            return
        end
        if pending then
            adapter.log("BUSY metadata capture already queued/running")
            return
        end
        pending = true
        adapter.log("META_QUEUED awaiting game-thread callback")
        local ok, failure = pcall(adapter.schedule, function()
            local ran, err = pcall(capture)
            pending = false
            if not ran then
                disabled = true
                adapter.log("DISABLED metadata failure=" .. tostring(err):sub(1, 512):gsub("[%c]", " "))
            end
        end)
        if not ok then
            pending, disabled = false, true
            adapter.log("DISABLED metadata schedule failure=" .. tostring(failure):sub(1, 512):gsub("[%c]", " "))
        end
    end
    return { request = request }
end

return M
