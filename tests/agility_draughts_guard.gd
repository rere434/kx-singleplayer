extends SceneTree
## Controlled copies of an actual earned profile; no claim injected guards are gameplay receipts.
const V=preload("res://game/vital_draughts.gd")
const A=preload("res://game/alchemy.gd")
const Births=preload("res://game/pet_birth_stats.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Follow=preload("res://game/trio_followup_lessons.gd")
const Relief=preload("res://game/pet_relief.gd")
const IDS=["1100045","1100046","1100047","1100048","1100049"]
var checks=0
var errors=[]
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:errors.append(msg);printerr("AGILITY_GUARD_FAIL ",msg)
func put(path:String,text:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(text);f.close()
func _initialize():call_deferred("run")
func run():
	var src="";var prev=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		elif a.begins_with("--profile="):prev=a.trim_prefix("--profile=")
	if src=="" or prev=="" or not FileAccess.file_exists(prev):quit(2);return
	var sha=FileAccess.get_sha256(prev);var real=JSON.parse_string(FileAccess.get_file_as_string(prev)).profile
	var b=Births.new();b.open(src);var v=V.new()
	if not v.load_source(src,b):printerr(v.why);quit(2);return
	var ts=[int(real[V.KEY].last_clock)+2000];var start=int(ts[0]);v.clock=func():return ts[0]
	var noop=func(_x):return {"ok":true}
	ck(v.items.size()==25 and v.cfg.duration_seconds==1800 and v.cfg.agility_duration_seconds==1800,"all five exact actual rows and separate default clocks")
	ck(not v.target(real,"pet/hatched_1").is_empty() and not v.target(real,"yuan").is_empty(),"same real saved individual and own Yuan")
	var dummy_sim=Sim.new().setup(Book.new())
	dummy_sim.round_no=1
	for id in IDS:
		var p=real.duplicate(true);p.inventory[id]=1
		var q=v.quote(p,"hero",id);var old=p.duplicate(true)
		ck(q.ok and not v.commit(p,q.token,func(_c):return {"ok":false}).ok and p==old,"store error unchanged "+id)
		q=v.quote(p,"hero",id)
		if not ck(q.ok and v.commit(p,q.token,noop).ok and not p.inventory.has(id),"single new guard consumption "+id):continue
		var f=V.FACTS[id];var u={"id":"hero1","side":"ally","spd":85,"hp":100,"max_hp":200,"mp":20,"max_mp":30,"atk":17,"def":9}
		var base=u.duplicate(true);var records=v.active_records(p,"hero",start)
		V.apply_unit(u,records,start);V.apply_unit(u,records,start)
		ck(u.spd==85+f[2] and u.hp==base.hp and u.mp==base.mp and u.max_hp==base.max_hp and u.max_mp==base.max_mp and u.atk==base.atk and u.def==base.def,"only speed, no resource or damage layers "+id)
		var events=[];Follow.begin(dummy_sim,events,u,{"charge_speed_pct":30,"charge_flat":130,"charge_mode":"extra","charge_cancel_on_control":false})
		ck(Follow.initiative(u,2)==roundi((85+f[2])*1.3),"existing charge's once-only initiative uses actual treated current speed")
		V.expire_unit(u,start+1799);ck(u.spd==85+f[2],"left valid before deadline")
		V.expire_unit(u,start+1800);V.expire_unit(u,start+1800)
		ck(u.spd==85 and not u.has(V.UNIT) and u.hp==base.hp and u.mp==base.mp and Follow.ready_release(u,2) and Follow.initiative(u,2)==roundi(85*1.3),"expiry exactly once; does not cancel or multiply charge")
	var combo=real.duplicate(true);combo.inventory["1100025"]=1;combo.inventory["1100045"]=1;combo.inventory["1100049"]=1
	var q=v.quote(combo,"hero","1100025");ck(q.ok and v.commit(combo,q.token,noop).ok,"existing HP unchanged mechanism")
	q=v.quote(combo,"hero","1100045");ck(q.ok and v.commit(combo,q.token,noop).ok and combo[V.KEY].targets.hero.size()==2,"independent max HP + spd ledger fields coexist")
	ts[0]+=5;q=v.quote(combo,"hero","1100049");ck(q.ok and v.commit(combo,q.token,noop).ok and combo[V.KEY].targets.hero.spd.item=="1100049" and combo[V.KEY].targets.hero.max_hp.item=="1100025","stronger speed replaces only speed group")
	combo.inventory["1100045"]=1;var frozen=combo.duplicate(true)
	ck(not v.quote(combo,"hero","1100045").ok and combo==frozen,"weaker speed cannot consume or replace")
	q=v.quote(combo,"pet/hatched_1","1100045");ck(q.ok and v.commit(combo,q.token,noop).ok and v.active_records(combo,"pet/hatched_1",ts[0]).spd.amount==100,"UID-bound pet speed independent of stronger owner")
	var wrong=combo.duplicate(true);wrong.pets.copy=wrong.pets.hatched_1.duplicate(true)
	ck(v.target(wrong,"pet/hatched_1").is_empty(),"duplicate claimed individual is refused")
	# Independent disable/duration. Existing cached service must not leak into battle when disabled.
	put(V.LOCAL,'{"duration_seconds":1800,"agility_enabled":false}')
	var view=v.battle_snapshot(combo)
	ck(view.hero.has("max_hp") and not view.hero.has("spd"),"on-disk disabled agility blocks only that stat even on previously loaded service")
	var off=V.new();off.load_source(src,b);off.clock=v.clock
	ck(off.items.size()==20 and off.active_records(combo,"hero",ts[0]).has("max_hp") and not off.active_records(combo,"hero",ts[0]).has("spd"),"old capacities remain playable with speed disabled")
	var alch=A.new();ck(alch.load_local(src,"","").ok and alch.recipes.size()==76 and alch.recipes.has("10605") and not alch.recipes.has("11001"),"disabled agility doesn't mint unusable advanced ingredients or remove old recipes")
	put(V.LOCAL,'{"agility_duration_seconds":3,"duration_seconds":1800}')
	var shorter=V.new();shorter.load_source(src,b);shorter.clock=v.clock
	ck(shorter.active_records(combo,"hero",ts[0]).spd.until==start+1805 and shorter.active_records(combo,"hero",ts[0]).max_hp.until==start+1800,"future speed duration doesn't rewrite already consumed HP or speed")
	combo.inventory["1100046"]=1;q=shorter.quote(combo,"yuan","1100046")
	ck(q.ok and shorter.commit(combo,q.token,noop).ok and combo[V.KEY].targets.yuan.spd.until==int(ts[0])+3,"new Yuan speed uses own clock")
	var rules=Book.new();rules.setup();rules.vital_effects=shorter
	var sim=Sim.new().setup(rules);sim.start(combo,42)
	# Controlled reserve bank fixture from verified owned pet, not an entered/fake pet reward.
	sim.relief=Relief.new();sim.relief.bank={"hatched_1":{"id":"pet1","side":"ally","spd":60,"max_hp":100,"hp":37,"max_mp":44,"mp":9}}
	var stored=sim.relief.bank.hatched_1
	V.apply_unit(stored,shorter.active_records(combo,"pet/hatched_1",ts[0]),ts[0])
	var before=sim.order.duplicate();var original_actor=sim.actor
	ck(stored.spd==160 and sim.units.hero1.spd>500 and sim.vitality_ordered_speed,"existing candidate bank owns only its own temporary speed marker")
	ts[0]=start+1805;sim.expire_vitals()
	ck(stored.spd==60 and stored.hp==37 and stored.mp==9 and not stored.has(V.UNIT) and sim.order==before and sim.actor==original_actor,"reserve expiry preserves saved HP/MP and current round ordering")
	# Copy raw source and alter just one exact row, proving optional chain stops safely.
	var directory=DirAccess.create_temp("kx-agility-source-");directory.make_dir_recursive("ini/sdb_tsv")
	var dest=directory.get_current_dir().path_join("ini/sdb_tsv/ItemType.tsv");var text=FileAccess.get_file_as_string(src.path_join("ini/sdb_tsv/ItemType.tsv"))
	DirAccess.copy_absolute(src.path_join("ini/PrescriptionType.ini"),directory.get_current_dir().path_join("ini/PrescriptionType.ini"))
	DirAccess.copy_absolute(src.path_join("version.dat"),directory.get_current_dir().path_join("version.dat"))
	var lines=[]
	for line in text.split("\n"):lines.append(line.replace("增加100点敏捷","增加101点敏捷") if line.begins_with("1100045\t") else line)
	put(dest,"\n".join(lines))
	ck(alch.load_local(directory.get_current_dir(),"","").ok and alch.recipes.size()==74 and not alch.recipes.has("11005"),"bad foundational native effect blocks all five dependents; other verified families preserved")
	put(V.LOCAL,'{"agility_duration_seconds":1801}')
	ck(not alch.load_local(src,"","").ok or not alch.recipes.has("11001"),"invalid future length cannot authorize a new speed pill")
	ck(FileAccess.get_sha256(prev)==sha,"actual prior M41 save unmodified")
	print("AGILITY_DRAUGHTS_GUARD ",JSON.stringify({"checks":checks,"errors":errors,"prior_sha256":sha}));quit(0 if errors.is_empty() else 1)
