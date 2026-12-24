"""Read two received real save files and their finished play receipt. Never writes or synthesizes a balance."""
import argparse
import json
from pathlib import Path

def verify(start, end, transcript):
    def profile(p):
        return json.loads(Path(p).read_text(encoding="utf-8-sig"))["profile"]
    a,b=profile(start),profile(end)
    lines=Path(transcript).read_text(encoding="utf-8",errors="strict").splitlines()
    receipts=[json.loads(x.split(" ",1)[1]) for x in lines if x.startswith("ACTIVE_PROTECT_HOST ")]
    assert len(receipts)==1
    r=receipts[0]
    assert not r["failed"] and r["passed"]>=15
    reply=r["evidence"]; ticket=reply["battle_id"]
    # Never accept two copies of the original, a fabricated new slot or a repeated prize.
    checks={
        "same_created_role":a["created_role"]==b["created_role"],
        "original_previous_victories":int(a["wins"])==4,
        "one_settlement":int(b["wins"])-int(a["wins"])==1,
        "actual_novel_battle_id":ticket not in a["claimed"] and b["claimed"]==a["claimed"]+[ticket],
        "observed_money":reply["gold"]==[a["gold"],b["gold"]] and b["gold"]>a["gold"],
        "observed_victories":reply["wins"]==[a["wins"],b["wins"]],
        "same_pet_identity":reply["ward"] in a["pets"] and reply["ward"] in b["pets"] and bool(reply["birth_uid"]) and a["pets"][reply["ward"]]["birth6"]["uid"]==b["pets"][reply["ward"]]["birth6"]["uid"]==reply["birth_uid"],
        "intercepted_by_hero_only":reply["warden"]=="hero1" and reply["actual_damage"]>0 and reply["ward_hp_before_after"][0]==reply["ward_hp_before_after"][1],
        "no_overnight_battle_buff":all(k not in b for k in ["protect_orders","protect_offer","protect_config"]),
    }
    return {"passed":sum(checks.values()),"checks":checks}
if __name__=="__main__":
    p=argparse.ArgumentParser()
    for arg in ["start","end","transcript"]:p.add_argument(arg)
    x=p.parse_args();result=verify(x.start,x.end,x.transcript);print(json.dumps(result,ensure_ascii=False));raise SystemExit(not all(result["checks"].values()))
