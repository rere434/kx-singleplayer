"""Read two real slots and the native game transcript; does not write files."""
import json,sys
from pathlib import Path
a,b=(json.loads(Path(p).read_text(encoding="utf-8-sig"))["profile"] for p in sys.argv[1:3])
rows=[json.loads(s.split(" ",1)[1]) for s in Path(sys.argv[3]).read_text().splitlines() if s.startswith("FRONTBACK_HOST ")]
assert len(rows)==1 and rows[0]["passed"]>=16 and not rows[0]["failed"]
r=rows[0]["evidence"];tag=r["battle_id"];pk=r["pet_id"]
g={"same_owner":a["created_role"]==b["created_role"],"one_won":b["wins"]==a["wins"]+1 and r["wins"]==[a["wins"],b["wins"]],"one_new_ticket":tag not in a["claimed"] and b["claimed"]==a["claimed"]+[tag],"real_reward":r["gold"]==[a["gold"],b["gold"]] and b["gold"]>a["gold"],"same_pet_uid":a["pets"][pk]["birth6"]["uid"]==b["pets"][pk]["birth6"]["uid"]==r["uid"],"pair_and_actual_damage":r["owner_original"]==r["pet_now"] and r["pet_original"]==r["owner_now"] and r["ordinary_damage_to_owner"]>0 and len(set(r["pet_hp_during_hit"]))==1,"no_overnight_seat":all(k not in b for k in ("frontback_opts","frontback_at","physical_slot","paired_rows")) and all("physical_slot" not in v for v in b["pets"].values())}
print(json.dumps(g,ensure_ascii=False));sys.exit(0 if all(g.values()) else 1)
