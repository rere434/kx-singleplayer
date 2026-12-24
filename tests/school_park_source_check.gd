extends SceneTree
const S=preload("res://quests/school_park/source.gd")
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=2 or a[1] not in ["1","2","3","4","5","6"]:quit(3);return
	var t=S.new();var ok=t.prepare(a[0],"",int(a[1]));print("SCHOOL_PARK_SOURCE ",JSON.stringify(t.review()));quit(0 if ok and t.media.get("ready",false) and t.terrain.size()==3 else 2)
