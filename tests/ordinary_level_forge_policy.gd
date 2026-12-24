extends SceneTree
const N=preload("res://game/ordinary_level_forge.gd")
const Book=preload("res://rules/rule_book.gd")
const State=preload("res://game/addition_state.gd")
var cases={}
func _initialize():run.call_deferred()
func override_config(o):
	var f=FileAccess.open(N.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(o));f.close()
func run():
	var h=OS.get_environment("HOME").simplify_path()
	if not h.get_file().begins_with("kx-normal-forge-policy-") or not ProjectSettings.globalize_path(N.LOCAL).begins_with(h+"/") or FileAccess.file_exists(N.LOCAL):quit(2);return
	var rule=N.config();cases.rounding=N.half_remaining(1350,0)==675 and N.half_remaining(675,0)==337 and N.half_remaining(675,1)==338;cases.official_default=rule.weapon_bp==4000 and rule.other_bp==4500 and rule.ball_fraction_bp==500
	for pair in [["invalid_zero",{"weapon_bp":0}],["not_guaranteed",{"other_bp":10000}],["not_over_one_ball",{"ball_fraction_bp":10001}],["noninteger",{"other_bp":5.3}],["unsupported_key",{"drop_gear":true}],["boolean",{"enabled":"yes"}]]:
		override_config(pair[1]);cases[pair[0]]=N.config().is_empty()
	override_config({"weapon_bp":1,"other_bp":9999,"ball_fraction_bp":0,"enabled":false})
	var extreme=N.config();cases.both_bounds=extreme.size()==6 and extreme.weapon_bp==1 and extreme.other_bp==9999 and extreme.ball_fraction_bp==0 and not extreme.enabled
	DirAccess.remove_absolute(ProjectSettings.globalize_path(N.LOCAL));cases.restored=rule==N.config()
	var n=N.new();var b=Book.new();b.values={"level_xp":100};n.setup(b,"")
	var p={"level":149,"xp":99,"inventory":{}}
	var r=n.compensation(p);cases.same_xp_math=r.ok and r.requested==4 and r.accepted==4 and r.level==150 and r.xp==3 and p.xp==99 and p.level==149
	p.level=249;p.xp=98;r=n.compensation(p);cases.cap_partial=r.ok and r.accepted==2 and r.discarded==2 and r.level==250 and r.xp==0
	p.level=250;p.xp=18;r=n.compensation(p);cases.at_cap=r.ok and r.accepted==0 and r.discarded==4 and r.xp==18
	p.level=256;p.xp=12;r=n.compensation(p);cases.legacy_above_cap_untouched=r.ok and r.accepted==0 and r.level==256 and r.xp==12
	p.xp=100;r=n.compensation(p);cases.corrupt_xp_refused=not r.ok
	p.xp=23;p["experience_curve_v1"]={"version":0};cases.corrupt_curve=not n.compensation(p).ok;p.erase("experience_curve_v1")
	p["nursery_training_v1"]={"version":1,"active":true,"level":1,"xp":0};cases.no_diversion=not n.compensation(p).ok
	p.erase("nursery_training_v1");p.local_yuanying={"schema":1};cases.bad_body=not n.compensation(p).ok
	var q={"inventory":{N.MATERIAL:1}};cases.no_unreceipted_stone=n.stock(q)<0 and not n.take(q)
	print("ORDINARY_LEVEL_FORGE_POLICY ",JSON.stringify(cases));quit(1 if false in cases.values() else 0)
