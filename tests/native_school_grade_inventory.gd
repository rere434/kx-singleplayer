extends SceneTree
const Book=preload("res://rules/rule_book.gd")
func _initialize():call_deferred("run")
func run():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup();var now=Time.get_ticks_msec();var loaded=b.load_school_training(src)
	var result={}
	for k in range(1,7):
		var m=b.school_training if k==2 else b.combat_school_advanced.get(k)
		var courses={}
		if m!=null:
			for id in m.course_ids():
				var lo=m.rank_row(id,1);var limit=0;var gap=""
				if not lo.is_empty():
					limit=1
					if k==2:
						limit=m.rank_limit(id)
						gap=m.rank_problem(id) if limit<12 else ""
					elif m.supports_rank(id):
						var r=m.rank_for(id)
						limit=int(r.limit.get(id,1))
						if "gap" in r:gap=str(r.gap.get(id,""))
						elif "gaps" in r:gap=str(r.gaps.get(id,""))
					if m.rank_row(id,maxi(1,limit)).is_empty():limit=1
				courses[id]={"name":str(lo.get("name","")),"n":limit,"configured":m.visible_ids().has(id),"gap":gap}
		result[str(k)]=courses
	print("ACTUAL_COURSES ",JSON.stringify({"loaded":loaded.ok,"elapsed_ms":Time.get_ticks_msec()-now,"schools":result}));quit(0 if loaded.ok else 1)
