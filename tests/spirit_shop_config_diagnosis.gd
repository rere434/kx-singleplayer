extends SceneTree
const M=preload("res://game/local_spirit_shop.gd")
func _initialize():
	if not OS.get_environment("HOME").get_file().begins_with("kx-spirit-config-diagnosis-") or FileAccess.file_exists("user://local_spirit_shop.local.json"):quit(2);return
	var path="user://local_spirit_shop.local.json";var passed=0;var failed=[]
	var cfg=M.config_result()
	if cfg.ok and M.config().award==12:passed+=1
	else:failed.append("base")
	for c in [[{"award":100001},"award"],[{"daily_cap":1000001},"daily_cap"],[{"award":200,"daily_cap":100},"不能大于"],[{"chance_pct":3.5},"整数"],[{"alien_field":1},"未支持字段"],[{"enabled":"yes"},"true或false"]]:
		var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(c[0]));f.close()
		var model=M.new();var r=M.config_result()
		if not r.ok and M.config().is_empty() and not model.prepare("") and model.why.contains(c[1]) and model.goods.is_empty():passed+=1
		else:failed.append(str(c))
	var file=FileAccess.open(path,FileAccess.WRITE);file.store_string('{"award":1000,"daily_cap":1000000,"chance_pct":100}');file.close()
	if M.config_result().ok and M.config().award==1000 and M.config().daily_cap==1000000:passed+=1
	else:failed.append("valid adjusted parameters")
	print("SPIRIT_CONFIG_DIAG ",JSON.stringify({"passed":passed,"failed":failed}));quit(0 if failed.is_empty() else 1)
