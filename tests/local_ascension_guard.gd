extends SceneTree
const Rise=preload("res://game/local_ascension.gd")
var failed=[];var passed=0
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String):
	if ok:passed+=1
	else:failed.append(msg);printerr("LOCAL_ASCENSION_GUARD_FAIL ",msg)
func put(path:String,data:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(data));f.close()
func run():
	var src="";var profile_file=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):profile_file=a.trim_prefix("--profile=")
	var row=Rise.row11(src)
	ck(not row.is_empty() and row.rank==11 and row.gp_limit==1000 and row.raw_recovery==10 and row.hero_req==130 and row.yuan_req==130,"actual original rank11 and mortal GP zero source")
	ck(Rise.row11("/nonexistent").is_empty() and Rise.valid_sha(row.get("sha")),"wrong source fails, original exact digest")
	var cfg=Rise.options();ck(cfg.enabled and cfg.allow_substitute and cfg.retry_on_defeat,"explicit default substitute and defeat retry")
	ck(not Rise.eligibility({},src).ok and Rise.status({}).phase=="mortal","no fictional owner or qualification")
	var p={"created_role":{"version":1,"name":"未成仙","leader":0,"avatar":"player_0001","school_id":1,"starter_type":"402700","opening_mode":"adventure"},"level":129,"gold":0,"wins":0,"claimed":[]}
	var e=Rise.eligibility(p,src)
	ck(e.ok and not e.eligible and e.hero_level==129 and e.yuan_level==0 and e.rank==0,"formal owner below130 and no actual Yuan blocked")
	ck(not Rise.ascend(p,src).ok,"no fake immediate rank from formal mortal")
	var t=Rise.new()
	ck(not t.candidate(p).ok and not t.begin(null,p,"practice",13).ok,"cannot stage arbitrary no-session outcome")
	for bad in [{"allow_substitute":"true"},{"retry_on_defeat":1},{"unknown":true},{"enabled":false,"allow_substitute":true,"retry_on_defeat":true}]:
		put(Rise.ASCEND_OVERRIDE,bad)
		var current=Rise.options()
		ck(current.is_empty() or not current.enabled,"invalid or disabled explicit local policy")
	put(Rise.ASCEND_OVERRIDE,{"allow_substitute":false,"retry_on_defeat":false})
	var c=Rise.options();ck(c.enabled and not c.allow_substitute and not c.retry_on_defeat,"actual configurable local fallback/retry")
	# This is deliberately a corrupted isolated dictionary, not an
	# actual saved or authenticated qualification receipt.
	var malformed=p.duplicate(true);malformed[Rise.KEY]={"schema":Rise.SCHEMA,"owner":Rise.Yuan.owner(p),"phase":"ascended","rank":11,"mode":"original","source_sha":row.get("sha",""),"waves":[],"finished_at":100}
	ck(not Rise.status(malformed).ok and not Rise.ascend(malformed,src).ok,"rank without actual nine records rejects atomically")
	if profile_file!="":
		var before=FileAccess.get_file_as_bytes(profile_file);var q=JSON.parse_string(before.get_string_from_utf8())
		if q is Dictionary and q.get("profile") is Dictionary:
			var actual=q.profile;var ex=Rise.eligibility(actual,src)
			ck(ex.ok and ex.eligible and ex.hero_level>=130 and ex.yuan_level==130 and ex.practice_count>=3,"actual prior genuine qualifying cold profile")
			var low=actual.duplicate(true);low.level=129
			ck(not Rise.eligibility(low,src).eligible,"true profile copy cannot bypass raw hero130")
			var lower=actual.duplicate(true);lower[Rise.Yuan.KEY].level=129
			ck(not Rise.eligibility(lower,src).eligible,"true profile copy cannot bypass raw Yuan130")
			ck(FileAccess.get_file_as_bytes(profile_file)==before,"old true test save untouched")
	print("LOCAL_ASCENSION_GUARD ",JSON.stringify({"passed":passed,"failed":failed,"row":row}));quit(0 if failed.is_empty() else 1)
