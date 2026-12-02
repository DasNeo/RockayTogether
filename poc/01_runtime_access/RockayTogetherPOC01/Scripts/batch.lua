-- new(api, stages, focused_stages?) -> { request(), request_focused?() }.
-- stages are fixed source constants: {name, run(stage_api)}. run is synchronous;
-- existing probe request methods receive an immediate scheduler only while the
-- outer callback is already dispatched through verified game-thread queue.
-- A delay callback ONLY queues next stage. No object references cross stages.
-- Both entrypoints share one pending request and disable state. Errors stop
-- future batches. Absence and truncation stay explicit in each stage log.
local M = {}
function M.new(api, stages, focused_stages)
    assert(#stages > 0 and #stages <= 6, "batch stage limit")
    if focused_stages then
        assert(#focused_stages > 0 and #focused_stages <= 6, "focused batch stage limit")
    end
    local busy, disabled, generation = false, false, 0
    local function request(active_stages)
        if disabled then api.log("DISABLED batch request rejected"); return end
        if busy then api.log("BUSY batch pending"); return end
        busy = true
        generation = generation + 1
        local token, started = generation, api.clock()
        local function finish(status, detail)
            if token ~= generation or not busy then return end
            busy = false
            if status == "ERROR" then disabled = true end
            api.log("BATCH_END batch=" .. token .. " status=" .. status .. " detail="
                .. tostring(detail):sub(1,512):gsub("[%c]", " ")
                .. string.format(" reported_elapsed_ms=%.1f", (api.clock()-started)*1000))
        end
        local queue
        queue = function(index)
            if token ~= generation or not busy then return end
            local active = true
            local ok, err = pcall(api.schedule, function()
                if not active or token ~= generation or not busy then return end
                active = false
                local failed = false
                local stage_api = {}
                for key,value in pairs(api) do stage_api[key]=value end
                stage_api.schedule = function(callback) callback() end
                stage_api.log = function(line)
                    if line:match("^OWNED_ERROR") or line:match("^META_ERROR")
                        or line:match("^INSTANCE_ERROR") or line:match("^DISABLED") then failed=true end
                    api.log(line)
                end
                local stage = active_stages[index]
                api.log("BATCH_STAGE_BEGIN batch=" .. token .. " stage=" .. index .. " name=" .. stage.name)
                local ran, failure = pcall(stage.run, stage_api)
                api.log("BATCH_STAGE_END batch=" .. token .. " stage=" .. index .. " name=" .. stage.name)
                if not ran or failed then finish("ERROR", ran and "stage_error_see_log" or failure); return end
                if index == #active_stages then finish("COMPLETE", "configured_stages_attempted_not_feasibility_pass"); return end
                local delay_active = true
                local delayed, delay_error = pcall(api.delay, 1000, function()
                    if not delay_active or token ~= generation or not busy then return end
                    delay_active = false
                    queue(index+1)
                end)
                if not delayed then delay_active=false; finish("ERROR", delay_error) end
            end)
            if not ok then active=false; finish("ERROR", err) end
        end
        api.log("BATCH_BEGIN batch=" .. token .. " stages=" .. #active_stages .. " delay_ms=1000")
        queue(1)
    end
    return {
        request = function() request(stages) end,
        request_focused = focused_stages and function() request(focused_stages) end
    }
end
return M
