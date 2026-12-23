extends SceneTree
const T=preload("res://game/disaster_trial.gd")
const F=preload("res://game/local_battle_formation.gd")
const B=preload("res://rules/rule_book.gd")
const Pool=preload("res://game/source_encounters.gd")
var checks=0;var failures=[]
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:failures.append(msg);printerr("DISASTER_GUARD_FAIL ",msg)
func _initialize():call_deferred("run")
func put(path:String,d:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func run():
	var source="";var profile_path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--profile="):profile_path=arg.trim_prefix("--profile=")
	var cfg=T.policy()
	ck(cfg.lightning_basis=="max" and cfg.between_waves=="carry" and cfg.enabled,"default real maximum HP and carry")
	ck(T.Source.LIGHTNING==[10,15,20,25,30,35,40,50,65] and T.Source.SOLDIERS==[1,2,3,4,5,5,5,5,5] and T.Source.KINGS==[0,0,0,0,1,2,3,4,4] and T.Source.KING_STARS==[0,0,0,0,10,25,40,55,60],"nine original counts and exact lightning source")
	var first=B.new();first.setup();var prior=first.encounter.duplicate(true)
	ck(F.ids(1).is_empty() and not F.extend(first.encounter,1) and first.encounter==prior,"ordinary one enemy still disallowed")
	ck(F.extend_disaster(first.encounter,1) and first._validate_encounter(first.encounter,first.catalog,1,true).is_empty() and not first._validate_encounter(first.encounter,first.catalog,1).is_empty() and not first.encounter.enemy_auto.has("enemy2"),"one seat only explicit separate contract")
	var t=T.new();var prep=t.prepare(source)
	if not prep.ok:printerr(prep);quit(1);return
	ck(t.verified_rosters.has("practice") and t.verified_rosters.practice.size()==6 and t.source_current("practice"),"real six-body fallback source pin")
	var absent=[]
	for eid in t.source_rows:
		var r=t.source_rows[eid]
		if not r.missing.is_empty():absent.append(eid)
	# This supplied sample lacks all six originals; a different legitimate full
	# root may pass, so do not assert that its missing list must be same forever.
	ck((t.verified_rosters.has("original") and t.source_current("original")) or not t.missing.is_empty(),"original mode only if six original source candidates all verified, otherwise reason")
	if not absent.is_empty():ck(not t.verified_rosters.has("original"),"missing candidate cannot be mislabeled original")
	var counts=[]
	for i in 9:
		var rows=t.wave_roster("practice",i)
		counts.append(rows.size())
		ck(rows.size()==T.slot_count(i) and rows.filter(func(a):return a.kind=="soldier").size()==T.Source.SOLDIERS[i] and rows.filter(func(a):return a.kind=="king").size()==T.Source.KINGS[i] and rows.filter(func(a):return a.kind=="final").size()==(1 if i==8 else 0),"exact wave "+str(i+1))
		for e in rows:
			if e.kind=="soldier":ck(e.look==t.verified_rosters.practice[0].look and e.name==t.verified_rosters.practice[0].name,"real source repeated body (own instance metadata)")
		if rows.size()>1:
			var original=rows[1].name;rows[0].name="private mutation guard"
			ck(rows[1].name==original and t.wave_roster("practice",i)[0].name!="private mutation guard","independent roster seats, no alias mutations")
	ck(counts==[1,2,3,4,6,7,8,9,10],"all nine counts unchanged")
	var names=t.verified_rosters.practice.map(func(r):return r.name)
	ck(not names.any(func(n):return n in ["天兵","多闻天王","广目天王","持国天王","增广天王","托塔天王李靖"]),"fallback uses actual alternate species under actual names")
	var pool=Pool.new();pool.load_local(source);var id=pool.options()[0].type_id
	ck(pool.selection_error([id])!="" and pool.selection_error([id,id])!="" and pool.rows.size()>=2,"ordinary sparring maintains count and distinct-source restrictions")
	var book=B.new();book.setup()
	ck(not t.begin(book,{}, "practice",1).ok and not t.advance().ok,"no nonexistent owner or skipped battles")
	var stamps=t.source_stamps.practice["ini/EudemonType.ini"];var old=stamps[3];stamps[3]="controlled-bad-hash"
	ck(not t.source_current("practice"),"stored source receipt mismatch fail closed; source files unchanged")
	stamps[3]=old
	ck(t.source_current("practice"),"restored private test receipt matches actual source")
	put(T.LOCAL,{"lightning_basis":"current","between_waves":"refill","soldier_hp":27,"king_growth_pct_per_star":0})
	var revised=T.policy();ck(revised.lightning_basis=="current" and revised.between_waves=="refill" and revised.soldier_hp==27 and revised.king_growth_pct_per_star==0,"actual local settings independent")
	for invalid in [{"lightning_basis":"unknown"},{"between_waves":"revive_everyone"},{"soldier_hp":0},{"king_growth_pct_per_star":4},{"waves":[1]}]:
		put(T.LOCAL,invalid);ck(T.policy().is_empty(),"invalid key/value rejected "+str(invalid))
	if profile_path!="":
		var hash=FileAccess.get_sha256(profile_path)
		var actual=JSON.parse_string(FileAccess.get_file_as_string(profile_path))
		var births=preload("res://game/pet_birth_stats.gd").new()
		var bio=births.open(source)
		var holder=B.new();holder.setup();holder.vital_effects.births=births
		if actual is Dictionary and actual.get("profile") is Dictionary and bio.ok:
			var pr=actual.profile;var real=t._actual_team(holder,pr)
			ck(not real.is_empty() and real.pets.size()==2 and real.pets.pet1.uid==pr.pets.starter.birth6.uid and real.pets.pet2.uid==pr.pets.hatched_1.birth6.uid,"latest stricter true UID gate: actual previously earned formal slot read-only")
			var duplicate=pr.duplicate(true);duplicate.pets.hatched_1.birth6.uid=duplicate.pets.starter.birth6.uid
			ck(t._actual_team(holder,duplicate).is_empty() and FileAccess.get_sha256(profile_path)==hash,"duplicate actual UID in independent copy rejected, old real slot bytes intact")
		else:ck(false,"actual read-only previous host QA slot or source couldn't be read")

	print("DISASTER_TRIAL_GUARD ",JSON.stringify({"checks":checks,"failures":failures,"counts":counts,"source_names":names,"original_missing":absent}))
	quit(0 if failures.is_empty() else 1)
