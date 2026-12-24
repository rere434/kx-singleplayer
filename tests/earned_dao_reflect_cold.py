import json,sys
from pathlib import Path
a,b,h=map(Path,sys.argv[1:]);p,q=[json.loads(i.read_text())["profile"] for i in (a,b)];r=json.loads(next(x.split(" ",1)[1] for x in h.read_text().splitlines() if x.startswith("EARNED_DAO_REFLECT_HOST ")));e=r["evidence"];u=e["uid"];s,t=p["pets"]["starter"],q["pets"]["starter"];c=t["local_pet_core"]
v=[not r["failed"],"local_pet_core" not in s and c["points"]==170000 and c["claimed_wins"]==20 and c["house_points"]==0 and c["uid"]==u,s["birth6"]==t["birth6"],p["wins"]+1==q["wins"] and e["ticket"] not in p["claimed"] and q["claimed"].count(e["ticket"])==1,p["local_pet_journal"]["individuals"][u]["wins"]==20 and q["local_pet_journal"]["individuals"][u]["wins"]==21,all(z["uid"]==u and z["range"]=="melee" and z["chance"]==50 and z["pct"]==30 for z in e["records"]),all("earned_dao_reflect" not in v for v in q["pets"].values())]
print("EARNED_DAO_REFLECT_COLD",sum(v),"/",len(v));sys.exit(not all(v))
