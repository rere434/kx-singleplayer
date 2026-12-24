extends SceneTree
## Read-only cross-integration verification using the privately earned rank19 receipt.
const Rank=preload("res://game/ascension_authority.gd")
const GP=preload("res://game/god_power.gd")
const Points=preload("res://game/immortal_points.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Record=preload("res://game/immortal_progress_record.gd")
var n=0
var fails=[]
func _initialize():call_deferred("run")
func ck(ok:bool,name:String):
	if ok:n+=1
	else:fails.append(name)
func run():
	var source=""
	var f=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):f=a.trim_prefix("--profile=")
	var bytes=FileAccess.get_file_as_bytes(f)
	if bytes.is_empty():
		push_error("Private, genuinely earned rank19 fixture required.")
		quit(2);return
	var z=JSON.parse_string(bytes.get_string_from_utf8())
	if not z is Dictionary or not z.get("profile") is Dictionary:
		quit(2);return
	var p=z.profile
	var a=Rank.effective_status(p,source)
	var g=GP.authority(p,source)
	var gp=GP.ledger(p,g)
	var pt=Points.status(p,source)
	var y=Yuan.status(p)
	ck(a.get("ok",false) and a.get("rank",0)==19 and a.history.size()==8,"actual full earned history")
	ck(g.get("rank",0)==19 and g.get("cap",0)==2144 and not gp.is_empty(),"original authority and existing resource balance")
	ck(pt.get("ok",false) and pt.get("remaining",-1)==0 and y.get("ok",false) and y.data.level==170,"actual independent 20 points, yuan170")
	ck(p.get("wins")==32 and Rank.training_cap(p,source)==170,"actual ordinary progress and upper cap")
	if a.get("ok",false) and a.history.size()==8:
		for i in range(5,8):
			var h=a.history[i]
			var expect=12+i
			var earned=0
			for r in h.collections:earned+=int(r.earned)
			ck(h.new_rank==expect and h.collections.size()==7 and earned==40 and h.stone_cost==40,"actual stone chain "+str(expect))
			ck(h.trial.foes.size()==7+i-5 and h.trial.difficulty.target==expect and Record.difficulty_valid(h.trial.difficulty,h.trial.foes),"actual frozen alternative trial "+str(expect))
			ck(h.token_item==Record.BANNERS[expect] and h.route=="historical_banner","actual consumed named banner "+str(expect))
		var bad=p.duplicate(true)
		bad[Record.KEY].history[5].trial.difficulty.hp_base=1
		ck(not Rank.effective_status(bad,source).ok,"altered actual receipt rejected")
	ck(FileAccess.get_file_as_bytes(f)==bytes,"read-only exact fixture bytes")
	print("UPPER_IMMORTAL_ACTUAL_READBACK ",JSON.stringify({"passed":n,"failures":fails,"rank":a.get("rank"),"former":gp}))
	quit(0 if fails.is_empty() else 1)
