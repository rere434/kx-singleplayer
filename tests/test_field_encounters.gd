extends SceneTree
const Field=preload("res://game/field_encounters.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
var n=0;var failed=[];var receipts=[]
func ck(ok:bool,label_:String):
	n+=1;if not ok:failed.append(label_);printerr("FIELD_FAIL ",label_)
func _initialize():
	var source="";for v in OS.get_cmdline_user_args():
		if v.begins_with("--asset-root="):source=v.trim_prefix("--asset-root=")
	var f=Field.new();var loaded=f.load_local(source)
	if not loaded.ok:printerr("no source ",loaded);quit(1);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var profile=g.new_profile();var first=profile.duplicate(true)
	var expected={"bamboo":["骨将军","凤凰"],"southgate":["海狮","酋长"],"hou-pk01":["孙悟空","火云老道"],"5topure05-01":["小死神","晶天使"]}
	var moves={"bamboo":[["6101360"],["6100003"]],"southgate":[["6101360"],["6101360"]],"hou-pk01":[[],[]],"5topure05-01":[[],[]]}
	var ids={}
	for map_id in expected:
		var x=f.make_battle(b,profile,map_id,71)
		if not ck_ok(x.ok,"real roster "+map_id):continue
		var s=x.sim
		ck(x.names==expected[map_id] and s.units.enemy1.name==expected[map_id][0] and s.units.enemy2.name==expected[map_id][1],"actual source names "+map_id)
		ck([s.units.enemy1.skills,s.units.enemy2.skills]==moves[map_id],"no undocumented copied skill "+map_id)
		ck(x.types==[s.units.enemy1.source_type,s.units.enemy2.source_type] and x.looks==[s.units.enemy1.source_appearance,s.units.enemy2.source_appearance],"exact appearance & ID "+map_id)
		ck(x.mode=="ordinary" and s.battle_id!="" and not ids.has(s.battle_id),"unique ordinary receipt");ids[s.battle_id]=true
		if map_id=="bamboo":
			var baseline=Sim.new().setup(b);baseline.start(profile,71)
			ck(baseline.units==s.units and baseline.order==s.order and baseline.actor==s.actor,"entire baseline (all actors + turn order) preserved")
		var actions=0;var enemy_casts=[]
		while s.result=="" and actions<300:
			var who=s.actor;var result=s.auto_step();actions+=1
			if who.begins_with("enemy"):
				for e in result.get("events",[]):
					if not e.skill in enemy_casts:enemy_casts.append(e.skill)
		ck(s.result=="win","normal source battle can win")
		var p=profile.duplicate(true);var win=g.claim_reward(p,s.snapshot())
		ck(win.ok and p.wins==1 and p.gold==72 and p.xp==45 and not g.claim_reward(p,s.snapshot()).ok,"ordinary reward exactly once")
		ck(profile==first and b.encounter.units[4].source_type=="300800" and b.encounter.units[5].source_type=="412600","templates/profile isolated")
		receipts.append([map_id,x.names,x.types,x.looks,actions,enemy_casts])
	var practice=f.registry.make_battle(b,profile,["100110","401800"],71)
	ck(practice.ok and practice.sim.battle_id=="" and practice.mode=="sparring","sparring factory still no receipt despite same monsters")
	ck(not f.inspect("bogus").ok and not f.inspect("bamboo",true).ok,"view-only and invalid quest map never permit paid encounters")
	ck(f.inspect("southgate",true).types==f.BASE and f.inspect("5topure05-01",true).types==f.BASE,"explicit quest exclusively preserves original baseline")
	var raw=JSON.parse_string(FileAccess.get_file_as_string(Field.CFG));var valid=raw.duplicate(true)
	var x=f.configure(raw,{"maps":{"southgate":{"types":["211300","412600"],"stat_percent":80}}})
	var revised=f.make_battle(b,profile,"southgate",71);ck(x.ok and revised.ok and revised.names==["孙悟空","凤凰"] and revised.sim.units.enemy1.max_hp==1056,"legitimate local override targets only existing species and stats")
	for patch in [{"maps":{"bamboo":{"types":["300800","300800"]}}},{"maps":{"foo":{"types":["300800","412600"]}}},{"maps":{"bamboo":{"types":["399999","412600"]}}},{"maps":{"bamboo":{"stat_percent":74}}},{"maps":{"bamboo":{"stat_percent":150.5}}},{"maps":{"bamboo":{"stat_percent":"100"}}},{"maps":{"bamboo":{"gives_gold":999}}},{"maps":{}}]:
		ck(not f.configure(raw,patch).ok and not f.make_battle(b,profile,"bamboo").ok,"bad policy denied without fallback")
	f.configure(valid)
	f.registry.rows.erase("422900");f.registry.skipped["422900"]="缺少已经核对骨骼的必需动作：hit"
	ck(not f.inspect("5topure05-01").ok and f.inspect("5topure05-01").message.contains("422900") and f.inspect("5topure05-01").message.contains("hit") and f.inspect("southgate").ok,"one unusable species blocks only dependent map, with useful reason")
	f.map_files["hou-pk01"]=false;ck(not f.make_battle(b,profile,"hou-pk01").ok,"missing map cannot start combat")
	print("FIELD_FORMATIONS ",JSON.stringify({"checks":n,"failed":failed,"plays":receipts}));quit(0 if failed.is_empty() else 1)
func ck_ok(ok:bool,s:String)->bool:ck(ok,s);return ok
