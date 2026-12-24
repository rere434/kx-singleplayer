extends "res://quests/cave_patrol/sim.gd"
## Actual living enrolled native enemies only; one task-item receipt per
## different eligible defeated body, capped by the original task demand.
func eligible_ids(s:Dictionary)->Array:
	var out=[]
	for id in ["enemy1","enemy2"]:
		if not _defeated.has(id) or not _enrolled.has(id) or not units.has(id):continue
		var u=units[id]
		if is_same(_enrolled[id],u) and u.get("patrol_template")==s.template and u.get("source_type")==s.type and u.get("source_appearance")==s.body and u.get("name")==s.name and u.side=="enemy" and int(u.hp)==0 and not u.get("summoned",false) and not u.get("is_summon",false):out.append(id)
	return out
