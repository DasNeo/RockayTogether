-- Mock-only identity wrapper contract. All symbols supplied by source constants.
local module=dofile("poc/01_runtime_access/RockayTogetherPOC01/Scripts/identity.lua")
local passed=0
local function test(name,fn) fn();passed=passed+1;print("PASS identity "..name) end
local function fixture(options)
    options=options or {};local lines={};local struct_reads,id_reads=0,0
    local function object(path)
        return {IsValid=function() return true end,GetFullName=function() return path end}
    end
    local function fname(s) return {ToString=function() return s end} end
    local id=object("BlueprintGeneratedClass /Mock/MissionID.MissionID_C")
    id.IsClass=function() return not options.not_class end
    id.IsChildOf=function(_,base) assert(base:GetFullName()=="Class /Script/PaybackDefinitions.META_MissionID");return not options.wrong_base end
    local function mapped(name, fields)
        fields.type=function() return "UScriptStruct" end
        fields.IsValid=function() return true end
        fields.IsMappedToObject=function() return true end
        fields.IsMappedToProperty=function() return true end
        fields.GetProperty=function() return {GetFName=function() return fname(name) end} end
        return fields
    end
    local loot=mapped(options.loot_mapping or "SelectedLoot",{TagName={ToString=function()
            if options.expire_after_loot then options.expired=true end
            return options.loot_name or "None"
        end}})
    local tile_tag=mapped(options.tile_tag_mapping or "OwningTileTag",{TagName={ToString=function()
            if options.expire_after_tile_tag then options.expired=true end
            return options.tile_tag or "Tile.Centre"
        end}})
    local tile=mapped(options.tile_mapping or "MissionOnTileInfo",{
        OwningTileTag=tile_tag,TilePositionIndex=options.tile_index or 2,
        IsRandomEvent=options.tile_random or false
    })
    local fields={Difficulty=1,UserDifficulty=2,GangsterTier=3,SWATTier=4,WantedStars=5,
        CurrentIntelMultiplier=1.25,SelectedLoot=loot,MissionOnTileInfo=tile}
    local save=setmetatable({
        type=function() return options.wrong_wrapper and "UObject" or "UScriptStruct" end,
        IsValid=function() return not options.invalid_struct end,
        IsMappedToObject=function() return not options.unmapped end,
        IsMappedToProperty=function() return not options.no_property end,
        GetProperty=function()return {GetFName=function()return fname(options.wrong_mapping and "Other" or "m_MoneyMakingMissionSave")end}end
    },{__index=function(_,key)
        if key~="MissionID" then
            assert(options.selected==true and fields[key]~=nil)
            if options.bad_field==key then return options.bad_value end
            return fields[key]
        end
        id_reads=id_reads+1
        if options.id_error then error("struct field failure") end
        if options.null_id then return nil end
        return id
    end})
    local job={IsValid=function() return not options.dead_job end,
        IsA=function() return not options.other_job end,
        GetPropertyValue=function(_,key)
            assert(key=="m_MoneyMakingMissionSave");struct_reads=struct_reads+1
            if options.struct_error then error("struct read failure") end
            return save
        end}
    local api={log=function(s)lines[#lines+1]=s end,find=function(path)
        if options.missing_class then return nil end
        local class=object("Class "..path)
        class.ForEachProperty=function(_,callback)
            local property={GetFName=function()return fname(options.missing_field and "Other" or "m_MoneyMakingMissionSave")end,
                GetClass=function()return {GetFName=function()return fname(options.wrong_field and "IntProperty" or "StructProperty")end}end}
            assert(callback(property)~=false)
        end
        return class
    end}
    return function() return module.capture(job,api,function()return options.expired or false end,options.selected) end,
        function()return struct_reads,id_reads,table.concat(lines,"\n")end
end
test("mapped struct inherited ID returns a subclass UClass, no UObject getter on struct",function()
    local run,counts=fixture();local status=run();local reads,ids,log=counts();assert(status=="OBSERVED" and reads==1 and ids==1 and log:find("IDENTITY_ID"))
end)
for _,option in ipairs({"missing_class","missing_field","wrong_field","wrong_wrapper","invalid_struct","unmapped","no_property","not_class","wrong_base","wrong_mapping","dead_job","struct_error","id_error"})do
    test(option.." rejects explicitly",function()
        local run,counts=fixture({[option]=true});assert(not pcall(run));local reads,ids=counts()
        if option=="missing_class" or option=="missing_field" or option=="wrong_field" or option=="dead_job" then assert(reads==0 and ids==0) end
        if option=="wrong_wrapper" or option=="invalid_struct" or option=="unmapped" or option=="no_property" or option=="wrong_mapping" then assert(ids==0) end
    end)
end
for _,pair in ipairs({{"other_job","UNSUPPORTED_JOB"},{"expired","PARTIAL"},{"null_id","NO_MISSION_ID"}}) do
    test(pair[1].." is explicit partial capability",function()
        local run=fixture({[pair[1]]=true});assert(run()==pair[2])
    end)
end
test("selected job emits all scalar fields and null for None loot",function()
    local run,counts=fixture({selected=true});assert(run()=="OBSERVED")
    local _,_,log=counts()
    local json='{"schema":1,"definition_path":"/Mock/MissionID.MissionID_C","scenario_difficulty":1,' ..
        '"user_difficulty":2,"gangster_tier":3,"swat_tier":4,"wanted_stars":5,' ..
        '"intel_multiplier":1.25,"selected_loot_tag":null}'
    assert(log:find("MISSION_JSON "..json,1,true))
end)
test("selected job emits the mapped loot tag",function()
    local run,counts=fixture({selected=true,loot_name="Loot.Ordinary"});assert(run()=="OBSERVED")
    local _,_,log=counts();assert(log:find('"selected_loot_tag":"Loot.Ordinary"',1,true))
end)
test("unselected job leaves descriptor fields unread",function()
    local run,counts=fixture({selected=false});assert(run()=="OBSERVED")
    local _,_,log=counts();assert(log:find("IDENTITY_ID") and log:find("MISSION_DESCRIPTOR_SKIPPED"))
    assert(not log:find("MISSION_JSON") and not log:find("MISSION_TILE_JSON"))
end)
for _,options in ipairs({
    {bad_field="Difficulty",bad_value=256}, {bad_field="WantedStars",bad_value=2147483648},
    {bad_field="CurrentIntelMultiplier",bad_value=0/0}, {loot_mapping="Other"}, {loot_name='Loot."unsafe"'}
}) do
    test("rejects invalid descriptor value for "..(options.bad_field or "SelectedLoot"),function()
        options.selected=true
        local run,counts=fixture(options);assert(not pcall(run))
        local _,_,log=counts();assert(not log:find("MISSION_JSON"))
    end)
end
test("budget expiry after loot read suppresses descriptor JSON",function()
    local run,counts=fixture({selected=true,expire_after_loot=true});local status,reason=run()
    assert(status=="PARTIAL" and reason=="mission_descriptor_soft_budget_after_SelectedLoot_name")
    local _,_,log=counts();assert(not log:find("MISSION_JSON"))
end)
test("tile JSON correlates to definition and preserves null tag, position and boolean",function()
    local run,counts=fixture({selected=true,tile_tag="None",tile_index=-1,tile_random=true})
    assert(run()=="OBSERVED")
    local _,_,log=counts()
    assert(log:find('MISSION_TILE_JSON {"schema":1,"definition_path":"/Mock/MissionID.MissionID_C",' ..
        '"tile_tag":null,"tile_position_index":-1,"is_random_event":true}',1,true))
end)
test("tile mapping, tag, index and flag errors suppress tile JSON",function()
    for _,options in ipairs({
        {tile_mapping="Other"},{tile_tag_mapping="Other"},{tile_tag="Bad Tag"},
        {tile_index=2147483648},{tile_random=1}
    }) do
        options.selected=true
        local run,counts=fixture(options);assert(not pcall(run))
        local _,_,log=counts();assert(log:find("MISSION_JSON") and not log:find("MISSION_TILE_JSON"))
    end
end)
test("tile budget preserves completed mission descriptor and suppresses tile row",function()
    local run,counts=fixture({selected=true,expire_after_tile_tag=true});local status,reason=run()
    assert(status=="PARTIAL" and reason=="mission_descriptor_soft_budget_after_OwningTileTag_name")
    local _,_,log=counts();assert(log:find("MISSION_JSON") and not log:find("MISSION_TILE_JSON"))
end)
print(passed.." identity mock cases passed; native struct access not verified")
