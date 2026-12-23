extends "res://tests/penglai_ranks.gd"
const Cx=preload("res://game/penglai_upper.gd")
func verify_source_route(row:Dictionary)->Dictionary:
	var groups=[]
	for side in [["strAtkEffect","attack","caster"],["strGScreenEffect","hit","screen"],["strHitEffect","hit","target"]]:
		groups.append({"field":side[0],"phase":side[1],"anchor":side[2],"name":row.source_groups[side[2]].to_lower()})
	return {"groups":groups,"actions":row.source_actions.duplicate(),"sounds":row.source_sounds.duplicate()}
func run():
	var src="";var manifest={}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--asset-root="):src=s.trim_prefix("--asset-root=")
		if s.begins_with("--fx-cache="):
			var path=s.trim_prefix("--fx-cache=").path_join("effects.json")
			var raw=JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
			if raw is Dictionary:manifest=raw.get("routes",{})
	if not ck(ProjectSettings.globalize_path("user://").begins_with(OS.get_environment("HOME")+"/") and OS.get_environment("HOME").get_file().begins_with("kx-penglai-"),"isolated profile/policy test"):end();return
	var b=B.new();var m=C.new();b.setup();b.school_training=m
	var result=m.load_source(src)
	if not ck(result.ok and m.upper.limit.get("200005")==12 and m.upper.limit.get("200022")==12,"all 24 independent school ranks proved"):print(result);print(m.upper.problems);end();return
	var p={"level":115,"gold":10000,"created_role":{"version":1,"school_id":2,"name":"丹云","avatar":"player_0003","leader":1,"starter_type":"402600"}}
	var samples={};var fake=p.duplicate(true);fake.level=13
	for rk in range(1,13):
		for id in C.IDS:
			var q=m.quote(p,id);if not ck(q.ok and m.commit(p,q.token,save).ok,"sequential purchase with its prerequisites "+id+"/"+str(rk)):end();return
		if rk<3:continue
		var sim=Sim.new().setup(b);sim.start(p,77)
		for uid in ["hero1","hero2","pet1","pet2"]:
			if sim.units.has(uid):sim.units[uid].hp=20
		var sample={}
		for id in C.IDS:
			var row=m.current_row(p,id);var original=m.rank_row(id,rk);var mp=sim.units.hero1.mp
			ck(row.rank==rk and row.level==(2 if id=="200022" else 5)+(rk-1)*10 and row.prerequisite==id+("%02d"%(rk-1)),"independent stated gate at "+id+"/"+str(rk))
			force(sim,"hero1");var h=sim.act(id,"hero1");if not ck(h.ok and h.events[0].rank==rk and h.events[0].presentation_rank==rk and h.events[0].amount==row.cost and sim.units.hero1.mp==mp-int(row.cost),"MP and rank in a live turn"):end();return
			var cast=h.events[0];var route=verify_source_route(row)
			ck(Cx.cache_matches(cast,route),"matching exact original route")
			if not manifest.is_empty():ck(Cx.cache_matches(cast,manifest.get(id+":"+str(rk),{})),"actual external prepared route "+id+"/"+str(rk))
			var wrong=route.duplicate(true);wrong.groups[0].name="magic_zl_discharge"
			ck(not Cx.cache_matches(cast,wrong) and not Cx.cache_matches(cast,{}),"rank-one materials or absent route cannot play for high tier")
			wrong=route.duplicate(true);wrong.actions.uAtkAction="999";ck(not Cx.cache_matches(cast,wrong),"wrong actor motion rejected")
			wrong=route.duplicate(true);wrong.sounds.attack="sound/unrelated.wav";ck(not Cx.cache_matches(cast,wrong),"wrong audio route rejected")
			if id=="200022":
				var heals=h.events.filter(func(x):return x.kind=="heal");ck(heals.size()==mini(4,row.targets),"three/four receivers; no invented 5th unit")
				for ev in heals:ck(ev.amount==roundi(sim.units[ev.target].max_hp*row.percent*.01),"original high grade restores correct fraction")
			else:
				var buffs=h.events.filter(func(x):return x.kind=="buff");ck(buffs.size()==mini(4,row.targets),"actual target count")
				ck(sim.units.hero1.penglai_guardians==row.turns and sim.units.hero1.penglai_guardians_pct==row.percent,"cast on self starts full original duration")
				var e=[];sim._apply(e,sim.units.hero1,sim.units.enemy1,"attack",100);ck(e[0].amount==100+row.percent,"actual attack damage")
				for i in range(row.turns):sim._age(sim.units.hero1)
				e=[];sim._apply(e,sim.units.hero1,sim.units.enemy1,"attack",100);ck(e[0].amount==100,"expires exactly on receiver action")
			sample[id]=[row.level,row.cost,row.targets,row.percent,row.turns,original.source_groups.target]
		samples[str(rk)]=sample
	ck(not m.quote(p,"200022").ok and not m.quote(p,"200005").ok and m.granted(JSON.parse_string(JSON.stringify(p)))==C.IDS,"rank12 ceiling and actual JSON read")
	var duplicate=Cx.tracked_sections("[a]\nx=1\n[b]\ny=2\n[a]\nx=2\n[c]\nx=9\nx=7\n[d]\ny=4",["a","b","c","d"])
	ck(not duplicate.has("a") and not duplicate.has("c") and duplicate.has("b") and duplicate.has("d"),"duplicate node or key cannot suppress unrelated ranks")
	m.upper.levels["200022"].erase(12);ck(m.current_row(p,"200022").is_empty(),"missing own rank is not silently downgraded")
	# Materialize only into this test's private tmp home; never write to the source client.
	var local=ProjectSettings.globalize_path("user://upper-source-gap");DirAccess.make_dir_recursive_absolute(local.path_join("ini/sdb_tsv"))
	var copied=true
	for name in ["MagicExplain.ini","SkillTree.ini","sdb_tsv/MagicType.tsv"]:
		if DirAccess.copy_absolute(src.path_join("ini/"+name),local.path_join("ini/"+name))!=OK:copied=false
	if not ck(copied,"created isolated client fixture without touching original source"):end();return
	var file=local.path_join("ini/SkillTree.ini")
	# SkillTree section keys/values are plain ASCII; do not modify MagicExplain or its encoding.
	var bytes=FileAccess.get_file_as_bytes(file);var pat="[20002204]".to_ascii_buffer();var at=-1
	for o in range(bytes.size()-pat.size()+1):
		if bytes[o]==91 and bytes.slice(o,o+pat.size())==pat:at=o;break
	if not ck(at>=0,"located precise external IV tree section"):end();return
	bytes[at+7]=88;var miss=FileAccess.open(file,FileAccess.WRITE);miss.store_buffer(bytes);miss.close()
	var damaged=C.new();var oldmeta=damaged.load_source(local)
	ck(oldmeta.ok and damaged.upper.limit.get("200022")==3 and damaged.upper.limit.get("200005")==12,"missing external heal IV blocks only its IV..XII, not I..III or any buff rank")
	var partial=p.duplicate(true);partial[C.KEY].known["200022"]=3
	ck(damaged.current_row(partial,"200022").get("rank")==3 and not damaged.check(partial,"200022").ok and damaged.granted(p)==["200005"],"higher saved ranks never cast as III; genuinely learned III alone remains usable")
	var f=FileAccess.open(Cx.FILE,FileAccess.WRITE);f.store_string('{"pricing":{"200022":[7,3],"200005":[11,4]}}');f.close();m.upper.init_policy();ck(m.tuition("200022",3)==7 and m.tuition("200005",12)==47,"custom cost base and per-grade step")
	f=FileAccess.open(Cx.FILE,FileAccess.WRITE);f.store_string('{"unknown":true}');f.close();m.upper.init_policy();ck(m.tuition("200005",3)==-1 and m.current_row(p,"200005").get("rank")==12,"damaged local fee does not wipe an existing grade")
	f=FileAccess.open(Cx.FILE,FileAccess.WRITE);f.store_string('{"enabled":false}');f.close();m.upper.init_policy();ck(m.tuition("200022",3)==-1 and m.tuition("200022",2)==24,"separate upper switch leaves old tuition alone")
	proof=samples;end()
