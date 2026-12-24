"""Independently reopen actual default-click food/eggs slots. Do not write inputs."""
import copy,json,sys
from pathlib import Path
mode=sys.argv[1]
a,b,log=map(Path,sys.argv[2:])
x,y=[json.loads(p.read_text())["profile"] for p in (a,b)]
r=json.loads(next(s.split(" ",1)[1] for s in log.read_text().splitlines() if s.startswith("PET_FAST_UI_HOST ")))
if mode=="food-observer":
    # Older real test feed session completed both transactions. The original
    # final comparison did not include pre-existing automatic observation.
    # Validate the real disk backup between transactions and final without
    # replaying, altering, or manufacturing any success result.
    mid=json.loads(Path(str(b)+".bak").read_text())["profile"];key="starter";ledger="local_person_achievements";items=["2020283","8003030"]
    def exact_change(pre,post,item,add_ledger):
        allowed=copy.deepcopy(pre)
        if allowed["inventory"].pop(item)!=1:return False
        allowed["pets"][key]=post["pets"][key]
        if add_ledger:allowed[ledger]=post[ledger]
        return allowed==post
    def pet_change(before,after,levels,food_total,crystals,delta):
        attrs=copy.deepcopy(before["attrs"]);attrs["hp"]+=18*levels;attrs["atk"]+=3*levels
        p=copy.deepcopy(before);p["attrs"]=attrs;p["level"]=before["level"]+levels;p["xp"]=before["xp"]+delta-80*levels
        p["pet_feed_daily"]["total"]+=food_total;p["pet_feed_daily"]["crystals"]+=crystals
        return p==after
    d=y[ledger];v=[r["mode"]=="food",r["passed"]==11 and r["failed"]==["same real UID and unchanged player/wallet/wins/other pets"],
        ledger not in x,d==mid[ledger],d["remainder"]==0 and len(d["records"])==3,
        all(v["state"]=="ready" and v["claimed"]==v["points"]==v["xp"]==0 for v in d["records"].values()),
        exact_change(x,mid,items[0],True),exact_change(mid,y,items[1],False),
        pet_change(x["pets"][key],mid["pets"][key],2,1,1,120),
        pet_change(mid["pets"][key],y["pets"][key],1,1,0,80),
        x["gold"]==mid["gold"]==y["gold"],x["wins"]==mid["wins"]==y["wins"],
        x["pets"][key]["birth6"]==mid["pets"][key]["birth6"]==y["pets"][key]["birth6"]]
    print("PET_FAST_UI_COLD food-legacy-observer",sum(map(bool,v)),"/",len(v),"both actual transaction snapshots, no payout or new battle",all(v))
    sys.exit(not all(v))
e=r["evidence"]
v=[mode==r["mode"] and not r["failed"],x["wins"]==y["wins"]==e["wins"],x["gold"]==y["gold"]==e["gold"]]
if mode=="food":
    k=e["key"];uid=e["uid"];z=copy.deepcopy(x)
    for item in ("2020283","8003030"):
        v.append(z["inventory"].pop(item)==1 and item not in y["inventory"])
    old=x["pets"][k];new=y["pets"][k];z["pets"][k]=new
    if e.get("legacy_unclaimed_observer") and "local_person_achievements" not in x:
        d=y["local_person_achievements"];v.append(d["remainder"]==0 and all(j["state"]=="ready" and j["claimed"]==j["points"]==j["xp"]==0 for j in d["records"].values()));z["local_person_achievements"]=d
    daily=new["pet_feed_daily"];before=e["before_daily"]
    v.extend([x["pets"][k]["birth6"]==new["birth6"],new["birth6"]["uid"]==uid,
              daily==e["after_daily"],daily["uid"]==uid,daily["total"]==before["total"]+2,
              daily["crystals"]==before["crystals"]+1 and e["crystal_xp"]>0 and e["ball_xp"]>0,
              set(old)==set(new),{k:w for k,w in old.items() if k not in {"xp","level","attrs","pet_feed_daily"}}=={k:w for k,w in new.items() if k not in {"xp","level","attrs","pet_feed_daily"}},y==z])
elif mode=="eggs":
    born=e["old_uid"];key=e["old_id"];slot=e["old_slot"];f="family_incubator_v1";p="local_native_egg_packages";j="local_pet_journal"
    old=x[f]["slots"][slot];now=y[f]["slots"];new_ids=e["new_ids"];new_uids=e["new_uids"];item="10100800";z=copy.deepcopy(x)
    z["inventory"].pop(item);z["pets"][key]=old["pet"];z[f]=y[f];z[p]=y[p];z[j]=y[j]
    old_rc=x[p]["receipts"];new_rc=y[p]["receipts"];old_seen=x[j]["individuals"];new_seen=y[j]["individuals"];old_j=x[j]["seen"];new_j=y[j]["seen"]
    if "capture" not in x:
        # Genuine collect attaches an empty legacy roster ledger; never a catch.
        mid=json.loads(Path(str(b)+".bak").read_text())["profile"];empty={"version":1,"serial":0,"cages":{}}
        v.append(y.get("capture")==mid.get("capture")==empty);z["capture"]=empty
    v.extend([len(now)==2,old["pet"]["birth6"]["uid"]==born,y["pets"][key]==old["pet"],
              old["pet"]["deployed"]==False,x["inventory"][item]==2 and item not in y["inventory"],
              sorted(v["id"] for v in now.values())==sorted(new_ids),sorted(v["pet"]["birth6"]["uid"] for v in now.values())==sorted(new_uids),
              len(set(new_ids+[key]))==3 and len(set(new_uids+[born]))==3,
              all(v["pet"]["birth6"]["acquired"]["egg_item_id"]==item for v in now.values()),
              y[f]["rev"]==x[f]["rev"]+2 and y[f]["owner"]==x[f]["owner"],
              all(new_rc.get(k)==value for k,value in old_rc.items()) and len(new_rc)==len(old_rc)+2,
              all(new_rc[v["id"].split("_",1)[1]]=={"egg":item,"uid":v["pet"]["birth6"]["uid"],"binding":v["fingerprint"]} for v in now.values()),
              y[p]["started"][item]==x[p]["started"][item]+2,
              set(new_seen).issubset(set(old_seen)|{born}) and all(value==new_seen.get(k) for k,value in old_seen.items()) and new_j==old_j,
              new_seen[born]["released"]==True and new_seen[born]["key"]==key,
              y["local_spirit_shop"]==x["local_spirit_shop"] and y["local_spirit_egg_purchases"]==x["local_spirit_egg_purchases"],y==z])
else:
    raise ValueError("food or eggs required")
print("PET_FAST_UI_COLD",mode,sum(map(bool,v)),"/",len(v),"exact permitted profile changes",v[-1]);sys.exit(not all(v))
