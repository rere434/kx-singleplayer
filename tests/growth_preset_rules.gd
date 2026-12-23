extends SceneTree
var n=0;var failed=[]
func ck(q:bool,s:String):
	n+=1;if not q:failed.append(s);printerr(s)
func _initialize()->void:
	var path="";for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var g=preload("res://game/hero_growth.gd").new();var result=g.prepare(path,13)
	if not result.ok:printerr(result);quit(1);return
	var ids=[[106,124,108,109,103],[104,118,116,101,102],[117,122,105,124,121],[108,103,115,109],[106,124,105,103],[106,124,105,103]]
	var birth=preload("res://game/role_creation.gd")
	for i in range(1,7):
		var plans=g.plans_for(i)
		ck(plans.map(func(v):return v.id)==ids[i-1] and plans[0].recommended,"verified source IDs school "+str(i))
		var p={"level":13,"created_role":{"version":1,"name":"春风","leader":1,"avatar":"player_0003","school_id":i,"starter_type":birth.TYPE_BY_SCHOOL[i]}}
		ck(not g.preview(p,"enable",{"school":1 if i!=1 else 2}).ok,"refuse foreign template before opt in")
		g.at_birth(p);p.level=14;var v=g.status(p)
		ck(v.enabled and v.school==i and v.mode=="auto" and v.reserve==0 and v.earned==2 and g._sum(v.alloc)==2 and g._sum(v.fixed)==3,"named auto grants exact earned points")
		g.at_birth(p);ck(g.status(p).bonus==v.bonus,"repeated startup cannot reset growth")
		var manual=g.preview(p,"mode",{"mode":"manual"}).next_profile;manual.level=16
		var old=g.status(manual);var snapshot=manual.duplicate(true)
		for entry in plans:
			var q=g.preview(manual,"preset",{"scheme":entry.id})
			ck(q.ok and q.view.reserve==0 and g._sum(q.view.alloc)==6 and q.view.fixed==old.fixed and q.view.alloc==add(old.alloc,g._split(4,entry.weights)) and manual==snapshot,"commit changes only unspent: "+str(entry.id))
		for invalid in [null,999,-4,"105",102.5,true]:
			ck(not g.preview(manual,"preset",{"scheme":invalid}).ok,"reject nonmember/malformed ID")
		var other=101 if 101 not in ids[i-1] else 103
		ck(not g.preview(manual,"preset",{"scheme":other}).ok,"foreign valid human scheme blocked")
	var legacy={"level":16,"flag":"untouched"};var old=g.preview(legacy,"enable",{"school":2,"mode":"manual"}).next_profile
	ck(not g.status(legacy).enabled and legacy.size()==2,"legacy demo not silently migrated")
	var named=old.duplicate(true);named.created_role={"version":1,"name":"旧侠","leader":1,"avatar":"player_0003","school_id":1,"starter_type":birth.TYPE_BY_SCHOOL[1]}
	ck(g.status(named).legacy_template and g.status(named).school==2 and g.status(named).reserve==6,"active pre-existing named template/points preserved")
	var bad={"level":14,"created_role":{"school_id":2}};g.at_birth(bad);ck(not bad.has("hero_training") and not g.status(bad).ok,"bad role fails closed")
	for strval in ["99","103,106","103,103","103,bad"]:
		ck(g._plans({"SuggestConfig":"106","ConfigTypes":strval},{"ConfigIndex106":{"ManualConfig":"700030","Name":"攻敏型"},"ConfigIndex103":{"ManualConfig":"100000","Name":"全攻型"}}).is_empty(),"invalid list closes presets only")
	ck(g.signature==JSON.stringify([g.rules,g.total,g.group]).sha256_text(),"no alteration of v1 saved source fingerprint")
	print("GROWTH_PRESET_RULES ",JSON.stringify({"checks":n,"failures":failed}));quit(0 if failed.is_empty() else 1)
func add(a:Array,b:Array)->Array:
	var out=[];for i in 5:out.append(a[i]+b[i])
	return out
