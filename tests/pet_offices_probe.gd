extends SceneTree
const Office=preload("res://game/pet_offices.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
func _initialize()->void:
	var src=OS.get_cmdline_user_args()[0];var births=Birth.new();var r=births.open(src);var o=Office.new();var ok=o.load_original(src,births)
	var count=0
	for id in o.rows:
		for sid in o.rows[id]:count+=o.rows[id][sid].size()
	print(JSON.stringify({"ok":ok,"issue":o.issue,"roles":o.rows.size(),"names":o.names,"count":count,"invalid":o.invalid_rows,"positions":o.positions.size(),"admitted":o.admitted,"births":r.get("ok",false)}))
	quit(0 if ok and count==2387 and o.rows.size()==23 and o.invalid_rows==["104/401700/99"] and o.positions.size()==23 and o.admitted.size()==21 else 1)
