extends SceneTree
const Higher=preload("res://game/local_immortal_progression.gd")
const Rank=preload("res://game/ascension_authority.gd")
const GP=preload("res://game/god_power.gd")
const Points=preload("res://game/immortal_points.gd")
var n=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String):
	if v:n+=1
	else:errors.append(t);printerr("IMMORTAL_OPTIN_FAIL ",t)
func run():
	var src="";var ready_f="";var pending_f="";var done_f=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--ready="):ready_f=a.trim_prefix("--ready=")
		if a.begins_with("--pending="):pending_f=a.trim_prefix("--pending=")
		if a.begins_with("--done="):done_f=a.trim_prefix("--done=")
	var bytes=[FileAccess.get_file_as_bytes(ready_f),FileAccess.get_file_as_bytes(pending_f),FileAccess.get_file_as_bytes(done_f)]
	var p=JSON.parse_string(bytes[0].get_string_from_utf8()).profile;var pending=JSON.parse_string(bytes[1].get_string_from_utf8()).profile;var done=JSON.parse_string(bytes[2].get_string_from_utf8()).profile
	var model=Higher.new()
	ck(not Higher.config().allow_local and model.prepare(src).ok,"default original strict but sources available")
	var e=model.eligibility(p)
	ck(e.ok and not e.local_allowed and not e.qualified and e.level_ok and e.points_ok and not model.open(p,"green","practice").ok,"legal original next levels/points do not enable local alternative silently")
	ck(Rank.effective_status(done,src).rank==16 and GP.authority(done,src).cap==1611 and not model.eligibility(done).local_allowed,"already earned actual completed rank and original cap survive local mode disabled")
	ck(not model.eligibility(pending).qualified and pending.has(Higher.KEY),"pending receipts held, disabled route does not erase")
	var f=FileAccess.open(Higher.OVER,FileAccess.WRITE);f.store_string('{"allow_local":true,"repeat_same_day":true,"collect_slots":6}');f.close()
	ck(model.prepare(src).ok and model.eligibility(p).qualified and model.open(p,"green","practice").ok and not model.open(p,"green","original").ok,"explicit local opt-in enables only real substitute")
	ck(model.state(pending,model.eligibility(pending)).ok,"restore prior exact settings resumes genuine pending stage")
	ck(FileAccess.get_file_as_bytes(ready_f)==bytes[0] and FileAccess.get_file_as_bytes(pending_f)==bytes[1] and FileAccess.get_file_as_bytes(done_f)==bytes[2],"all three genuine source saves unchanged")
	print("IMMORTAL_LOCAL_OPTIN ",JSON.stringify({"passed":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
