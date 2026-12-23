extends SceneTree
const Index=preload("res://game/egg_catalog.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
var fails=[];var n=0
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String):
	n+=1;if not ok:fails.append(msg)
func run():
	var path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):path=arg.trim_prefix("--asset-root=")
	var b=Birth.new();var z=b.open(path,"");var x=Index.new()
	if not z.ok or not x.begin(path,b,["100110","401800","200110"],false):print("EGG_AUDIT_FAIL ",z,x.error);quit(1);return
	var start=Time.get_ticks_msec()
	while x.phase=="index":x.step();await process_frame
	var before=x.summary();ck(before.unique_egg_ids==118 and before.explicit_bridge_rows==32 and before.mapped==32,"actual 5670 sample counts")
	ck(before.states.get("unmapped",0)==86 and before.states.get("missing_model",0)==25 and before.states.get("missing_monster_link",0)==4 and before.states.get("pending_model",0)==3,"separate missing links and absent art")
	x.verify_available()
	while x.pool.phase=="verify":x.step();await process_frame
	var output=x.summary();var models={}
	for id in ["100110","401800","200110"]:
		models[id]=x.detail(id);ck(models[id].get("actions",{}).size()==7,"all original actions for "+id)
	ck(models["100110"].state=="ready" and models["401800"].state=="ready" and models["200110"].state=="ready" and models["200110"].skill_mode=="lesson","three qualified including explicit separate-learning route")
	var prior=b.rows["100110"].fingerprint;b.rows["100110"].fingerprint="stale-ledger"
	var stale=Index.new();stale.begin(path,b,["100110"],false)
	while stale.phase=="index":stale.step()
	ck(stale.detail("100110").is_empty() and stale.entries["10100110"].state=="conflict","stale ledger fingerprint blocked under actual source rescan")
	b.rows["100110"].fingerprint=prior
	print("EGG_AUDIT ",JSON.stringify({"passed":n-fails.size(),"failed":fails,"before":before,"after":output,"models":models,"ms":Time.get_ticks_msec()-start}))
	quit(0 if fails.is_empty() else 1)
