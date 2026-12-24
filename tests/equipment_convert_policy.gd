extends SceneTree
const Smith=preload("res://game/equipment_convert_smith.gd")
var cases={}
func _initialize():
	run.call_deferred()
func output(p:Dictionary):
	var f=FileAccess.open(Smith.OVER,FileAccess.WRITE)
	if f==null:return false
	f.store_string(JSON.stringify(p));f.close();return true
func run():
	var home=OS.get_environment("HOME").simplify_path()
	if not home.get_file().begins_with("kx-convert-policy-") or not ProjectSettings.globalize_path(Smith.OVER).begins_with(home+"/") or FileAccess.file_exists(Smith.OVER):
		printerr("Requires fresh isolated policy home; aborted without write.");quit(2);return
	var expected=Smith.config()
	cases.default_balanced=expected.get("stone_silver")==54 and expected.get("convert_silver")==0 and expected.get("maximum_rank_after")==12 and expected.get("enabled")==true and expected.get("reset_partial")==false and expected.get("retarget_refine")==true
	for pair in [["ring_type",{"allow_native_ring_variant":1}],["free_stone",{"stone_silver":0}],["fee_frac",{"convert_silver":0.5}],["unknown",{"permit_unverified_ring":true}],["rank_low",{"maximum_rank_after":8}],["rank_high",{"maximum_rank_after":13}],["reset_type",{"reset_partial":1}],["refine_type",{"retarget_refine":"true"}],["bad_enabled",{"enabled":1}]]:
		cases[pair[0]]=output(pair[1]) and Smith.config().is_empty()
	var cfg={"enabled":false,"stone_silver":1,"convert_silver":15,"maximum_rank_after":9,"reset_partial":true,"retarget_refine":false}
	var wrote=output(cfg);var got=Smith.config()
	cases.configurable=wrote and got.size()==7 and got.allow_native_ring_variant==true and got.get("enabled")==false and got.get("stone_silver")==1 and got.get("convert_silver")==15 and got.get("maximum_rank_after")==9 and got.get("reset_partial")==true and got.get("retarget_refine")==false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Smith.OVER))
	cases.restored=Smith.config()==expected
	print("EQUIPMENT_CONVERT_POLICY ",JSON.stringify(cases))
	quit(1 if false in cases.values() else 0)
