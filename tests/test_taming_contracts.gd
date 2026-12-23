extends SceneTree
const T=preload("res://game/taming_contracts.gd")
const Src=preload("res://game/source_encounters.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Cap=preload("res://game/capture_system.gd")
const Disk=preload("res://app/persistence.gd")
const FILE="user://taming-check.json"
var faults:Array=[];var count=0;var permit=true;var rootdir="";var logdata=[]
func check(b:bool,k:String)->bool:
	count+=1
	if not b:faults.append(k);printerr("TAMING_FAIL ",k)
	return b
func end():
	print("TAMING_CONTRACTS ",JSON.stringify({"checks":count,"errors":faults,"verified":logdata}));quit(0 if faults.is_empty() else 1)
func put(v:Dictionary)->Dictionary:
	if not permit:return {"ok":false}
	return Disk.write_json(FILE,v)
func getdisk()->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(FILE))
func fight(s)->Array:
	var events=[]
	for i in 320:
		if s.result!="":break
		var r=s.auto_step()
		if not r.ok:check(false,str(r));break
		events.append_array(r.events)
	return events
func _initialize():run.call_deferred()
func run():
	var path=OS.get_environment("KX_TAMING_TMP")
	if not check(path.is_absolute_path() and path.get_file().begins_with("kx-taming-") and ProjectSettings.globalize_path(FILE).begins_with(path+"/") and not FileAccess.file_exists(FILE),"isolate all saves"):end();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):rootdir=a.trim_prefix("--asset-root=")
	var pool=Src.new();var book=Book.new();var logic=T.new()
	if not check(book.setup().ok and pool.load_local(rootdir).ok,"real source present"):end();return
	var g=Growth.new().setup(book);var p=g.new_profile();var cap=Cap.new();check(cap.attach_profile(p).ok,"capturing baseline")
	check(not T.new().setup("",pool,book,p,put).ok,"no assets no substitute")
	var ready=logic.setup(rootdir,pool,book,p,put);if not check(ready.ok and logic.table.size()==2,"two independent source chains gated "+str(logic.unavailable)):end();return
	check(not logic.start("200110",1).ok and not logic.record_win().ok and not logic.claim("401800").ok,"cannot self-award or claim another species")
	put(p)
	for id in T.TYPE_LOOK:
		var current=T.new();current.setup(rootdir,pool,book,p,put)
		var before=p.duplicate(true);var other="401800" if id=="100110" else "100110"
		check(current.start(id,55741).ok and not current.start(other,5).ok and not current.record_win().ok,"only explicit fresh real battle "+id)
		check(current.sim.units.enemy1.source_type==id and current.avatars.enemy1=="monster_"+T.TYPE_LOOK[id],"native selected enemy "+id)
		var ev=fight(current.sim);if not check(current.sim.result=="win" and ev.size()>0,"genuine win "+id):end();return
		check(not g.claim_reward(p,current.sim.snapshot()).ok and p==before,"commission gives no ordinary reward")
		permit=false;check(current.record_win().code=="disk" and current.state(id)=="new" and current.sim!=null and p==before,"failed win commit retryable")
		permit=true;check(current.record_win().ok and current.sim==null and current.state(id)=="won" and p.capture.cages==before.capture.cages,"successful win persisted but unclaimed")
		p=getdisk();current=T.new();check(current.setup(rootdir,pool,book,p,put).ok and current.state(id)=="won","disk resume unclaimed")
		# Full cage, not a substitute for a victory. Use a temporary copy with legal local specimens only.
		var full=p.duplicate(true);var fullcap=Cap.new();fullcap.attach_profile(full)
		for j in int(fullcap.cfg.local.cage_capacity):full.capture.cages["full_"+str(j)]={"battle_id":"t","pet":fullcap.cfg.local.pet.duplicate(true)}
		var trial=T.new();trial.setup(rootdir,pool,book,full,put);check(trial.claim(id).code=="full" and trial.state(id)=="won","full cage retains entitlement")
		var raw=FileAccess.get_file_as_bytes(FILE);permit=false;check(current.claim(id).code=="disk" and current.state(id)=="won" and FileAccess.get_file_as_bytes(FILE)==raw,"failed claim no pet or disk changes")
		permit=true;var r=current.claim(id);if not check(r.ok and current.state(id)=="claimed","successful capture "+id):end();return
		var kid=r.pet_id;check(p.capture.cages.has(kid) and not p.pets.has(kid) and not current.claim(id).ok and not current.start(id,4).ok,"only one cage and no repeated win/claim")
		p=getdisk();cap=Cap.new();cap.attach_profile(p)
		check(cap.release_cage(p,kid).ok and not cap.release_cage(p,kid).ok and not p.pets[kid].deployed and p.pets[kid].origin=="local_taming_contract","source-tagged roster cannot directly replace a member")
		check(not cap.deploy(p,kid).ok and cap.recall(p,Cap.formation(p).pet2.id).ok and cap.deploy(p,kid).ok and Cap.formation(p).pet2.id==kid,"requires free seat then deployment")
		put(p);p=getdisk();var pet=p.pets[kid];var s=Sim.new().setup(book);s.start(p,1881)
		check(s.units.pet2.source_type==id and s.units.pet2.source_appearance=="monster_"+T.TYPE_LOOK[id] and s.units.pet2.atk==pet.attrs.atk and s.units.pet2.skills==[T.SKILL],"normal deployment: real species, model, learned moves and individual stats")
		var es=fight(s);var cast=false;var hit=false
		for e in es:
			if e.actor=="pet2" and e.skill==T.SKILL:
				if e.kind=="cast":cast=true
				if e.kind=="damage" and e.amount>0:hit=true
		check(s.result=="win" and cast and hit,"normal deployed pet actually casts and damages")
		var prev=int(pet.xp);check(g.claim_reward(p,s.snapshot()).ok and not g.claim_reward(p,s.snapshot()).ok and int(pet.xp)==prev+int(book.values.pet_xp),"true battle grants owned pet XP only once")
		s.start(p,1234);fight(s);check(g.claim_reward(p,s.snapshot()).ok and pet.level==10 and pet.attrs.atk>int(current.cfg.types[id].local.atk),"two victories grow level and ATK")
		put(p);logdata.append({"type":id,"appearance":s.units.pet2.source_appearance,"casts":cast,"hp":pet.attrs.hp,"atk":pet.attrs.atk,"level":pet.level,"cage":kid})
	check(p[T.BOOK_KEY].records.size()==2 and p.capture.serial==2 and p.pets.size()==5,"two unswapped actual saved species with unique serials")
	var forged=p.pets["captured_2"].duplicate(true);forged.avatar="monster_400";check(T.battle_pet(forged).is_empty(),"invalid variant cannot load skills or foreign model")
	var bad=p.duplicate(true);bad[T.BOOK_KEY].records["000"]={"phase":"won","receipt":"X"};check(not T.new().setup(rootdir,pool,book,bad,put).ok,"invalid save refused, no overwrite")
	end()
