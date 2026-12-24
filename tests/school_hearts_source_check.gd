extends SceneTree
const S=preload("res://quests/school_hearts/source.gd")
const P=preload("res://game/egg_package.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size() not in [1,2]:quit(3);return
	var school=3
	if a.size()==2:
		if not a[1].begins_with("--school=") or a[1].get_slice("=",1) not in ["1","2","3","4","5","6"]:quit(3);return
		school=int(a[1].get_slice("=",1))
	var t=S.new();var started=Time.get_ticks_msec();var ok=t.prepare(a[0],"",school);var elapsed=Time.get_ticks_msec()-started
	var b=Birth.new();var bs=b.open(a[0],"");var model=P.source(a[0],b,true) if bs.ok else null
	var out=t.review();out["ms"]=elapsed;out["egg_rows"]=model.heart_rows if model!=null else {};out["full_original_map_available"]=t.checks.size()==2
	print("SCHOOL_HEARTS_SOURCE ",JSON.stringify(out));quit(0 if ok and model!=null and model.heart_rows.size()==2 and t.checks.size()==2 else 2)
