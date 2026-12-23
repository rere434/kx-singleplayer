extends SceneTree
## Read-only JSON audit on an expanded local data root. No path scanning, binary formats, network, or save writes.
func _initialize():
	var p="";var ids=[];var keys=[];var all=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):p=arg.trim_prefix("--asset-root=")
		elif arg.begins_with("--species="):ids.append_array(arg.trim_prefix("--species=").split(",",false))
		elif arg.begins_with("--monster="):keys.append_array(arg.trim_prefix("--monster=").split(",",false))
		elif arg=="--all":all=true
		else:printerr("参数：--asset-root=… [--species=100110,401800|--monster=10052|--all]");quit(2);return
	var q=preload("res://game/wild_evidence.gd").new()
	if not p.is_absolute_path() or not q.load_local(p):printerr(JSON.stringify(q.summary()));quit(1);return
	var monster_rows={};var errors=[]
	for key in keys:
		if not q.monster.has(key) or q.duplicate_m.has(key):errors.append("缺唯一怪物键："+key);continue
		var entry=q.monster[key];monster_rows[key]=entry.duplicate(true)
		if entry.type!="0" and entry.type not in ids:ids.append(entry.type)
	if all:ids=q.species.keys()
	elif ids.is_empty() and keys.is_empty():ids=["300800","412600","100110","401800","211300","200110","300110","422900"]
	var answers={}
	for id in ids:
		answers[id]=q.describe(id)
		if not answers[id].ok:errors.append("无确定物种："+str(id))
	print("KX_WILD_EVIDENCE ",JSON.stringify({"summary":q.summary(),"monster":monster_rows,"by_species":answers,"errors":errors,"notes":"原物种技能关联≠野怪会施放；野怪数值与AI未得到来源。模型、动作是否齐请另做原物种核验。"}));quit(0 if errors.is_empty() else 1)
