-- RockayStoryProbe (throwaway experiment 004). Do story missions use the same job system as
-- regular jobs, and can one be opened in an Invite Only quickplay lobby the way RockayBridge does?
--   Ctrl+Alt+F7  (campaign city map or a job's preparation): dump jobs, story goals and the
--                story mission tables, look for a quickplay mission with the same level+scenario.
--   Ctrl+Alt+F11 (multiplayer menu, Play hub): open an Invite Only lobby for the story job
--                picked by F7, and tell RockayBridge so its normal capture/apply works.
-- Read-only on the campaign except that F7 builds throwaway mission objects through the
-- mission databases' own getters. Does not touch RockayBridge's keys or code.
local VERSION = "0.1.7"
local DIR = "Mods\\RockayStoryProbe\\"
local DUMP_FILE = DIR .. "story_dump.txt"
local CAND_FILE = DIR .. "candidate.txt"
local BRIDGE_WANTED = "Mods\\RockayBridge\\wanted.txt"
local mods = { ModifierKey.CONTROL, ModifierKey.ALT }

local SUBTYPES = { [0] = "MoneyMaking", "Story", "BigHeist", "Survival", "Character",
    "WarehouseAttack", "Weaken", "HordeMode" }
local JOBTYPES = { [0] = "NeutralAttack", "RivalAttack", "FPSMission", "StoryTrade", "Cinematic",
    "TradeSell", "TradeBuy", "Defence", "Ambush" }
local GOALTYPES = { [0] = "INVALID", "Story", "SideQuest", "MoneyMaking", "Primary" }
local GOALSTATUS = { [0] = "None", "InPool", "InProgress", "Failed", "Success" }

-- helpers ------------------------------------------------------------------------------
local out = nil
local function log(msg)
    msg = tostring(msg)
    print("[RSP] " .. msg .. "\n")
    if out then out:write(msg .. "\n"); out:flush() end
end
local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end
local function live(o) return valid(o) and not o:GetFullName():find("Default__", 1, true) end
local function try(label, fn)
    local ok, a, b = pcall(fn)
    if not ok then log(label .. " ERROR " .. tostring(a)) end
    return ok, a, b
end
local function get(fn, default)
    local ok, v = pcall(fn)
    if ok and v ~= nil then return v end
    return default
end
local function cname(o) return get(function() return o:GetFName():ToString() end, nil) end
local function text(v) return get(function() return v:ToString() end, tostring(v)) end
local function path_of(cls)
    local full = get(function() return cls:GetFullName() end, nil)
    return full and (full:match("%s(/.+)$") or full) or nil
end
local function enum(tbl, v) v = tonumber(v); return v and ((tbl[v] or "?") .. "(" .. v .. ")") or "?" end
local function first_live(class)
    for _, o in ipairs(FindAllOf(class) or {}) do if live(o) then return o end end
    return nil
end
local function read_kv(path)
    local fh = io.open(path, "r")
    if not fh then return nil end
    local c = {}
    for line in fh:lines() do
        local k, v = line:match("^([%w_]+)=(.*)$")
        if k then c[k] = tonumber(v) or v end
    end
    fh:close()
    return c
end
local function write_kv(path, c)
    local fh = io.open(path, "w")
    if not fh then log("WRITE_FAILED " .. path); return end
    for k, v in pairs(c) do fh:write(k .. "=" .. tostring(v) .. "\n") end
    fh:close()
end

-- UFunction array returns come back as plain Lua tables in UE4SS-CB, property arrays as
-- TArray wrappers with ForEach (0.1.0 assumed ForEach everywhere). Accept both.
local function each(arr, fn)
    if arr == nil then return end
    if type(arr) == "table" then
        for i, v in ipairs(arr) do
            if type(v) == "userdata" or type(v) == "table" then
                local ok, inner = pcall(function() return v:get() end)
                if ok and inner ~= nil then v = inner end
            end
            fn(i, v)
        end
        return
    end
    arr:ForEach(function(i, e) fn(i, e:get()) end)
end

-- Mission object -> plain row (getters only; the same ones RockayBridge already uses).
local function describe(m)
    local r = { obj = cname(get(function() return m:GetClass() end)) or "?" }
    local id = get(function() return m:GetId() end)
    r.id = cname(id) or "?"
    r.id_path = path_of(id) or "?"
    r.type = enum(JOBTYPES, get(function() return m:GetType() end))
    r.subtype = enum(SUBTYPES, get(function() return m:GetMissionSubtype() end))
    r.fps = cname(get(function() return m:GetFPSMissionID() end)) or "-"
    r.scenario = get(function() return m:GetScenario().TagName:ToString() end, "-")
    r.name = text(get(function() return m:GetMissionName() end, "-"))
    r.crew = tostring(get(function() return m:GetMaxCrewSize() end, "?"))
    r.debrief = tostring(get(function() return m:GetDebriefType() end, "?"))
    r.selected = tostring(get(function() return m.bIsSelected end, "?"))
    return r
end
local function row_line(r)
    return string.format("id=%s obj=%s type=%s subtype=%s fps=%s scenario=%s crew=%s debrief=%s name=%q",
        r.id, r.obj, r.type, r.subtype, r.fps, r.scenario, r.crew, r.debrief, r.name)
end
local function is_story(r)
    return r.obj:find("Story", 1, true) or r.id:find("^BP_story_") or r.subtype:find("^Story")
        or not r.type:find("^FPSMission")
end

-- Work in small slices on the game thread so a long table scan never blocks a frame for long.
local function run_slices(items, per_tick, fn, done)
    local i = 0
    local function tick()
        ExecuteInGameThread(function()
            local stop = math.min(i + per_tick, #items)
            while i < stop do
                i = i + 1
                try("SLICE " .. i, function() fn(items[i], i) end)
            end
            if i < #items then ExecuteWithDelay(30, tick) else try("SLICE_DONE", done) end
        end)
    end
    tick()
end

local function ids_by_subtype(db)
    local all, seen = {}, {}
    for sub = 0, 7 do
        local n = 0
        try("SUBTYPE " .. sub, function()
            each(db:GetFpsMissionsIdsWithSubType(sub), function(_, cls)
                local nm = cname(cls)
                if nm and not seen[nm] then
                    seen[nm] = true; n = n + 1
                    all[#all + 1] = { cls = cls, name = nm, sub = sub }
                end
            end)
        end)
        log("  subtype " .. enum(SUBTYPES, sub) .. ": " .. n .. " ids")
    end
    return all
end

-- hooks: log when the goal/story side reacts to a job (BP hooks, registered once) ---------
local hooked = {}
local function hook_story_events()
    local gm = first_live("BP_GoalManagerComponent_C")
    local jm = first_live("BP_JobManagerComponent_C")
    local targets = {}
    if gm then
        local p = path_of(gm:GetClass())
        for _, f in ipairs({ "OnJobCompleted", "OnCutsceneFinished", "OnGoalStatusChanged_Trigger",
            "HandleGoalCompleted" }) do targets[#targets + 1] = p .. ":" .. f end
    end
    if jm then
        local p = path_of(jm:GetClass())
        for _, f in ipairs({ "ProcessReturnedFromFpsData", "Job Completed Processing", "PlayCinematicMission",
            "DoCinematicMission", "RefreshStoryGoalMissionsOnMap" }) do targets[#targets + 1] = p .. ":" .. f end
    end
    for _, t in ipairs(targets) do
        if not hooked[t] then
            local fn = StaticFindObject(t)
            if valid(fn) then
                local short = t:match(":(.+)$")
                local ok = pcall(function()
                    RegisterHook(t, function() print("[RSP] EVENT " .. short .. " t=" .. os.time() .. "\n") end)
                end)
                hooked[t] = ok
                log("HOOK " .. short .. " ok=" .. tostring(ok))
            else
                log("HOOK " .. t .. " not found")
            end
        end
    end
end

-- Ctrl+Alt+F7: campaign dump -----------------------------------------------------------
local busy = false
local function campaign_dump()
    if busy then log("BUSY"); return end
    local jm = first_live("BP_JobManagerComponent_C")
    if not jm then print("[RSP] F7 needs the campaign (city map or a job's preparation)\n"); return end
    busy = true
    out = io.open(DUMP_FILE, "w")
    log("RockayStoryProbe " .. VERSION .. " campaign dump " .. os.date("!%Y-%m-%dT%H:%M:%SZ"))
    local fin = first_live("BP_FinanceManagerComponent_C")
    local day = first_live("BP_DailyManagerComponent_C")
    log("day=" .. tostring(day and day.CurrentDay) .. " balance=" .. tostring(fin and fin.Balance))

    -- 1. Current job and every job on the map (same manager RockayBridge uses).
    local cur = get(function() return jm.CurrentJob end)
    log("== current job")
    if valid(cur) then log("CURRENT " .. row_line(describe(cur))) else log("CURRENT none") end
    log("== jobs on map")
    local story_jobs = {}
    try("JOBS", function()
        each(jm:GetAllJobs(), function(_, m)
            if valid(m) then
                local r = describe(m)
                local goal = get(function() return jm:GetGoalRelatedToMission(m:GetId()) end)
                if valid(goal) then
                    r.goal = cname(get(function() return goal:GetId() end)) or cname(goal:GetClass()) or "?"
                    r.goal_type = enum(GOALTYPES, get(function() return goal:GetType() end))
                else
                    r.goal, r.goal_type = "-", "-"
                end
                local flag = is_story(r) and "STORY " or "JOB "
                log(flag .. row_line(r) .. " goal=" .. r.goal .. " goal_type=" .. r.goal_type)
                if flag == "STORY " then story_jobs[#story_jobs + 1] = r end
            end
        end)
    end)

    -- 2. Active goals: which story goal owns which mission IDs.
    log("== active goals")
    local gm = first_live("BP_GoalManagerComponent_C")
    if gm then
        try("GOALS", function()
            each(gm:GetActiveGoals(), function(_, g)
                if valid(g) then
                    local ids = {}
                    pcall(function()
                        each(g:GetMissions(), function(_, x) ids[#ids + 1] = cname(x) or "?" end)
                    end)
                    log(string.format("GOAL id=%s type=%s status=%s title=%q missions=%s",
                        cname(get(function() return g:GetId() end)) or "?",
                        enum(GOALTYPES, get(function() return g:GetType() end)),
                        enum(GOALSTATUS, get(function() return g:GetGoalResult() end)),
                        text(get(function() return g:GetTitle() end, "-")), table.concat(ids, ",")))
                end
            end)
        end)
    else
        log("GOALS no BP_GoalManagerComponent_C")
    end
    try("HOOKS", hook_story_events)

    -- 3. Mission tables: campaign story IDs and every quickplay ID, resolved to level+scenario.
    local meta, quick = nil, nil
    for _, db in ipairs(FindAllOf("META_MissionsDatabase") or {}) do
        if live(db) and not db:GetFullName():find("Quick", 1, true) then
            meta = meta or db; log("DB meta " .. db:GetFullName())
        end
    end
    for _, db in ipairs(FindAllOf("QuickMissionsDatabase") or {}) do
        if live(db) then quick = quick or db; log("DB quick " .. db:GetFullName()) end
    end
    if not meta or not quick then log("DB missing meta=" .. tostring(meta ~= nil) .. " quick=" .. tostring(quick ~= nil)) end
    log("== campaign mission table")
    local meta_ids = meta and ids_by_subtype(meta) or {}
    log("== quickplay mission table")
    local quick_ids = quick and ids_by_subtype(quick) or {}

    local campaign_story = {}
    for _, it in ipairs(meta_ids) do
        if it.sub ~= 0 then campaign_story[#campaign_story + 1] = it end
    end
    local quick_rows = {}
    local campaign_rows = {}
    local function finish()
        -- Coverage: every campaign non-money mission vs quickplay level+scenario.
        log("== coverage (campaign non-money missions -> quickplay)")
        local tally = {}
        for _, r in ipairs(campaign_rows) do
            local kind, twin = "none", "-"
            for _, q in ipairs(quick_rows) do
                if q.fps == r.fps and r.fps ~= "-" then
                    if q.scenario == r.scenario then kind, twin = "exact", q.id; break end
                    if kind == "none" then kind, twin = "level", q.id end
                end
            end
            local t = tally[r.sub] or { exact = 0, level = 0, none = 0 }
            t[kind] = t[kind] + 1; tally[r.sub] = t
            log(string.format("COVER %s %s %s fps=%s scenario=%s twin=%s name=%q", kind, r.sub, r.id, r.fps, r.scenario, twin, r.name))
        end
        for sub, t in pairs(tally) do
            log(string.format("COVER_SUM %s exact=%d level_only=%d none=%d", sub, t.exact, t.level, t.none))
        end
        -- Match story jobs on the map (and the current job) against quickplay level+scenario.
        log("== matches (story jobs on map and current job -> quickplay)")
        local targets = {}
        for _, r in ipairs(story_jobs) do targets[#targets + 1] = r end
        if valid(cur) then
            local r = describe(cur)
            local dup = false
            for _, t in ipairs(targets) do if t.id == r.id then dup = true end end
            if not dup then targets[#targets + 1] = r end
        end
        local pick = nil
        for _, r in ipairs(targets) do
            local exact, level = {}, {}
            for _, q in ipairs(quick_rows) do
                if q.fps == r.fps and r.fps ~= "-" then
                    if q.scenario == r.scenario then exact[#exact + 1] = q else level[#level + 1] = q end
                end
            end
            log(string.format("MATCH %s fps=%s scenario=%s exact=%d level_only=%d",
                r.id, r.fps, r.scenario, #exact, #level))
            for _, q in ipairs(exact) do log("  exact " .. q.id .. " (" .. q.sub .. ") " .. q.name) end
            for _, q in ipairs(level) do log("  level " .. q.id .. " (" .. q.sub .. ") scenario=" .. q.scenario) end
            -- Candidate for F11: the selected story job first, else the first story job.
            local best = exact[1] or level[1]
            local entry = { campaign_id = r.id, campaign_path = r.id_path, fps = r.fps, scenario = r.scenario,
                qp_id = best and best.id or "", qp_path = best and best.path or "",
                match = exact[1] and "exact" or (level[1] and "level" or "none") }
            if r.selected == "true" or (cur and r.id == cname(get(function() return cur:GetId() end))) then
                pick = entry
            elseif not pick and is_story(r) then
                pick = entry
            end
        end
        if pick then
            pick.stamp = os.time()
            write_kv(CAND_FILE, pick)
            log("CANDIDATE campaign=" .. pick.campaign_id .. " qp=" .. (pick.qp_id ~= "" and pick.qp_id or "none")
                .. " match=" .. pick.match)
        else
            log("CANDIDATE none (no story job on the map and no current job)")
        end
        log("DONE")
        if out then out:close(); out = nil end
        busy = false
        print("[RSP] F7 dump written to " .. DUMP_FILE .. "\n")
    end

    -- Resolve campaign story-family rows, then all quickplay rows, a few per frame.
    log("== campaign non-moneymaking rows (level+scenario)")
    run_slices(campaign_story, 4, function(it)
        local m = meta:GetMissionObject(jm, it.cls)
        if valid(m) then
            local r = describe(m)
            log(string.format("CAMPAIGN %s %s", enum(SUBTYPES, it.sub), row_line(r)))
            r.sub = SUBTYPES[it.sub] or tostring(it.sub)
            campaign_rows[#campaign_rows + 1] = r
        else
            log("CAMPAIGN " .. it.name .. " no object")
        end
    end, function()
        log("== quickplay rows (level+scenario)")
        run_slices(quick_ids, 4, function(it)
            local m = quick:GetQuickMissionObject(jm, it.cls)
            if valid(m) then
                local r = describe(m)
                local q = { id = it.name, path = path_of(it.cls) or "", sub = SUBTYPES[it.sub] or tostring(it.sub),
                    fps = r.fps, scenario = r.scenario, name = r.name }
                quick_rows[#quick_rows + 1] = q
                log("QUICK " .. q.sub .. " " .. row_line(r))
            else
                log("QUICK " .. it.name .. " no object")
            end
        end, function()
            log("QUICK resolved " .. #quick_rows .. " of " .. #quick_ids .. " ")
            finish()
        end)
    end)
end

-- Ctrl+Alt+F11: open the F7 candidate in an Invite Only lobby (multiplayer menu) -------
local function open_lobby()
    if out then out:close() end
    out = io.open(DIR .. "lobby_log.txt", "a")
    log("RockayStoryProbe " .. VERSION .. " F11 " .. os.date("!%Y-%m-%dT%H:%M:%SZ"))
    local c = read_kv(CAND_FILE)
    if not c or not c.campaign_id then log("F11 no candidate.txt: press Ctrl+Alt+F7 in the story job's preparation first"); return end
    local qjm, cur = nil, nil
    for _, m in ipairs(FindAllOf("BP_Quick_JobManagerComponent_C") or {}) do
        if live(m) then
            qjm = qjm or m
            if valid(get(function() return m.CurrentMission end)) then qjm, cur = m, m.CurrentMission; break end
        end
    end
    if not qjm then log("F11 needs the multiplayer menu (Play)"); return end
    -- Try, in order: quickplay twin with the same level+scenario, then the campaign story ID itself.
    -- Exact twin first; a level-only twin plays another scenario, so try the story ID before it.
    local tries = {}
    local twin = (c.qp_path and c.qp_path ~= "") and { label = "quickplay twin (" .. tostring(c.match) .. ")", path = c.qp_path }
    if twin and c.match == "exact" then tries[#tries + 1] = twin end
    if c.campaign_path and c.campaign_path ~= "" then tries[#tries + 1] = { label = "campaign story ID", path = c.campaign_path } end
    if twin and c.match ~= "exact" then tries[#tries + 1] = twin end
    local job, used = nil, nil
    for _, t in ipairs(tries) do
        local cls = StaticFindObject(t.path)
        if not valid(cls) and LoadAsset ~= nil then
            pcall(function() LoadAsset((t.path:gsub("_C$", ""))) end)
            cls = StaticFindObject(t.path)
        end
        if not valid(cls) then
            log("F11 " .. t.label .. ": class not loadable " .. t.path)
        else
            local ok, m = pcall(function() return qjm:DEBUG_CreateMission(cls) end)
            if ok and valid(m) then
                local r = describe(m)
                log("F11 " .. t.label .. ": created " .. row_line(r))
                if r.fps ~= "-" then job, used = m, t; break end
                log("F11 " .. t.label .. ": no level on the object, trying next")
            else
                log("F11 " .. t.label .. ": DEBUG_CreateMission failed " .. tostring(m))
            end
        end
    end
    if not job then log("F11 RESULT no launchable mission for " .. c.campaign_id); return end
    local ud = 1
    if valid(cur) then ud = tonumber(get(function() return cur:GetUserDifficulty() end, 1)) or 1 end
    try("F11_CONFIG", function() qjm:SetMissionConfiguration(job, ud, 2) end)
    try("F11_SET", function() log("F11 SetCurrentJob=" .. tostring(qjm:SetCurrentJob(job))) end)
    local qp_id = cname(get(function() return job:GetId() end)) or "?"
    -- Tell RockayBridge which campaign job a win in this lobby belongs to (its wanted.txt format).
    write_kv(BRIDGE_WANTED, { campaign_id = c.campaign_id, qp_id = qp_id, fps = c.fps, scenario = c.scenario,
        swapped = 1, need_session = 0, story = 1, stamp = os.time() })
    log("F11 RockayBridge wanted.txt -> campaign=" .. c.campaign_id .. " qp=" .. qp_id)
    if valid(cur) then log("F11 RESULT lobby switched to " .. qp_id .. " via " .. used.label); return end
    local opened = false
    for _, mb in ipairs(FindAllOf("UMG_MultiplayerMenuBase_C") or {}) do
        if not opened and live(mb) then
            opened = pcall(function() mb["Open Multiplayer LobbyWithMission"](mb, job) end)
        end
    end
    if not opened then
        local gm = first_live("BP_GameMode_Menu_C")
        if gm then opened = pcall(function() gm:RequestMissionLobby(job) end) end
    end
    log("F11 lobby request opened=" .. tostring(opened) .. " for " .. qp_id .. " via " .. used.label)
    local n = 0
    local function press()
        n = n + 1
        for _, w in ipairs(FindAllOf("UMG_MultiplayerLobby_Intro_C") or {}) do
            if live(w) and get(function() return w:IsVisible() end, false) then
                w:OnContinue(); log("F11 RESULT lobby open, Continue pressed after " .. n); return
            end
        end
        if n < 20 then ExecuteWithDelay(500, function() ExecuteInGameThread(function() try("F11_PRESS", press) end) end)
        else log("F11 RESULT intro screen never visible") end
    end
    ExecuteWithDelay(500, function() ExecuteInGameThread(function() try("F11_PRESS", press) end) end)
end


-- Crash trace (0.1.3): the game writes no crash log, so record every step of the quickplay
-- result path to our own file, flushed per line, plus the active game mode once a second.
-- The last line before a crash shows where it died. Log-only BP hooks, registered once.
local TRACE_FILE = DIR .. "trace.txt"
local function trace(msg)
    local fh = io.open(TRACE_FILE, "a")
    if fh then fh:write(os.date("!%H:%M:%S ") .. msg .. "\n"); fh:flush(); fh:close() end
end
local QPS = "/Game/00_Main/Core/GameModes/BP_GameState_QuickplayMenu.BP_GameState_QuickplayMenu_C:"
local QJM = "/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_quick_JobManagerComponent_C:"
local TRACE_FNS = {
    QJM .. "StartMission", QJM .. "ProcessMissionResult", QJM .. "Mission Results Not Processed",
    QJM .. "Add Finished Mission ID", QJM .. "HandleReturnedHeisters", QJM .. "GetMissionValues",
    QJM .. "Save Job Manager Data", QJM .. "Multicast SavePlayedJobStatistics", QJM .. "ReceiveBeginPlay",
    QJM .. "InitializeJobManager", QJM .. "LoadJobManagerData",
    QPS .. "ReceiveBeginPlay", QPS .. "ProcessMissionResults", QPS .. "PrepareDebriefData",
    QPS .. "Set Debrief Data", QPS .. "Calculate Mission Score",
    -- 0.1.3: hooking GetMissionRating (TMap parameter) crashed UE4SS ("MapProperty not
    -- supported"). Never hook functions with TMap parameters.
    QPS .. "GetDebriefDataFromFPS", QPS .. "CheckMissionUnlocks", QPS .. "OnMissionFinished",
    QPS .. "Gather Progression Xp Data", QPS .. "CheckAndHandleUnlocks",
    QPS .. "TryOpenPendingRewardsAndLevels", QPS .. "OnProcessMissionProgressionResult",
    QPS .. "ShouldShowDebrief", QPS .. "OpenCorrectScreen", QPS .. "ShowMainMenu",
    QPS .. "GetQuickPlayMissionFPSData", QPS .. "GetMetaMissionFPSData", QPS .. "Get Mission Data from ID",
}

-- 0.1.5: read the quickplay result field by field, the way RockayBridge's capture does,
-- 1.5 s after PrepareDebriefData, tracing before each read. Run with RockayBridge off:
-- the last READ line before a crash names the field that kills it.
local reading = false
local function read_result()
    local gs = nil
    for _, g in ipairs(FindAllOf("BP_GameState_QuickplayMenu_C") or {}) do if live(g) then gs = g end end
    if not gs then trace("READ no game state"); return end
    trace("READ MissionResult struct")
    local r = gs.MissionResult
    local function f(name, fn)
        trace("READ " .. name)
        local ok, v = pcall(fn)
        trace("  -> " .. tostring(ok) .. " " .. tostring(v))
    end
    f("bIsFilled", function() return r.bIsFilled end)
    -- 0.1.5 showed reading MissionClassID crashes for a campaign story ID; skip it.
    for _, k in ipairs({ "MissionResult", "ObjectiveValue", "BonusValue", "BonusCash", "Score", "Rating",
        "bCleanExecution", "bBonusObjective", "GameplayTime" }) do
        f(k, function() return r[k] end)
    end
    f("RewardCalculations", function()
        local n = 0
        r.RewardCalculations:ForEach(function(i, e)
            trace("  calc " .. i .. " get")
            local x = e:get()
            trace("  calc " .. i .. " tag")
            local tag = x.RowType.TagName:ToString()
            trace("  calc " .. i .. " " .. tag .. " " .. tostring(x.Value) .. "/" .. tostring(x.Score))
            n = n + 1
        end)
        return n
    end)
    f("Heisters", function()
        local n = 0
        r.Heisters:ForEach(function(i, e)
            trace("  heister " .. i .. " get")
            local h = e:get()
            trace("  heister " .. i .. " IsBot")
            trace("  heister " .. i .. " bot=" .. tostring(h.IsBot))
            n = n + 1
        end)
        return n
    end)
    trace("READ done")
end
function schedule_result_read()
    if reading then return end
    reading = true
    ExecuteWithDelay(1500, function()
        ExecuteInGameThread(function()
            pcall(read_result)
            reading = false
        end)
    end)
end
local traced = {}
local last_mode = nil
LoopAsync(1000, function()
    ExecuteInGameThread(function()
        pcall(function()
            for _, t in ipairs(TRACE_FNS) do
                if not traced[t] then
                    local fn = StaticFindObject(t)
                    if fn ~= nil and fn:IsValid() then
                        local short = t:match("([%w_]+_C:.+)$") or t
                        traced[t] = pcall(function()
                            RegisterHook(t, function()
                                trace("CALL " .. short)
                                if short:find(":PrepareDebriefData$") then schedule_result_read() end
                            end)
                        end)
                        trace("HOOK " .. short .. " ok=" .. tostring(traced[t]))
                    end
                end
            end
            local gm = FindFirstOf("GameModeBase")
            local mode = (gm ~= nil and gm:IsValid()) and gm:GetFullName() or "none"
            if mode ~= last_mode then last_mode = mode; trace("MODE " .. mode) end
        end)
    end)
    return false
end)
trace("BOOT RockayStoryProbe " .. VERSION)


-- Ctrl+Alt+F10 (debug, in a running mission): win it through the game's own end-mission path,
-- so the result screen, quickplay debrief and RockayBridge capture/apply all run as normal.
-- Prefers the cheat manager's WinMission(); falls back to
-- IGS_PaybackGameplayStatics.EndMission(wco, Res_Success). Loot is whatever was bagged.
local function win_mission()
    local pc = nil
    for _, p in ipairs(FindAllOf("PlayerController") or {}) do if live(p) then pc = p end end
    if not pc then trace("WIN no player controller"); print("[RSP] WIN no player controller\n"); return end
    local cm = nil
    for _, c in ipairs(FindAllOf("PaybackCheatManager") or {}) do if live(c) then cm = c end end
    if cm then
        local ok, err = pcall(function() cm:WinMission() end)
        trace("WIN cheat manager WinMission ok=" .. tostring(ok) .. " " .. tostring(err or ""))
        print("[RSP] WIN cheat manager WinMission ok=" .. tostring(ok) .. "\n")
        if ok then return end
    end
    local gs = StaticFindObject("/Script/Payback.Default__IGS_PaybackGameplayStatics")
    if not valid(gs) then trace("WIN no IGS_PaybackGameplayStatics"); print("[RSP] WIN no gameplay statics\n"); return end
    local ok, err = pcall(function() gs:EndMission(pc, 2) end)
    trace("WIN EndMission(Res_Success) ok=" .. tostring(ok) .. " " .. tostring(err or ""))
    print("[RSP] WIN EndMission(Res_Success) ok=" .. tostring(ok) .. "\n")
end
RegisterKeyBind(Key.F10, mods, function() ExecuteInGameThread(function() pcall(win_mission) end) end)

RegisterKeyBind(Key.F7, mods, function() ExecuteInGameThread(function() try("F7", campaign_dump) end) end)
RegisterKeyBind(Key.F11, mods, function() ExecuteInGameThread(function() try("F11", open_lobby) end) end)
print("[RSP] BOOT RockayStoryProbe " .. VERSION .. " Ctrl+Alt+F7 campaign dump, Ctrl+Alt+F11 story lobby, Ctrl+Alt+F10 win mission\n")
