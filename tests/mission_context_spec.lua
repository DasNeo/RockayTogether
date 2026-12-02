-- Mock contracts only. Generated-key fixture is synthetic, not a game dump.
local module = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/mission_context.lua")
local batch = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/batch.lua")
local passed = 0
local function test(label, fn) fn(); passed = passed + 1; print("PASS mission_context " .. label) end
local function fixture(options)
    options = options or {}
    local lines, reads, ids, tick, fields = {}, 0, 0, 0, 0
    local function fname(s) return {ToString = function() return s end} end
    local function object(path)
        return {IsValid = function() return true end, GetFullName = function() return path end}
    end
    local owner = object(options.default_owner and "Mock Default__Engine" or "Mock /Mock/Engine")
    owner.IsA = function(_, base)
        assert(base:GetFullName() == "Class /Script/Engine.GameEngine")
        return not options.other_owner
    end
    local id = object("BlueprintGeneratedClass /Mock/Mission.Mission_C")
    id.IsClass = function() return not options.not_class end
    id.IsChildOf = function(_, base)
        if options.other_family then return false end
        local expected = options.campaign and "/Script/PaybackDefinitions.META_MissionID" or "/Script/Common_Data.IGS_BaseMissionObject"
        return base:GetFullName() == "Class " .. expected
    end
    local current = setmetatable({
        type = function() return options.wrong_wrapper and "UObject" or "UScriptStruct" end,
        IsValid = function() return not options.invalid_struct end,
        IsMappedToObject = function() return not options.unmapped end,
        IsMappedToProperty = function() return not options.no_property end,
        GetProperty = function() return {GetFName = function() return fname(options.wrong_mapping and "Other" or "CurrentMission") end} end
    }, {__index = function(_, key)
        assert(key == "MissionID_24_490C4A54431B1923E81C1E83DF62EE64")
        ids = ids + 1
        if options.key_error then error("mock generated field unavailable") end
        if not options.null_id then return id end
    end})
    local instance = object(options.default_instance and "Mock Default__Instance" or "Mock /Mock/Instance")
    instance.IsA = function() return not options.wrong_instance end
    instance.IsValid = function() return not (options.dead_after_struct and reads > 0) end
    instance.GetOuter = function() if not options.invalid_owner then return owner end end
    instance.GetPropertyValue = function(_, field)
        assert(field == "CurrentMission"); reads = reads + 1
        if options.read_error then error("mock struct read failure") end
        if options.expire_after_struct then tick = 1 end
        return current
    end
    local api = {
        log = function(s) lines[#lines + 1] = s end,
        clock = function() return tick end,
        first = function(short)
            assert(short == "BP_MultiplayerGameInstance_C")
            if not options.no_instance then return instance end
        end,
        find = function(path)
            if options.expire_lookup then tick = 1 end
            if options.missing_class then return nil end
            local kind = path:sub(1, 5) == "/Game" and "BlueprintGeneratedClass" or "Class"
            local class = object(options.wrong_lookup and "Class /Mock/Other" or kind .. " " .. path)
            class.ForEachProperty = function(_, callback)
                local count = options.field_limit and 33 or 1
                for i = 1, count do
                    local property = {
                        GetFName = function()
                            fields = fields + 1
                            return fname((options.missing_field or options.field_limit) and "Other" or "CurrentMission")
                        end,
                        GetClass = function() return {GetFName = function() return fname(options.wrong_field and "ObjectProperty" or "StructProperty") end} end
                    }
                    local stop = callback(property); assert(stop ~= false)
                    if stop then break end
                end
            end
            return class
        end
    }
    return function() return module.capture(api) end,
        function() return reads, ids, table.concat(lines, "\n"), fields end, api
end
for _, family in ipairs({"FPS", "CAMPAIGN", "OTHER"}) do
    test("exact generated ID key classifies " .. family, function()
        local run, counts = fixture({campaign = family == "CAMPAIGN", other_family = family == "OTHER"})
        assert(run() == (family == "OTHER" and "UNCLASSIFIED_ID" or "OBSERVED"))
        local reads, ids, log = counts(); assert(reads == 1 and ids == 1 and log:find("family=" .. family))
    end)
end
for _, case in ipairs({{"no_instance", "NO_INSTANCE"}, {"other_owner", "OTHER_OWNER"},
    {"missing_class", "MISSING_CLASS"}, {"expire_lookup", "PARTIAL"}, {"field_limit", "PARTIAL"}}) do
    test(case[1] .. " reads no values", function()
        local run, counts = fixture({[case[1]] = true}); assert(run() == case[2])
        local reads, ids, _, fields = counts(); assert(reads == 0 and ids == 0 and fields <= 32)
    end)
end
for _, option in ipairs({"wrong_lookup", "missing_field", "wrong_field", "wrong_instance",
    "invalid_owner", "default_instance", "default_owner"}) do
    test(option .. " rejects before values", function()
        local run, counts = fixture({[option] = true}); assert(not pcall(run))
        local reads, ids, log = counts(); assert(reads == 0 and ids == 0 and log:find("CONTEXT_END status=ERROR"))
    end)
end
for _, option in ipairs({"wrong_wrapper", "invalid_struct", "unmapped", "no_property", "wrong_mapping", "dead_after_struct"}) do
    test(option .. " rejects before nested ID", function()
        local run, counts = fixture({[option] = true}); assert(not pcall(run))
        local reads, ids, log = counts(); assert(reads == 1 and ids == 0 and log:find("CONTEXT_END status=ERROR"))
    end)
end
for _, option in ipairs({"not_class", "read_error", "key_error"}) do
    test(option .. " fails explicitly without fallback", function()
        local run, counts = fixture({[option] = true}); assert(not pcall(run))
        local _, _, log = counts(); assert(log:find("CONTEXT_END status=ERROR"))
    end)
end
test("null ID is explicit absence", function()
    local run, counts = fixture({null_id = true}); assert(run() == "NO_ID")
    local _, _, log = counts(); assert(not log:find("CONTEXT_ID"))
end)
test("soft budget blocks nested read", function()
    local run, counts = fixture({expire_after_struct = true}); assert(run() == "PARTIAL")
    local reads, ids = counts(); assert(reads == 1 and ids == 0)
end)
test("context error disables batch", function()
    local run, counts, api = fixture({wrong_field = true})
    api.schedule = function(fn) fn() end
    local probe = batch.new(api, {{name = "context", run = run}})
    probe.request(); probe.request()
    local _, _, log = counts(); assert(log:find("BATCH_END batch=1 status=ERROR") and log:find("DISABLED batch"))
end)
test("shared expired deadline blocks the first class lookup", function()
    local run, counts, api = fixture()
    api.deadline = 0
    api.find = function() error("lookup after deadline") end
    assert(run() == "PARTIAL")
    local reads, ids, _, fields = counts(); assert(reads == 0 and ids == 0 and fields == 0)
end)
print(passed .. " mission-context mock cases passed; native CurrentMission access NOT_RUN")
