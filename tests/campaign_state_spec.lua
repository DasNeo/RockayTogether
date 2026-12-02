-- Mock-only campaign-state coverage. No game wrappers or timers run here.
local scripts = "poc/01_runtime_access/RockayTogetherPOC01/Scripts/"
local campaign = dofile(scripts .. "campaign_state.lua")
local batch = dofile(scripts .. "batch.lua")
local day = "BP_DailyManagerComponent"
local finance = "BP_FinanceManagerComponent"
local base_path = "/Script/CrimeBossMeta.META_FinancialManagerComponent"
local blueprint = "BlueprintGeneratedClass /Game/CrimeBossMeta/Core/MainMenu/"
local owner_name = "BP_MetaGameMode_C /Game/00_Main/Maps/MetaGame/MetaMenu/MetaMenu.MetaMenu:PersistentLevel.BP_MetaGameMode_C_42"
local passed = 0

local function test(label, run)
    run()
    passed = passed + 1
    print("PASS campaign_state " .. label)
end

local function fixture()
    local state = {time = 0, lines = {}, reads = {}, inspected = 0}
    local function fname(text)
        return {ToString = function() return text end}
    end
    local function class(name, fields)
        return {
            IsValid = function() return true end,
            GetFullName = function() return name end,
            fields = fields,
            ForEachProperty = function(self, visit)
                for _, field in ipairs(self.fields) do
                    local stop = visit({
                        GetFName = function()
                            state.inspected = state.inspected + 1
                            return fname(field[1])
                        end,
                        GetClass = function()
                            return {GetFName = function() return fname(field[2]) end}
                        end
                    })
                    if stop == true then break end
                    assert(stop == nil)
                end
            end
        }
    end
    local function component_class(name, fields)
        return class(blueprint .. "Managers/" .. name .. "." .. name .. "_C", fields)
    end
    local function object(name, actual_class, values)
        return {
            name = name,
            alive = true,
            GetFullName = function(self) return self.name end,
            IsValid = function(self) return self.alive end,
            GetClass = function() return actual_class end,
            GetOuter = function(self) return self.outer end,
            IsA = function(self, expected) return self.base == expected end,
            GetPropertyValue = function(self, key)
                assert(self.alive, "read from invalid mock object")
                state.reads[#state.reads + 1] = key
                if state.after_read then state.after_read(key) end
                return values[key]
            end
        }
    end
    state.owner_class = class(blueprint .. "BP_MetaGameMode.BP_MetaGameMode_C", {
        {finance, "ObjectProperty"}, {day, "ObjectProperty"}
    })
    state.daily_class = component_class(day, {{"CurrentDay", "IntProperty"}})
    state.finance_class = component_class(finance, {{"Other", "ObjectProperty"}})
    state.base_class = class("Class " .. base_path, {{"Balance", "IntProperty"}})
    state.values = {CurrentDay = 3, Balance = -1200}
    state.daily = object("daily", state.daily_class, state.values)
    state.finance = object("finance", state.finance_class, state.values)
    state.finance.base = state.base_class
    state.components = {[day] = state.daily, [finance] = state.finance}
    state.owner = object(owner_name, state.owner_class, state.components)
    state.daily.outer, state.finance.outer = state.owner, state.owner
    state.api = {
        clock = function() return state.time end,
        log = function(line) state.lines[#state.lines + 1] = line end,
        first = function(short) assert(short == "BP_MetaGameMode_C"); return state.owner end,
        find = function(path) assert(path == base_path); return state.base_class end
    }
    state.run = function() return campaign.capture(state.api) end
    state.has = function(value) return table.concat(state.lines, "\n"):find(value, 1, true) ~= nil end
    state.class, state.component_class, state.object = class, component_class, object
    return state
end

test("same outer path through independent wrappers and inherited balance yield JSON", function()
    local s = fixture()
    s.finance.outer = {IsValid = function() return true end, GetFullName = function() return owner_name end}
    assert(s.run() == "OBSERVED")
    assert(table.concat(s.reads, ",") == day .. ",CurrentDay," .. finance .. ",Balance")
    assert(s.has('CAMPAIGN_JSON {"schema":1,"day":3,"balance":-1200}'))
    assert(s.has("CAMPAIGN_FIELD class=Class " .. base_path .. " name=Balance base_type=IntProperty"))
end)

test("each request reacquires and preserves zero and int32 bounds", function()
    local s = fixture()
    s.values.CurrentDay, s.values.Balance = 0, -2147483648
    assert(s.run() == "OBSERVED" and s.has('"day":0,"balance":-2147483648'))
    s.values.Balance = 2147483647
    assert(s.run() == "OBSERVED" and s.has('"day":0,"balance":2147483647'))
    s.owner = nil
    assert(s.run() == "NO_CAMPAIGN" and #s.reads == 8)
end)

test("rejects another map and default objects before property reads", function()
    local s = fixture()
    s.owner.name = owner_name:gsub("MetaMenu", "MultiplayerMenu")
    assert(s.run() == "OTHER_CONTEXT" and #s.reads == 0)
    s.owner.name = owner_name:gsub("BP_MetaGameMode_C_42", "Default__BP_MetaGameMode_C")
    assert(not pcall(s.run) and #s.reads == 0 and s.has("CAMPAIGN_END status=ERROR"))
end)

test("missing or null ownership leaves the other scalar readable", function()
    local s = fixture()
    table.remove(s.owner_class.fields, 1)
    assert(s.run() == "PARTIAL" and s.has("owner_property_absent") and #s.reads == 2)
    s = fixture()
    s.components[day] = nil
    assert(s.run() == "PARTIAL" and s.has("null_or_invalid_component") and #s.reads == 3)
    assert(s.has("CAMPAIGN_VALUE field=Balance value=-1200") and not s.has("CAMPAIGN_JSON"))
end)

test("missing finance base or scalar metadata suppresses snapshot", function()
    local s = fixture()
    s.base_class = nil
    assert(s.run() == "PARTIAL" and s.has("base_class_absent") and #s.reads == 3)
    s = fixture()
    s.base_class.fields = {}
    assert(s.run() == "PARTIAL" and s.has("scalar_property_absent"))
    assert(#s.reads == 3 and not s.has("CAMPAIGN_JSON"))
end)

test("wrong owner, field type and duplicate declarations fail before reads", function()
    local s = fixture()
    s.owner.GetClass = function() return s.daily_class end
    assert(not pcall(s.run) and #s.reads == 0)
    s = fixture()
    s.owner_class.fields[1][2] = "IntProperty"
    assert(not pcall(s.run) and #s.reads == 0)
    s = fixture()
    s.owner_class.fields[3] = {day, "ObjectProperty"}
    assert(not pcall(s.run) and #s.reads == 0)
end)

test("wrong component class, foreign outer or failed ancestry block scalar reads", function()
    local s = fixture()
    s.daily.GetClass = function() return s.finance_class end
    assert(not pcall(s.run) and #s.reads == 1)
    s = fixture()
    s.daily.outer = {IsValid = function() return true end, GetFullName = function() return owner_name .. "1" end}
    assert(not pcall(s.run) and #s.reads == 1)
    s = fixture()
    s.finance.base = nil
    assert(not pcall(s.run) and #s.reads == 3 and not s.has("CAMPAIGN_JSON"))
end)

test("wrong scalar metadata and invalid lifetime never reach scalar read", function()
    local s = fixture()
    s.daily_class.fields[1][2] = "FloatProperty"
    assert(not pcall(s.run) and #s.reads == 1)
    s = fixture()
    local iterate = s.daily_class.ForEachProperty
    s.daily_class.ForEachProperty = function(self, visit)
        iterate(self, visit)
        s.daily.alive = false
    end
    assert(not pcall(s.run) and #s.reads == 1 and s.has("lifetime invalid"))
end)

test("rejects non-integer returns, nil and values outside int32", function()
    for _, value in ipairs({"3", 3.0, 3.5, math.huge, 2147483648, -2147483649, false}) do
        local s = fixture()
        s.values.CurrentDay = value
        assert(not pcall(s.run) and #s.reads == 2 and s.has("int32 result mismatch"))
        assert(not s.has("CAMPAIGN_JSON"))
    end
    local s = fixture()
    s.values.CurrentDay = nil
    assert(not pcall(s.run) and #s.reads == 2)
end)

test("owner and scalar enumeration limits stop value reads", function()
    local s = fixture()
    for i = 1, 65 do s.owner_class.fields[i] = {"Other" .. i, "IntProperty"} end
    assert(s.run() == "PARTIAL" and s.inspected == 64 and #s.reads == 0)
    s = fixture()
    for i = 1, 33 do s.daily_class.fields[i] = {"Other" .. i, "IntProperty"} end
    assert(s.run() == "PARTIAL" and s.inspected == 34 and #s.reads == 1)
end)

test("lookup and final read overruns never emit a snapshot", function()
    local s = fixture()
    local owner = s.owner
    s.api.first = function() s.time = 1; return owner end
    assert(s.run() == "PARTIAL" and #s.reads == 0 and s.inspected == 0)
    s = fixture()
    s.after_read = function(key) if key == "Balance" then s.time = 1 end end
    assert(s.run() == "PARTIAL" and #s.reads == 4 and not s.has("CAMPAIGN_JSON"))
end)

test("probe errors stop the batch and disable later requests", function()
    local s = fixture()
    s.api.schedule = function(callback) callback() end
    s.after_read = function(key) if key == "Balance" then error("mock read failure") end end
    local probe = batch.new(s.api, {
        {name = "campaign_state", run = campaign.capture},
        {name = "later", run = function() error("unexpected later stage") end}
    })
    probe.request()
    probe.request()
    assert(s.has("mock read failure") and s.has("BATCH_END batch=1 status=ERROR"))
    assert(s.has("DISABLED batch") and not s.has("name=later") and not s.has("CAMPAIGN_JSON"))
end)

local function crew_fixture()
    local s = fixture()
    local owner_field = "BP_CrewManagerComponent"
    local path = "/Script/CrimeBossMeta.META_CrewManagerComponent"
    s.owner_class.fields[3] = {owner_field, "ObjectProperty"}
    s.crew_base = s.class("Class " .. path, {{"CrewHeisters", "ArrayProperty"}, {"HeistersOnJob", "ArrayProperty"}})
    local crew_class = s.component_class(owner_field, {})
    local function array(count)
        return setmetatable({
            type = function() return "TArray" end,
            IsValid = function() return true end,
            GetArrayNum = function() return count end
        }, {
            __index = function() error("crew read accessed array elements or unsupported methods") end,
            __newindex = function() error("crew read modified array") end
        })
    end
    s.arrays = {CrewHeisters = array(5), HeistersOnJob = array(0)}
    s.crew = s.object("crew", crew_class, s.arrays)
    s.crew.outer, s.crew.base = s.owner, s.crew_base
    s.components[owner_field] = s.crew
    s.api.find = function(key) assert(key == path); return s.crew_base end
    s.run = function() return campaign.capture_crew(s.api) end
    return s, owner_field
end

test("reads only lengths of both owned crew arrays, including empty", function()
    local s, field = crew_fixture()
    assert(s.run() == "OBSERVED")
    assert(table.concat(s.reads, ",") == field .. ",CrewHeisters,HeistersOnJob")
    assert(s.has("CREW_COUNT field=CrewHeisters value=5") and s.has("CREW_COUNT field=HeistersOnJob value=0"))
    assert(not s.has("CAMPAIGN_JSON"))
end)

test("menu absence, missing owner and missing array fields remain explicit", function()
    local s = crew_fixture()
    s.owner = nil
    assert(s.run() == "NO_CAMPAIGN" and #s.reads == 0)
    s = crew_fixture()
    s.owner_class.fields[3] = nil
    assert(s.run() == "PARTIAL" and #s.reads == 0)
    s = crew_fixture()
    s.crew_base.fields[2] = nil
    assert(s.run() == "PARTIAL" and #s.reads == 2 and s.has("array_property_absent"))
end)

test("crew ownership, ancestry and array field types guard value reads", function()
    local s = crew_fixture()
    s.crew.outer = nil
    assert(not pcall(s.run) and #s.reads == 1)
    s = crew_fixture()
    s.crew.base = nil
    assert(not pcall(s.run) and #s.reads == 1)
    s = crew_fixture()
    s.crew_base.fields[2][2] = "SetProperty"
    assert(not pcall(s.run) and #s.reads == 1)
end)

test("invalid crew wrappers and counts stop before the next read", function()
    local s = crew_fixture()
    s.arrays.CrewHeisters.type = function() return "Map" end
    assert(not pcall(s.run) and #s.reads == 2 and s.has("invalid crew array wrapper"))
    s = crew_fixture()
    s.arrays.CrewHeisters.IsValid = function() return false end
    assert(not pcall(s.run) and #s.reads == 2)
    for _, count in ipairs({-1, 1.5, "5", 2147483648}) do
        s = crew_fixture()
        s.arrays.CrewHeisters.GetArrayNum = function() return count end
        assert(not pcall(s.run) and #s.reads == 2 and s.has("invalid crew array count"))
    end
end)

test("crew lifetime and budget guard the length operation", function()
    local s = crew_fixture()
    s.arrays.CrewHeisters.IsValid = function() s.crew.alive = false; return true end
    assert(not pcall(s.run) and #s.reads == 2 and s.has("lifetime invalid before array count"))
    s = crew_fixture()
    s.arrays.CrewHeisters.GetArrayNum = function() s.time = 1; return 5 end
    assert(s.run() == "PARTIAL" and #s.reads == 2 and not s.has("CREW_COUNT"))
end)

local function preparation_fixture()
    local s = fixture()
    local meta = "WidgetBlueprintGeneratedClass /Game/00_Main/Maps/MetaGame/MetaMenu/"
    local state_short = "BP_GameState_MetaMenu_C"
    s.state_type = s.class("BlueprintGeneratedClass /Game/00_Main/Core/GameModes/BP_GameState_MetaMenu." .. state_short,
        {{"Meta Menu Base", "ObjectProperty"}})
    local menu_type = s.class(meta .. "Base/UMG_MetaMenuBase.UMG_MetaMenuBase_C", {{"UMG_MetaMenu_HeisterSelection", "ObjectProperty"}})
    local screen_fields = {}
    for i = 1, 4 do screen_fields[i] = {"PlayerSlotWidget" .. i, "ObjectProperty"} end
    s.screen_type = s.class(meta .. "HeisterScreens/UMG_MetaMenu_HeisterSelection.UMG_MetaMenu_HeisterSelection_C", screen_fields)
    s.slot_type = s.class("WidgetBlueprintGeneratedClass /Game/00_Main/Maps/Menu/UMG_PlayerSlotWidget.UMG_PlayerSlotWidget_C",
        {{"CachedCharacterID", "EnumProperty"}})
    s.slot_pointers = {}
    s.screen = s.object("heister_selection", s.screen_type, s.slot_pointers)
    s.menu_values = {UMG_MetaMenu_HeisterSelection = s.screen}
    s.menu = s.object("meta_menu", menu_type, s.menu_values)
    s.state = s.object(state_short .. " /Game/00_Main/Maps/MetaGame/MetaMenu/MetaMenu.MetaMenu:PersistentLevel." .. state_short .. "_42",
        s.state_type, {["Meta Menu Base"] = s.menu})
    local tree_type = s.class("Class /Script/UMG.WidgetTree", {})
    local menu_tree = s.object("MenuWidgetTree", tree_type, {})
    menu_tree.outer = s.menu
    s.screen.outer = menu_tree
    local tree = s.object("WidgetTree", tree_type, {})
    tree.outer = s.screen
    s.slots, s.ids = {}, {}
    for i, id in ipairs({224, 10, 255, 255}) do
        s.ids[i] = {CachedCharacterID = id}
        s.slots[i] = s.object("player_slot_" .. i, s.slot_type, s.ids[i])
        s.slots[i].outer = i == 1 and s.screen or tree
        s.slot_pointers["PlayerSlotWidget" .. i] = s.slots[i]
    end
    s.api.first = function(short) assert(short == state_short); return s.state end
    s.run = function() return campaign.capture_preparation(s.api) end
    return s
end

test("owned preparation reads four bounded slot IDs without the active screen cache", function()
    local s = preparation_fixture()
    assert(s.run() == "OBSERVED" and #s.reads == 10 and s.inspected == 8)
    assert(s.reads[2] == "UMG_MetaMenu_HeisterSelection")
    assert(s.has("PREP_SLOT slot=1 cached_character_id=224") and s.has("PREP_SLOT slot=4 cached_character_id=255"))
end)

test("missing preparation widget and foreign world never read slot values", function()
    local s = preparation_fixture()
    s.menu_values.UMG_MetaMenu_HeisterSelection = nil
    assert(s.run() == "NO_PREPARATION" and #s.reads == 2 and not s.has("PREP_SLOT"))
    s.state.name = s.state.name:gsub("MetaMenu", "OtherMenu")
    assert(s.run() == "OTHER_CONTEXT" and #s.reads == 2)
end)

test("missing slot field or pointer is partial", function()
    local s = preparation_fixture()
    s.screen_type.fields[4] = nil
    assert(s.run() == "PARTIAL" and #s.reads == 2)
    s = preparation_fixture()
    s.slot_pointers.PlayerSlotWidget4 = nil
    assert(s.run() == "PARTIAL" and #s.reads == 9 and s.has("PREP_MISSING"))
end)

test("slot class, outer and alias guards protect reads", function()
    local s = preparation_fixture()
    s.slots[1].GetClass = function() return s.screen_type end
    assert(not pcall(s.run) and #s.reads == 3)
    s = preparation_fixture()
    s.slots[1].outer = s.menu
    assert(not pcall(s.run) and #s.reads == 3 and s.has("slot outer mismatch"))
    s = preparation_fixture()
    s.slot_pointers.PlayerSlotWidget2 = s.slots[1]
    assert(not pcall(s.run) and #s.reads == 5 and s.has("slot pointer repeated"))
end)

test("cached IDs require enum metadata and a uint8 Lua integer", function()
    local s = preparation_fixture()
    s.slot_type.fields[1][2] = "IntProperty"
    assert(not pcall(s.run) and #s.reads == 3)
    s = preparation_fixture()
    s.ids[1].CachedCharacterID = 256
    assert(not pcall(s.run) and #s.reads == 4 and not s.has("PREP_SLOT slot=1"))
end)

test("preparation budget blocks later reads and suppresses an overrun value", function()
    local s = preparation_fixture()
    s.after_read = function(field) if field == "UMG_MetaMenu_HeisterSelection" then s.time = 1 end end
    assert(s.run() == "PARTIAL" and #s.reads == 2)
    s = preparation_fixture()
    s.after_read = function(field) if field == "CachedCharacterID" then s.time = 1 end end
    assert(s.run() == "PARTIAL" and #s.reads == 4 and not s.has("PREP_SLOT slot=1"))
end)

test("preparation stops after the last required field in large classes", function()
    local s = preparation_fixture()
    for _, class in ipairs({s.state_type, s.menu:GetClass(), s.screen_type, s.slot_type}) do
        for i = 1, 70 do class.fields[#class.fields + 1] = {"Other" .. i, "IntProperty"} end
    end
    assert(s.run() == "OBSERVED" and #s.reads == 10 and s.inspected == 39)
end)

test("preparation refuses slot reads if the budget ends before all slot fields", function()
    local s = preparation_fixture()
    local last = table.remove(s.screen_type.fields, 4)
    for i = 4, 64 do s.screen_type.fields[i] = {"Other" .. i, "IntProperty"} end
    s.screen_type.fields[65] = last
    local status, reason = s.run()
    assert(status == "PARTIAL" and reason == "screen_field_limit_or_soft_budget")
    assert(#s.reads == 2 and s.inspected == 66 and not s.has("PREP_SLOT"))
end)

test("preparation menu requires the widget metaclass and reports the actual class on mismatch", function()
    local s = preparation_fixture()
    local actual = s.menu:GetClass():GetFullName():gsub("^Widget", "")
    s.menu.GetClass = function() return s.class(actual, {{"UMG_MetaMenu_HeisterSelection", "ObjectProperty"}}) end
    assert(not pcall(s.run) and #s.reads == 1)
    assert(s.has("preparation menu class mismatch: actual=" .. actual))
end)

test("foreign selection widget cannot supply slot values", function()
    local s = preparation_fixture()
    s.screen.outer.outer = s.state
    assert(not pcall(s.run) and #s.reads == 2 and s.has("preparation screen outer mismatch"))
    assert(not s.has("PREP_SLOT"))
end)

local function paperdoll_fixture()
    local s = preparation_fixture()
    s.slot_type.fields[2] = {"MenuSlot", "ObjectProperty"}
    s.slot_type.fields[3] = {"PaperdollSlot", "ObjectProperty"}
    local world_type = s.class("Class /Script/Engine.World", {})
    s.world = s.object("World /Mock/Campaign", world_type, {})
    s.state.GetWorld = function() return s.world end
    local actor_type = s.class("BlueprintGeneratedClass /Game/00_Main/Maps/Menu/BP_MenuSlot.BP_MenuSlot_C", {})
    local base_path = "/Game/00_Main/Blueprints/PaperDolls/BP_MenuPaperdollSlot.BP_MenuPaperdollSlot_C"
    s.paperdoll_base = s.class("BlueprintGeneratedClass " .. base_path,
        {{"Menu Slot", "ObjectProperty"}, {"CurrentHeisterData", "StructProperty"}})
    s.paperdoll_type = s.class(
        "BlueprintGeneratedClass /Game/00_Main/Blueprints/PaperDolls/BP_MetaMenuPaperdollSlot.BP_MetaMenuPaperdollSlot_C",
        {{"ID", "StructProperty"}})
    s.api.find = function(path) assert(path == base_path); return s.paperdoll_base end
    s.info = {
        type = function() return "UScriptStruct" end,
        IsValid = function() return true end,
        IsMappedToObject = function() return true end,
        IsMappedToProperty = function() return true end,
        GetProperty = function()
            return {GetFName = function() return {ToString = function() return "CurrentHeisterData" end} end}
        end,
        CharacterID = 224,
        UniqGenericId = 17
    }
    s.actor = s.object("slot_actor", actor_type, {})
    s.actor.GetWorld = function() return s.world end
    s.paperdoll_values = {["Menu Slot"] = s.actor, CurrentHeisterData = s.info}
    s.paperdoll = s.object("paperdoll", s.paperdoll_type, s.paperdoll_values)
    s.paperdoll.base = s.paperdoll_base
    s.paperdoll.GetWorld = function() return s.world end
    s.ids[1].MenuSlot = s.actor
    s.ids[1].PaperdollSlot = s.paperdoll
    return s
end

test("sample inherited same-slot campaign paperdoll ID alongside four cache rows", function()
    local s = paperdoll_fixture()
    assert(s.run() == "OBSERVED" and #s.reads == 15)
    assert(s.has("PREP_CHARACTER slot=1 source=CurrentHeisterData character_id=224 generic_id=17 backlink=matched"))
    assert(s.has("PREP_CHARACTER_MISSING slot=2 reason=menu_slot_absent"))
    assert(not s.has("PREP_CHARACTER slot=3") and s.has("PREP_SLOT slot=4 cached_character_id=255"))
end)

test("declared base actor remains eligible and has the same fields", function()
    local s = paperdoll_fixture()
    s.paperdoll.GetClass = function() return s.paperdoll_base end
    assert(s.run() == "OBSERVED" and s.has("PREP_CHARACTER slot=1 source=CurrentHeisterData"))
end)

test("absence of the base class skips inherited reads", function()
    local s = paperdoll_fixture()
    s.paperdoll_base = nil
    assert(s.run() == "OBSERVED" and s.has("paperdoll_base_absent"))
    assert(not table.concat(s.reads, ","):find("Menu Slot", 1, true))
end)

test("correct subclass name requires exact base lookup and ancestry", function()
    local s = paperdoll_fixture()
    s.paperdoll_base = s.slot_type
    assert(not pcall(s.run) and s.has("paperdoll base mismatch"))
    s = paperdoll_fixture()
    s.paperdoll.base = nil
    assert(not pcall(s.run) and s.has("paperdoll base mismatch"))
    assert(not table.concat(s.reads, ","):find("Menu Slot", 1, true))
end)

test("missing paperdoll metadata or pointer suppresses the candidate", function()
    local s = paperdoll_fixture()
    s.slot_type.fields[3] = nil
    assert(s.run() == "OBSERVED" and s.has("slot_actor_fields_absent") and #s.reads == 10)
    s = paperdoll_fixture()
    s.ids[1].PaperdollSlot = nil
    assert(s.run() == "OBSERVED" and s.has("paperdoll_absent") and not s.has("PREP_CHARACTER slot=1"))
end)

test("foreign worlds stop reads before displaying candidate IDs", function()
    for _, name in ipairs({"actor", "paperdoll"}) do
        local s = paperdoll_fixture()
        s[name].GetWorld = function() return s.object("World /Mock/Other", s.world:GetClass(), {}) end
        assert(s.run() == "OBSERVED" and s.has("world_mismatch") and not s.has("PREP_CHARACTER slot=1"))
        assert(not s.has("name=CurrentHeisterData"))
    end
end)

test("contradictory valid backlink blocks heister data", function()
    local s = paperdoll_fixture()
    s.paperdoll_values["Menu Slot"] = s.state
    assert(s.run() == "OBSERVED" and s.has("paperdoll_menu_slot_mismatch"))
    assert(not table.concat(s.reads, ","):find("CurrentHeisterData", 1, true))
end)

test("direct same-world paperdoll with no backlink emits a display candidate", function()
    local s = paperdoll_fixture()
    s.paperdoll_values["Menu Slot"] = nil
    assert(s.run() == "OBSERVED")
    assert(s.has("PREP_CHARACTER slot=1 source=CurrentHeisterData character_id=224 generic_id=17 backlink=unavailable"))
end)

test("shared paperdoll rejects the preparation sample before any candidate is emitted", function()
    local s = paperdoll_fixture()
    s.ids[2].MenuSlot = s.actor
    s.ids[2].PaperdollSlot = s.paperdoll
    assert(not pcall(s.run) and s.has("preparation paperdoll reference repeated"))
    assert(not s.has("PREP_CHARACTER slot="))
end)

test("cached enum mismatch suppresses generic ID even if a wrapper is present", function()
    local s = paperdoll_fixture()
    s.info.CharacterID = 3
    s.info.UniqGenericId = nil
    setmetatable(s.info, {__index = function() error("must skip generic ID") end})
    assert(s.run() == "OBSERVED" and s.has("character_id_cache_mismatch"))
    assert(not s.has("PREP_CHARACTER slot=1"))
end)

test("foreign paperdoll class, malformed mapping and malformed ID fail closed", function()
    local s = paperdoll_fixture()
    s.paperdoll.GetClass = function() return s.slot_type end
    assert(not pcall(s.run) and s.has("paperdoll class mismatch"))
    s = paperdoll_fixture()
    s.info.IsMappedToProperty = function() return false end
    assert(not pcall(s.run) and s.has("heister data is not mapped") and not s.has("PREP_CHARACTER slot="))
    s = paperdoll_fixture()
    s.info.UniqGenericId = 2147483648
    assert(not pcall(s.run) and s.has("invalid preparation generic ID") and not s.has("PREP_CHARACTER slot="))
end)

test("budget expiry after heister data read suppresses candidate", function()
    local s = paperdoll_fixture()
    s.after_read = function(key) if key == "CurrentHeisterData" then s.time = 1 end end
    assert(s.run() == "OBSERVED" and s.has("soft_budget_after_heister_data") and not s.has("PREP_CHARACTER slot="))
end)

test("empty slots skip paperdoll metadata and actor access", function()
    local s = paperdoll_fixture()
    for _, data in ipairs(s.ids) do data.CachedCharacterID = 255 end
    s.state.GetWorld = function() error("empty preparation read game world") end
    assert(s.run() == "OBSERVED" and #s.reads == 10 and s.inspected == 7)
    assert(not s.has("PREP_CHARACTER") and not s.has("name=PaperdollSlot"))
end)

local function career_fixture()
    local s = preparation_fixture()
    local function fstring(value)
        return {type = function() return "FString" end, ToString = function() return value end}
    end
    s.instance = s.object("game_instance", s.class(
        "BlueprintGeneratedClass /Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C", {}), {})
    local world_type = s.class("Class /Script/Engine.World", {{"OwningGameInstance", "ObjectProperty"}})
    s.world = s.object("World /Mock/Campaign", world_type, {OwningGameInstance = s.instance})
    s.state.GetWorld = function() return s.world end
    s.manager_type = s.class("Class /Script/Common_Save.IGS_SaveManager",
        {{"CareerSlotName", "StrProperty"}, {"CachedCareerSave", "ObjectProperty"}})
    local cache_type = s.class("Class /Script/Common_Save.IGS_PaybackSaveGameCareer", {{"SaveData_Career", "StructProperty"}})
    local property = {GetFName = function() return {ToString = function() return "SaveData_Career" end} end}
    s.data = {
        type = function() return "UScriptStruct" end,
        IsValid = function() return true end,
        IsMappedToObject = function() return true end,
        IsMappedToProperty = function() return true end,
        GetProperty = function() return property end,
        bIsFilled = true,
        SaveSlot = fstring("mock-private-slot"),
        MetaPersistentId = fstring("mock-private-id")
    }
    s.cache = s.object("career_cache", cache_type, {SaveData_Career = s.data})
    s.manager_values = {CachedCareerSave = s.cache, CareerSlotName = fstring("mock-private-slot")}
    s.manager = s.object("save_manager", s.manager_type, s.manager_values)
    s.manager.outer = s.instance
    local find_state = s.api.first
    s.api.first = function(short)
        if short == "IGS_SaveManager" then return s.manager end
        return find_state(short)
    end
    s.run = function() return campaign.capture_career(s.api) end
    return s, fstring
end

test("owned career cache reports presence and equality without exposing raw strings", function()
    local s = career_fixture()
    assert(s.run() == "OBSERVED")
    assert(table.concat(s.reads, ",") == "OwningGameInstance,CachedCareerSave,SaveData_Career,CareerSlotName")
    assert(s.has('CAREER_JSON {"schema":1,"filled":true,"configured_slot_present":true,'
        .. '"cached_slot_present":true,"slot_match":true,"persistent_id_present":true}'))
    assert(not s.has("mock-private"))
end)

test("empty slots and mismatched slots are distinct and never match by emptiness", function()
    local s, fstring = career_fixture()
    s.manager_values.CareerSlotName = fstring("mock-different-slot")
    assert(s.run() == "OBSERVED" and s.has('"cached_slot_present":true,"slot_match":false'))
    s, fstring = career_fixture()
    s.data.bIsFilled = false
    s.data.SaveSlot, s.data.MetaPersistentId, s.manager_values.CareerSlotName = fstring(""), fstring(""), fstring("")
    assert(s.run() == "OBSERVED" and s.has('"filled":false,"configured_slot_present":false,'
        .. '"cached_slot_present":false,"slot_match":false,"persistent_id_present":false'))
end)

test("manager outside the campaign world's instance cannot supply cache data", function()
    local s = career_fixture()
    s.manager.outer = s.object("other_instance", s.instance:GetClass(), {})
    assert(s.run() == "OTHER_OWNER" and #s.reads == 1 and not s.has("CAREER_JSON"))
end)

test("absent game state, manager and cache remain explicit", function()
    local s = career_fixture()
    s.state = nil
    assert(s.run() == "NO_CAMPAIGN" and #s.reads == 0)
    s = career_fixture()
    s.manager = nil
    assert(s.run() == "NO_SAVE_MANAGER" and #s.reads == 1)
    s = career_fixture()
    s.manager_values.CachedCareerSave = nil
    assert(s.run() == "NO_CAREER_CACHE" and #s.reads == 2 and not s.has("CAREER_JSON"))
end)

test("career cache rejects incorrect metadata and unmapped struct values", function()
    local s = career_fixture()
    s.manager_type.fields[1][2] = "NameProperty"
    assert(not pcall(s.run) and #s.reads == 1)
    s = career_fixture()
    s.data.IsMappedToProperty = function() return false end
    assert(not pcall(s.run) and #s.reads == 3 and s.has("save data is not mapped: SaveData_Career"))
end)

test("private conversion errors and budget overruns suppress career JSON", function()
    local s = career_fixture()
    s.data.MetaPersistentId.ToString = function() error("mock-private-exception") end
    local ok, reason = pcall(s.run)
    assert(not ok and not reason:find("mock-private", 1, true) and not s.has("mock-private"))
    assert(s.has("invalid career string wrapper or value: MetaPersistentId") and not s.has("CAREER_JSON"))
    s = career_fixture()
    s.data.MetaPersistentId.ToString = function() s.time = 1; return "mock-private-id" end
    assert(s.run() == "PARTIAL" and not s.has("CAREER_JSON") and not s.has("mock-private"))
end)

local function comparison_fixture()
    local s, fstring = career_fixture()
    s.other_data = {}
    for _, family in ipairs({"Account", "Quickplay"}) do
        local pointer, field = "Cached" .. family .. "Save", "SaveData_" .. family
        local cache_type = s.class("Class /Script/Common_Save.IGS_PaybackSaveGame" .. family,
            {{field, "StructProperty"}})
        local data = {
            type = s.data.type,
            IsValid = s.data.IsValid,
            IsMappedToObject = s.data.IsMappedToObject,
            IsMappedToProperty = s.data.IsMappedToProperty,
            GetProperty = function()
                return {GetFName = function() return {ToString = function() return field end} end}
            end,
            MetaPersistentId = fstring(family == "Account" and "mock-private-id" or "mock-private-other")
        }
        s.other_data[family] = data
        s.manager_type.fields[#s.manager_type.fields + 1] = {pointer, "ObjectProperty"}
        s.manager_values[pointer] = s.object("cached_" .. family, cache_type, {[field] = data})
    end
    return s, fstring
end

test("compare nonempty cache IDs and log only comparison results", function()
    local s = comparison_fixture()
    assert(s.run() == "OBSERVED")
    assert(s.has("CAREER_ID_COMPARE family=account status=MATCH"))
    assert(s.has("CAREER_ID_COMPARE family=quickplay status=DIFFERENT"))
    assert(not s.has("mock-private") and #s.reads == 8)
end)

test("missing cache and empty sibling identifier are unavailable", function()
    local s, fstring = comparison_fixture()
    s.manager_values.CachedAccountSave = nil
    s.other_data.Quickplay.MetaPersistentId = fstring("")
    assert(s.run() == "OBSERVED")
    assert(s.has("family=account status=UNAVAILABLE reason=cache_absent"))
    assert(s.has("family=quickplay status=UNAVAILABLE reason=id_empty"))
end)

test("empty career ID skips both sibling caches", function()
    local s, fstring = comparison_fixture()
    s.data.MetaPersistentId = fstring("")
    assert(s.run() == "OBSERVED" and #s.reads == 4)
    assert(s.has("CAREER_ID_COMPARE status=UNAVAILABLE reason=career_id_empty"))
end)

test("sibling mapping mismatch and conversion errors fail without private data", function()
    local s = comparison_fixture()
    s.other_data.Account.GetProperty = s.data.GetProperty
    assert(not pcall(s.run) and s.has("save data mapping mismatch: SaveData_Account"))
    s = comparison_fixture()
    s.other_data.Account.MetaPersistentId.ToString = function() error("mock-private-exception") end
    local ok, reason = pcall(s.run)
    assert(not ok and not reason:find("mock-private", 1, true) and not s.has("mock-private"))
    assert(not s.has("family=account status=MATCH"))
end)

test("career revisit compares exactly once after an observed gap", function()
    local s = comparison_fixture()
    local stage = campaign.new_career_probe()
    assert(stage(s.api) == "OBSERVED" and s.has("CAREER_REVISIT status=BASELINE"))
    local state = s.state
    s.state = nil
    assert(stage(s.api) == "NO_CAMPAIGN" and s.has("CAREER_REVISIT status=GAP_OBSERVED"))
    s.state = state
    assert(stage(s.api) == "OBSERVED" and s.has("CAREER_REVISIT status=MATCH"))
    assert(stage(s.api) == "OBSERVED")
    local _, count = table.concat(s.lines, "\n"):gsub("CAREER_REVISIT status=MATCH", "")
    assert(count == 1 and not s.has("mock-private"))
end)

test("career revisit reports a different value without logging it", function()
    local s, fstring = comparison_fixture()
    local stage = campaign.new_career_probe()
    assert(stage(s.api) == "OBSERVED")
    local state = s.state
    s.state = nil
    assert(stage(s.api) == "NO_CAMPAIGN")
    s.state = state
    s.data.MetaPersistentId = fstring("mock-private-revisit")
    assert(stage(s.api) == "OBSERVED" and s.has("CAREER_REVISIT status=DIFFERENT"))
    assert(not s.has("mock-private"))
end)

test("repeat career captures without a gap cannot become a persistence result", function()
    local s = comparison_fixture()
    local stage = campaign.new_career_probe()
    assert(stage(s.api) == "OBSERVED" and stage(s.api) == "OBSERVED")
    assert(s.has("CAREER_REVISIT status=WAITING_FOR_GAP") and not s.has("CAREER_REVISIT status=MATCH"))
    local other = campaign.new_career_probe()
    s.state = nil
    assert(other(s.api) == "NO_CAMPAIGN" and not s.has("CAREER_REVISIT status=GAP_OBSERVED"))
end)

test("an unqualified career capture clears a pending revisit baseline", function()
    local s, fstring = comparison_fixture()
    local stage = campaign.new_career_probe()
    assert(stage(s.api) == "OBSERVED")
    s.data.SaveSlot = fstring("")
    assert(stage(s.api) == "OBSERVED" and s.has("CAREER_REVISIT status=UNAVAILABLE"))
    local state = s.state
    s.state = nil
    assert(stage(s.api) == "NO_CAMPAIGN" and not s.has("CAREER_REVISIT status=GAP_OBSERVED"))
    s.state = state
    s.data.SaveSlot = s.manager_values.CareerSlotName
    assert(stage(s.api) == "OBSERVED" and not s.has("CAREER_REVISIT status=MATCH"))
end)

print(passed .. " campaign_state mock cases passed; mock coverage only")
