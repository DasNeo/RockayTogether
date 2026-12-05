-- RockayBridge MVP (throwaway). Automatic: capture a quickplay win at its debrief, return the host
-- to the campaign when the debrief's Continue is pressed (0.11.0, B1) and apply the result there
-- as soon as the map is up (B2); the apply-on-preparation path stays as a fallback.
-- Turf wars (0.15.0): press H on the turf war's soldier screen.
-- Experiment 012: Ctrl+Alt+G swaps dead guests into a soldier, Ctrl+Alt+J lists pawns.
-- Keys (Ctrl+Alt): H host co-op, C back to the campaign now, F5 state, F6 force apply.
local VERSION = "0.18.9-mvp"
local MENU_BASE = "/Game/00_Main/UI/Multiplayer/UMG_MultiplayerMenuBase.UMG_MultiplayerMenuBase_C"
local JOBMAP_OK, JOBMAP = pcall(require, "jobmap")
if not JOBMAP_OK or type(JOBMAP) ~= "table" then JOBMAP = {} end
-- Story out-parameters and zero-pay story jobs (issue #1, experiment 008).
local STORY_OK, STORY = pcall(require, "storyparams")
if not STORY_OK or type(STORY) ~= "table" then
    STORY = { OUT_PARAMS = {}, ZERO_PAY = {}, key = function(id) return id end }
end
-- Parked after failed tries (pivot rule): lobby auto-create and runtime level scan.
local AUTO_CREATE, LEVEL_SCAN = true, false
local DIR = "Mods\\RockayBridge\\"
local CAPTURE_FILE = DIR .. "capture.txt"
local QP_STATE = "/Game/00_Main/Core/GameModes/BP_GameState_QuickplayMenu.BP_GameState_QuickplayMenu_C"
local PREP = "/Game/00_Main/Maps/MetaGame/MetaMenu/HeisterScreens/UMG_MetaMenu_HeisterSelection.UMG_MetaMenu_HeisterSelection_C"
local mods = { ModifierKey.CONTROL, ModifierKey.ALT }

local function log(msg) print("[RB] " .. tostring(msg) .. "\n") end
local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end
local function live(o) return valid(o) and not o:GetFullName():find("Default__", 1, true) end
local function first_live(class)
    for _, o in ipairs(FindAllOf(class) or {}) do if live(o) then return o end end
    return nil
end
local function try(label, fn)
    local ok, a, b = pcall(fn)
    if not ok then log(label .. " ERROR " .. tostring(a)) end
    return ok, a, b
end
local function str(v)
    local ok, s = pcall(function() return v:ToString() end)
    return ok and s or tostring(v)
end

-- Campaign BP_mm_X_MissionID_C <-> quickplay BP_Quick_mm_X_1_MissionID_C
local function norm(id)
    if id == nil then return nil end
    id = tostring(id):match("([%w_]+)$") or tostring(id)
    return (id:gsub("^BP_Quick_", "BP_"):gsub("_%d+_MissionID", "_MissionID"))
end

local function class_name(cls)
    local ok, n = pcall(function() return cls:GetFName():ToString() end)
    return ok and n or nil
end

-- capture file -------------------------------------------------------------
local function write_capture(c)
    local fh = io.open(CAPTURE_FILE, "w")
    if not fh then log("CAPTURE_WRITE_FAILED"); return end
    for k, v in pairs(c) do fh:write(k .. "=" .. tostring(v) .. "\n") end
    fh:close()
end

local function read_capture()
    local fh = io.open(CAPTURE_FILE, "r")
    if not fh then return nil end
    local c = {}
    for line in fh:lines() do
        local k, v = line:match("^([%w_]+)=(.*)$")
        if k then c[k] = tonumber(v) or v end
    end
    fh:close()
    return c
end

-- Does capture c belong to campaign job id? Same name family, or the lobby the mod switched in for it.
local function capture_matches(c, id)
    if not c or not id then return false end
    if norm(c.qp_id) == norm(id) then return true end
    local mapped = JOBMAP[tostring(id)]
    if mapped and mapped:sub(-#tostring(c.qp_id) - 1) == "." .. tostring(c.qp_id) then return true end
    local fh = io.open(DIR .. "wanted.txt", "r")
    if not fh then return false end
    local w = {}
    for line in fh:lines() do
        local k, v = line:match("^([%w_]+)=(.*)$")
        if k then w[k] = v end
    end
    fh:close()
    return w.campaign_id == id and w.qp_id == c.qp_id
end

-- quickplay side -------------------------------------------------------------
-- 0.9.5: a lobby opened with a campaign story mission ID (RockayStoryProbe F11 writes
-- story=1 into wanted.txt) crashes UE4SS when MissionResult.MissionClassID is read
-- (access violation, 2026-12-01). Take the ID from wanted.txt instead in that case.
local function story_lobby_id()
    local fh = io.open(DIR .. "wanted.txt", "r")
    if not fh then return nil end
    local w = {}
    for line in fh:lines() do
        local k, v = line:match("^([%w_]+)=(.*)$")
        if k then w[k] = v end
    end
    fh:close()
    if w.story == "1" and w.qp_id and w.qp_id ~= "" then return w.qp_id end
    return nil
end

local schedule_return  -- B1, defined further down (needs the wanted-file helpers)

local function capture_from_state(gs, source)
    if not valid(gs) then return end
    local r = gs.MissionResult
    if not r.bIsFilled then log("QP_RESULT not filled (" .. source .. ")"); return end
    local story_id = story_lobby_id()
    local c = {
        qp_id = story_id or class_name(r.MissionClassID), result = tonumber(r.MissionResult) or -1,
        objective_value = r.ObjectiveValue, bonus_value = r.BonusValue, bonus_cash = r.BonusCash,
        score = r.Score, rating = r.Rating, clean = tostring(r.bCleanExecution),
        bonus_objective = tostring(r.bBonusObjective), gameplay_time = r.GameplayTime,
        stamp = os.time(), consumed = 0, source = source,
    }
    local calcs = {}
    pcall(function()
        r.RewardCalculations:ForEach(function(_, e)
            local x = e:get()
            calcs[#calcs + 1] = str(x.RowType.TagName) .. ":" .. tostring(x.Value) .. "/" .. tostring(x.Score)
        end)
    end)
    c.calcs = table.concat(calcs, ";")
    -- Full quickplay payout: loot value plus the Invite Only co-op bonus (+20% verified with 2 humans).
    local humans = 0
    pcall(function()
        r.Heisters:ForEach(function(_, e) if not e:get().IsBot then humans = humans + 1 end end)
    end)
    c.humans = humans
    c.mult = humans >= 2 and 1.2 or 1.0
    c.payout = math.floor(((tonumber(c.objective_value) or 0) + (tonumber(c.bonus_cash) or 0)) * c.mult)
    local line = {}
    for k, v in pairs(c) do line[#line + 1] = k .. "=" .. tostring(v) end
    log("QP_RESULT " .. table.concat(line, " "))
    local old = read_capture()
    -- Same debrief read twice (+1.5 s, +5 s): skip. 0.11.2: only against an unapplied capture;
    -- an applied one with the same values (two instant wins in a row) blocked the new result.
    if old and old.consumed == 0 and old.qp_id == c.qp_id and old.score == c.score
        and old.objective_value == c.objective_value then return end
    if c.result ~= 2 then log("QP_RESULT not a success, ignored"); return end
    write_capture(c)
    log("CAPTURED qp=" .. tostring(c.qp_id) .. " campaign_match=" .. tostring(norm(c.qp_id)) .. " payout=" .. c.payout)
    if schedule_return then schedule_return(c, gs) end
end

-- Re-registered hooks stack after map reloads, so callbacks fire many times: debounce them.
local last_fire = {}
local function debounced(key)
    local now = os.time()
    if last_fire[key] and now - last_fire[key] < 5 then return true end
    last_fire[key] = now
    return false
end

local function on_debrief(ctx, name)
    if debounced("debrief") then return end
    local gs = ctx:get()
    for _, ms in ipairs({ 1500, 5000 }) do
        ExecuteWithDelay(ms, function()
            ExecuteInGameThread(function() try("QP_CAPTURE", function() capture_from_state(gs, name .. "+" .. ms) end) end)
        end)
    end
end

-- campaign side --------------------------------------------------------------
local function campaign_numbers(tag)
    try(tag, function()
        local fin = FindFirstOf("BP_FinanceManagerComponent_C")
        local day = FindFirstOf("BP_DailyManagerComponent_C")
        log(tag .. " balance=" .. tostring(valid(fin) and fin.Balance or "n/a")
            .. " day=" .. tostring(valid(day) and day.CurrentDay or "n/a"))
    end)
end

local function current_job()
    local jm = FindFirstOf("BP_JobManagerComponent_C")
    if not valid(jm) then return nil, nil, nil end
    local job = jm.CurrentJob
    if not valid(job) then return jm, nil, nil end
    local id = nil
    pcall(function() id = class_name(job:GetId()) end)
    return jm, job, id
end

-- After an apply from the city map: draw the queued marker changes and refresh cash/job UI
-- (006: a completed job's marker only cleared once the map event queue played).
local function refresh_map()
    local cm = first_live("BP_CityMapComponent_C")
    if cm then try("MAP_QUEUE", function() cm:HandleAllQueuedMapEvents() end) end
    local g = first_live("BP_MetaGameMode_C")
    local u = nil
    if g then pcall(function() u = g.BP_UIEventsManagerComponent end) end
    if not valid(u) then u = first_live("BP_UIEventsManagerComponent_C") end
    if valid(u) then
        try("UI FinanceInfoUpdated", function() u:FinanceInfoUpdated() end)
        try("UI JobsUpdated", function() u:JobsUpdated() end)
    end
    log("MAP_REFRESH city_map=" .. tostring(cm ~= nil) .. " ui=" .. tostring(valid(u)))
end

-- C1 (0.12.0): write the story out-parameters the graphs check after this job. SetMissionData is
-- static on IGS_MetaTransferHandler (Common_Save), so it is called on the class default object.
local function set_out_params(ctx, key)
    local params = STORY.OUT_PARAMS[key]
    if not params then return end
    local th = StaticFindObject("/Script/Common_Save.Default__IGS_MetaTransferHandler")
    if not valid(th) then log("SET_MD no IGS_MetaTransferHandler default object"); return end
    for tag, value in pairs(params) do
        local ok = try("SET_MD " .. tag, function() th:SetMissionData(ctx, { TagName = FName(tag) }, value) end)
        log("SET_MD " .. tag .. "=" .. value .. " ok=" .. tostring(ok))
    end
end

-- Turf war (0.14.0, 011): do what the soldier screen's Start does before the campaign runs the
-- result. The campaign reads the turf war's soldier count both for the sending cost
-- (PayMoneyForTurfWar -> GetSendingCostOfSoldiers) and for the soldiers that stay busy until the
-- next day (ActionsAfter* -> UpdateArmyAfterMission(sent, lost)). The bridge skipped Start, so the
-- count was 0: no cost, and only the losses counted.
local function turf_start(jm, job)
    -- read_kv and WANTED_FILE are defined further down; read wanted.txt here like capture_matches.
    local w = {}
    local fh = io.open(DIR .. "wanted.txt", "r")
    if fh then
        for line in fh:lines() do
            local k, v = line:match("^([%w_]+)=(.*)$")
            if k then w[k] = v end
        end
        fh:close()
    end
    local soldiers = tonumber(w.soldiers or "")
    if not soldiers or soldiers <= 0 then return end
    local is_turf = false
    pcall(function() is_turf = job:IsA(StaticFindObject("/Script/CrimeBossMeta.META_TurfWar")) end)
    if not is_turf then
        pcall(function() is_turf = job:GetWarTile() ~= nil end)
    end
    if not is_turf then return end
    local ok = try("TURF_SOLDIERS", function() job:SetPLayersSoldiersAmount(soldiers) end)
    local now = nil
    pcall(function() now = job:GetPLayersSoldiersAmount() end)
    log("TURF_SOLDIERS set=" .. soldiers .. " ok=" .. tostring(ok) .. " read_back=" .. tostring(now))
    local ty = nil
    pcall(function() ty = job:GetType() end)
    local paid = try("TURF_PAY", function() jm:PayMoneyForTurfWar(ty) end)
    log("TURF_PAY job_type=" .. tostring(ty) .. " ok=" .. tostring(paid))
end

local applying = false
-- target (B2): { jm, job, id } of a job found on the city map; skips the "job selected" wait.
local function apply(force, target)
    if applying then return end
    local jm, job, id
    if target then jm, job, id = target.jm, target.job, target.id else jm, job, id = current_job() end
    if not jm or not job then
        if force then log("APPLY_ABORT need campaign with CurrentJob (open a job's preparation)") end
        return
    end
    local c = read_capture()
    local pending = c and c.consumed == 0 and c.result == 2
    if not force then
        if not pending then return end
        if not capture_matches(c, id) then
            log("ARMED_MISMATCH campaign=" .. tostring(id) .. " capture=" .. tostring(c.qp_id) .. " (not applied)")
            return
        end
    end
    local sel = false
    pcall(function() sel = job.bIsSelected end)
    if not sel and not force and not target then return end
    applying = true
    log("APPLY_BEGIN job=" .. tostring(id) .. " capture=" .. tostring(c and c.qp_id) .. " forced=" .. tostring(force))
    campaign_numbers("APPLY_BEFORE")
    local key = STORY.key(id)
    local money = c and tonumber(c.payout) or 0
    if STORY.ZERO_PAY[key] then
        -- C2: the campaign ignores loot for this story job; never pay the objective value.
        money = 0
        log("ZERO_PAY " .. tostring(key) .. " credits nothing")
    elseif money <= 0 then
        pcall(function() money = job:GetMissionObjectiveMonetaryValue() end)
        log("APPLY no captured payout, using objective value=" .. tostring(money))
    end
    set_out_params(jm, key)
    turf_start(jm, job)
    local fps = {
        bIsFilled = true, MissionResult = 2, MoneyCollected = money, LootBagsCollected = 0,
        bAlarmTriggered = false, bCleanExecution = (c and c.clean == "true") or false,
        WantedBadges = 0, GameplayTime = (c and tonumber(c.gameplay_time)) or 300.0,
        CivilCasualties = 0, PoliceCasualties = 0, SwatCasualties = 0, GangsterCasualties = 0,
        EnemiesRemaining = 0, BackupHeistersCasualties = 0,
    }
    local ok = try("APPLY_CALL", function()
        jm:ProcessReturnedFromFpsData({ bIsFilled = true }, fps)
    end)
    if ok then
        -- The handler pays from loot maps, not MoneyCollected; credit the payout as mission income.
        if money > 0 then
            try("APPLY_MONEY", function()
                FindFirstOf("BP_FinanceManagerComponent_C"):MissionMoneyEarned(money)
                log("APPLY_MONEY credited=" .. tostring(money))
            end)
        end
        if c then c.consumed = 1; write_capture(c) end
    end
    ExecuteWithDelay(1500, function()
        ExecuteInGameThread(function()
            local _, j2 = current_job()
            local res = "?"
            pcall(function() res = j2:GetMissionResult() end)
            log("APPLY_AFTER job_result=" .. tostring(res))
            if target then try("MAP_REFRESH", refresh_map) end
            campaign_numbers("APPLY_AFTER")
            log("APPLY_END ok=" .. tostring(ok))
            applying = false
        end)
    end)
end

-- wanted job: campaign prep -> quickplay Invite Only lobby ------------------
local WANTED_FILE = DIR .. "wanted.txt"
local QP_DIR = "/Game/00_Main/Maps/MapDatabase/Quickplay/MissionIDs/Moneymaking/"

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
    if not fh then return end
    for k, v in pairs(c) do fh:write(k .. "=" .. tostring(v) .. "\n") end
    fh:close()
end

-- The level (FPS mission object) and scenario identify a job across campaign and quickplay,
-- whose mission ID names differ (e.g. ArmoredVan-LoadingTruck vs AVH_LoadingTruck).
local function fps_key(job)
    local fps, scen = "?", "?"
    pcall(function() fps = class_name(job:GetFPSMissionID()) or "?" end)
    pcall(function() scen = job:GetScenario().TagName:ToString() end)
    return fps, scen
end

local function set_wanted(id, job)
    local w = read_kv(WANTED_FILE)
    if w and w.campaign_id == id and w.swapped == 0 then return end
    local fps, scen = fps_key(job)
    write_kv(WANTED_FILE, { campaign_id = id, fps = fps, scenario = scen, swapped = 0, stamp = os.time() })
    log("WANTED campaign=" .. tostring(id) .. " fps=" .. fps .. " scenario=" .. scen)
end

-- Find the quickplay job with the same level+scenario by creating each candidate once.
local function find_by_level(qjm, w)
    local best, fps_only = nil, nil
    local n = 0
    -- Candidate IDs come from the quickplay missions database (class arrays only, no big structs).
    local classes, seen = {}, {}
    for _, db in ipairs(FindAllOf("META_MissionsDatabase") or {}) do
        if valid(db) and db:GetFullName():find("QuickMissionsDatabase", 1, true) then
            for sub = 0, 7 do
                pcall(function()
                    db:GetFpsMissionsIdsWithSubType(sub):ForEach(function(_, e)
                        local cls = e:get()
                        local nm = class_name(cls)
                        if nm and not seen[nm] then seen[nm] = true; classes[#classes + 1] = cls end
                    end)
                end)
            end
        end
    end
    for _, cls in ipairs(classes) do
        local name = class_name(cls)
        if name then
            n = n + 1
            local ok, m = pcall(function() return qjm:DEBUG_CreateMission(cls) end)
            if ok and valid(m) then
                local fps, scen = fps_key(m)
                if fps == w.fps and scen == w.scenario then best = m; log("MATCH level+scenario " .. name); break end
                if fps == w.fps and not fps_only then fps_only = m; log("MATCH level only " .. name .. " scenario=" .. scen) end
            end
        end
    end
    log("MATCH scanned " .. n .. " quickplay jobs")
    return best or fps_only
end

local function find_qp_class(want)
    local path = JOBMAP[tostring(want)]
    if path then
        local cls = StaticFindObject(path)
        if not valid(cls) and LoadAsset ~= nil then
            pcall(function() LoadAsset((path:gsub("_C$", ""))) end)
            cls = StaticFindObject(path)
        end
        if valid(cls) then log("JOBMAP hit " .. path:match("([%w_%-]+)$")); return cls end
        log("JOBMAP class not loadable " .. path)
    end
    local base = tostring(want):gsub("_C$", ""):gsub("^BP_mm_", "BP_Quick_mm_"):gsub("_MissionID$", "")
    for n = 1, 4 do
        local short = base .. "_" .. n .. "_MissionID"
        local path = QP_DIR .. short .. "." .. short .. "_C"
        local cls = StaticFindObject(path)
        if not valid(cls) and LoadAsset ~= nil then
            pcall(function() LoadAsset(QP_DIR .. short .. "." .. short) end)
            cls = StaticFindObject(path)
        end
        if valid(cls) then return cls end
    end
    return nil
end

-- Turf wars (0.15.0, experiments 010/011, moved from RockayStoryProbe 0.4.0) -------------------
-- Quickplay has no turf wars, so the lobby is opened with the campaign mission ID. A quickplay
-- start leaves the enemy and ally tiers unset (128), and the warzone level then spawns nobody.
-- Ctrl+Alt+H on the turf war's soldier screen records what the campaign would send; when the
-- mission's game state is created, those values are written into the live transfer handler's
-- Meta2FPSData field by field (a table round trip wipes it) and the warzone numbers are sent.
local TURF_FIELDS = { "PrimaryEnemyVariation", "PrimaryEnemyTier", "SecondaryEnemyVariation",
    "SecondaryEnemyTier", "AllyVariation", "AllyTier", "FPSDifficulty", "ScenarioDifficulty", "Heat", "Respect" }

local function num(v)
    if v == nil then return nil end
    local n = tonumber(v)
    if n then return n end
    local ok, g = pcall(function() return v:get() end)
    if ok then return tonumber(g) end
    return nil
end

local function is_turf(job)
    local ok, t = pcall(function() return job:GetWarTile().TagName:ToString() end)
    return ok and t ~= nil and t ~= "" and t ~= "None"
end

local function class_path(job)
    local full = nil
    pcall(function() full = job:GetId():GetFullName() end)
    return full and full:match("%s(/.+)$") or nil
end

-- Returns the wanted.txt fields for a turf war, or nil and a reason.
local function turf_capture(jm, job)
    local w = first_live("UMG_MetaMenu_SendHoodlums_C")
    if not w then return nil, "open the turf war's soldier screen (set the soldiers) and press Ctrl+Alt+H there" end
    -- Soldiers: the screen's slider, a player choice the game stores on the turf war only on Start.
    -- Enemies: the screen's copy of BP_CityMapComponent.GetAiArmySizeOnTile, which fails from Lua.
    local soldiers = num(w.SoldierCount)
    local enemies = num(w["Ai Army Size"])
    if not soldiers or soldiers <= 0 or not enemies then return nil, "soldier screen gave no numbers" end
    local ty = num(job:GetType()) or -1
    local p = "MetaData.SmallHit." .. ((ty == 1) and "WZA" or "WZD")
    -- How many spawn at once isn't on the screen: 8 and 6 (011), capped at the army sizes.
    local meta = table.concat({ p .. ".Heisters.Amount:" .. soldiers, p .. ".Enemy.Amount:" .. enemies,
        p .. ".Enemy.SpawnAmount:" .. math.min(8, enemies), p .. ".Heisters.SpawnAmount:" .. math.min(6, soldiers) }, ";")
    -- Start-struct values from the campaign job manager (single-return functions only).
    local r = {}
    local function put(field, fn)
        local ok, v = pcall(fn)
        local n = ok and num(v) or nil
        if n then r[field] = n else log("TURF_FPS " .. field .. " unavailable " .. tostring(v)) end
    end
    put("PrimaryEnemyVariation", function() return jm:GetPrimaryEnemyVariationFromMission(job) end)
    if r.PrimaryEnemyVariation then put("PrimaryEnemyTier", function() return jm:GetEnemyTier(job, r.PrimaryEnemyVariation) end) end
    put("SecondaryEnemyVariation", function() return jm:PickSecondaryEnemyVariationForMission(job) end)
    if r.SecondaryEnemyVariation then put("SecondaryEnemyTier", function() return jm:GetEnemyTier(job, r.SecondaryEnemyVariation) end) end
    put("AllyVariation", function() return job:GetAllyVariation() end)
    if r.AllyVariation then put("AllyTier", function() return jm:GetEnemyTier(job, r.AllyVariation) end) end
    put("ScenarioDifficulty", function() return jm:CalculateDifficultyForMission(job) end)
    put("FPSDifficulty", function() return jm:GetFPS_DifficultyForMission(job) end)
    put("Heat", function() return jm:CalculateHeatState(job, true) end)
    local pm = first_live("META_PlayerManagerComponent")
    if pm then put("Respect", function() return pm:GetPlayerRespect() end) end
    -- The map is the mission ID itself: the campaign picked it for the tile's backdrop
    -- (BP_CityMapComponent.GetSuitableTurfwarMissionID, e.g. _H1S_ harbour, _CAN_ canal), and the
    -- lobby opened with that ID fills HubVariant from it (011 round 11). Nothing to patch.
    local parts = {}
    for _, f in ipairs(TURF_FIELDS) do if r[f] then parts[#parts + 1] = f .. ":" .. r[f] end end
    local tile = ""
    pcall(function() tile = job:GetOwningTile().TagName:ToString() end)
    local path = class_path(job)
    if not path then return nil, "no class path for the turf war" end
    log("TURF_CAPTURE tile=" .. tile .. " soldiers=" .. soldiers .. " enemies=" .. enemies .. " fps=" .. table.concat(parts, ";"))
    return { turf = 1, story = 1, tile = tile, soldiers = soldiers, class_path = path,
        turf_meta = meta, turf_fps = table.concat(parts, ";") }
end

local function load_class(path)
    local cls = StaticFindObject(path)
    if not valid(cls) and LoadAsset ~= nil then
        pcall(function() LoadAsset((path:gsub("_C$", ""))) end)
        cls = StaticFindObject(path)
    end
    return valid(cls) and cls or nil
end

local TH_DEFAULT = "/Script/Common_Save.Default__IGS_MetaTransferHandler"
local function send_turf_meta(ctx, list)
    local th = StaticFindObject(TH_DEFAULT)
    if not valid(th) or not list or list == "" then return end
    for t, v in tostring(list):gmatch("([%w%.]+):(%-?%d+)") do
        local ok = pcall(function() th:SetMetaData(ctx, { TagName = FName(t) }, tonumber(v)) end)
        log("TURF_META " .. t .. "=" .. v .. " ok=" .. tostring(ok))
    end
end

-- Level load: only for a hosted turf war whose result isn't applied yet.
local function turf_level_patch()
    local w = read_kv(WANTED_FILE)
    if not w or w.turf ~= 1 or w.swapped ~= 1 then return end
    local c = read_capture()
    if c and c.consumed == 0 and capture_matches(c, w.campaign_id) then return end  -- already played
    local h = first_live("IGS_MetaTransferHandler")
    if not h then log("TURF_PATCH no live transfer handler"); return end
    local s = nil
    pcall(function() s = h.Meta2FPSData end)
    if s == nil then log("TURF_PATCH no Meta2FPSData"); return end
    local was = {}
    for _, f in ipairs({ "HubVariant", "TileEnvironment", "LightingScenario" }) do
        was[#was + 1] = f .. "=" .. tostring(num(s[f]))
    end
    log("TURF_PATCH lobby had " .. table.concat(was, " "))
    local bad = {}
    for f, n in tostring(w.turf_fps or ""):gmatch("(%w+):(%-?%d+)") do
        local ok = pcall(function() s[f] = tonumber(n) end)
        if not ok then bad[#bad + 1] = f end
    end
    local now = {}
    for _, f in ipairs({ "PrimaryEnemyTier", "SecondaryEnemyTier", "AllyTier", "HubVariant", "TileEnvironment", "LightingScenario" }) do
        now[#now + 1] = f .. "=" .. tostring(num(s[f]))
    end
    log("TURF_PATCH " .. tostring(w.turf_fps) .. " -> " .. table.concat(now, " ")
        .. (#bad > 0 and (" failed " .. table.concat(bad, ",")) or ""))
    send_turf_meta(h, w.turf_meta)
end
pcall(function()
    NotifyOnNewObject("/Script/BF_FrameworkGame.IGS_GameStateGame", function()
        try("TURF_PATCH", turf_level_patch)
    end)
end)

local qjm_seen = 0
local last_diag = nil
local function diag(msg)
    if msg ~= last_diag then last_diag = msg; log("SWAP_WAIT " .. msg) end
end
local function try_swap()
    local w = read_kv(WANTED_FILE)
    if not w or w.swapped ~= 0 then return end
    -- FindFirstOf may return the class default object; take a live manager with a mission.
    local qjm, cur = nil, nil
    local all = FindAllOf("BP_Quick_JobManagerComponent_C") or {}
    for _, m in ipairs(all) do
        if valid(m) and not m:GetFullName():find("Default__", 1, true) then
            qjm = qjm or m
            local c = m.CurrentMission
            if valid(c) then qjm, cur = m, c; break end
        end
    end
    if not qjm then qjm_seen = 0; diag("no quick manager (" .. #all .. " found)"); return end
    -- 0.3.0 crashed reading the QPLobbyMissionInfo struct while Missions loaded:
    -- wait two polls (~6 s) after the manager appears and read only object getters.
    qjm_seen = qjm_seen + 1
    if not cur and not AUTO_CREATE then diag("no lobby yet (auto-create parked)"); return end
    local create = not cur
    -- Readiness signal instead of a fixed wait: the Play hub screen has been opened by the
    -- game's screen handler and is on top (the moment a manual Missions click would work).
    -- 0.9.1's "menu widget visible" was already true during the load.
    local ready = false
    for _, hub in ipairs(FindAllOf("UMG_MultiplayerHub_C") or {}) do
        if valid(hub) and not hub:GetFullName():find("Default__", 1, true) then
            pcall(function() if hub:IsThisScreenOnTop() and hub:IsVisible() then ready = true end end)
        end
    end
    if create and w.need_session == 1 then
        w.need_session = 0; write_kv(WANTED_FILE, w)
        try("HOST_SESSION", function()
            local fw = StaticFindObject("/Script/BF_FrameworkBase.Default__IGS_BadFlyGameplayStaticsFramework")
            local exists = false
            pcall(function() exists = fw:DoesMultiplayerSessionExist(qjm) end)
            if exists then log("HOST_SESSION already exists"); return end
            for _, g in ipairs(FindAllOf("BP_MultiplayerGameInstance_C") or {}) do
                if valid(g) and not g:GetFullName():find("Default__", 1, true) then
                    -- Title screen order after LoginUser: NotifyPrivilegeCheckResult, then
                    -- CreateBaseSession. 0.9.3 skipped the privilege step and invites failed.
                    for _, p in ipairs({ 0, 1, 2 }) do
                        local ok = pcall(function() g:NotifyPrivilegeCheckResult(p, true, {}) end)
                        log("HOST_PRIVILEGE " .. p .. " ok=" .. tostring(ok))
                    end
                    g:CreateBaseSession()
                    log("HOST_SESSION CreateBaseSession called")
                end
            end
        end)
        return  -- session is created during the load; the lobby waits for the hub below
    end
    if create and not ready then
        if qjm_seen < 60 then diag("waiting for Play hub screen"); return end
        log("HOST hub never reported ready, opening lobby anyway")
    end
    if not create and qjm_seen < 3 then return end
    local cur_id = "none"
    if not create then
        cur_id = class_name(cur:GetId())
        if cur_id == nil then diag("CurrentMission has no id"); return end
        local vis = tonumber(cur:GetLobbyVisibilityType())
        if vis ~= 2 then diag("lobby " .. cur_id .. " visibility=" .. tostring(vis) .. " (need 2)"); return end
    end
    if not create and norm(cur_id) == norm(w.campaign_id) then
        w.swapped = 1; write_kv(WANTED_FILE, w)
        log("SWAP_NOT_NEEDED lobby already " .. cur_id)
        return
    end
    log("SWAP_BEGIN lobby=" .. cur_id .. " wanted=" .. tostring(w.campaign_id))
    w.swapped = 1; write_kv(WANTED_FILE, w)   -- one attempt per wanted job
    local job = nil
    pcall(function()
        qjm.JobsOnMap:ForEach(function(_, e)
            local j = e:get()
            if job == nil and valid(j) and norm(class_name(j:GetId())) == norm(w.campaign_id) then job = j end
        end)
    end)
    if LEVEL_SCAN and not job and w.fps and w.fps ~= "?" then job = find_by_level(qjm, w) end
    if job then log("SWAP job found") else
        local cls = nil
        if w.turf == 1 and w.class_path then
            cls = load_class(w.class_path)
            log("SWAP turf war, lobby with the campaign ID " .. tostring(w.class_path))
        else
            cls = find_qp_class(w.campaign_id)
        end
        if not cls then log("SWAP_FAIL no quickplay class for " .. tostring(w.campaign_id)); return end
        job = qjm:DEBUG_CreateMission(cls)
        log("SWAP job created " .. tostring(valid(job) and job:GetFullName()))
    end
    if not valid(job) then log("SWAP_FAIL no job object"); return end
    local ud = 1
    if cur then pcall(function() ud = tonumber(cur:GetUserDifficulty()) or 1 end) end
    try("SWAP_CONFIG", function() qjm:SetMissionConfiguration(job, ud, 2) end)
    try("SWAP_SET", function() log("SWAP SetCurrentJob=" .. tostring(qjm:SetCurrentJob(job))) end)
    w.qp_id = class_name(job:GetId()); write_kv(WANTED_FILE, w)
    if create then
        try("LOBBY_CREATE", function()
            local gm = nil
            for _, g in ipairs(FindAllOf("BP_GameMode_Menu_C") or {}) do
                if valid(g) and not g:GetFullName():find("Default__", 1, true) then gm = g end
            end
            if not gm then log("LOBBY_CREATE_FAIL no BP_GameMode_Menu_C"); return end
            -- 0.6.2: from the Play screen the request only showed once Missions was opened.
            -- Ask the multiplayer menu widget to open the lobby screen with our mission.
            local opened = false
            for _, mb in ipairs(FindAllOf("UMG_MultiplayerMenuBase_C") or {}) do
                if not opened and valid(mb) and not mb:GetFullName():find("Default__", 1, true) then
                    opened = pcall(function() mb["Open Multiplayer LobbyWithMission"](mb, job) end)
                    log("LOBBY_CREATE menu widget open=" .. tostring(opened))
                end
            end
            if not opened then gm:RequestMissionLobby(job) end
            log("LOBBY_CREATE requested Invite Only lobby for " .. tostring(class_name(job:GetId())))
            -- Press Continue once the intro screen is actually on screen (up to ~10 s).
            local tries = 0
            local function press()
                tries = tries + 1
                for _, wdg in ipairs(FindAllOf("UMG_MultiplayerLobby_Intro_C") or {}) do
                    if valid(wdg) and not wdg:GetFullName():find("Default__", 1, true) then
                        local vis = false
                        pcall(function() vis = wdg:IsVisible() end)
                        if vis then wdg:OnContinue(); log("LOBBY_CONTINUE pressed after " .. tries); return end
                    end
                end
                if tries < 20 then
                    ExecuteWithDelay(500, function() ExecuteInGameThread(function() try("LOBBY_CONTINUE", press) end) end)
                else
                    log("LOBBY_CONTINUE intro screen never visible")
                end
            end
            ExecuteWithDelay(500, function() ExecuteInGameThread(function() try("LOBBY_CONTINUE", press) end) end)
        end)
    end
    ExecuteWithDelay(1500, function()
        ExecuteInGameThread(function()
            try("SWAP_AFTER", function()
                local m2 = qjm.CurrentMission
                log("SWAP_AFTER current=" .. tostring(valid(m2) and class_name(m2:GetId())))
            end)
        end)
    end)
end

local function on_prep(ctx, name)
    if debounced("prep") then return end
    ExecuteWithDelay(1000, function()
        ExecuteInGameThread(function()
            try("PREP", function()
                -- 0.10.1: the map apply's SetCurrentJob fires this hook too; don't re-arm the
                -- finished job as wanted (it would open a lobby on the next multiplayer visit).
                if applying then return end
                local _, job, id = current_job()
                if job then
                    log("PREP_OPEN job=" .. tostring(id))
                    local c = read_capture()
                    local has_result = c and c.consumed == 0 and capture_matches(c, id)
                    if not has_result and id then set_wanted(id, job) end
                end
                apply(false)
            end)
        end)
    end)
end

-- B1: debrief -> campaign map, the way the main menu's Continue does it -----------------
local returning = false
-- 0.11.1: cover the menu with the game's own fade + loader (what the multiplayer menu does
-- before it opens the debrief), so the Play menu does not flash before the campaign loads.
local function cover_screen(ctx)
    for _, mod in ipairs({ "CrimeBossMeta", "BF_FrameworkGame", "BF_FrameworkBase" }) do
        local cdo = StaticFindObject("/Script/" .. mod .. ".Default__IGS_SetMenuFadeTransitionStateLatent")
        if valid(cdo) then
            local ok = try("RETURN cover", function()
                local action = cdo:ShowMenuTransition(ctx, false, 0.0, true)
                if valid(action) then action:Activate() end
            end)
            log("RETURN cover screen via " .. mod .. " ok=" .. tostring(ok))
            return
        end
    end
    log("RETURN cover screen: IGS_SetMenuFadeTransitionStateLatent not found")
end

local function return_to_campaign(reason)
    if returning then return end
    if first_live("BP_CityMapComponent_C") then log("RETURN_SKIP already on the campaign map"); return end
    local ctx = first_live("PlayerController")
    if not ctx then log("RETURN_ABORT no player controller"); return end
    local loader = StaticFindObject("/Script/BF_Loading.Default__IGS_OpenLevel")
    if not valid(loader) then log("RETURN_ABORT no IGS_OpenLevel"); return end
    returning = true
    log("RETURN_BEGIN " .. reason)
    cover_screen(ctx)
    -- Main menu Continue: ClearCachedCareerSaveData -> OpenLevel("MetaMenu", "?resume_career=1"),
    -- so the campaign re-reads the career from disk. 0.11.1 dropped Continue's ClearAll and
    -- DestroySession (both errored in every run, not needed by the host) and the 1 s wait.
    try("RETURN ClearCachedCareerSaveData", function()
        StaticFindObject("/Script/Common_Save.Default__IGS_SaveManager"):ClearCachedCareerSaveData(ctx)
    end)
    try("RETURN OpenLevel", function()
        local action = loader:OpenLevel(ctx, FName("MetaMenu"), true, "?resume_career=1")
        if not valid(action) then error("OpenLevel returned no action") end
        action:Activate()
        log("RETURN loading MetaMenu?resume_career=1")
    end)
    ExecuteWithDelay(10000, function() returning = false end)
end

-- Only for a capture of the job this PC hosted from its campaign (Ctrl+Alt+H wrote wanted.txt).
local return_for = nil
schedule_return = function(c)
    local w = read_kv(WANTED_FILE)
    if not w or not w.campaign_id or not capture_matches(c, w.campaign_id) then
        log("RETURN_SKIP capture is not for the job this PC hosted from its campaign")
        return
    end
    if return_for == c.stamp then return end
    return_for = c.stamp
    log("RETURN_ARMED press Continue on the debrief (or Ctrl+Alt+C)")
end

-- 0.11.0: the debrief's Continue button fires UMG_MultiplayerMenuBase's OnContinueFromDebriefScreen
-- (ModKit export). Return only when a capture for the hosted job is armed and still unapplied.
local function on_debrief_continue()
    if debounced("debrief_continue") then return end
    local c = read_capture()
    if not return_for or not c or c.stamp ~= return_for or c.consumed ~= 0 then
        log("DEBRIEF_CONTINUE nothing armed, staying in the multiplayer menu")
        return
    end
    -- 0.11.1: start at once, inside the hook. The hook runs before the stock close, so the
    -- fade and the level load are already under way when the Play menu would appear.
    try("RETURN", function() return_to_campaign("debrief Continue") end)
end

-- B2: apply a pending capture as soon as the campaign map is up -------------------------
local map_polls, load_gave_up = 0, nil
-- 0.13.0 (issue #8): turf wars live in TurfWarsOnMap, are rebuilt per tile on every map load and
-- share mission IDs across tiles, so also search there and prefer the job on the wanted tile.
local function job_tile(j)
    local ok, t = pcall(function() return j:GetOwningTile().TagName:ToString() end)
    return ok and t or ""
end

local function find_map_job(c, jm)
    local w = read_kv(WANTED_FILE) or {}
    local want_tile = tostring(w.tile or "")
    local on_tile, exact, family = nil, nil, nil
    for _, list in ipairs({ "JobsOnMap", "TurfWarsOnMap" }) do
        pcall(function()
            jm[list]:ForEach(function(_, e)
                local j = e:get()
                if valid(j) then
                    local id = class_name(j:GetId())
                    if id and capture_matches(c, id) then
                        local t = { jm = jm, job = j, id = id, list = list }
                        if id == w.campaign_id then
                            exact = exact or t
                            if want_tile ~= "" and job_tile(j) == want_tile then on_tile = on_tile or t end
                        else
                            family = family or t
                        end
                    end
                end
            end)
        end)
    end
    local hit = on_tile or exact or family
    if hit then log("MAP_JOB " .. hit.id .. " in " .. hit.list .. " tile=" .. job_tile(hit.job) .. " wanted=" .. want_tile) end
    return hit
end

local function apply_on_load()
    if applying then return end
    local c = read_capture()
    if not (c and c.consumed == 0 and c.result == 2) or load_gave_up == c.stamp then map_polls = 0; return end
    local jm = first_live("BP_JobManagerComponent_C")
    if not jm or not first_live("BP_CityMapComponent_C") then map_polls = 0; return end
    map_polls = map_polls + 1
    -- 1 s with the map up (0.10.2, was 3 s); the job lookup below waits for the loaded jobs anyway.
    if map_polls < 4 then return end
    local target = find_map_job(c, jm)
    if not target then
        if map_polls >= 80 then
            load_gave_up = c.stamp
            log("LOAD_APPLY no job on the city map for capture " .. tostring(c.qp_id)
                .. "; open its preparation to apply (fallback)")
        end
        return
    end
    local set = false
    try("LOAD_APPLY SetCurrentJob", function() set = jm:SetCurrentJob(target.job) end)
    if not set then
        log("LOAD_APPLY SetCurrentJob refused, writing CurrentJob directly")
        try("LOAD_APPLY CurrentJob", function() jm.CurrentJob = target.job end)
    end
    log("LOAD_APPLY job=" .. target.id .. " capture=" .. tostring(c.qp_id))
    apply(false, target)
end

-- lazy BP hooks (BP classes load with their map; native hooks hang this game) ----------
-- Experiment 012: turf-war respawn (swap into a soldier) for guests ----------------------------
-- Trace: hook the swap path and log who it runs for. Ctrl+Alt+G on the host swaps dead remote
-- players into a soldier; Ctrl+Alt+J lists pawns and controllers.
local function oname(o)
    if o == nil then return "nil" end
    local ok, n = pcall(function() return o:GetFName():ToString() end)
    return ok and n or "?"
end
local function unwrap(p)
    if p == nil then return nil end
    local ok, v = pcall(function() return p:get() end)
    if ok then return v end
    return p
end
local function is_local(pc)
    local ok, v = pcall(function() return pc:IsLocalController() end)
    return ok and tostring(v) or "?"
end
local function ctrl_info(c)
    if not valid(c) then return "ctrl=nil" end
    local pawn = nil
    pcall(function() pawn = c.Pawn end)
    return "ctrl=" .. oname(c) .. " local=" .. is_local(c) .. " pawn=" .. (valid(pawn) and oname(pawn) or "nil")
end
local trace_last = {}
local function swap_trace(ctx, name, a, b)
    local s = unwrap(ctx)
    -- Some of these may run every frame while spectating: one line per function and object per 2 s.
    local key = tostring(name) .. "|" .. oname(s)
    local now = os.clock()
    if trace_last[key] and now - trace_last[key] < 2 then return end
    trace_last[key] = now
    local parts = { "SWAP_TRACE " .. tostring(name), "on=" .. oname(s) }
    for i, p in ipairs({ a, b }) do
        local v = unwrap(p)
        if type(v) == "userdata" and v.IsA ~= nil and valid(v) then
            local ok, isc = pcall(function() return v:IsA(StaticFindObject("/Script/Engine.Controller")) end)
            parts[#parts + 1] = "arg" .. i .. "=" .. ((ok and isc) and ctrl_info(v) or oname(v))
        elseif v ~= nil then
            parts[#parts + 1] = "arg" .. i .. "=" .. tostring(v)
        end
    end
    -- For character functions, say whose character it is.
    pcall(function()
        if s:IsA(StaticFindObject("/Script/Engine.Pawn")) then
            parts[#parts + 1] = "owner(" .. ctrl_info(s.Controller) .. ")"
        elseif s:IsA(StaticFindObject("/Script/Engine.Controller")) then
            parts[#parts + 1] = "self(" .. ctrl_info(s) .. ")"
        end
    end)
    log(table.concat(parts, " "))
end
-- Native functions only (exec thunk in the editor DLLs). 0.17.0 also hooked the blueprint events
-- OnWarzonePlayerSwapRequested, SwapPlayerForBotWhileDead, SwapPlayerWithBotController and SwapPlayer
-- (no native body); the game crashed right after the host's death camera started. 0.17.1 still
-- crashed there with the character/controller hooks (native events, RPCs); 0.17.2 keeps only the
-- host-side game mode and swapper functions.
local SWAP_TRACE_PATHS = {
    "/Script/Payback.PaybackGameModeBase:SwapToNextPlayer",
    "/Script/Payback.PaybackGameModeBase:SwapPlayerFromDeadPlayer",
    "/Script/Payback.PaybackGameModeBase:SwitchToPlayerSpectating",
    "/Script/Payback.PaybackGameModeBase:SpectateNextPlayer",
    "/Script/Payback.PaybackGameModeBase:SwapHeisters",
    "/Script/Payback.PaybackPlayerSwapper:ForceSwapToPawn",
}

local function game_mode()
    for _, gm in ipairs(FindAllOf("PaybackGameModeBase") or {}) do
        if live(gm) then return gm end
    end
    return nil
end
local function remote_players()
    local out = {}
    for _, pc in ipairs(FindAllOf("PlayerController") or {}) do
        if live(pc) and is_local(pc) == "false" then out[#out + 1] = pc end
    end
    return out
end
local function pawn_dead(p)
    if not valid(p) then return true end
    local dead = false
    -- IsDead() is not callable here (012 run 5: always false); the status component's replicated flag is.
    if not pcall(function() dead = p.ObjectStatus.R_IsDead end) then
        pcall(function() dead = p:IsDead() end)
    end
    return dead == true
end

-- Ctrl+Alt+J: pawns and controllers, to learn what a soldier is.
local function swap_dump()
    local gm = game_mode()
    log("SWAP_DUMP gamemode=" .. oname(gm) .. " swapper=" .. (gm and oname(gm.m_PlayerSwapper) or "nil"))
    for _, pc in ipairs(FindAllOf("Controller") or {}) do
        if live(pc) then
            local pawn = nil
            pcall(function() pawn = pc.Pawn end)
            log("SWAP_DUMP controller=" .. oname(pc) .. " class=" .. class_name(pc:GetClass()) .. " local=" .. is_local(pc)
                .. " pawn=" .. (valid(pawn) and (oname(pawn) .. " class=" .. class_name(pawn:GetClass()) .. " dead=" .. tostring(pawn_dead(pawn))) or "nil"))
        end
    end
end

-- Ctrl+Alt+G: swap every remote player without a living pawn, the way the host's own swap goes.
local function swap_guests()
    local gm = game_mode()
    if not gm then log("SWAP_GUEST no game mode (host only, in a mission)"); return end
    local any = false
    for _, pc in ipairs(remote_players()) do
        local pawn = nil
        pcall(function() pawn = pc.Pawn end)
        log("SWAP_GUEST before " .. ctrl_info(pc) .. " dead=" .. tostring(pawn_dead(pawn)))
        any = true
        try("SWAP_GUEST SwapToNextPlayer", function() gm:SwapToNextPlayer(pc) end)
        ExecuteWithDelay(2000, function()
            ExecuteInGameThread(function()
                local now = nil
                pcall(function() now = pc.Pawn end)
                log("SWAP_GUEST after SwapToNextPlayer " .. ctrl_info(pc))
                if valid(now) and now ~= pawn and not pawn_dead(now) then return end
                -- Fallback: put the guest into a living AI soldier's pawn.
                local target = nil
                for _, c in ipairs(FindAllOf("AIController") or {}) do
                    local p = nil
                    pcall(function() p = c.Pawn end)
                    if live(c) and valid(p) and not pawn_dead(p) then
                        local cls = class_name(p:GetClass()) or ""
                        -- 012 run 1: the player's soldiers are BP_HeistersBackup_* (enemies BP_Gangster_*).
                        if cls:find("HeistersBackup") then
                            target = p; break
                        end
                    end
                end
                if not target then log("SWAP_GUEST no soldier pawn found (Ctrl+Alt+J lists them)"); return end
                log("SWAP_GUEST ForceSwapToPawn -> " .. oname(target) .. " class=" .. class_name(target:GetClass()))
                try("SWAP_GUEST ForceSwapToPawn", function() gm.m_PlayerSwapper:ForceSwapToPawn(pc, target) end)
                ExecuteWithDelay(2000, function()
                    ExecuteInGameThread(function() log("SWAP_GUEST after ForceSwapToPawn " .. ctrl_info(pc)) end)
                end)
            end)
        end)
    end
    if not any then log("SWAP_GUEST no remote players") end
end

-- 0.18.0 guest guard. FModel (012): the turf war's script manager SCM_WRZ_Attack binds every
-- player's ObjectStatus.OnDeath to "Swap On Death", which freezes GetLocalPlayerController() (the
-- host), waits 1 s and calls GameMode.SwapToNextPlayer(host). SwapToNextPlayer only acts if
-- GetScriptManager() finds the level script actor's ScriptManagerInstance. So when a guest's pawn
-- dies: clear ScriptManagerInstance for GUARD_MS (the host's swap then does nothing), restore it,
-- undo the host's input freeze and swap the guest instead. No hooks.
local GUARD_MS = 1800
local guard_done = {}
local guard_busy = false
-- 0.18.3: the cache holds object paths, not objects. A cached controller destroyed between two
-- refreshes (the guest's lobby controller once they finish loading) crashed the game in UE4SS
-- UObjectBase::IsA (013 guest run 2). StaticFindObject finds only objects that still exist.
local guard_cache = { gm = nil, remotes = {}, me = nil }
local function opath(o)
    local ok, n = pcall(function() return o:GetFullName() end)
    if not ok or type(n) ~= "string" then return nil end
    return n:match("^%S+%s+(.+)$")
end
local function resolve(path)
    if path == nil then return nil end
    local o = nil
    pcall(function() o = StaticFindObject(path) end)
    if valid(o) then return o end
    return nil
end
local function cached(kind)
    if kind == "remotes" then
        local out = {}
        for _, path in ipairs(guard_cache.remotes) do
            local o = resolve(path)
            if o then out[#out + 1] = o end
        end
        return out
    end
    return resolve(guard_cache[kind])
end
local guard_self = false  -- Ctrl+Alt+K: solo test, guard the host's own next death the same way
local function script_manager_holder()
    local cands = {}
    for _, n in ipairs({ "HubGenerator_Root_C", "IGS_LevelBuilder_LevelScriptActor", "IGS_GameLevelScriptActor", "LevelScriptActor" }) do
        for _, o in ipairs(FindAllOf(n) or {}) do cands[#cands + 1] = o end
    end
    for _, o in ipairs(cands) do
        if live(o) then
            local sm = nil
            pcall(function() sm = o.ScriptManagerInstance end)
            if valid(sm) then return o, sm end
        end
    end
    return nil, nil
end
local function set_sm(holder, value)
    local ok = pcall(function() holder.ScriptManagerInstance = value end)
    if not ok and value == nil then
        ok = pcall(function() holder.ScriptManagerInstance = CreateInvalidObject() end)
    end
    local now = nil
    pcall(function() now = holder.ScriptManagerInstance end)
    return ok, now
end
local function local_pc()
    for _, pc in ipairs(FindAllOf("PlayerController") or {}) do
        if live(pc) and is_local(pc) == "true" then return pc end
    end
    return nil
end
local function guard_arm_self()
    local holder, sm = script_manager_holder()
    guard_self = true
    log("GUARD armed for the host's next death; holder=" .. oname(holder) .. " sm=" .. oname(sm)
        .. " (die once: the host should be swapped ~2 s after death, by the bridge, not the game)")
end
-- 0.18.8: a guest swapped by the bridge kept their own weapons; the host, swapped by the game, gets
-- the soldier's. Goal: whoever dies takes an ally's loadout. Record the allied soldiers' weapons just
-- before the swap (the taken soldier is destroyed by it), then give them to the guest's new pawn.
local STATICS = "/Script/Payback.Default__IGS_PaybackGameplayStatics"
local function first_value(t)
    if type(t) ~= "table" then return t end
    for _, v in pairs(t) do return v end
    return nil
end
local function dump_table(t)
    if type(t) ~= "table" then return tostring(t) end
    local parts = {}
    for k, v in pairs(t) do parts[#parts + 1] = tostring(k) .. "=" .. oname(v) end
    return "{" .. table.concat(parts, ",") .. "}"
end
local function ally_pawns()
    local out = {}
    for _, c in ipairs(FindAllOf("BP_HeistersBackup_Controller_C") or {}) do
        local p = nil
        if live(c) then pcall(function() p = c.Pawn end) end
        if valid(p) and not pawn_dead(p) then out[#out + 1] = p end
    end
    return out
end
local loadout_logged = false
local function ai_loadout(ai)
    local lib = StaticFindObject(STATICS)
    if not valid(lib) then log("LOADOUT no " .. STATICS); return nil end
    local pr, se, me, eq = {}, {}, {}, {}
    local ok, err = pcall(function() lib:GetPlayerLoadoutFromAICharacter(ai, ai, pr, se, me, eq) end)
    local l = { primary = first_value(pr), secondary = first_value(se), melee = first_value(me), equipment = first_value(eq) }
    if not loadout_logged or not ok then
        loadout_logged = true
        log("LOADOUT read " .. oname(ai) .. " ok=" .. tostring(ok) .. (ok and "" or " err=" .. tostring(err))
            .. " primary=" .. dump_table(pr) .. " secondary=" .. dump_table(se) .. " melee=" .. dump_table(me)
            .. " equipment=" .. dump_table(eq))
    end
    if not ok then return nil end
    return l
end
local function ally_loadouts()
    local snap = {}
    for _, ai in ipairs(ally_pawns()) do
        local l = ai_loadout(ai)
        if l and l.primary ~= nil then snap[#snap + 1] = { path = opath(ai), name = oname(ai), loadout = l } end
    end
    return snap
end
local function pawn_weapons(pawn)
    local l = nil
    pcall(function() l = pawn.PlayerMetaTransferComponent:InventoryToLoadout() end)
    if l == nil then return "?" end
    local function field(fn)
        local ok, v = pcall(fn)
        return ok and oname(v) or "err"
    end
    return "primary=" .. field(function() return l.PrimaryWeapon end)
        .. " secondary=" .. field(function() return l.SecondaryWeapon end)
        .. " melee=" .. field(function() return l.MeleeWeapon end)
end
local function give_ally_loadout(pc_path, snap)
    local pc = resolve(pc_path)
    local pawn = nil
    if pc then pcall(function() pawn = pc.Pawn end) end
    if not valid(pawn) then log("LOADOUT no guest pawn"); return end
    if #snap == 0 then log("LOADOUT no allied soldier loadout recorded"); return end
    -- The soldier the guest took over no longer exists; use its loadout, else any ally's.
    local pick = nil
    for _, e in ipairs(snap) do
        if resolve(e.path) == nil then pick = e; break end
    end
    pick = pick or snap[math.random(#snap)]
    local l = pick.loadout
    log("LOADOUT guest " .. oname(pawn) .. " before " .. pawn_weapons(pawn) .. "; giving " .. pick.name
        .. "'s primary=" .. oname(l.primary) .. " secondary=" .. oname(l.secondary) .. " melee=" .. oname(l.melee)
        .. " equipment=" .. oname(l.equipment))
    local lib = StaticFindObject(STATICS)
    try("LOADOUT give", function()
        lib:OverridePlayerInventory(pawn, l.primary, l.secondary, l.melee, l.equipment, {}, false, 0, false)
    end)
    ExecuteWithDelay(2000, function()
        ExecuteInGameThread(function()
            local c = resolve(pc_path)
            local p2 = nil
            if c then pcall(function() p2 = c.Pawn end) end
            if valid(p2) then log("LOADOUT guest after " .. oname(p2) .. " " .. pawn_weapons(p2)) end
        end)
    end)
end
-- 0.18.9 probe (Ctrl+Alt+L, solo is enough): 0.18.8's GetPlayerLoadoutFromAICharacter call failed
-- every time (ok=false). Try several call shapes on one allied soldier and log which one works, list the
-- soldier's weapon/loadout properties as a second route, then try to give its weapons to the host.
local function errmsg(e)
    if type(e) == "function" then
        local ok, m = pcall(e)
        return "fn->" .. tostring(m)
    end
    return type(e) .. ":" .. tostring(e)
end
local function show(v)
    if type(v) == "table" then return dump_table(v) end
    if type(v) == "userdata" then
        local n = oname(v)
        if n ~= "?" then return n end
        local ok, g = pcall(function() return v:get() end)
        if ok then return "get->" .. oname(g) end
    end
    return tostring(v)
end
local function loadout_probe()
    local allies = ally_pawns()
    local ai = allies[1]
    if not ai then log("LPROBE no living allied soldier (BP_HeistersBackup_Controller_C)"); return end
    local lib = StaticFindObject(STATICS)
    log("LPROBE ally=" .. oname(ai) .. " class=" .. tostring(class_name(ai:GetClass())) .. " lib=" .. oname(lib))
    local found = nil
    local variants = {
        { "tables", function() local t = { {}, {}, {}, {} }; return t, table.pack(lib:GetPlayerLoadoutFromAICharacter(ai, ai, t[1], t[2], t[3], t[4])) end },
        { "two args", function() return nil, table.pack(lib:GetPlayerLoadoutFromAICharacter(ai, ai)) end },
        { "nils", function() return nil, table.pack(lib:GetPlayerLoadoutFromAICharacter(ai, ai, nil, nil, nil, nil)) end },
        { "ref table", function() local t = { {}, {}, {}, {} }; return t, table.pack(lib:GetPlayerLoadoutFromAICharacter(ai, { ai }, t[1], t[2], t[3], t[4])) end },
        { "ufunction", function()
            local fn = StaticFindObject("/Script/Payback.IGS_PaybackGameplayStatics:GetPlayerLoadoutFromAICharacter")
            local t = { {}, {}, {}, {} }
            return t, table.pack(fn(lib, ai, ai, t[1], t[2], t[3], t[4]))
        end },
    }
    for _, v in ipairs(variants) do
        local ok, a, b = pcall(v[2])
        if not ok then
            log("LPROBE " .. v[1] .. " failed: " .. errmsg(a))
        else
            local rets = {}
            for i = 1, (b and b.n or 0) do rets[#rets + 1] = show(b[i]) end
            local outs = {}
            if a then for i = 1, 4 do outs[#outs + 1] = dump_table(a[i]) end end
            log("LPROBE " .. v[1] .. " ok returns=[" .. table.concat(rets, ", ") .. "] outs=[" .. table.concat(outs, ", ") .. "]")
            if a and not found and first_value(a[1]) ~= nil then
                found = { primary = first_value(a[1]), secondary = first_value(a[2]), melee = first_value(a[3]), equipment = first_value(a[4]) }
            end
            if not found and b and b.n >= 1 and b[1] ~= nil and oname(b[1]) ~= "?" then
                found = { primary = b[1], secondary = b[2], melee = b[3], equipment = b[4] }
            end
        end
    end
    -- Second route: the soldier's own properties.
    pcall(function()
        ai:GetClass():ForEachProperty(function(prop)
            local n = prop:GetFName():ToString()
            if n:find("Loadout") or n:find("Weapon") or n:find("Inventory") or n:find("Wield") then
                local ok, v = pcall(function() return show(ai[n]) end)
                log("LPROBE prop " .. n .. "=" .. (ok and tostring(v) or "err"))
            end
        end)
    end)
    local me = local_pc()
    local mine = nil
    if me then pcall(function() mine = me.Pawn end) end
    if not found then log("LPROBE no variant returned weapons; host keeps theirs"); return end
    log("LPROBE giving host primary=" .. oname(found.primary) .. " secondary=" .. oname(found.secondary)
        .. " melee=" .. oname(found.melee) .. " equipment=" .. oname(found.equipment) .. " before " .. pawn_weapons(mine))
    local ok, e = pcall(function()
        lib:OverridePlayerInventory(mine, found.primary, found.secondary, found.melee, found.equipment, {}, false, 0, false)
    end)
    log("LPROBE OverridePlayerInventory ok=" .. tostring(ok) .. (ok and "" or " err=" .. errmsg(e)) .. " after " .. pawn_weapons(mine))
end
local function guard_guest(pc, pawn)
    local holder, sm = script_manager_holder()
    if not holder then log("GUARD no ScriptManagerInstance holder; host will be swapped"); return end
    local holder_path, sm_path, pc_path = opath(holder), opath(sm), opath(pc)
    local ok, now = set_sm(holder, nil)
    log("GUARD guest died " .. ctrl_info(pc) .. " holder=" .. oname(holder) .. " sm=" .. oname(sm)
        .. " cleared=" .. tostring(ok) .. " now=" .. (valid(now) and oname(now) or "nil"))
    if valid(now) then log("GUARD could not clear ScriptManagerInstance; host will be swapped"); return end
    guard_busy = true
    -- The SCM froze the host (SetIgnoreMoveInput) when the OnDeath fired; lift it now, not after the
    -- guard window (guest run, 0.18.1: host frozen until the guest respawned). Again at restore.
    if pc ~= nil and is_local(pc) ~= "true" then
        local host = cached("me") or local_pc()
        if host then try("GUARD unfreeze", function() host:ResetIgnoreMoveInput() end) end
    end
    ExecuteWithDelay(GUARD_MS, function()
        ExecuteInGameThread(function()
            guard_busy = false
            holder, sm = resolve(holder_path), resolve(sm_path)
            if not holder or not sm then log("GUARD holder or sm gone, nothing to restore"); return end
            local rok, back = set_sm(holder, sm)
            log("GUARD restored=" .. tostring(rok) .. " sm=" .. (valid(back) and oname(back) or "nil"))
            local host = local_pc()
            if host then
                try("GUARD ResetIgnoreMoveInput", function() host:ResetIgnoreMoveInput() end)
                log("GUARD host " .. ctrl_info(host))
            end
            local gm = game_mode()
            pc = resolve(pc_path)
            if gm and pc and valid(back) then
                local snap = {}
                if is_local(pc) ~= "true" then try("LOADOUT snapshot", function() snap = ally_loadouts() end) end
                try("GUARD SwapToNextPlayer", function() gm:SwapToNextPlayer(pc) end)
                ExecuteWithDelay(1500, function()
                    ExecuteInGameThread(function()
                        local c = resolve(pc_path)
                        if c then log("GUARD after swap " .. ctrl_info(c)) end
                        if c and is_local(c) ~= "true" then try("LOADOUT", function() give_ally_loadout(pc_path, snap) end) end
                    end)
                end)
            end
        end)
    end)
end
-- 0.18.1: FindAllOf scans every object; 10 times a second made the game lag (0.18.0 solo test).
-- Find the game mode and controllers every 2 s; the fast loop only reads their properties.
LoopAsync(2000, function()
    ExecuteInGameThread(function()
        pcall(function()
            local gm = game_mode()
            guard_cache.gm = gm and opath(gm) or nil
            if gm then
                local paths = {}
                for _, pc in ipairs(remote_players()) do paths[#paths + 1] = opath(pc) end
                guard_cache.remotes = paths
                guard_cache.me = opath(local_pc())
            else
                guard_cache.remotes = {}
                guard_cache.me = nil
            end
        end)
    end)
    return false
end)
LoopAsync(200, function()
    if guard_busy or guard_cache.gm == nil then return false end
    if #guard_cache.remotes == 0 and not guard_self then return false end
    ExecuteInGameThread(function()
        pcall(function()
            if guard_busy or not cached("gm") then return end
            local watch = cached("remotes")
            local me = guard_self and cached("me") or nil
            if me then watch[#watch + 1] = me end
            for _, pc in ipairs(watch) do
                local pawn = nil
                pcall(function() pawn = pc.Pawn end)
                if valid(pawn) and pawn_dead(pawn) then
                    local key = oname(pawn)
                    if not guard_done[key] then
                        guard_done[key] = true
                        if is_local(pc) == "true" then guard_self = false end
                        try("GUARD", function() guard_guest(pc, pawn) end)
                        return
                    end
                end
            end
        end)
    end)
    return false
end)

local hooks = {
    { path = QP_STATE .. ":PrepareDebriefData", cb = on_debrief },
    { path = QP_STATE .. ":ProcessMissionResults", cb = on_debrief },
    { path = PREP .. ":UpdateMissionInfo", cb = on_prep },
    { path = PREP .. ":Construct", cb = on_prep },
    { path = MENU_BASE .. ":OnContinueFromDebriefScreen", cb = on_debrief_continue },
}
-- Off: any of these hooks crashed the game when the host died (012 runs 1-3); without them, no
-- crash (run 4). The pawn watch below replaces the trace.
local SWAP_TRACE_ON = false
if SWAP_TRACE_ON then
    for _, p in ipairs(SWAP_TRACE_PATHS) do hooks[#hooks + 1] = { path = p, cb = swap_trace } end
end
local function refresh_hooks()
    for _, h in ipairs(hooks) do
        local fn = StaticFindObject(h.path)
        local addr = nil
        if fn ~= nil and fn:IsValid() then addr = fn:GetAddress() end
        -- Register once per path: re-registering stacked 20+ hooks on the same function
        -- (all fired) and is the likely cause of the 0.3.0 crash.
        if addr ~= nil and h.addr == nil then
            local ok = pcall(function()
                local name = h.path:match(":(.+)$")
                RegisterHook(h.path, function(ctx, a, b) h.cb(ctx, name, a, b) end)
            end)
            if ok then h.addr = addr; log("HOOKED " .. h.path:match("([%w_]+:[%w_]+)$")) end
        end
    end
end
-- Prep hooks did not fire in 0.2.0: while a capture is pending, poll for the selected matching job.
local function pending_capture()
    local c = read_capture()
    return c ~= nil and c.consumed == 0 and c.result == 2
end
LoopAsync(250, function()
    ExecuteInGameThread(function()
        pcall(refresh_hooks)
        try("LOAD_APPLY", apply_on_load)
        if not applying and pending_capture() then try("POLL_APPLY", function() apply(false) end) end
        local w = read_kv(WANTED_FILE)
        if w and w.swapped == 0 then try("POLL_SWAP", try_swap) end
    end)
    return false
end)

-- manual fallback ------------------------------------------------------------
local function state()
    local _, job, id = current_job()
    log("STATE job=" .. tostring(id) .. " capture=" .. tostring((read_capture() or {}).qp_id))
    campaign_numbers("STATE")
    local gs = FindFirstOf("BP_GameState_QuickplayMenu_C")
    if valid(gs) then try("STATE_QP", function() capture_from_state(gs, "f5") end) end
end
-- Ctrl+Alt+H in a campaign job's preparation: remember the job, jump to the multiplayer menu;
-- the swap poll then opens the Invite Only lobby and presses Continue.
local function host_coop()
    local jm, job, id = current_job()
    if not job or not id then log("HOST_ABORT open a campaign job's preparation first"); return end
    local turf = nil
    if is_turf(job) then
        local why
        turf, why = turf_capture(jm, job)
        if not turf then log("HOST_ABORT turf war: " .. tostring(why)); return end
    elseif not JOBMAP[id] and not find_qp_class(id) then
        log("HOST_ABORT no quickplay version of " .. id); return
    end
    local w = read_kv(WANTED_FILE)
    if w and w.campaign_id == id then w.swapped = 0; write_kv(WANTED_FILE, w) end
    set_wanted(id, job)
    if turf then
        local w3 = read_kv(WANTED_FILE) or {}
        for k, v in pairs(turf) do w3[k] = v end
        write_kv(WANTED_FILE, w3)
    end
    -- 0.6.0 GameplayStatics.OpenLevel hung on the loading screen; 0.6.2 "Quit To Menu" did
    -- nothing. The pause menu's own quit uses the async loader BF_Loading.IGS_OpenLevel
    -- (OpenLevel + Activate), which also drives the loading screen. Target the multiplayer menu.
    pcall(function() StaticFindObject("/Script/Engine.Default__GameplayStatics"):SetGamePaused(jm, false) end)
    local loader = StaticFindObject("/Script/BF_Loading.Default__IGS_OpenLevel")
    if not valid(loader) then log("HOST_ABORT no IGS_OpenLevel"); return end
    -- Back to the 0.8.0 one-load jump (user's choice). Its lobby had no invites because the
    -- title screen's Play also runs CreateBaseSession; the swap poll now does that on arrival.
    -- (Default boss/cash in that test came from the quickplay profile reset ~20:57 UTC, earlier.)
    local w2 = read_kv(WANTED_FILE) or {}
    w2.need_session = 1; write_kv(WANTED_FILE, w2)
    -- Invites need the online sign-in that the title screen's Play does first (confirmed:
    -- pressing Play once at startup fixes invites). Same call: LoginUser(PC, "", "", "").
    local signed = false
    try("HOST_LOGIN", function()
        local pc = nil
        for _, p in ipairs(FindAllOf("PlayerController") or {}) do
            if valid(p) and not p:GetFullName():find("Default__", 1, true) then pc = p end
        end
        local proxy = StaticFindObject("/Script/AdvancedSessions.Default__LoginUserCallbackProxy")
        local req = proxy:LoginUser(jm, pc, "", "", "")
        if valid(req) then req:Activate(); signed = true; log("HOST_LOGIN requested") end
    end)
    local function go()
        -- "?listen" as the title screen's Play does (UMG_MainMenuBase.OnShouldOpenMultiplayer).
        -- Without it the host advertised the session but never accepted the guest (timeout, 0.15.3).
        local action = loader:OpenLevel(jm, FName("MultiplayerMenu"), true, "?listen")
        if not valid(action) then log("HOST_ABORT OpenLevel returned no action"); return end
        log("HOST loading MultiplayerMenu via IGS_OpenLevel for " .. id)
        action:Activate()
    end
    if signed then
        ExecuteWithDelay(1500, function() ExecuteInGameThread(function() try("HOST", go) end) end)
    else
        go()
    end
end

local title_seen = 0
do  -- a hosting request never survives a game restart
    local w = read_kv(WANTED_FILE)
    if w and w.hosting == 1 then w.hosting = 0; write_kv(WANTED_FILE, w) end
end
local function host_stage_menu()
    local w = read_kv(WANTED_FILE)
    if not w or w.hosting ~= 1 then return end
    local ts = nil
    for _, t in ipairs(FindAllOf("UMG_MainMenu_TitleScreen_C") or {}) do
        if valid(t) and not t:GetFullName():find("Default__", 1, true) then ts = t end
    end
    if not ts then title_seen = 0; return end
    title_seen = title_seen + 1
    if title_seen < 2 then return end
    w.hosting = 0; write_kv(WANTED_FILE, w)
    -- Disabled after the quickplay profile reset (2026-11-30): never press Play for the user.
    log("HOST auto Play disabled")
end
-- 012 pawn watch (no hooks): once a second in a mission, log each player's pawn when it changes.
local pawn_seen = {}
-- 0.18.4: SCM_WRZ_Attack's PlayerSpawned keeps one PlayerRef: it makes the new player script-
-- invulnerable, waits 2 s (a Delay node, not restarted by a second spawn) and then clears it on
-- whatever PlayerRef is by then. Two players spawning inside 2 s leave the first one invulnerable
-- (013 guest retest: host took no damage). In turf wars, clear the flag once it has held > 5 s.
local INVULN_MAX_S = 5
local inv_since = {}
local function turf_mission()
    local w = read_kv(WANTED_FILE)
    return w ~= nil and tostring(w.fps or ""):find("Warzone", 1, true) ~= nil
end
local function script_invulnerable(pawn)
    local v = nil
    pcall(function() v = pawn.ObjectStatus.ScriptInvulnerable end)
    return v
end
-- 0.18.6: IsScriptInvulnerable() is not callable from Lua (0.18.5 log: err), which is why 0.18.4 never
-- fired; the ObjectStatus.ScriptInvulnerable property is readable. 0.18.5 guest run: the host's stayed
-- true from spawn, the guest's cleared after 2 s; ServerSetScriptInvulnerable(false) fixed it.
local function rd(fn)
    local ok, v = pcall(fn)
    if not ok then return "err" end
    return tostring(v)
end
local function invuln_state(pawn)
    return "Script=" .. rd(function() return pawn.ObjectStatus.ScriptInvulnerable end)
        .. " Code=" .. rd(function() return pawn.ObjectStatus.CodeInvulnerable end)
        .. " Region=" .. rd(function() return pawn.ObjectStatus.RegionInvulnerable end)
end
local inv_seen = {}
local function invuln_diag(pc, pawn)
    local key = oname(pawn)
    local st = invuln_state(pawn)
    if inv_seen[key] ~= st then
        inv_seen[key] = st
        log("INVULN_STATE ctrl=" .. oname(pc) .. " local=" .. is_local(pc) .. " pawn=" .. key .. " " .. st)
    end
end
-- Ctrl+Alt+V: manual fallback, clears script invulnerability on every player.
local function invuln_clear_all()
    for _, pc in ipairs(FindAllOf("PlayerController") or {}) do
        local pawn = nil
        if live(pc) then pcall(function() pawn = pc.Pawn end) end
        if valid(pawn) then
            local before = invuln_state(pawn)
            try("INVULN_CLEAR", function() pawn.ObjectStatus:ServerSetScriptInvulnerable(false) end)
            log("INVULN_CLEAR " .. oname(pawn) .. " before " .. before .. " after " .. invuln_state(pawn))
        end
    end
end
-- 0.18.7: follow the game's own clear. When SCM_WRZ_Attack switches one player off (the last one
-- spawned, after its 2 s), switch off every other player that went on no later than that one (same
-- spawn window; a later respawn keeps its own 2 s). The 5 s limit stays as fallback.
local inv_follow = nil  -- os.time() at which the player the game just cleared went on
local function check_invulnerable(pc, pawn)
    local key = oname(pawn)
    invuln_diag(pc, pawn)
    if script_invulnerable(pawn) ~= true then
        if inv_since[key] then
            inv_follow = inv_since[key]
            log("INVULN game cleared ctrl=" .. oname(pc) .. " local=" .. is_local(pc) .. " pawn=" .. key)
        end
        inv_since[key] = nil
        return
    end
    -- +1: the 1 s watch can see two players' spawns a second apart (0.18.5 log).
    if inv_follow and inv_since[key] and inv_since[key] <= inv_follow + 1 then
        inv_since[key] = nil
        try("INVULN clear", function() pawn.ObjectStatus:ServerSetScriptInvulnerable(false) end)
        log("INVULN cleared with the game ctrl=" .. oname(pc) .. " local=" .. is_local(pc) .. " pawn=" .. key
            .. " now=" .. tostring(script_invulnerable(pawn)))
        return
    end
    local now = os.time()
    if not inv_since[key] then
        inv_since[key] = now
        log("INVULN on ctrl=" .. oname(pc) .. " local=" .. is_local(pc) .. " pawn=" .. key)
        return
    end
    if now - inv_since[key] > INVULN_MAX_S then
        inv_since[key] = nil
        try("INVULN clear", function() pawn.ObjectStatus:ServerSetScriptInvulnerable(false) end)
        log("INVULN cleared ctrl=" .. oname(pc) .. " local=" .. is_local(pc) .. " pawn=" .. key
            .. " now=" .. tostring(script_invulnerable(pawn)))
    end
end
LoopAsync(1000, function()
    ExecuteInGameThread(function()
        pcall(function()
            -- 0.18.1: the guard's 2 s cache instead of two object scans a second.
            if guard_cache.gm == nil then return end
            local pcs = cached("remotes")
            local me = cached("me")
            if me then pcs[#pcs + 1] = me end
            local turf = turf_mission()
            for _, pc in ipairs(pcs) do
                if valid(pc) then
                    local pawn = nil
                    pcall(function() pawn = pc.Pawn end)
                    if valid(pawn) and not pawn_dead(pawn) then
                        if turf then check_invulnerable(pc, pawn) else invuln_diag(pc, pawn) end
                    end
                    local cls = valid(pawn) and (class_name(pawn:GetClass()) or "?") or "nil"
                    local state = (valid(pawn) and oname(pawn) or "nil") .. " class=" .. cls .. " dead=" .. tostring(pawn_dead(pawn))
                    local key = oname(pc)
                    if pawn_seen[key] ~= state then
                        pawn_seen[key] = state
                        log("PAWN_WATCH ctrl=" .. key .. " local=" .. is_local(pc) .. " pawn=" .. state)
                    end
                end
            end
        end)
    end)
    return false
end)

LoopAsync(2000, function()
    ExecuteInGameThread(function() try("HOST_MENU", host_stage_menu) end)
    return false
end)
-- Ctrl+Alt+H: jump from campaign preparation to the co-op lobby (0.8.0, game loader).
if Key.H ~= nil then
    RegisterKeyBind(Key.H, mods, function() ExecuteInGameThread(function() try("HOST", host_coop) end) end)
end

-- Ctrl+Alt+C: from the multiplayer menu (debrief or lobby) straight back to the campaign map.
if Key.C ~= nil then
    RegisterKeyBind(Key.C, mods, function()
        ExecuteInGameThread(function() try("RETURN", function() return_to_campaign("Ctrl+Alt+C") end) end)
    end)
end

RegisterKeyBind(Key.G, mods, function() ExecuteInGameThread(function() try("SWAP_GUEST", swap_guests) end) end)
RegisterKeyBind(Key.L, mods, function() ExecuteInGameThread(function() try("LPROBE", loadout_probe) end) end)
RegisterKeyBind(Key.V, mods, function() ExecuteInGameThread(function() try("INVULN_CLEAR", invuln_clear_all) end) end)
RegisterKeyBind(Key.K, mods, function() ExecuteInGameThread(function() try("GUARD", guard_arm_self) end) end)
RegisterKeyBind(Key.J, mods, function() ExecuteInGameThread(function() try("SWAP_DUMP", swap_dump) end) end)
RegisterKeyBind(Key.F5, mods, function() ExecuteInGameThread(function() try("F5", state) end) end)
RegisterKeyBind(Key.F6, mods, function() ExecuteInGameThread(function() try("F6", function() apply(true) end) end) end)
log("BOOT jobmap entries=" .. (function() local n = 0; for _ in pairs(JOBMAP) do n = n + 1 end; return n end)())
log("BOOT version=" .. VERSION .. " auto capture, return, apply on map; H host, C campaign, F5 state, F6 force apply")
