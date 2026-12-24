"""Read-only checks of the source and finished private slots and native UI transcript."""
import json, pathlib, sys
def load_slot(n):return json.loads(pathlib.Path(sys.argv[n]).read_text())["profile"]
old,new=load_slot(1),load_slot(2)
r=[json.loads(line.split(" ",1)[1]) for line in pathlib.Path(sys.argv[3]).read_text().splitlines() if line.startswith("MANUAL_SPELL_HISTORY_FIELD ")]
assert len(r)==1 and not r[0]["failed"] and r[0]["passed"]>=12
x=r[0]["evidence"]; mp=x["mp"]; hp=x["hp"]
g={"same_existing_role":old["created_role"]==new["created_role"],"genuine_spell_and_recipient":x["spell"]=="6100003" and x["target"] in ["enemy1","enemy2"] and x["name"] in x["first"] and x["name"] in x["second"],"cost_twice_after_two_confirms":mp[0]-mp[1]==mp[2]-mp[3]==150,"target_alive_before_repeat":hp[0]>0 and hp[1]>0 and hp[2]>0,"only_ordinary_settlement":new["claimed"]==old["claimed"]+[x["ticket"]] and new["wins"]==old["wins"]+1 and new["gold"]>old["gold"],"no_target_or_synthetic_grant_in_save":"manual_spell_history" not in new and new["pets"]["starter"]["birth6"]["uid"]==old["pets"]["starter"]["birth6"]["uid"]}
print(json.dumps(g,ensure_ascii=False));raise SystemExit(0 if all(g.values()) else 1)
