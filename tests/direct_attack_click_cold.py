"""Cold-verifies the genuine pre-battle and settled slots against a real viewport host report."""
import json
import pathlib
import sys


def read_slot(n):
    return json.loads(pathlib.Path(sys.argv[n]).read_text(encoding="utf-8"))["profile"]


old, new = read_slot(1), read_slot(2)
lines = [json.loads(s.split(" ", 1)[1]) for s in pathlib.Path(sys.argv[3]).read_text().splitlines() if s.startswith("DIRECT_ATTACK_FIELD ")]
assert len(lines) == 1 and not lines[0]["failed"] and lines[0]["passed"] >= 10
x = lines[0]["evidence"]
old_cages = old.get("capture", {}).get("cages", {})
new_cages = new.get("capture", {}).get("cages", {})
checks = {
    "same_character": old["created_role"] == new["created_role"],
    "same_owned_starter": old["pets"]["starter"]["birth6"]["uid"] == new["pets"]["starter"]["birth6"]["uid"],
    "one_regular_ticket": new["claimed"] == old["claimed"] + [x["ticket"]] and new["wins"] == old["wins"] + 1,
    "gold_only_regular_settlement": x["gold"] == [old["gold"], new["gold"]] and new["gold"] > old["gold"],
    "same_real_target": x["first"] == "hero1" and x["id"] == "enemy1" and x["name"] in x["event"] and (x["after"] < x["before"] or "闪避" in x["event"]),
    "no_capture_side_effect": x["tug_issues"] == 0 and old_cages == new_cages,
}
print(json.dumps(checks, ensure_ascii=False))
raise SystemExit(0 if all(checks.values()) else 1)
