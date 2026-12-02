# Build campaign -> quickplay job map (same FPS level + scenario) from cooked tables.
import sys
src_path = r"C:\Dev\RockayTogether\.local\source-review\001-stock-mission-rows.py"
out_path = sys.argv[2]
src = open(src_path, encoding="utf-8").read()
anchor = 'ids = dependencies["DT_MetaMissionsDatabase.uasset"]'
assert anchor in src
src = src.replace(anchor, '''for _t in ("DT_MetaMissionsDatabase.uasset", "DT_Quick_AllMissionsDatabase.uasset"):
    for _r in tables[_t].values():
        wanted.update(x for x in _r[:2] if x)
''' + anchor, 1)
src += r'''

def _cls(i):
    r = resolutions.get(i)
    if not r: return None
    p = sorted(r)[0]
    return p
meta = tables["DT_MetaMissionsDatabase.uasset"]
quick = tables["DT_Quick_AllMissionsDatabase.uasset"]
qd = details_by_table["DT_Quick_AllMissionsDatabase.uasset"]
md = details_by_table["DT_MetaMissionsDatabase.uasset"]
lines, hit, miss = [], 0, 0
for mk, (mdef, mfps, mscen) in sorted(meta.items()):
    mp = _cls(mdef)
    if not (mp and mfps and mscen): continue
    cands = [(qk, q) for qk, q in quick.items() if q[1] == mfps and q[2] == mscen and _cls(q[0])]
    if not cands:
        miss += 1; continue
    # prefer same district backdrop, then same subtype
    def score(c):
        qk, q = c
        s = 0
        if qd[qk].get("BackdropType") == md[mk].get("BackdropType"): s += 2
        if qd[qk].get("MissionSubtype") == md[mk].get("MissionSubtype"): s += 1
        return -s
    cands.sort(key=score)
    qp = _cls(cands[0][1][0])
    hit += 1
    lines.append('    ["%s"] = "%s",' % (mp.rsplit(".", 1)[1], qp))
with open(out_path, "w", encoding="utf-8") as f:
    f.write("-- Generated from cooked DT_MetaMissionsDatabase / DT_Quick_AllMissionsDatabase:\n")
    f.write("-- campaign mission ID class -> quickplay mission ID class path (same FPS level + scenario).\n")
    f.write("return {\n" + "\n".join(lines) + "\n}\n")
print("JOBMAP mapped", hit, "unmatched", miss)
'''
sys.argv = [src_path, sys.argv[1]]
exec(compile(src, src_path, "exec"), {"__name__": "__main__", "__file__": src_path, "out_path": out_path})
