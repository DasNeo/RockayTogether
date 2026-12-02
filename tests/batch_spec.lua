-- Mock-only batch scheduling, failure and lifetime boundary tests.
local module=dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/batch.lua")
local passed=0
local function test(name,fn) fn();passed=passed+1;print("PASS batch "..name) end
local function fixture(options)
    options=options or {};local queue,timers,lines={}, {}, {};local context="outside";local runs=0
    local api={clock=function() return 0 end,log=function(s) lines[#lines+1]=s end,
        schedule=function(fn) queue[#queue+1]=fn;if options.schedule_error then error("schedule failure") end end,
        delay=function(ms,fn) assert(ms==1000 and context=="game");timers[#timers+1]=fn;if options.delay_error then error("delay failure") end end}
    local stages={}
    for i=1,3 do stages[i]={name="stage"..i,run=function(stage_api)
        assert(context=="game");runs=runs+1
        stage_api.schedule(function() assert(context=="game") end)
        if options.throw and i==1 then error("stage failure") end
        if options.logged_error and i==1 then stage_api.log("OWNED_ERROR detail=mock") end
        if options.absent then stage_api.log("OWNED_END status=NO_MANAGER") end
    end} end
    local p=module.new(api,stages)
    local function game(fn) context="game";fn();context="outside" end
    local function delay(fn) context="delay";fn();context="outside" end
    return p,queue,timers,function() return table.concat(lines,"\n") end,game,delay,function() return runs end
end

test("one key runs three stages; delays only dispatch; busy until final",function()
    local p,q,t,log,game,delay,runs=fixture();p.request();p.request();assert(#q==1 and runs()==0 and log():find("BUSY"))
    game(q[1]);assert(runs()==1 and #t==1);delay(t[1]);assert(runs()==1 and #q==2)
    game(q[2]);delay(t[2]);game(q[3]);assert(runs()==3 and log():find("status=COMPLETE"))
    p.request();assert(#q==4)
end)
for _,option in ipairs({"throw","logged_error","schedule_error","delay_error"}) do
    test(option.." stops and disables",function()
        local p,q,t,log,game=fixture({[option]=true});p.request();if q[1] then game(q[1]) end
        assert(log():find("status=ERROR"));local count=#q;p.request();assert(#q==count and log():find("DISABLED"))
        if t[1] then t[1]();assert(#q==count) end
    end)
end
test("absence does not suppress independent later metadata",function()
    local p,q,t,log,game,delay,runs=fixture({absent=true});p.request();game(q[1]);delay(t[1]);game(q[2]);delay(t[2]);game(q[3])
    assert(runs()==3 and log():find("status=COMPLETE"))
end)
test("duplicate stage and timer callbacks are inert, including after next request",function()
    local p,q,t,log,game,delay,runs=fixture();p.request();game(q[1]);game(q[1]);assert(runs()==1 and #t==1)
    delay(t[1]);delay(t[1]);assert(#q==2);game(q[2]);delay(t[2]);game(q[3]);p.request()
    game(q[1]);delay(t[2]);assert(runs()==3 and #q==4)
end)
test("fixed stage limit rejects empty and oversized batches",function()
    assert(not pcall(module.new,{},{}));assert(not pcall(module.new,{},{{},{},{},{},{},{},{}}))
end)
test("a focused failure disables both batch entrypoints", function()
    local queue, lines = {}, {}
    local api = {
        clock = function() return 0 end,
        log = function(line) lines[#lines + 1] = line end,
        schedule = function(callback) queue[#queue + 1] = callback end
    }
    local probe = module.new(api,
        {{name = "full", run = function() error("full stage should stay disabled") end}},
        {{name = "focused", run = function() error("focused stage failed") end}})
    probe.request_focused()
    queue[1]()
    probe.request()
    probe.request_focused()
    assert(#queue == 1)
    assert(lines[#lines - 1] == "DISABLED batch request rejected" and lines[#lines] == lines[#lines - 1])
    assert(table.concat(lines, "\n"):find("status=ERROR"))
end)
print(passed.." batch mock cases passed; native dispatch not simulated")
