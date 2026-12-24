"""Read original purchased-individual fixture, independent completed slot and native transcript."""
import json, sys
from pathlib import Path
def profile(p): return json.loads(Path(p).read_text(encoding="utf-8-sig"))["profile"]
a,b=map(profile,sys.argv[1:3])
logs=[json.loads(line.split(" ",1)[1]) for line in Path(sys.argv[3]).read_text().splitlines() if line.startswith("RELIEF_TURN_COST_HOST ")]
assert len(logs)==1 and not logs[0]["failed"] and logs[0]["passed"]>=18
e=logs[0]["evidence"];ra=e["deputy_receipt"];rb=e["first_receipt"];deputy=ra["new_id"];first=rb["new_id"];tag=e["battle_id"];members=e["participant_keys"]
def total(v):return 80*int(v["level"])+int(v['xp']) # this existing seed uses the local 80-XP pet curve
xp={k:total(b["pets"][k])-total(v) for k,v in a["pets"].items()}
checks={
 "original_named_owner":a["created_role"]==b["created_role"] and e["owner_name"]==a["created_role"]["name"],
 "normal_one_reward":b["wins"]==a["wins"]+1 and b["gold"]==a["gold"]+72 and b["claimed"]==a["claimed"]+[tag] and tag not in a["claimed"],
 "only_real_participants":len(members)==len(set(members)) and {deputy,first,"starter"}==set(members),
 "real_two_different_sources":a["pets"][deputy]["type_id"]==a["pets"][first]["type_id"]=="200110" and ra["new_uid"]!=rb["new_uid"] and a["pets"][deputy]["birth6"]["uid"]==b["pets"][deputy]["birth6"]["uid"]==ra["new_uid"] and a["pets"][first]["birth6"]["uid"]==b["pets"][first]["birth6"]["uid"]==rb["new_uid"],
 "deputy_free_first_spent":ra["group"]=="deputy" and ra["owner_turn_spent"] is False and rb["group"]=="first" and rb["owner_turn_spent"] is True and ra["round"]<rb["round"] and ra["physical_slot"]==rb["physical_slot"]=="hero1",
 "one_pool_not_two":all(xp[k]>0 for k in members) and sum(xp[k] for k in members)==40 and xp["hatched_1"]==40 and xp["hatched_2"]==0,
 "same_signup":all((b["pets"][k].get("relief_deputy"),b["pets"][k].get("relief_first_echelon"),b["pets"][k].get("deployed"),b["pets"][k].get("field_slot"))==(v.get("relief_deputy"),v.get("relief_first_echelon"),v.get("deployed"),v.get("field_slot")) for k,v in a["pets"].items()),
 "no_combat_mutation_on_disk":all(k not in b for k in ["last_manual_receipt","frontback_at","change_round"]) and all("physical_slot" not in v for v in b["pets"].values())
}
print(json.dumps({"checks":checks,"xp":xp},ensure_ascii=False));raise SystemExit(0 if all(checks.values()) else 1)
