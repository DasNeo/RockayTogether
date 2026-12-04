-- RockayStoryProbe (throwaway experiment 004). Do story missions use the same job system as
-- regular jobs, and can one be opened in an Invite Only quickplay lobby the way RockayBridge does?
--   Ctrl+Alt+F7  (campaign city map or a job's preparation): dump jobs, story goals and the
--                story mission tables, look for a quickplay mission with the same level+scenario.
--   Ctrl+Alt+F11 (multiplayer menu, Play hub): open an Invite Only lobby for the story job
--                picked by F7, and tell RockayBridge so its normal capture/apply works.
-- Read-only on the campaign except that F7 builds throwaway mission objects through the
-- mission databases' own getters. Does not touch RockayBridge's keys or code.
-- 0.1.9 (issue #8): F7 also records the current job's map tile, and F11 passes it on, so the
-- bridge can tell turf wars with the same mission ID apart.
-- 0.2.0 (experiment 010): a turf war from quickplay had no enemies or soldiers. The campaign sends
-- their numbers with IGS_MetaTransferHandler.SetMetaData before launch (ApplyPlayerSoldierAmount,
-- ApplyEnemyStrength). F7 runs those two for the open turf war, catches the values with a hook
-- and stores them in candidate.txt; F11 sends them again before the lobby opens.
-- 0.2.3: in a mission, Ctrl+Alt+F8 dumps the Meta2FPS struct (enemy gang, tiers...) to
-- meta2fps_last.txt, and the first dump also to meta2fps_campaign.txt (take it in a turf war
-- started from the campaign). Ctrl+Alt+F12 copies the campaign dump's enemy and ally fields into
-- the running mission's struct and sends the turf numbers again.
local VERSION = "0.3.3"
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
-- turf wars (0.2.0) ---------------------------------------------------------------------
local TH_PATH = "/Script/Common_Save.Default__IGS_MetaTransferHandler"
local function gtag(s) return { TagName = FName(s) } end
-- 0.3.1: the real values for a turf war, from the campaign's own functions.
-- Army numbers: the campaign's ApplyPlayerSoldierAmount / ApplyEnemyStrength set them with
-- SetMetaData, then we read them back from the live transfer handler's MetaData map.
-- Out-parameter calls failed in 010, so the start-struct values use single-return functions.
local function find_handler()
    for _, h in ipairs(FindAllOf("IGS_MetaTransferHandler") or {}) do
        if live(h) then return h end
    end
    return nil
end

local function num(v)
    if v == nil then return nil end
    local n = tonumber(v)
    if n then return n end
    if type(v) == "userdata" then return tonumber(get(function() return v:get() end, nil)) end
    return nil
end

-- 0.3.2: the MetaData map (TMap) can't be read from Lua (round 2). Capture the enemy army instead
-- with a Blueprint post-hook on the city map's GetAiArmySizeOnTile, which ApplyEnemyStrength calls.
-- Its numeric parameters are inGang, then the three outputs: AiArmySize,
-- ConcurrentlySpawnedAiSoldiers, ConcurrentlySpawnedPlayerSoldiers.
local ARMY_FN = "/Game/CrimeBossMeta/Core/MainMenu/Managers/BP_CityMapComponent.BP_CityMapComponent_C:GetAiArmySizeOnTile"
local army_hooked, army_seen = false, nil
local function hook_army()
    if army_hooked then return end
    local ok, err = pcall(function()
        RegisterHook(ARMY_FN, function() end, function(ctx, ...)
            local nums = {}
            for _, prm in ipairs({ ... }) do
                local n = num(get(function() return prm:get() end, nil))
                if n then nums[#nums + 1] = n end
            end
            army_seen = nums
            log("TW GetAiArmySizeOnTile numbers=" .. table.concat(nums, ","))
        end)
    end)
    army_hooked = ok
    log("TW hook GetAiArmySizeOnTile ok=" .. tostring(ok) .. (ok and "" or " " .. tostring(err)))
end

local function player_manager()
    return first_live("META_PlayerManagerComponent") or first_live("IGS_PlayerManagerBaseComponent")
end

-- 0.3.3: the prep screen shows both army numbers (011 round 3: 17 vs 23). Find where they live:
-- numeric properties of the turf war object and of live widgets whose class looks related.
local function numeric_props(o, max_depth)
    local outp = {}
    local cls = get(function() return o:GetClass() end, nil)
    local depth = 0
    while valid(cls) and depth < (max_depth or 3) do
        local cn = cname(cls) or "?"
        if cn == "UserWidget" or cn == "Object" or cn == "Widget" then break end
        pcall(function()
            cls:ForEachProperty(function(prop)
                local name = get(function() return prop:GetFName():ToString() end, nil)
                if name then
                    local v = get(function() return o[name] end, nil)
                    if type(v) == "number" or type(v) == "boolean" then outp[#outp + 1] = name .. "=" .. tostring(v) end
                end
            end)
        end)
        cls = get(function() return cls:GetSuperStruct() end, nil)
        depth = depth + 1
    end
    return outp
end

local function army_discovery(cur)
    log("ARMY turf war props: " .. table.concat(numeric_props(cur, 4), " "))
    local seen, names = 0, {}
    for _, w in ipairs(FindAllOf("UserWidget") or {}) do
        if live(w) then
            local cn = cname(get(function() return w:GetClass() end, nil)) or "?"
            local vis = get(function() return w:IsVisible() end, false)
            if vis then names[cn] = true end
            local low = cn:lower()
            if vis and (low:find("turf") or low:find("war") or low:find("army") or low:find("soldier")
                or low:find("prep") or low:find("strength") or low:find("gang")) then
                seen = seen + 1
                if seen <= 25 then log("ARMY widget " .. cn .. ": " .. table.concat(numeric_props(w, 2), " ")) end
            end
        end
    end
    local all = {}
    for n in pairs(names) do all[#all + 1] = n end
    table.sort(all)
    log("ARMY visible widget classes (" .. #all .. "): " .. table.concat(all, " "))
end

-- Returns "tag:value;tag:value" for a turf war, nil for any other job.
local function turf_meta(jm, cur)
    local war = get(function() return cur:GetWarTile().TagName:ToString() end, nil)
    if not war then return nil end
    local ty = tonumber(get(function() return cur:GetType() end, -1)) or -1
    local p = "MetaData.SmallHit." .. ((ty == 1) and "WZA" or "WZD")
    local function tg(s) return gtag(p .. s) end
    local vals = {}
    local soldiers = num(get(function() return cur:GetPLayersSoldiersAmount() end, nil))
    log("TW soldiers on the job=" .. tostring(soldiers))
    if not soldiers or soldiers <= 0 then
        local pm, o = player_manager(), {}
        local ok, err = pcall(function() pm:GetPlayerArmyAmount(o) end)
        local avail = num(o.outAvailableSoldiers)
        log("TW GetPlayerArmyAmount ok=" .. tostring(ok) .. " total=" .. tostring(num(o.outTotalSoldiers))
            .. " available=" .. tostring(avail) .. (ok and "" or " " .. tostring(err)))
        soldiers = avail
    end
    vals[p .. ".Heisters.Amount"] = soldiers
    pcall(function() army_discovery(cur) end)
    hook_army()
    army_seen = nil
    local ok, err = pcall(function()
        jm:ApplyEnemyStrength(cur, tg(".Enemy.Amount"), tg(".Enemy.SpawnAmount"), tg(".Heisters.SpawnAmount"))
    end)
    log("TW ApplyEnemyStrength ok=" .. tostring(ok) .. (ok and "" or " " .. tostring(err)))
    if army_seen and #army_seen >= 3 then
        local n = #army_seen
        vals[p .. ".Enemy.Amount"] = army_seen[n - 2]
        vals[p .. ".Enemy.SpawnAmount"] = army_seen[n - 1]
        vals[p .. ".Heisters.SpawnAmount"] = army_seen[n]
    end
    local parts = {}
    -- Fixed fallbacks (0.2.2, worked in 011) for anything the campaign did not give us.
    local wanted = { { ".Heisters.Amount", 20 }, { ".Enemy.Amount", 30 }, { ".Enemy.SpawnAmount", 8 },
        { ".Heisters.SpawnAmount", 6 } }
    for _, w in ipairs(wanted) do
        local v = vals[p .. w[1]]
        local src = "campaign"
        if not v or v <= 0 then v, src = w[2], "fallback" end
        parts[#parts + 1] = p .. w[1] .. ":" .. v
        log("TW " .. p .. w[1] .. "=" .. v .. " (" .. src .. ")")
    end
    log("TW war_tile=" .. war .. " type=" .. ty .. " meta=" .. table.concat(parts, ";"))
    return table.concat(parts, ";")
end

-- Returns "Field:value;..." for the start struct, from the campaign job manager.
local function turf_fps(jm, cur)
    local r = {}
    local function put(field, label, fn)
        local ok, v = pcall(fn)
        local n = ok and num(v) or nil
        log("TW fps " .. field .. " via " .. label .. " ok=" .. tostring(ok) .. " value=" .. tostring(n)
            .. (ok and "" or " " .. tostring(v)))
        if n and r[field] == nil then r[field] = n end
    end
    put("PrimaryEnemyVariation", "GetPrimaryEnemyVariationFromMission", function() return jm:GetPrimaryEnemyVariationFromMission(cur) end)
    if r.PrimaryEnemyVariation then
        put("PrimaryEnemyTier", "GetEnemyTier", function() return jm:GetEnemyTier(cur, r.PrimaryEnemyVariation) end)
    end
    put("AllyVariation", "GetAllyVariation", function() return cur:GetAllyVariation() end)
    -- 0.3.3: ally tier via GetEnemyTier for the ally gang (round 2: 0 for a tier-1 army; round 3:
    -- enemy tier 1 = 0, tier 3 = 4). Respect from the meta player manager.
    if r.AllyVariation then
        put("AllyTier", "GetEnemyTier(ally)", function() return jm:GetEnemyTier(cur, r.AllyVariation) end)
    end
    local pm = player_manager()
    if pm then put("Respect", "GetPlayerRespect", function() return pm:GetPlayerRespect() end) end
    put("ScenarioDifficulty", "CalculateDifficultyForMission", function() return jm:CalculateDifficultyForMission(cur) end)
    put("FPSDifficulty", "GetFPS_DifficultyForMission", function() return jm:GetFPS_DifficultyForMission(cur) end)
    put("Heat", "CalculateHeatState", function() return jm:CalculateHeatState(cur, true) end)
    local parts = {}
    for k, v in pairs(r) do parts[#parts + 1] = k .. ":" .. v end
    table.sort(parts)
    log("TW fps=" .. table.concat(parts, ";"))
    return table.concat(parts, ";")
end

local function send_meta(ctx, list)
    local th = StaticFindObject(TH_PATH)
    if not valid(th) or not list or list == "" then return end
    for t, v in tostring(list):gmatch("([%w%.]+):(%-?%d+)") do
        local ok, err = pcall(function() th:SetMetaData(ctx, gtag(t), tonumber(v)) end)
        log("TW SetMetaData " .. t .. "=" .. v .. " ok=" .. tostring(ok) .. (ok and "" or " " .. tostring(err)))
    end
end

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
            if valid(cur) and pick.campaign_id == cname(get(function() return cur:GetId() end)) then
                pick.tile = get(function() return cur:GetOwningTile().TagName:ToString() end, "") or ""
                local meta = turf_meta(jm, cur)
                if meta then pick.turf_meta = meta end
                if meta then pick.turf_fps = turf_fps(jm, cur) end
            end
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
-- Set by the Meta2FPS block below (0.3.0); arms the in-place patch for a turf-war lobby.
local turf_armed = false
local on_turf_lobby = nil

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
    if c.turf_meta then
        send_meta(qjm, c.turf_meta)
        if on_turf_lobby then on_turf_lobby() end
    end
    try("F11_SET", function() log("F11 SetCurrentJob=" .. tostring(qjm:SetCurrentJob(job))) end)
    local qp_id = cname(get(function() return job:GetId() end)) or "?"
    -- Tell RockayBridge which campaign job a win in this lobby belongs to (its wanted.txt format).
    write_kv(BRIDGE_WANTED, { campaign_id = c.campaign_id, qp_id = qp_id, fps = c.fps, scenario = c.scenario,
        swapped = 1, need_session = 0, story = 1, tile = c.tile or "", stamp = os.time() })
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
-- 0.1.8: removed the 1 s loop that registered the 004 trace hooks and logged the game mode
-- with FindFirstOf("GameModeBase"), a full object scan every second (suspected stutter,
-- 2026-12-02). The 004 trace is done; TRACE_FNS and read_result stay for reference.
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
-- Meta2FPS dump and patch (0.2.3) ---------------------------------------------------------
local M2F_FIELDS = { "PrimaryEnemyVariation", "PrimaryEnemyTier", "SecondaryEnemyVariation", "SecondaryEnemyTier",
    "AllyTier", "AllyVariation", "SwatTier", "SwatVariation", "HubVariant", "HubDistrict", "TileEnvironment",
    "FPSDifficulty", "ScenarioDifficulty", "Heat", "Respect", "CampaignType", "StartupSource", "QPModeSource",
    "ExpectedPlayerCount", "ObjectiveValue", "TotalMissionValue", "IsFilled", "MissionSubtype", "MapName",
    "MissionScenario", "MissionTag" }
local M2F_COPY = { "PrimaryEnemyVariation", "PrimaryEnemyTier", "SecondaryEnemyVariation", "SecondaryEnemyTier",
    "AllyTier", "AllyVariation" }

local function player_ctx()
    for _, p in ipairs(FindAllOf("PlayerController") or {}) do if live(p) then return p end end
    return nil
end

-- 0.2.4: calling methods on the converted values crashed the game natively (F8, 18:22), which
-- pcall cannot catch. Print plain values only, and just the type of anything else.
local function field_str(v)
    local t = type(v)
    if t == "number" or t == "boolean" or t == "string" then return tostring(v) end
    return "<" .. t .. ">"
end

local function m2f_dump()
    local th, pc = StaticFindObject(TH_PATH), player_ctx()
    if not valid(th) or not pc then log("M2F need transfer handler and player"); return end
    local d = nil
    local ok, err = pcall(function() d = th:ReadMetaData(pc) end)
    log("M2F ReadMetaData ok=" .. tostring(ok) .. " type=" .. type(d) .. (ok and "" or " " .. tostring(err)))
    if not d then return end
    local lines = {}
    local keys = {}
    if type(d) == "table" then
        for k, v in pairs(d) do keys[#keys + 1] = tostring(k) .. ":" .. type(v) end
        table.sort(keys)
        log("M2F keys " .. table.concat(keys, " "))
    end
    for _, f in ipairs(M2F_FIELDS) do
        local v = nil
        if type(d) == "table" then v = rawget(d, f) end
        lines[#lines + 1] = f .. "=" .. field_str(v)
    end
    log("M2F " .. table.concat(lines, " "))
    local body = table.concat(lines, string.char(10)) .. string.char(10)
    local fh = io.open(DIR .. "meta2fps_last.txt", "w"); if fh then fh:write(body); fh:close() end
    local exists = io.open(DIR .. "meta2fps_campaign.txt", "r")
    if exists then exists:close() else
        fh = io.open(DIR .. "meta2fps_campaign.txt", "w"); if fh then fh:write(body); fh:close() end
        log("M2F saved as the campaign reference")
    end
end

-- 0.3.0: write single fields of the live transfer handler's Meta2FPSData property in place.
-- SendMetaData with a converted Lua table wiped the struct (round 5), so no table round trip.
-- Variant A copies the enemy, ally and difficulty fields from the campaign dump; variant B also
-- marks the start as a campaign start (CampaignType, StartupSource, QPModeSource).
local POKE_A = { "PrimaryEnemyVariation", "PrimaryEnemyTier", "SecondaryEnemyVariation", "SecondaryEnemyTier",
    "AllyTier", "AllyVariation", "HubVariant", "FPSDifficulty", "ScenarioDifficulty", "Heat", "Respect" }
local POKE_B = { "CampaignType", "StartupSource", "QPModeSource" }
local VARIANT_FILE = DIR .. "m2f_variant.txt"
local DUMP_FIELDS = { "PrimaryEnemyVariation", "PrimaryEnemyTier", "SecondaryEnemyVariation", "SecondaryEnemyTier",
    "AllyTier", "AllyVariation", "HubVariant", "TileEnvironment", "FPSDifficulty", "ScenarioDifficulty", "Heat",
    "Respect", "CampaignType", "StartupSource", "QPModeSource", "ExpectedPlayerCount" }

local function variant()
    local fh = io.open(VARIANT_FILE, "r")
    if not fh then return "A" end
    local v = (fh:read("*l") or "A"):gsub("%s", ""); fh:close()
    if v == "B" or v == "off" then return v end
    return "A"
end

local function live_handler()
    for _, h in ipairs(FindAllOf("IGS_MetaTransferHandler") or {}) do
        if live(h) then return h end
    end
    return nil
end

local function live_m2f()
    local h = live_handler()
    if not h then return nil, nil end
    local ok, s = pcall(function() return h.Meta2FPSData end)
    if not ok or s == nil then return h, nil end
    return h, s
end

local function m2f_live_line(s)
    local parts = {}
    for _, f in ipairs(DUMP_FIELDS) do
        local ok, v = pcall(function() return s[f] end)
        parts[#parts + 1] = f .. "=" .. (ok and field_str(v) or "err")
    end
    return table.concat(parts, " ")
end

local function m2f_poke(why)
    local v = variant()
    if v == "off" then log("POKE " .. why .. " variant off, skipped"); return end
    local ref = read_kv(DIR .. "meta2fps_campaign.txt") or {}
    local c = read_kv(CAND_FILE) or {}
    local real = {}
    for k, n in tostring(c.turf_fps or ""):gmatch("(%w+):(%-?%d+)") do real[k] = tonumber(n) end
    local h, s = live_m2f()
    if not s then log("POKE " .. why .. " no live Meta2FPSData (handler=" .. tostring(h ~= nil) .. ")"); return end
    log("POKE " .. why .. " variant " .. v .. " before " .. m2f_live_line(s))
    local fields = {}
    for _, f in ipairs(POKE_A) do fields[#fields + 1] = f end
    if v == "B" then for _, f in ipairs(POKE_B) do fields[#fields + 1] = f end end
    local bad = {}
    for _, f in ipairs(fields) do
        local n = real[f] or tonumber(ref[f])
        if n then
            local ok, err = pcall(function() s[f] = n end)
            if not ok then bad[#bad + 1] = f .. ":" .. tostring(err) end
        end
    end
    if #bad > 0 then log("POKE " .. why .. " failed " .. table.concat(bad, " ")) end
    log("POKE " .. why .. " after  " .. m2f_live_line(s) .. " (real: " .. tostring(c.turf_fps or "none") .. ")")
    if c.turf_meta then send_meta(h, c.turf_meta) end
end


local function m2f_dump_live()
    local _, s = live_m2f()
    if not s then log("M2F no live Meta2FPSData"); return end
    log("M2F live " .. m2f_live_line(s))
end

local function cycle_variant()
    local order = { A = "B", B = "off", off = "A" }
    local nv = order[variant()] or "A"
    local fh = io.open(VARIANT_FILE, "w"); if fh then fh:write(nv); fh:close() end
    log("POKE variant now " .. nv)
    print("[RSP] POKE variant now " .. nv .. "\n")
end

local hooks_armed = false
on_turf_lobby = function()
    turf_armed = true
    if hooks_armed then return end
    hooks_armed = true
    local ok2, err2 = pcall(function()
        NotifyOnNewObject("/Script/BF_FrameworkGame.IGS_GameStateGame", function()
            if turf_armed then try("POKE_LEVEL", function() m2f_poke("level") end) end
        end)
    end)
    log("POKE hook level game state ok=" .. tostring(ok2) .. (ok2 and "" or " " .. tostring(err2)))
end

RegisterKeyBind(Key.F8, mods, function() ExecuteInGameThread(function() try("F8", function() m2f_dump(); m2f_dump_live() end) end) end)
RegisterKeyBind(Key.F12, mods, function() ExecuteInGameThread(function() try("F12", function() m2f_poke("key") end) end) end)
RegisterKeyBind(Key.F5, mods, function() ExecuteInGameThread(function() try("F5", cycle_variant) end) end)
RegisterKeyBind(Key.F10, mods, function() ExecuteInGameThread(function() pcall(win_mission) end) end)

RegisterKeyBind(Key.F7, mods, function() ExecuteInGameThread(function() try("F7", campaign_dump) end) end)
RegisterKeyBind(Key.F11, mods, function() ExecuteInGameThread(function() try("F11", open_lobby) end) end)
print("[RSP] BOOT RockayStoryProbe " .. VERSION .. " Ctrl+Alt+F7 campaign dump, Ctrl+Alt+F11 story lobby, Ctrl+Alt+F10 win mission\n")
