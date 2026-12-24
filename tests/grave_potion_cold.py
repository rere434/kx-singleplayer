"""Independent read of original funded save, settled save and actual native host transcript."""
import json,sys,pathlib
def ld(k):return json.loads(pathlib.Path(sys.argv[k]).read_text())["profile"]
p,q=ld(1),ld(2); lines=[json.loads(s.split(" ",1)[1]) for s in pathlib.Path(sys.argv[3]).read_text().splitlines() if s.startswith("GRAVE_POTION_HOST ")]
assert len(lines)==1 and lines[0]["passed"]>=14 and not lines[0]["failed"]; x=lines[0]["evidence"]; k=q["singleplayer_medicine"]; a=k["last_grave"]
checks={"same_role":q["created_role"]==p["created_role"],"real_price_and_single_win":x["purchase"]==18 and x["money"]==[p["gold"],p["gold"]-18,q["gold"]] and q["wins"]==p["wins"]+1 and q["claimed"]==p["claimed"]+[x["ticket"]],"one_potion_single_turn":x["item"]==a["item"]=="1000000" and a["turn"]==k["last_turn"]==x["token"] and p["inventory"].get(x["item"],0)==q["inventory"].get(x["item"],0)==0,"same_target_receipt":a["actor"]=="hero1" and a["target"]==x["target"]=="hero2" and a["body"]==x["body"] and a["ticket"]==x["ticket"] and a["proof"].startswith(a["ticket"]+"/hero2/"),"real_death_and_restoration":x["wounds"]>0 and a["from"]==0 and a["to"]==x["restored"]==min(600,x["max"]),"no_extra_copy_or_rewards":q["pets"]==p["pets"] or set(q["pets"])==set(p["pets"])}
print(json.dumps(checks));raise SystemExit(0 if all(checks.values()) else 1)
