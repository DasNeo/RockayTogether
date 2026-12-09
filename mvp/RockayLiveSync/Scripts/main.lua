-- RockayLiveSync (throwaway experiment 006). Does the campaign map refresh live, without a
-- level reload, when state changes at runtime? Keys work on the campaign city map:
--   Ctrl+Shift+F1  state: cash, day, jobs on map
--   Ctrl+Shift+F2  cash +100,000 through the finance manager (ChangeBalance, fires UI events)
--   Ctrl+Shift+F3  cash +50,000 by writing the Balance field only (no event)
--   Ctrl+Shift+F4  fire the UI refresh events (FinanceInfoUpdated, JobsUpdated)
--   Ctrl+Shift+F5  remove one money job from the map (RemoveJob)
--   Ctrl+Shift+F6  put the removed job back (AddJob)
--   Ctrl+Shift+F9  complete one money job from the map (ProcessReturnedFromFpsData, success)
--   Ctrl+Shift+F7  swap in edited.sav, clear the save cache, re-run finance+job Load, fire UI events
--   Ctrl+Shift+F8  same swap, then re-run the whole "Initialize Components" of the game mode (0.1.0: hangs)
--   Ctrl+Shift+F10 map redraw: RequestCityMapRefresh, RefreshAllTiles, queue icons for jobs without one,
--                  then HandleAllQueuedMapEvents (the city map's own new-job animation queue)
--   Ctrl+Shift+F11 clean reload: RemoveJob all jobs, swap edited.sav, Load finance/jobs/goals,
--                  queue every job on the map, play the queue
--   Ctrl+Shift+F12 full mirror (0.4.0, experiment 009): F11 plus Load on every other campaign
--                  manager, then every UI event whose name ends in "Updated"
--   Ctrl+Shift+F8  (0.4.0) Load the event manager (story graphs) alone, after F12
--   Ctrl+Shift+F3  (0.4.1) log signatures: UI events with parameters, every manager Load, and the
--                  function names of the city map and war manager
--   Ctrl+Shift+F5  (0.4.1) cycle the F12 variant: full / no city map Load / no war Load / no tile refresh
-- 0.4.2: F12 also removes the turf wars before the swap (the city map Load re-attached them as
--        duplicates), calls the goal Load without an argument, redraws heat through the city map
--        and sends the army counts from edited.txt; the blanket UI-event loop is gone.
-- 0.4.3: goals reload through the goal manager custom event Initialize(StartUpMode), which runs
--        Load and PrepareHiddenGoals; Load itself returns a TMap that UE4SS cannot take.
-- 0.4.4: Initialize appended the loaded goals to the old ones (both shown). F12 now removes each
--        old goal story graph (Remove And Reset GoalGraphBy Goal Ref) and empties CurrentGoals first.
-- 0.5.0: companion bridge (issue #3). Every second the mod reads companion\command.txt; a new
--        "op=mirror" with an unseen seq runs the F12 mirror once the campaign map has been up for
--        5 s, then writes companion\ack.txt (seq, ok). The seq found at boot counts as done: with
--        the game closed the companion installs the career directly.
-- 0.6.0: guest return (issue #12). While the companion runs a guest session
--        (companionsession.txt, role=guest), the debrief's Continue (or Ctrl+Shift+C) installs the
--        host's latest career (edited.sav) in the slot and opens MetaMenu?resume_career=1, the way
--        RockayBridge returns the host. A host career that arrives later is mirrored as before.
-- 0.6.1: 0.6.0's load, started inside the hook, was dropped: the stock close showed the level-up
--        screen and the Play menu (016 run 1). The cover still goes up at once; the load now waits
--        RETURN_DELAY_MS, and 10 s later the mod checks for the campaign map and retries once.
-- 0.6.2: 0.6.1's loads at +1.5 s and +11.5 s were dropped too; Ctrl+Shift+C at +27 s worked (016
--        run 2). The load now uses the menu widget whose Continue was pressed as its world context
--        (else the newest player controller), and is repeated every 5 s while that context is still
--        alive and the map is not up (a load that runs tears the old world down). Each attempt logs
--        its context and the live player controllers.
-- 0.5.1-story (issue #2, experiment 018): Ctrl+Shift+F8 logs the event manager's story
--        properties (graphs, plotlines, nodes, timers) before and after its Load.
-- 0.5.2-story: 018 round 1 showed the event manager Load keeps the old graphs and F8 came too late
--        (the cache held the old story again). F12 now deletes the old graphs from the pool, loads
--        the event manager first after the swap, and loads the statistics manager; F8 only logs.
-- 0.5.3-story: round 2 mirrored the story but the goals came back as the old career's. Before
--        each manager Load, F12 re-installs the swapped file if the slot was rewritten (logged)
--        and clears the save cache again.
-- 0.5.4-story: round 3 still showed the old goal progress, though the slot was never rewritten.
--        F12 now initialises the goals before the event manager Load (the round 1 order) and logs
--        the graph pool by asset and the goal manager state at each step.
-- 0.5.5-story: round 4 mirrored the main goal; the goals on offer stayed the old career's.
--        F12 also empties the goal manager's CurrentChooseGoalPool.
-- 0.6.3: 0.6.2 (guest return) with 018's story mirror from 0.5.5-story (issue #2).
-- 0.7.0-probe (issue #5, experiment 017): Ctrl+Shift+N (J is RockayBridge's, which took the press) logs the lobby's invite code, every live
--        IGS_LobbyCodeWidget with its class, outers and owning screen, and hooks the owning screen's
--        code/join/lobby functions so the log shows which one runs when a code is submitted.
-- 0.7.1-probe: the code screen is UMG_LobbyCodeScreen_C on the game instance; Confirm runs
--        IsCodeCompleted, SetSearchingLobbyState, TryJoinServerWithLobbyCode, then OnSessionNotFound or
--        OnSessionFound/JoinToLobby (017 run 2). Ctrl+Shift+B logs those functions' parameters,
--        puts the code from companion\join-test.txt into the screen's code field and calls
--        TryJoinServerWithLobbyCode, without opening the screen.
-- 0.7.2-probe: 0.7.1's call ran TryJoinServerWithLobbyCode but no search followed, and the campaign
--        map has no code screen (017 run 4). Ctrl+Shift+B now also rebuilds the field (SetChars,
--        RebuildChars), logs the field's and screen's code/char/text properties, and presses the
--        screen's own OnJoin (the confirm handler) instead of calling TryJoinServerWithLobbyCode.
-- 0.7.3-probe: 0.7.2-probe on top of 0.6.3 (story mirror from main).
-- 0.7.4-probe: 0.7.3's OnJoin again started no search, and a second Ctrl+Shift+B crashed the game
--        (017 run 5; RebuildChars ran with MaxCodeLength 0). Ctrl+Shift+B no longer touches the
--        screen: it calls the game instance's JoinServerByInviteCode(code) and logs its search
--        handlers and the invite join path (JOINGI_FIRED).
-- 0.7.5-probe: run 6 passed: the search runs from Lua on the Play menu, with the code screen open
--        and on the campaign map (results=0 for a stale code). When a Ctrl+Shift+B search finds a
--        session, the mod joins it through CheckMissionAndTryToJoin (the Steam invite path), or
--        Join Server if that call fails.
-- Disposable career only; restore the backup afterwards.
local VERSION = "0.7.5-probe"
local DIR = "Mods\\RockayLiveSync\\"
local EDITED = DIR .. "edited.sav"
local SAVES = (os.getenv("USERPROFILE") or "") .. "\\Saved Games\\CrimeBoss\\Steam\\Saved\\SaveGames\\"
local mods = { ModifierKey.CONTROL, ModifierKey.SHIFT }

local out = io.open(DIR .. "log.txt", "a")
local function log(msg)
    msg = os.date("%H:%M:%S ") .. tostring(msg)
    print("[RLS] " .. msg .. "\n")
    if out then out:write(msg .. "\n"); out:flush() end
end
local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end
local function live(o) return valid(o) and not o:GetFullName():find("Default__", 1, true) end
local function try(label, fn)
    local ok, err = pcall(fn)
    if not ok then log(label .. " ERROR " .. tostring(err)) end
    return ok
end
local function first_live(class)
    for _, o in ipairs(FindAllOf(class) or {}) do if live(o) then return o end end
    return nil
end
local function cname(o)
    local ok, n = pcall(function() return o:GetFName():ToString() end)
    return ok and n or "?"
end
local function job_id(job)
    local ok, n = pcall(function() return job:GetId():GetFName():ToString() end)
    return ok and n or "?"
end

local function gm() return first_live("BP_MetaGameMode_C") end
local function fin() return first_live("BP_FinanceManagerComponent_C") end
local function jm() return first_live("BP_JobManagerComponent_C") end
local function ui()
    local g = gm()
    local u = nil
    if g then pcall(function() u = g.BP_UIEventsManagerComponent end) end
    if valid(u) then return u end
    return first_live("BP_UIEventsManagerComponent_C")
end

local function money_jobs()
    local list = {}
    local m = jm()
    if not m then return list end
    pcall(function()
        m.JobsOnMap:ForEach(function(_, e)
            local j = e:get()
            if valid(j) then list[#list + 1] = j end
        end)
    end)
    return list
end

local function state(tag)
    local f, d = fin(), first_live("BP_DailyManagerComponent_C")
    local jobs = money_jobs()
    local names = {}
    for _, j in ipairs(jobs) do names[#names + 1] = job_id(j):gsub("_MissionID_C$", ""):gsub("^BP_", "") end
    log(tag .. " balance=" .. tostring(f and f.Balance) .. " day=" .. tostring(d and d.CurrentDay)
        .. " jobs=" .. #jobs .. " [" .. table.concat(names, ", ") .. "]")
end

local function ui_refresh()
    local u = ui()
    if not u then log("UI no UIEvents component"); return end
    try("UI FinanceInfoUpdated", function() u:FinanceInfoUpdated() end)
    try("UI JobsUpdated", function() u:JobsUpdated() end)
    log("UI refresh events fired")
end

-- cash ---------------------------------------------------------------------------------
local function cash_event()
    state("F2_BEFORE")
    try("F2", function() fin():ChangeBalance(100000) end)
    state("F2_AFTER")
end
local function cash_raw()
    state("F3_BEFORE")
    try("F3", function() local f = fin(); f.Balance = f.Balance + 50000 end)
    state("F3_AFTER")
end

-- jobs ---------------------------------------------------------------------------------
local removed = nil
local function pick_job()
    local m = jm()
    local cur = nil
    pcall(function() cur = m.CurrentJob end)
    for _, j in ipairs(money_jobs()) do
        local id = job_id(j)
        if id:find("^BP_mm_") and not (valid(cur) and cur:GetAddress() == j:GetAddress()) then return j end
    end
    return nil
end
local function job_remove()
    local j = pick_job()
    if not j then log("F5 no money job to remove"); return end
    state("F5_BEFORE")
    log("F5 removing " .. job_id(j))
    local ok = try("F5", function() log("F5 RemoveJob=" .. tostring(jm():RemoveJob(j))) end)
    if ok then removed = j end
    state("F5_AFTER")
end
local function job_add()
    if not valid(removed) then log("F6 nothing removed yet (press Ctrl+Shift+F5 first)"); return end
    state("F6_BEFORE")
    local ok = try("F6 AddJob(nil goal)", function() log("F6 AddJob=" .. tostring(jm():AddJob(removed, nil))) end)
    if not ok then try("F6 AddJob(empty goal)", function() log("F6 AddJob=" .. tostring(jm():AddJob(removed, {}))) end) end
    removed = nil
    state("F6_AFTER")
end
local function job_complete()
    local m = jm()
    local j = pick_job()
    if not j then log("F9 no money job"); return end
    state("F9_BEFORE")
    log("F9 completing " .. job_id(j))
    local set = false
    try("F9 SetCurrentJob", function() set = m:SetCurrentJob(j) end)
    if not set then
        log("F9 SetCurrentJob refused, writing CurrentJob directly")
        try("F9 CurrentJob", function() m.CurrentJob = j end)
    end
    local value = 0
    pcall(function() value = j:GetMissionObjectiveMonetaryValue() end)
    local fps = {
        bIsFilled = true, MissionResult = 2, MoneyCollected = value, LootBagsCollected = 0,
        bAlarmTriggered = false, bCleanExecution = true, WantedBadges = 0, GameplayTime = 300.0,
        CivilCasualties = 0, PoliceCasualties = 0, SwatCasualties = 0, GangsterCasualties = 0,
        EnemiesRemaining = 0, BackupHeistersCasualties = 0,
    }
    try("F9 ProcessReturnedFromFpsData", function() m:ProcessReturnedFromFpsData({ bIsFilled = true }, fps) end)
    ExecuteWithDelay(1500, function() ExecuteInGameThread(function() state("F9_AFTER") end) end)
end

-- swap + reload --------------------------------------------------------------------------
local function copy(src, dst)
    local i = io.open(src, "rb")
    if not i then return false, "cannot read " .. src end
    local data = i:read("a")
    i:close()
    local o = io.open(dst, "wb")
    if not o then return false, "cannot write " .. dst end
    o:write(data)
    o:close()
    return true, #data
end

local mode_value = nil
local function startup_mode()
    if mode_value then return mode_value end
    for _, cls in ipairs({ "Enum", "UserDefinedEnum" }) do
        local e = nil
        pcall(function() e = FindObject(cls, "EMETA_ManagersStartUpMode") end)
        if valid(e) then
            pcall(function()
                e:ForEachName(function(name, value)
                    local s = name:ToString()
                    log("ENUM " .. s .. "=" .. tostring(value))
                    if s:find("LoadFromSaveFile", 1, true) then mode_value = value end
                end)
            end)
        end
        if mode_value then break end
    end
    return mode_value
end

local function swap_file()
    local ok, info = copy(EDITED, SAVES .. "CareerSlot_SaveName.sav")
    if not ok then log("SWAP " .. info); return false end
    copy(EDITED, SAVES .. "CareerSlot_SaveName_old.sav")
    log("SWAP edited.sav installed (" .. tostring(info) .. " bytes)")
    return true
end

local function clear_cache()
    local sm = StaticFindObject("/Script/Common_Save.Default__IGS_SaveManager")
    if not valid(sm) then log("RELOAD no IGS_SaveManager"); return false end
    local g = gm()
    try("RELOAD ClearCachedCareerSaveData", function() sm:ClearCachedCareerSaveData(g) end)
    try("RELOAD LoadCareer", function()
        local c = sm:LoadCareer(g, false)
        log("RELOAD LoadCareer -> " .. tostring(valid(c) and cname(c)))
    end)
    return true
end

local function reload_managers()
    local mode = startup_mode()
    if mode == nil then log("F7 LoadFromSaveFile enum value not found, abort"); return end
    state("F7_BEFORE")
    if not swap_file() or not clear_cache() then return end
    try("F7 finance Load", function() fin():Load(mode) end)
    try("F7 jobs Load", function() jm():Load(mode) end)
    state("F7_LOADED")
    ui_refresh()
end

local function reload_all()
    state("F8_BEFORE")
    if not swap_file() or not clear_cache() then return end
    try("F8 Initialize Components", function() local g = gm(); g["Initialize Components"](g) end)
    ExecuteWithDelay(1500, function() ExecuteInGameThread(function() state("F8_AFTER"); ui_refresh() end) end)
end

-- 0.2.0: the city map component queues new jobs as map events (JobAdded -> AddMissionEvent)
-- and only draws them when HandleAllQueuedMapEvents runs (day start, map screen).
local function each(arr, fn)
    if arr == nil then return end
    if type(arr) == "table" then
        for _, v in ipairs(arr) do
            local ok, inner = pcall(function() return v:get() end)
            fn((ok and inner ~= nil) and inner or v)
        end
        return
    end
    pcall(function() arr:ForEach(function(_, e) fn(e:get()) end) end)
end
local function map_redraw()
    local cm = first_live("BP_CityMapComponent_C")
    if not cm then log("F10 no BP_CityMapComponent_C"); return end
    local u = ui()
    if u then try("F10 RequestCityMapRefresh", function() u:RequestCityMapRefresh() end) end
    try("F10 RefreshAllTiles", function() cm:RefreshAllTiles() end)
    local missing = {}
    try("F10 CheckIfAllMissionsAreSpawned", function()
        local out = {}
        local r = cm:CheckIfAllMissionsAreSpawned(out)
        local arr = out.MissionsWithMissingIcons or r
        each(arr, function(m) if valid(m) then missing[#missing + 1] = m end end)
    end)
    log("F10 jobs without icon=" .. #missing)
    for _, m in ipairs(missing) do
        try("F10 AddMissionEvent " .. job_id(m), function()
            cm:AddMissionEvent(m, m:GetOwningTile(), true)
            log("F10 queued icon for " .. job_id(m))
        end)
    end
    local queued = false
    pcall(function() local o = {}; cm:IsThereQueuedMapEvent(o); queued = o.outResult end)
    log("F10 queued map events=" .. tostring(queued))
    try("F10 HandleAllQueuedMapEvents", function() cm:HandleAllQueuedMapEvents() end)
    state("F10")
end

-- 0.3.0: F7 left the old markers, and F10's missing-icon check reported 0. Clean reload:
-- RemoveJob every job on the map (OnJobRemoved clears its marker, shown live in F5), swap
-- and Load, then queue every loaded job through the map's own JobAdded handler and play it.
local function reload_clean()
    local mode = startup_mode()
    if mode == nil then log("F11 LoadFromSaveFile enum value not found, abort"); return end
    local m, cm = jm(), first_live("BP_CityMapComponent_C")
    if not m or not cm then log("F11 need job manager and city map component"); return end
    state("F11_BEFORE")
    for _, j in ipairs(money_jobs()) do
        try("F11 RemoveJob " .. job_id(j), function() m:RemoveJob(j) end)
    end
    state("F11_CLEARED")
    if not swap_file() or not clear_cache() then return end
    try("F11 finance Load", function() fin():Load(mode) end)
    try("F11 jobs Load", function() m:Load(mode) end)
    try("F11 goals Load", function() first_live("BP_GoalManagerComponent_C"):Load(mode) end)
    local n = 0
    for _, j in ipairs(money_jobs()) do
        local ok = try("F11 JobAdded " .. job_id(j), function() cm:JobAdded(j) end)
        if not ok then try("F11 AddMissionEvent " .. job_id(j), function() cm:AddMissionEvent(j, j:GetOwningTile(), true) end) end
        n = n + 1
    end
    log("F11 queued " .. n .. " jobs")
    ui_refresh()
    try("F11 HandleAllQueuedMapEvents", function() cm:HandleAllQueuedMapEvents() end)
    ExecuteWithDelay(3000, function()
        ExecuteInGameThread(function()
            try("F11 RefreshAllTiles", function() cm:RefreshAllTiles() end)
            state("F11_AFTER")
        end)
    end)
end

-- 0.4.0: full mirror. Manager order follows the save file. The event manager (story graphs)
-- is left to F8 so a hang there does not hide the other results.
local MANAGERS = {
    "BP_BlackmarketManagerComponent_C", "BP_CrewManagerComponent_C", "BP_DailyManagerComponent_C",
    "BP_PlayerManagerComponent_C", "BP_GoalManagerComponent_C", "BP_RandEventManagerComponent_C",
    "BP_CityMapComponent_C", "BP_WarManagerComponent_C", "BP_HeatManagerComponent_C",
    "BP_BossLevelComponent_C", "BP_StashManagerComponent_C", "BP_StatisticsManagerComponent_C",
}

local function ui_events_all()
    local u = ui()
    if not u then log("UI no UIEvents component"); return end
    local names = {}
    pcall(function()
        u:GetClass():ForEachFunction(function(f)
            names[#names + 1] = f:GetFName():ToString()
        end)
    end)
    table.sort(names)
    log("UI functions: " .. table.concat(names, ", "))
    for _, n in ipairs(names) do
        if n:find("Updated$") or n:find("Changed$") then
            try("UI " .. n, function() u[n](u) end)
        end
    end
end

local function more_state(tag)
    local p, h, c = first_live("BP_PlayerManagerComponent_C"), first_live("BP_HeatManagerComponent_C"),
        first_live("BP_CrewManagerComponent_C")
    local army, heat, crew = "?", "?", "?"
    pcall(function() army = tostring(p.Army) end)
    pcall(function() heat = tostring(h.HeatState) end)
    pcall(function() crew = tostring(#c.UniqueCrewHeisters) end)
    log(tag .. " army=" .. army .. " heatState=" .. heat .. " uniqueCrew=" .. crew)
end

local function params(f)
    local list = {}
    pcall(function()
        f:ForEachProperty(function(p)
            list[#list + 1] = p:GetFName():ToString() .. ":" .. p:GetClass():GetFName():ToString()
        end)
    end)
    return list
end

local function find_fn(obj, name)
    local found = nil
    pcall(function()
        local cls = obj:GetClass()
        while found == nil and cls and cls:IsValid() do
            cls:ForEachFunction(function(f)
                if f:GetFName():ToString() == name then found = f end
            end)
            cls = cls:GetSuperStruct()
        end
    end)
    return found
end

local function fn_names(obj)
    local names = {}
    pcall(function()
        obj:GetClass():ForEachFunction(function(f)
            local p = params(f)
            names[#names + 1] = f:GetFName():ToString() .. (#p > 0 and "(" .. table.concat(p, ",") .. ")" or "")
        end)
    end)
    table.sort(names)
    return names
end

local function signatures()
    local u = ui()
    if u then
        for _, line in ipairs(fn_names(u)) do
            if line:find("%(") then log("SIG UI " .. line) end
        end
    end
    for _, cls in ipairs({ "BP_GoalManagerComponent_C", "BP_EventManagerComponent_C", "BP_WarManagerComponent_C",
        "BP_CityMapComponent_C", "BP_HeatManagerComponent_C" }) do
        local c = first_live(cls)
        if c then
            local f = find_fn(c, "Load")
            log("SIG " .. cls .. " Load(" .. (f and table.concat(params(f), ",") or "not found") .. ")")
        end
    end
    for _, cls in ipairs({ "BP_CityMapComponent_C", "BP_WarManagerComponent_C" }) do
        local c = first_live(cls)
        if c then log("SIG " .. cls .. " functions: " .. table.concat(fn_names(c), ", ")) end
    end
end

local VARIANTS = { "full", "no CityMap Load", "no War Load", "no RefreshAllTiles" }
local variant = 1
local function next_variant()
    variant = variant % #VARIANTS + 1
    log("F12 variant now " .. variant .. " " .. VARIANTS[variant])
end

local function turf_wars()
    local list = {}
    pcall(function()
        jm().TurfWarsOnMap:ForEach(function(_, e)
            local j = e:get()
            if valid(j) then list[#list + 1] = j end
        end)
    end)
    return list
end

local function sidecar()
    local t = {}
    local f = io.open(DIR .. "edited.txt", "r")
    if not f then return t end
    for line in f:lines() do
        local k, v = line:match("^(%w+)%s*=%s*(-?%d+)")
        if k then t[k] = tonumber(v) end
    end
    f:close()
    return t
end

local function redraw_hud()
    local map = first_live("BP_CityMap_C")
    if map then try("F12 UpdateHeatAndInvestigation", function() map:UpdateHeatAndInvestigation() end) end
    local side, u = sidecar(), ui()
    if u and side.army then
        try("F12 PlayersArmyAmountUpdated", function() u:PlayersArmyAmountUpdated(side.army, side.availableArmy or 0) end)
        log("F12 army counts sent " .. side.army .. "/" .. tostring(side.availableArmy))
    end
end

local function goal_count(g)
    local n = 0
    pcall(function() n = #g.CurrentGoals end)
    return n
end

local function clear_goals()
    local g = first_live("BP_GoalManagerComponent_C")
    if not g then log("F12 no goal manager"); return end
    local old = {}
    pcall(function()
        g.CurrentGoals:ForEach(function(_, e)
            local x = e:get()
            if valid(x) then old[#old + 1] = x end
        end)
    end)
    for _, x in ipairs(old) do
        try("F12 reset goal graph " .. cname(x), function() g["Remove And Reset GoalGraphBy Goal Ref"](g, x) end)
    end
    try("F12 empty CurrentGoals", function() g.CurrentGoals:Empty() end)
    -- 0.5.5-story: Initialize does not reset the goals on offer (018 round 4).
    try("F12 empty CurrentChooseGoalPool", function() g.CurrentChooseGoalPool:Empty() end)
    log("F12 goals cleared " .. #old .. " -> " .. goal_count(g))
end

-- 0.5.1-story: story state of the live event manager -------------------------------------
local STORY_PROP = { "graph", "plotline", "pool", "node", "timer", "eventtime", "finished" }
local MAX_ITEMS = 40

local function is_story_prop(name)
    local low = name:lower()
    for _, word in ipairs(STORY_PROP) do
        if low:find(word, 1, true) then return true end
    end
    return false
end

local function describe(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, inner = pcall(function() return x:get() end)
    if ok and inner ~= nil then x = inner end
    if type(x) ~= "userdata" then return tostring(x) end
    for _, how in ipairs({
        function() return x:GetFullName() end,
        function() return x:ToString() end,
        function() return x:GetFName():ToString() end,
    }) do
        local ok, s = pcall(how)
        if ok and type(s) == "string" and s ~= "" then return (s:gsub("^.*/", "")) end
    end
    return tostring(x)
end

local function container_items(v)
    local items = {}
    local function add(s) if #items < MAX_ITEMS then items[#items + 1] = s end end
    local ok = pcall(function()
        v:ForEach(function(a, b)
            if type(a) == "number" then add(describe(b)) else add(describe(a) .. "=" .. describe(b)) end
        end)
    end)
    if ok then return items end
    return nil
end

local function story_props(cls)
    local props = {}
    while valid(cls) do
        pcall(function()
            cls:ForEachProperty(function(p)
                props[#props + 1] = { name = p:GetFName():ToString(), kind = p:GetClass():GetFName():ToString(), prop = p }
            end)
        end)
        local ok, super = pcall(function() return cls:GetSuperStruct() end)
        if not ok then break end
        cls = super
    end
    return props
end

local function story_dump(tag)
    local e = first_live("BP_EventManagerComponent_C")
    if not e then log(tag .. " STORY no event manager"); return end
    local props = story_props(e:GetClass())
    local names = {}
    for _, p in ipairs(props) do names[#names + 1] = p.name end
    log(tag .. " STORY props(" .. #props .. "): " .. table.concat(names, ", "))
    for _, p in ipairs(props) do
        if is_story_prop(p.name) then
            local ok, v = pcall(function() return e[p.name] end)
            local items = ok and v ~= nil and container_items(v) or nil
            if items then
                log(tag .. " STORY " .. p.name .. " (" .. p.kind .. ", " .. #items .. "): " .. table.concat(items, " | "))
            else
                log(tag .. " STORY " .. p.name .. " (" .. p.kind .. "): " .. (ok and describe(v) or "unreadable"))
            end
        end
    end
end

local function graph_list(e)
    local list = {}
    pcall(function()
        e.Graphs:ForEach(function(_, x)
            local g = x:get()
            if valid(g) then list[#list + 1] = g end
        end)
    end)
    return list
end

-- 0.5.4-story: field names of the graph's Details struct (logged once).
local details_fields = nil
local function graph_details_fields(g)
    if details_fields then return details_fields end
    details_fields = {}
    for _, p in ipairs(story_props(g:GetClass())) do
        if p.name == "Details" then
            pcall(function()
                p.prop:GetStruct():ForEachProperty(function(f)
                    details_fields[#details_fields + 1] = f:GetFName():ToString()
                end)
            end)
        end
    end
    log("GRAPH Details fields: " .. table.concat(details_fields, ", "))
    return details_fields
end

-- 0.5.2-story: the asset a live graph runs, which DeleteGraphFromPool takes.
local function graph_asset(g)
    for _, name in ipairs({ "Graph", "StoryGraph", "BaseGraph", "GraphAsset", "SourceGraph" }) do
        local ok, v = pcall(function() return g[name] end)
        if ok and v ~= nil and valid(v) then return v, name end
    end
    for _, name in ipairs(graph_details_fields(g)) do
        local ok, v = pcall(function() return g.Details[name] end)
        if ok and v ~= nil and valid(v) then return v, "Details." .. name end
    end
    for _, fn in ipairs({ "GetGraph", "GetBaseGraph", "GetStoryGraph" }) do
        local ok, v = pcall(function() return g[fn](g) end)
        if ok and v ~= nil and valid(v) then return v, fn .. "()" end
    end
    return nil, nil
end

-- 0.5.2-story: the event manager Load adds graphs to the pool and keeps the old ones (018
-- round 1: 15 -> 30), so delete every graph first; if that does not work, empty the array.
local function clear_story(e)
    local graphs = graph_list(e)
    if graphs[1] then
        local props = story_props(graphs[1]:GetClass())
        local names = {}
        for _, p in ipairs(props) do names[#names + 1] = p.name .. ":" .. p.kind end
        log("F12 graph class " .. graphs[1]:GetClass():GetFullName() .. " props: " .. table.concat(names, ", "))
    end
    local deleted = 0
    for _, g in ipairs(graphs) do
        local asset, via = graph_asset(g)
        if asset then
            try("F12 DeleteGraphFromPool " .. describe(asset), function() e:DeleteGraphFromPool(asset) end)
            if deleted == 0 then log("F12 graph asset via " .. via .. ": " .. describe(asset)) end
            deleted = deleted + 1
        end
    end
    local left = #graph_list(e)
    log("F12 story graphs " .. #graphs .. ", delete calls " .. deleted .. ", left " .. left)
    if left > 0 then
        try("F12 empty Graphs", function() e.Graphs:Empty() end)
        log("F12 story graphs after Empty " .. #graph_list(e))
    end
end

-- 0.5.4-story: which graphs the pool holds, by asset name, and the goal manager's state.
local function graph_names(tag, e)
    local names = {}
    for _, g in ipairs(graph_list(e)) do
        local asset = graph_asset(g)
        local detail = ""
        if not asset then
            for _, f in ipairs(graph_details_fields(g)) do
                local ok, v = pcall(function() return g.Details[f] end)
                if ok and v ~= nil then detail = detail .. f .. "=" .. describe(v) .. ";" end
            end
        end
        names[#names + 1] = asset and describe(asset) or (cname(g) .. "{" .. detail .. "}")
    end
    log(tag .. " GRAPHS(" .. #names .. "): " .. table.concat(names, " | "))
end

local function goal_dump(tag)
    local g = first_live("BP_GoalManagerComponent_C")
    if not g then log(tag .. " GOALS no goal manager"); return end
    for _, p in ipairs(story_props(g:GetClass())) do
        if not p.kind:find("Delegate", 1, true) and not p.name:find("^UCS") then
            local ok, v = pcall(function() return g[p.name] end)
            local items = ok and type(v) == "userdata" and container_items(v) or nil
            if items then
                log(tag .. " GOALS " .. p.name .. " (" .. p.kind .. ", " .. #items .. "): " .. table.concat(items, " | "))
            elseif ok and p.kind ~= "ObjectProperty" and p.kind ~= "StructProperty" then
                log(tag .. " GOALS " .. p.name .. " (" .. p.kind .. "): " .. describe(v))
            end
        end
    end
end

local function read_all(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local data = f:read("a")
    f:close()
    return data
end

-- 0.5.3-story: a manager Load can save the career, which puts the live (old) state of the
-- managers not yet loaded back into the cached career (018 round 2: the goals came back as the
-- old career's). Before each Load, re-install the swapped file if it was rewritten and re-read it.
local function fresh(label)
    local want = read_all(EDITED)
    local have = read_all(SAVES .. "CareerSlot_SaveName.sav")
    if want and have ~= want then
        log("F12 slot rewritten before " .. label .. " (" .. tostring(have and #have) .. " bytes), re-installing")
        swap_file()
    end
    clear_cache()
end

local function mirror_all()
    local mode = startup_mode()
    if mode == nil then log("F12 LoadFromSaveFile enum value not found, abort"); return false end
    local m, cm = jm(), first_live("BP_CityMapComponent_C")
    if not m or not cm then log("F12 need job manager and city map component"); return false end
    state("F12_BEFORE"); more_state("F12_BEFORE")
    for _, j in ipairs(money_jobs()) do
        try("F12 RemoveJob " .. job_id(j), function() m:RemoveJob(j) end)
    end
    local tw = turf_wars()
    for _, j in ipairs(tw) do
        try("F12 RemoveJob turf " .. job_id(j), function() m:RemoveJob(j) end)
    end
    log("F12 removed " .. #tw .. " turf wars, left " .. #turf_wars())
    goal_dump("F12_BEFORE")
    clear_goals()
    local ev = first_live("BP_EventManagerComponent_C")
    if ev then story_dump("F12_BEFORE"); graph_names("F12_BEFORE", ev); clear_story(ev) end
    if not swap_file() or not clear_cache() then return false end
    -- 0.5.4-story: goals first, as in round 1 (the only round whose goals mirrored), then the
    -- event manager. The graph pool and goal state are logged after each step.
    local goals = first_live("BP_GoalManagerComponent_C")
    if goals and try("F12 goal Initialize", function() goals:Initialize(mode) end) then
        log("F12 goal Initialize ok")
    end
    goal_dump("F12_GOALS_INIT")
    if ev then graph_names("F12_AFTER_GOALS", ev) end
    fresh("event manager")
    if ev and try("F12 event manager Load", function() ev:Load(mode) end) then
        log("F12 event manager Load ok, graphs " .. #graph_list(ev))
        graph_names("F12_AFTER_EVENTS", ev)
    end
    fresh("finance")
    try("F12 finance Load", function() fin():Load(mode) end)
    fresh("jobs")
    try("F12 jobs Load", function() m:Load(mode) end)
    log("F12 variant " .. VARIANTS[variant])
    for _, cls in ipairs(MANAGERS) do
        fresh(cls)
        local c = first_live(cls)
        if (variant == 2 and cls == "BP_CityMapComponent_C") or (variant == 3 and cls == "BP_WarManagerComponent_C") then
            log("F12 skip " .. cls)
        elseif not c then
            log("F12 " .. cls .. " not found")
        elseif cls == "BP_GoalManagerComponent_C" then
            log("F12 goals already initialised")
        elseif try("F12 Load " .. cls, function()
            if cls == "BP_GoalManagerComponent_C" then c:Initialize(mode) else c:Load(mode) end
        end) then
            log("F12 Load " .. cls .. " ok")
        end
    end
    local n = 0
    for _, j in ipairs(money_jobs()) do
        try("F12 JobAdded " .. job_id(j), function() cm:JobAdded(j) end)
        n = n + 1
    end
    log("F12 queued " .. n .. " jobs")
    ui_refresh()
    pcall(function() ui():CrewUpdated() end)
    redraw_hud()
    log("F12 turf wars after load " .. #turf_wars() .. ", goals " .. goal_count(first_live("BP_GoalManagerComponent_C")))
    try("F12 HandleAllQueuedMapEvents", function() cm:HandleAllQueuedMapEvents() end)
    ExecuteWithDelay(3000, function()
        ExecuteInGameThread(function()
            if variant ~= 4 then try("F12 RefreshAllTiles", function() cm:RefreshAllTiles() end) end
            state("F12_AFTER"); more_state("F12_AFTER"); story_dump("F12_AFTER")
            local e = first_live("BP_EventManagerComponent_C")
            if e then graph_names("F12_AFTER", e) end
            goal_dump("F12_AFTER")
        end)
    end)
    return true
end

-- 0.5.2-story: F12 loads the event manager itself; F8 only logs the story state.
local function load_events()
    story_dump("F8")
end

-- companion bridge (0.5.0) ---------------------------------------------------------------
local BRIDGE = DIR .. "companion\\"

local function read_kv(path)
    local t = {}
    local f = io.open(path, "r")
    if not f then return t end
    for line in f:lines() do
        local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
        if k then t[k] = v end
    end
    f:close()
    return t
end

local function write_ack(seq, ok)
    local tmp, path = BRIDGE .. "ack.tmp", BRIDGE .. "ack.txt"
    local f = io.open(tmp, "w")
    if not f then log("BRIDGE cannot write " .. tmp); return end
    f:write("seq=" .. seq .. "\nok=" .. tostring(ok) .. "\n")
    f:close()
    os.remove(path)
    os.rename(tmp, path)
end

local done_seq = read_kv(BRIDGE .. "command.txt").seq
local map_since = nil
local busy = false

LoopAsync(1000, function()
    if busy then return false end
    local cmd = read_kv(BRIDGE .. "command.txt")
    if cmd.op ~= "mirror" or cmd.seq == nil or cmd.seq == done_seq then return false end
    busy = true
    ExecuteInGameThread(function()
        if not (gm() and fin() and jm()) then
            map_since = nil
            busy = false
            return
        end
        map_since = map_since or os.time()
        if os.time() - map_since < 5 then busy = false; return end
        done_seq = cmd.seq
        map_since = nil -- a later command waits 5 s again (the map may have reloaded meanwhile)
        log("BRIDGE mirror seq=" .. cmd.seq)
        local ran, result = pcall(mirror_all)
        if not ran then log("BRIDGE mirror ERROR " .. tostring(result)) end
        local ok = ran and result ~= false
        write_ack(cmd.seq, ok)
        busy = false
    end)
    return false
end)

-- guest return (0.6.0, issue #12) ---------------------------------------------------------
local MENU_BASE = "/Game/00_Main/UI/Multiplayer/UMG_MultiplayerMenuBase.UMG_MultiplayerMenuBase_C"
local returning = false

-- The multiplayer menu's own fade + loader, so the Play menu does not flash (RockayBridge 0.11.1).
local function cover_screen(ctx)
    for _, mod in ipairs({ "CrimeBossMeta", "BF_FrameworkGame", "BF_FrameworkBase" }) do
        local cdo = StaticFindObject("/Script/" .. mod .. ".Default__IGS_SetMenuFadeTransitionStateLatent")
        if valid(cdo) then
            try("RETURN cover", function()
                local action = cdo:ShowMenuTransition(ctx, false, 0.0, true)
                if valid(action) then action:Activate() end
            end)
            return
        end
    end
    log("RETURN cover screen: IGS_SetMenuFadeTransitionStateLatent not found")
end

local RETURN_DELAY_MS = 1500
local RETRY_MS, MAX_LOADS, MAX_CHECKS = 5000, 6, 18
local menu_widget = nil -- the multiplayer menu whose debrief Continue was pressed
local function on_map() return first_live("BP_CityMapComponent_C") ~= nil end

-- The world context for the load. A context from a world that is going away (the heist's player
-- controller) seems to swallow OpenLevel without an error.
local function world_ctx()
    local pcs, names = {}, {}
    for _, o in ipairs(FindAllOf("PlayerController") or {}) do
        if live(o) then pcs[#pcs + 1] = o; names[#names + 1] = o:GetFullName() end
    end
    local info = #pcs .. " player controller(s): " .. table.concat(names, " | ")
    if live(menu_widget) then return menu_widget, "menu widget; " .. info end
    if #pcs > 0 then return pcs[#pcs], "newest player controller; " .. info end
    return nil, info
end

local function load_campaign(n)
    local ctx, what = world_ctx()
    local loader = StaticFindObject("/Script/BF_Loading.Default__IGS_OpenLevel")
    log("RETURN load " .. n .. " via " .. what)
    if not ctx or not valid(loader) then log("RETURN_ABORT no world context or IGS_OpenLevel"); return nil end
    try("RETURN ClearCachedCareerSaveData", function()
        StaticFindObject("/Script/Common_Save.Default__IGS_SaveManager"):ClearCachedCareerSaveData(ctx)
    end)
    try("RETURN OpenLevel", function()
        local action = loader:OpenLevel(ctx, FName("MetaMenu"), true, "?resume_career=1")
        if not valid(action) then error("OpenLevel returned no action") end
        action:Activate()
        log("RETURN loading MetaMenu?resume_career=1")
    end)
    return ctx
end

local function later(ms, fn)
    ExecuteWithDelay(ms, function() ExecuteInGameThread(function() try("RETURN", fn) end) end)
end

-- Every RETRY_MS: done once the map is up; while the last load's context is still alive the load
-- was dropped, so load again; once it is gone a level load is running, so just wait.
local function watch(loads, checks, used)
    if on_map() then
        log("RETURN_OK on the campaign map after " .. loads .. " load(s)")
        returning = false
        return
    end
    if checks >= MAX_CHECKS then
        log("RETURN_GIVE_UP no campaign map after " .. loads .. " load(s); press Ctrl+Shift+C")
        returning = false
        return
    end
    if loads == 0 or (live(used) and loads < MAX_LOADS) then
        if loads > 0 then log("RETURN_RETRY load " .. loads .. " was dropped (its context is still alive)") end
        used = load_campaign(loads + 1)
        loads = loads + 1
    elseif not live(used) then
        log("RETURN_WAIT level load running")
    end
    later(RETRY_MS, function() watch(loads, checks + 1, used) end)
end

local function guest_return(reason, widget)
    if returning then return end
    if read_kv(BRIDGE .. "session.txt").role ~= "guest" then
        log("RETURN_SKIP " .. reason .. ": no companion guest session")
        return
    end
    if on_map() then log("RETURN_SKIP already on the campaign map"); return end
    menu_widget = widget
    local ctx = world_ctx()
    if not ctx then log("RETURN_ABORT no world context"); return end
    returning = true
    log("RETURN_BEGIN " .. reason)
    -- The slot still holds the career from the join; put the host's latest one there so the
    -- campaign loads it. Without edited.sav the pending mirror catches up on the map.
    swap_file()
    cover_screen(ctx)
    ExecuteWithDelay(120000, function() returning = false end) -- in case a step below errors
    later(RETURN_DELAY_MS, function() watch(0, 0, nil) end)
end

-- The menu blueprint loads with the multiplayer menu: register once its function exists, and only
-- once (re-registering stacks hooks that all fire; RockayBridge 0.3.0).
local continue_hooked = false
LoopAsync(500, function()
    if continue_hooked then return true end
    ExecuteInGameThread(function()
        if continue_hooked then return end
        local fn = StaticFindObject(MENU_BASE .. ":OnContinueFromDebriefScreen")
        if not valid(fn) then return end
        local ok = pcall(function()
            RegisterHook(MENU_BASE .. ":OnContinueFromDebriefScreen", function(self)
                try("RETURN", function()
                    local widget = nil
                    pcall(function() widget = self:get() end)
                    guest_return("debrief Continue", widget)
                end)
            end)
        end)
        if ok then continue_hooked = true; log("HOOKED UMG_MultiplayerMenuBase_C:OnContinueFromDebriefScreen") end
    end)
    return false
end)

-- lobby code probe (0.7.0-probe, issue #5) -----------------------------------------------------
local function class_chain(obj)
    local names = {}
    pcall(function()
        local cls = obj:GetClass()
        while cls and cls:IsValid() and #names < 12 do
            names[#names + 1] = cls:GetFName():ToString()
            cls = cls:GetSuperStruct()
        end
    end)
    return table.concat(names, " < ")
end

local function str(v)
    local out = tostring(v)
    pcall(function() out = v:ToString() end)
    return out
end

local probe_hooked = {}
local function hook_for_probe(owner)
    local pattern = { "code", "join", "lobby", "session", "invite", "confirm", "submit", "accept" }
    pcall(function()
        local cls = owner:GetClass()
        while cls and cls:IsValid() do
            local cname = cls:GetFName():ToString()
            if not cname:find("_C$") then break end -- blueprint classes only
            cls:ForEachFunction(function(fn)
                local name = fn:GetFName():ToString()
                local lower = name:lower()
                for _, p in ipairs(pattern) do
                    if lower:find(p, 1, true) then
                        local path = fn:GetFullName():gsub("^Function ", "")
                        if not probe_hooked[path] then
                            local ok = pcall(function()
                                RegisterHook(path, function() log("PROBE_FIRED " .. cname .. ":" .. name) end)
                            end)
                            probe_hooked[path] = true
                            log("PROBE hook " .. cname .. ":" .. name .. " ok=" .. tostring(ok))
                        end
                        break
                    end
                end
            end)
            cls = cls:GetSuperStruct()
        end
    end)
end

local function lobby_probe()
    for _, cls in ipairs({ "BP_MultiplayerGameInstance_C", "BP_GameState_QuickplayMenu_C" }) do
        local o = first_live(cls)
        local code = "no instance"
        if o then
            code = "?"
            pcall(function() code = str(o.InviteCode) end)
        end
        log("PROBE " .. cls .. " InviteCode=" .. code)
    end
    local base = StaticFindObject("/Script/CrimeBossMeta.IGS_LobbyCodeWidget")
    if not valid(base) then log("PROBE no IGS_LobbyCodeWidget class"); return end
    local found = {}
    ForEachUObject(function(o)
        if #found < 10 and live(o) then
            local ok, isa = pcall(function() return o:IsA(base) end)
            if ok and isa then found[#found + 1] = o end
        end
    end)
    log("PROBE code widgets: " .. #found)
    for _, w in ipairs(found) do
        log("PROBE widget " .. w:GetFullName())
        log("PROBE   class " .. class_chain(w))
        local code = "?"
        pcall(function() code = str(w.LobbyCode) end)
        log("PROBE   LobbyCode=" .. code)
        log("PROBE   functions " .. table.concat(fn_names(w), ", "))
        -- The screen that owns it: first outer that is a blueprint widget (WidgetTree's outer).
        local o, owner = w, nil
        for _ = 1, 8 do
            local ok, nxt = pcall(function() return o:GetOuter() end)
            if not ok or not valid(nxt) then break end
            o = nxt
            local cn = o:GetClass():GetFName():ToString()
            log("PROBE   outer " .. o:GetFName():ToString() .. " [" .. cn .. "]")
            if not owner and cn:find("^UMG_") then owner = o end
        end
        if owner then
            log("PROBE   owner " .. owner:GetFullName() .. " class " .. class_chain(owner))
            hook_for_probe(owner)
        end
    end
end

local function code_screen()
    return first_live("UMG_LobbyCodeScreen_C")
end

local function screen_signatures(scr)
    for _, name in ipairs({ "TryJoinServerWithLobbyCode", "IsCodeCompleted", "SetSearchingLobbyState", "JoinToLobby",
        "OnSessionFound", "OnSessionNotFound", "OnJoin" }) do
        local fn = find_fn(scr, name)
        log("PROBE sig " .. name .. "(" .. (fn and table.concat(params(fn), ", ") or "not found") .. ")")
    end
    local w = nil
    pcall(function() w = scr.UMG_LobbyCodeWidget end)
    if valid(w) then
        for _, name in ipairs({ "SetChars", "ClearAllChars", "RebuildChars", "OnCodeTextChanged" }) do
            local fn = find_fn(w, name)
            log("PROBE sig widget " .. name .. "(" .. (fn and table.concat(params(fn), ", ") or "not found") .. ")")
        end
    else
        log("PROBE screen has no UMG_LobbyCodeWidget property")
    end
end

-- Properties whose names mention code, char, text, lobby, invite or search, with their values.
local function code_props(obj, label)
    pcall(function()
        local cls = obj:GetClass()
        while cls and cls:IsValid() do
            local cn = cls:GetFName():ToString()
            if cn == "UserWidget" or cn == "CommonUserWidget" then break end
            cls:ForEachProperty(function(p)
                local n = p:GetFName():ToString()
                local l = n:lower()
                for _, k in ipairs({ "code", "char", "text", "lobby", "invite", "search" }) do
                    if l:find(k, 1, true) then
                        local v = "?"
                        pcall(function() v = str(obj[n]) end)
                        pcall(function()
                            local arr = obj[n]
                            if arr.GetArrayNum then
                                local parts = {}
                                arr:ForEach(function(_, e) parts[#parts + 1] = str(e:get()) end)
                                v = "[" .. table.concat(parts, ",") .. "]"
                            end
                        end)
                        log("JOINTEST " .. label .. " " .. cn .. "." .. n .. " (" .. p:GetClass():GetFName():ToString() .. ") = " .. v)
                        break
                    end
                end
            end)
            cls = cls:GetSuperStruct()
        end
    end)
end

-- 0.7.4-probe: the game instance runs the code search itself (JoinServerByInviteCode: 0.2 s delay,
-- FindSessionsAdvanced filtered by the code, then OnSuccess/OnFailure, and OnInviteCodeSessionFound or
-- OnInviteCodeSessionNotFound for the screen; read from the FModel bytecode export). Hook those and
-- the join path the Steam invite uses (CheckMissionAndTryToJoin, Join Server), then call it directly.
local GI_HOOKS = { "JoinServerByInviteCode", "OnSuccess_35ABB2214C05FEA5A604EBA843220CB7",
    "OnFailure_35ABB2214C05FEA5A604EBA843220CB7", "CheckMissionAndTryToJoin", "Join Server",
    "JoinSessionFailed", "OnJoinSessionFinished" }
local gi_hooked = false
local pending_join = false -- set by Ctrl+Shift+B, so a search from the game's own screen is left alone

-- 0.7.5-probe: with a found session, join it the way a Steam invite does. Called inside the
-- OnSuccess hook so the result array is still alive.
local function join_found(gi, results)
    if not pending_join then return end
    pending_join = false
    local n = 0
    pcall(function() n = results:GetArrayNum() end)
    if n == 0 then log("JOINTEST no session for this code"); return end
    local first = nil
    try("JOINTEST read result 1", function() first = results[1] end)
    log("JOINTEST result 1 = " .. tostring(first))
    if first == nil then return end
    local ok = try("JOINTEST CheckMissionAndTryToJoin", function()
        gi:CheckMissionAndTryToJoin(first)
        log("JOINTEST CheckMissionAndTryToJoin called")
    end)
    if not ok then
        try("JOINTEST Join Server", function()
            local pc = first_live("PlayerController")
            gi["Join Server"](gi, pc, first)
            log("JOINTEST Join Server called, controller " .. tostring(pc and pc:GetFullName()))
        end)
    end
end

local function hook_gi(gi)
    if gi_hooked then return end
    gi_hooked = true
    local wanted = {}
    for _, n in ipairs(GI_HOOKS) do wanted[n] = true end
    gi:GetClass():ForEachFunction(function(fn)
        local name = fn:GetFName():ToString()
        if wanted[name] then
            local path = fn:GetFullName():gsub("^Function ", "")
            local ok = pcall(function()
                RegisterHook(path, function(_, a)
                    local extra = ""
                    pcall(function()
                        local v = a:get()
                        if v.GetArrayNum then extra = " results=" .. v:GetArrayNum() else extra = " arg=" .. str(v) end
                    end)
                    log("JOINGI_FIRED " .. name .. extra)
                    if name:find("^OnSuccess_") then
                        pcall(function() join_found(gi, a:get()) end)
                    elseif name:find("^OnFailure_") then
                        pending_join = false
                    end
                end)
            end)
            log("JOINGI hook " .. name .. " ok=" .. tostring(ok))
        end
    end)
end

local function join_test()
    local code = (read_kv(BRIDGE .. "join-test.txt").code or ""):upper()
    if code == "" then log("JOINTEST no code in companion/join-test.txt"); return end
    local gi = first_live("BP_MultiplayerGameInstance_C")
    if not gi then log("JOINTEST no BP_MultiplayerGameInstance_C"); return end
    hook_gi(gi)
    local scr = code_screen()
    log("JOINTEST code screen " .. (scr and scr:GetFullName() or "none"))
    if scr then hook_for_probe(scr) end
    pending_join = true
    try("JOINTEST JoinServerByInviteCode", function()
        gi:JoinServerByInviteCode(code)
        log("JOINTEST JoinServerByInviteCode(" .. code .. ") called")
    end)
    log("JOINTEST watch for JOINGI_FIRED OnSuccess/OnFailure and the screen's OnSessionFound/NotFound")
end

-- keys -----------------------------------------------------------------------------------
local function bind(key, label, fn)
    RegisterKeyBind(key, mods, function()
        ExecuteInGameThread(function()
            log("KEY " .. label)
            try(label, fn)
        end)
    end)
end
bind(Key.F1, "F1 state", function() state("F1") end)
bind(Key.F2, "F2 cash event", cash_event)
bind(Key.F3, "F3 signatures", signatures)
bind(Key.F4, "F4 ui refresh", function() ui_refresh(); state("F4") end)
bind(Key.F5, "F5 next F12 variant", next_variant)
bind(Key.F6, "F6 add job", job_add)
bind(Key.F9, "F9 complete job", job_complete)
bind(Key.F7, "F7 swap+manager reload", reload_managers)
bind(Key.F8, "F8 story dump", load_events)
bind(Key.F10, "F10 map redraw", map_redraw)
bind(Key.F11, "F11 clean reload", reload_clean)
bind(Key.F12, "F12 full mirror", mirror_all)
bind(Key.C, "C guest return", function() guest_return("Ctrl+Shift+C") end)
bind(Key.N, "N lobby code probe", lobby_probe)
bind(Key.B, "B join test", join_test)
log("BOOT RockayLiveSync " .. VERSION .. " saves=" .. SAVES)
