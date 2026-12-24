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
	var base=Smith.read_policy();checks.default_blood=base.blood_success_bp==4500 and base.blood_enabled;checks.white_price_unchanged=base.stone_silver==54
	for pair in [["not_negative",{"blood_success_bp":-1}],["not_zero",{"blood_success_bp":0}],["not_guaranteed",{"blood_success_bp":10000}],["not_fraction",{"blood_success_bp":10.2}],["not_string",{"blood_success_bp":"4500"}],["typed_enabled",{"blood_enabled":1}],["unknown",{"failure_xp":40}]]:
		override_config(pair[1]);checks[pair[0]]=Smith.read_policy().is_empty()
	override_config({"blood_enabled":false,"blood_success_bp":1});var v=Smith.read_policy();checks.local_min=v.size()==5 and not v.blood_enabled and v.blood_success_bp==1
	override_config({"blood_success_bp":9999});checks.local_max=Smith.read_policy().blood_success_bp==9999
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Smith.LOCAL));checks.restored=base==Smith.read_policy()
	var s=Smith.new();checks.no_src=not s.blood_source(true);checks.unreceipted=s.blood_stock({"inventory":{State.BLOOD:1}})<0
	print("BLOOD_QUALITY_POLICY ",JSON.stringify(checks));quit(1 if false in checks.values() else 0)
