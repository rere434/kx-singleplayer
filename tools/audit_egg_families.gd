extends SceneTree
## Local read-only one-shot; default diagnostics never spend or edit saves.
const E=preload("res://game/egg_family_evidence.gd")
const P=preload("res://game/egg_package.gd")
const B=preload("res://game/pet_birth_stats.gd")
const O=preload("res://game/egg_offer_audit.gd")
func _initialize():call_deferred("run")
func run():
	var src="";var book="user://kx_codex/catalog.json"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		elif arg.begins_with("--codex="):book=arg.trim_prefix("--codex=")
		else:print(JSON.stringify({"ok":false,"message":"未知参数"}));quit(2);return
	var b=B.new()
	if not b.open(src,book).ok:print(JSON.stringify({"ok":false,"message":b.message}));quit(1);return
	var m=P.source(src,b,true);var e=E.new();e.prepare(m);var o=O.new()
	if not o.build(O.snapshot(m)):print(JSON.stringify({"ok":false,"message":o.error}));quit(1);return
	var report={};var methods={};var count=0
	for id in o.rows:
		var item=o.rows[id];var good=e.by_egg.get(id,{})
		var why=e.explanations.get(id,"无可付/可持原蛋来源；见source_flags")
		if not good.is_empty():count+=1;methods[good.origin]=int(methods.get(good.origin,0))+1;why=good.basis
		report[id]={"name":item.name,"native_type":item.sid,"native_egg_link":item.link,"family":good.get("family",null),"codex_pid":good.get("pid",null),"family_status":good.get("origin","not_bound"),"family_reason":why,"family_new_admission":not good.is_empty() and e.admission_reason(id)=="","direct_buy":item.buy,"native_spirit_price":item.list_price,"item_spirit_price":item.item_price,"source_flags":item.tags,"body_status":item.art}
	print(JSON.stringify({"ok":true,"source":"5670","book":e.catalog.status,"book_bound":e.catalog.valid,"offered":report.size(),"family_verified":count,"methods":methods,"rows":report}));quit(0)
