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
-- Disposable career only; restore the backup afterwards.
local VERSION = "0.3.0"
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
bind(Key.F3, "F3 cash raw", cash_raw)
bind(Key.F4, "F4 ui refresh", function() ui_refresh(); state("F4") end)
bind(Key.F5, "F5 remove job", job_remove)
bind(Key.F6, "F6 add job", job_add)
bind(Key.F9, "F9 complete job", job_complete)
bind(Key.F7, "F7 swap+manager reload", reload_managers)
bind(Key.F8, "F8 swap+full init", reload_all)
bind(Key.F10, "F10 map redraw", map_redraw)
bind(Key.F11, "F11 clean reload", reload_clean)
log("BOOT RockayLiveSync " .. VERSION .. " saves=" .. SAVES)
