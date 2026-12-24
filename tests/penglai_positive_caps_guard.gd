extends "res://tests/original_vital_ranks_guard.gd"
const Pos=preload("res://game/penglai_positive_caps.gd")
func run():
	var source="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=B.new();b.setup();b.load_school_training(source);var m=b.school_training
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json"))) if cache!="" else {}
	for j in 2:
		var id=Pos.POSITIVE[j];ck(m.rank_limit(id)==12 and m.rank_problem(id)=="","12 individually checked ranks "+id)
		for i in 12:
			var r=m.rank_row(id,i+1)
			if r.is_empty():ck(false,"missing grade "+id+":"+str(i+1));continue
			ck(r.rank==i+1 and r.source_mp==Pos.COSTS[j][i] and r.level==Pos.LEVELS[j][i] and r.gp_cost==0 and not r.learned_immortal and r.required_god_rank==0,"true ordinary source "+id+":"+str(i))
			ck(r.percent==Model.PC[1][i] and r.turns==Model.CAP[i] and r.targets==Model.CAP[i] and r.scope==("max_hp" if j==0 else "max_mp"),"true target/duration/pct")
			ck(r.status_group==("magic600_2" if j==0 else "magic601_2") and r.tick_group=="NULL" and r.route_proof.groups.size()>1,"native state vs null tick")
			if fx.get("routes",{}).has(id+":"+str(i+1)):ck(Model.exact_route(r.route_proof,fx.routes[id+":"+str(i+1)]),"matching native media")
			ck(m.tuition(id,i+1)==(m.cfg.fees[id] if i==0 else 18+(i-1)*5),"local tuition not fabricated original XP")
		ck(m.rank_row(id,13).is_empty(),"never beyond source grades")
	var h=OS.get_environment("HOME").get_file()
	if h.begins_with("kx-m55-caps-"):
		var f=FileAccess.open(Pos.POVER,FileAccess.WRITE);f.store_string('{"upgrade":[42,7]}');f.close()
		ck(m.rank_row(Pos.POSITIVE[0],11).is_empty(),"pending stale configuration cannot be used")
		var newer=B.new();newer.setup();newer.load_school_training(source)
		ck(newer.school_training.tuition(Pos.POSITIVE[1],12)==112,"editable cost independent of raw MP")
		f=FileAccess.open(Pos.POVER,FileAccess.WRITE);f.store_string('{"enabled":false}');f.close()
		var off=B.new();off.setup();off.load_school_training(source)
		ck(off.school_training.rank_row(Pos.POSITIVE[1],1).get("cost")==96 and off.school_training.rank_row(Pos.POSITIVE[1],2).is_empty(),"verified legacy I independent; no downgrade presented as II")
	print("PENGLAI_POSITIVE_GUARD ",JSON.stringify({"passed":good,"failures":failures}));quit(0 if failures.is_empty() else 1)
