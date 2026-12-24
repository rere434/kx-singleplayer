"""Exactly one prior paid loyalty item; source profile and actual finished slot read only."""
import copy,json,sys
from pathlib import Path
a,b,log=map(Path,sys.argv[1:])
x,y=[json.loads(p.read_text())["profile"] for p in (a,b)]
r=json.loads(next(s.split(" ",1)[1] for s in log.read_text().splitlines() if s.startswith("PET_CARE_FAST_ACTUAL ")))
e=r["evidence"];key=e["key"];sku=e["stock"];z=copy.deepcopy(x)
v=[not r["failed"] or (r["passed"]==8 and r["failed"]==["all other fields and true identity exact; only normal unclaimed legacy observer allowed"]),z["inventory"].pop(sku)==1,not sku in y["inventory"],
   z["pets"][key]["loyalty"]==80 and y["pets"][key]["loyalty"]==100,
   x["pets"][key]["birth6"]==y["pets"][key]["birth6"] and y["pets"][key]["birth6"]["uid"]==e["uid"],
   x["gold"]==y["gold"]==56,x["wins"]==y["wins"]==2]
z["pets"][key]["loyalty"]=100
if e.get("legacy_unclaimed_observer"):
    d=y["local_person_achievements"]
    v.append("local_person_achievements" not in x and d["remainder"]==0 and all(j["state"]=="ready" and j["claimed"]==j["points"]==j["xp"]==0 for j in d["records"].values()))
    z["local_person_achievements"]=d
    mid=json.loads(Path(str(b)+".bak").read_text())["profile"]
    old=copy.deepcopy(x);old["local_person_achievements"]=d
    v.append(mid==old) # actual prior snapshot still has pill and original loyalty
v.append(y==z)
print("PET_CARE_FAST_COLD",sum(map(bool,v)),"/",len(v),"exact allowed prior pill transaction",v[-1]);sys.exit(not all(v))
