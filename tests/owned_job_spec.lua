-- Mock-only guard tests. Native wrappers/property safety remain unverified.
local module = dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/owned_job.lua")
local passed = 0
local function test(name, callback)
    callback(); passed = passed + 1; print("PASS owned_job " .. name)
end
local function fixture(options)
    options = options or {}
    local lines, queue, reads, calls, flag_reads = {}, {}, 0, 0, 0
    local function object(name)
        return {
            IsValid = function() return true end,
            GetFullName = function() return name end,
            IsA = function() return true end
        }
    end
    local function fname(name) return {ToString = function() return name end} end
    local property = {
        GetFName = function() return fname(options.missing_field and "Other" or "CurrentJob") end,
        GetClass = function() return {GetFName = function() return fname(options.field_type or "ObjectProperty") end} end
    }
    local owner = object("MockMode /Mock/World.Mode")
    owner.IsA = function() return not options.wrong_owner end
    local job = object(options.job_name or "MockJob /Mock/Database.Selected")
    job.GetClass = function() return object("Class /Mock/Job") end
    job.GetOuter = function() return object("MockDatabase /Mock/Database") end
    job.IsA = function() return not options.wrong_job end
    job.GetPropertyValue = function(_, name)
        assert(name == "bIsSelected"); flag_reads = flag_reads + 1
        if options.flag_error then error("mock flag failure") end
        if options.bad_flag then return "false" end
        return not options.unselected
    end
    local manager = object(options.manager_name or "MockManager /Mock/World.Mode.Manager")
    manager.IsA = function() return not options.wrong_manager end
    manager.GetOuter = function() if options.invalid_owner then return nil end; return owner end
    manager.GetPropertyValue = function(_, name)
        assert(name == "CurrentJob"); reads = reads + 1
        if options.read_error then error("mock read failure") end
        if options.null_job then return nil end
        return job
    end
    local api = {
        log = function(line) lines[#lines+1] = line end,
        clock = function() return options.expired and 1 or 0 end,
        schedule = function(callback)
            queue[#queue+1] = callback
            if options.schedule_error then error("mock schedule failure") end
        end,
        find = function(path)
            calls = calls + 1
            if options.missing_class then return nil end
            local class = object(options.wrong_lookup and "Class /Mock/Wrong" or "Class " .. path)
            class.ForEachProperty = function(_, callback)
                local field = property
                if path == "/Script/Common_Data.META_BaseMission" then
                    field = {
                        GetFName = function() return fname(options.missing_flag and "Other" or "bIsSelected") end,
                        GetClass = function() return {GetFName = function() return fname(options.flag_type or "BoolProperty") end} end
                    }
                end
                assert(callback(field) ~= false)
                if options.duplicate_field then callback(field) end
                if options.iterator_error then error("mock iterator failure") end
            end
            return class
        end,
        first = function(short)
            calls = calls + 1; assert(short == "META_JobManagerComponent")
            if options.no_manager then return nil end
            return manager
        end
    }
    if options.expired then
        local ticks = 0
        api.clock = function() ticks=ticks+1; return ticks == 1 and 0 or 1 end
    end
    local probe = module.new(api, options.probe_options)
    return probe, queue, function() return table.concat(lines,"\n") end,
        function() return reads,calls,flag_reads end
end

test("deferred read, busy guard, duplicate callback and repeat requests", function()
    local probe, queue, log, counts = fixture()
    probe.request(); probe.request(); local reads,calls=counts()
    assert(reads==0 and calls==0 and #queue==1 and log():find("BUSY"))
    queue[1](); queue[1](); reads=counts()
    assert(reads==1 and log():find("status=OBSERVED") and log():find("OWNED_JOB_OUTER"))
    probe.request(); assert(#queue==2); queue[2](); assert(counts()==2)
end)
for _, option in ipairs({"missing_class","wrong_lookup","missing_field","duplicate_field",
    "wrong_owner","invalid_owner","wrong_manager","iterator_error"}) do
    test(option .. " rejects before property read and disables retry",function()
        local probe,queue,log,counts=fixture({[option]=true})
        probe.request(); queue[1](); assert(counts()==0 and log():find("status=ERROR"))
        probe.request(); assert(#queue==1 and log():find("DISABLED"))
    end)
end
test("wrong reflected type blocks read",function()
    local probe,queue,log,counts=fixture({field_type="IntProperty"})
    probe.request(); queue[1](); assert(counts()==0 and log():find("type mismatch"))
end)
for _, option in ipairs({"no_manager","null_job","expired"}) do
    test(option .. " is explicit non-success without disabling",function()
        local probe,queue,log,counts=fixture({[option]=true})
        probe.request(); queue[1](); assert(not log():find("status=OBSERVED") and not log():find("status=ERROR"))
        assert(counts()==(option=="null_job" and 1 or 0))
        probe.request(); assert(#queue==2)
    end)
end
for _, option in ipairs({"wrong_job","read_error","schedule_error"}) do
    test(option .. " disables future requests",function()
        local probe,queue,log=fixture({[option]=true})
        probe.request(); if queue[1] then queue[1]() end
        probe.request(); assert(#queue==1 and log():find("DISABLED"))
        if option=="schedule_error" then assert(not log():find("OWNED_BEGIN")) end
    end)
end
test("default manager and malformed job names fail closed",function()
    for _,options in ipairs({{manager_name="Mock /Mock/Default__Manager"},{job_name=123}}) do
        local probe,queue,log=fixture(options); probe.request(); queue[1]()
        assert(log():find("status=ERROR")); probe.request(); assert(#queue==1)
    end
end)
for _, selected in ipairs({true, false}) do
    test("selection boolean " .. tostring(selected) .. " is logged without treating false as failure",function()
        local probe,queue,log,counts=fixture({unselected=not selected})
        probe.request();queue[1]();local reads,_,flags=counts()
        assert(reads==1 and flags==1 and log():find("OWNED_SELECTION value=" .. tostring(selected),1,true))
        assert(log():find("status=OBSERVED"))
    end)
end
for _, options in ipairs({{missing_flag=true},{flag_type="IntProperty"},{bad_flag=true},{flag_error=true}}) do
    test("selection metadata or value failure disables future reads",function()
        local probe,queue,log,counts=fixture(options);probe.request();queue[1]()
        local _,_,flags=counts()
        assert(flags==((options.missing_flag or options.flag_type) and 0 or 1))
        assert(log():find("status=ERROR"));probe.request();assert(#queue==1)
    end)
end
test("batch extension runs with validated job and replaces flag stage",function()
    local invoked=0
    local probe,queue,log,counts=fixture({probe_options={inspect_job=function(job,api,expired)
        assert(job:IsValid() and type(api.log)=="function" and not expired())
        invoked=invoked+1;return "OBSERVED","mock_identity"
    end}})
    probe.request();queue[1]();local reads,_,flags=counts()
    assert(invoked==1 and reads==1 and flags==0 and log():find("reason=mock_identity"))
end)
test("extension failure uses owned probe error containment",function()
    local probe,queue,log=fixture({probe_options={inspect_job=function()error("extension failure")end}})
    probe.request();queue[1]();assert(log():find("status=ERROR"));probe.request();assert(#queue==1)
end)
test("extension receives same-job selection only when requested",function()
    local invocation=0
    local probe,queue,log,counts=fixture({unselected=true,probe_options={include_selection=true,
        inspect_job=function(job,api,expired,selected)
            assert(job:IsValid() and type(api.log)=="function" and not expired() and selected==false)
            invocation=invocation+1
            return "OBSERVED","mock_descriptor"
        end}})
    probe.request();queue[1]();local reads,_,flags=counts()
    assert(invocation==1 and reads==1 and flags==1 and log():find("reason=mock_descriptor"))
end)
print(passed .. " owned-job mock tests passed; no native property access verified")
