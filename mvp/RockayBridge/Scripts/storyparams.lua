-- Story data for RockayBridge (issue #1). Source: ModKit export of the story graphs and the
-- story mission table (docs/modkit-campaign-coop.md Q10, Q12a; experiment 008).
-- Keys are campaign job IDs without the "_MissionID" and "_C" suffixes.
local M = {}

-- C1: out-parameters the story graphs check after the job, set before the apply.
-- Values are what a successful run produces. An unset tag reads as 0, which is the
-- failure branch for "> 0" checks. Choice tags (DragonBetrayal, FoundZangLetter,
-- GoldenBoxTaken, TurncoatCashTaken, BombExploded) are left out on purpose, so they
-- stay 0 as before.
local TARGET_DEAD = { ["MissionData.SmallHit.ASI.TargetDead"] = 1 }

M.OUT_PARAMS = {
    BP_99p_KillEngineer = TARGET_DEAD,
    BP_coc_KhanBirthdayLoud = TARGET_DEAD,
    BP_coc_KhanBirthdayStealth = TARGET_DEAD,
    BP_coc_Turncoat = TARGET_DEAD,
    BP_guide_LoansharkAssassination = TARGET_DEAD,
    BP_guide_InvestigationKillWitness_Highway = TARGET_DEAD,
    BP_snatch_AssassinateBanker = TARGET_DEAD,
    BP_Weaken1_DollarDragon_Assassination = TARGET_DEAD,
    BP_Weaken1_Hielo_Assassination = TARGET_DEAD,
    BP_Weaken1_Khan_Assassination = TARGET_DEAD,
    BP_Weaken2_DollarDragon_Assassination = TARGET_DEAD,
    BP_Weaken2_Hielo_Assassination = TARGET_DEAD,
    BP_Weaken2_Khan_Assassination = TARGET_DEAD,
    BP_Weaken3_DollarDragon_Assassination = TARGET_DEAD,
    BP_Weaken3_Hielo_Assassination = TARGET_DEAD,
    BP_Weaken3_Khan_Assassination = TARGET_DEAD,
    BP_hie_CarStealer = { ["MissionData.SmallHit.CAR.ToriniStolen"] = 1 },
    BP_dds_DragonDogs = { ["MissionData.DDS.DogsSecured"] = 1 },
    BP_99p_99Problems = {
        ["MissionData.99P.ArmyCleared"] = 1,
        ["MissionData.99P.BitchKilled"] = 1,
        ["MissionData.99P.FoundGold"] = 1,
        ["MissionData.99P.RobotsCleared"] = 1,
    },
    -- Copied into 99 Problems as MetaData.99P.BodyguardsDead.1-4.
    BP_99p_EliminateOfficers = {
        ["MissionData.SmallHit.ASI.99OfficersDead.1"] = 1,
        ["MissionData.SmallHit.ASI.99OfficersDead.2"] = 1,
        ["MissionData.SmallHit.ASI.99OfficersDead.3"] = 1,
        ["MissionData.SmallHit.ASI.99OfficersDead.4"] = 1,
    },
    BP_cag_CagnaliFortress = {
        ["MissionData.CAG.CagnaliFortress.AssemblyLineSolved"] = 1,
        ["MissionData.CAG.CagnaliFortress.CagnaliKilled"] = 1,
        ["MissionData.CAG.CagnaliFortress.RobotsDestroyed"] = 1,
    },
    ["BP_ops_ColdStrike-Boat"] = { ["MissionData.OPS.BombSecured"] = 1 },
    ["BP_ops_ColdStrike-Vista"] = { ["MissionData.OPS.BombSecured"] = 1 },
    -- Stored as a graph variable for later Gold Cup jobs; 0 may be an invalid seed.
    ["BP_cup_DepotRecon1-ControlRoom"] = { ["MissionData.CUP.LevelSeed"] = 1 },
}

-- C2: story rows with ReturnedDataProcessingMode=IgnoreLootAndWeapons. The campaign
-- pays nothing for them, so the bridge credits nothing either.
M.ZERO_PAY = {}
for _, id in ipairs({
    "BP_intro_BeachStart-1", "BP_intro_BeachStart-2", "BP_intro_BeachStart-3", "BP_intro_Party",
    "BP_intro_FTUE1", "BP_intro_FTUE2", "BP_intro_FTUE3", "BP_intro_UnderSiege",
    "BP_guide_StrengthenArmy2-Warehouse-IndustrialHarbor", "BP_guide_StrengthenArmy2-Warehouse-IndustrialHighway",
    "BP_guide_StrengthenArmy2-DayCompound", "BP_guide_StrengthenArmy2-NightCompound",
    "BP_guide_StrengthenArmy2-HighWarehouse", "BP_guide_StrengthenArmy2-ArmoredConvoy",
    "BP_guide_StrengthenArmy2-HighwayConvoy",
    "BP_cup_StealExplosives-IndustrialHarbor", "BP_cup_StealExplosives-IndustrialHighway",
    "BP_rvg_khan_GarageHit", "BP_rvg_khan_DestroyStash-Weapon", "BP_rvg_khan_DestroyStash-Coke",
    "BP_rvg_hielo_BeachHit", "BP_rvg_hielo_Van-Cash1", "BP_rvg_hielo_Van-Cash2", "BP_rvg_hielo_Warehouse",
    "BP_rvg_hielo_Van-Diamond", "BP_cag_RobotWasteland",
}) do M.ZERO_PAY[id] = true end

-- Campaign job ID as the runtime reports it -> table key.
function M.key(id)
    if id == nil then return nil end
    return (tostring(id):gsub("_C$", ""):gsub("_MissionID$", ""))
end

return M
