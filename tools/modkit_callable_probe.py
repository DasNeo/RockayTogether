# Lists which native functions are Blueprint-callable (exposed to Unreal Python).
# Run: UE4Editor-Cmd.exe <ModKit>/CrimeBoss/CrimeBoss.uproject -run=pythonscript -script=<this file>
# Output path: env RT_PROBE_OUT (default modkit_callable.txt in the editor working dir).
import unreal, re
names = """ClearCachedCareerSaveData LoadCareer SetMetaData GetOwningTile GetWarTile GetScenario GetUserDifficulty
GetAllyVariation GetFPSMissionID GetFpsMissionsIdsWithSubType GetLobbyVisibilityType GetMissionObjectiveMonetaryValue
GetPLayersSoldiersAmount SetPLayersSoldiersAmount OverridePlayerInventory ForceSwapToPawn SwapToNextPlayer
GetPlayerLoadoutFromAICharacter ServerSetScriptInvulnerable DoesMultiplayerSessionExist GetId InventoryToLoadout
ShowMenuTransition OpenLevel IsThisScreenOnTop Activate LoginUser SaveCareer AddModdedScreenToMenu""".split()
def snake(n):
    s = re.sub(r'(?<=[a-z0-9])([A-Z])', r'_\1', n)
    s = re.sub(r'(?<=[A-Z])([A-Z][a-z])', r'_\1', s)
    return s.lower()
found = {n: [] for n in names}
for attr in dir(unreal):
    c = getattr(unreal, attr, None)
    if not isinstance(c, type) or not issubclass(c, unreal.Object):
        continue
    members = c.__dict__
    for n in names:
        for cand in (snake(n), n):
            if cand in members:
                found[n].append(attr)
lines = ["%s: %s" % (n, ",".join(sorted(set(v))) or "NOT EXPOSED") for n, v in found.items()]
open(r"" + __import__("os").environ.get("RT_PROBE_OUT", "modkit_callable.txt") + "", "w").write("\n".join(lines))
