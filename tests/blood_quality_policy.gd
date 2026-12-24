extends SceneTree
const Smith=preload("res://game/quality_smith.gd")
const State=preload("res://game/addition_state.gd")
var checks={}
func _initialize():run.call_deferred()
func override_config(o):
	var f=FileAccess.open(Smith.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(o));f.close()
func run():
	var h=OS.get_environment("HOME").simplify_path()
	if not h.get_file().begins_with("kx-blood-policy-") or not ProjectSettings.globalize_path(Smith.LOCAL).begins_with(h+"/") or FileAccess.file_exists(Smith.LOCAL):quit(2);return
	var base=Smith.read_policy();checks.default_blood=base.blood_success_bp==4500 and base.blood_enabled;checks.independent_default=base.blood_failure_xp==10;checks.white_price_unchanged=base.stone_silver==54
	for pair in [["not_negative",{"blood_success_bp":-1}],["not_zero",{"blood_success_bp":0}],["not_guaranteed",{"blood_success_bp":10000}],["not_fraction",{"blood_success_bp":10.2}],["not_string",{"blood_success_bp":"4500"}],["typed_enabled",{"blood_enabled":1}],["unknown",{"failure_xp":40}],["negative_compensation",{"blood_failure_xp":-1}],["fraction_compensation",{"blood_failure_xp":2.5}],["too_high",{"blood_failure_xp":100001}]]:
		override_config(pair[1]);checks[pair[0]]=Smith.read_policy().is_empty()
	override_config({"blood_enabled":false,"blood_success_bp":1});var v=Smith.read_policy();checks.local_min=v.size()==6 and not v.blood_enabled and v.blood_success_bp==1
	override_config({"blood_success_bp":9999});checks.local_max=Smith.read_policy().blood_success_bp==9999
	override_config({"blood_failure_xp":0});checks.reward_disabled=Smith.read_policy().blood_failure_xp==0
	override_config({"blood_failure_xp":100000});checks.reward_max=Smith.read_policy().blood_failure_xp==100000
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Smith.LOCAL));checks.restored=base==Smith.read_policy()
	var s=Smith.new();checks.no_src=not s.blood_source(true);checks.unreceipted=s.blood_stock({"inventory":{State.BLOOD:1}})<0
	var b=preload("res://rules/rule_book.gd").new();b.setup()
	s.book=b;s.policy=Smith.read_policy();b.values.level_xp=100
	var p={"level":249,"xp":98};var proposed=s.fail_experience(p);checks.shared_cap=proposed.ok and proposed.accepted==2 and proposed.discarded==8 and proposed.level==250 and proposed.xp==0
	p.level=250;p.xp=18;proposed=s.fail_experience(p);checks.at_cap=proposed.ok and proposed.accepted==0 and proposed.discarded==10 and proposed.xp==18
	p.level=252;p.xp=17;proposed=s.fail_experience(p);checks.over_cap_kept=proposed.ok and proposed.accepted==0 and proposed.level==252 and proposed.xp==17
	p.level=47;p.xp=91;proposed=s.fail_experience(p);checks.cross_level=proposed.ok and proposed.level==48 and proposed.xp==1 and proposed.accepted==10
	p["experience_curve_v1"]={};checks.bad_curve_refused=not s.fail_experience(p).ok;p.erase("experience_curve_v1")
	p["nursery_training_v1"]={"version":1,"active":true,"level":1,"xp":0};checks.no_breeder_diversion=not s.fail_experience(p).ok;p.erase("nursery_training_v1")
	p["local_yuanying"]={"schema":1};checks.bad_yuan_refused=not s.fail_experience(p).ok
	print("BLOOD_QUALITY_POLICY ",JSON.stringify(checks));quit(1 if false in checks.values() else 0)
