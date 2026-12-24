extends SceneTree
## Real original source/old UID archives, with explicit synthetic combat shells.
## Neither a body model nor a real player stage/payment is invented.
const C=preload("res://game/pet_batch_art_contract.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const A=preload("res://game/pet_arts.gd")
const Batch=preload("res://game/pet_batch_arts.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const DB=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Helper=preload("res://game/native_pet_traits.gd")
const Recovery=preload("res://game/school_recovery.gd")
const Core=preload("res://game/pet_core.gd")
const Civil=preload("res://game/pet_office_civil_effects.gd")
const OLD_IDS=[C.FLOWER,C.WAVE,C.SWEEP,C.SHIELD,C.CLEANSE,C.WOUND]
var checks:=0
var errs=[]
var writes=0
var allow_write=false
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:errs.append(msg);printerr("FAIL ",msg)
	return ok
func done():
	print("PET_BATCH_ARTS_GUARD ",JSON.stringify({"checks":checks,"failed":errs,"controlled":true,"real_account_writes":0,"writer_requests":writes}))
	quit(0 if errs.is_empty() else 1)
func writer(_p:Dictionary)->Dictionary:writes+=1;return {"ok":allow_write}
func row_count(m)->int:
	var n=0
	for id in OLD_IDS:n+=m.grades.get(id,{}).size()
	return n
func make(m,sid:String,n:int,count:int=10):
	var rb=DB.new();rb.setup()
	var s=Sim.new().setup(rb);s.start({},21)
	var u=s.units.pet1;var id=C.SPEC[sid][0];var body="monster_"+C.SPEC[sid][2];var uid="fixture-"+sid
	u.merge({"source_type":sid,"source_appearance":body,"auto_template":"hatched_catalog","birth_source_uid":uid,"source_pet_id":"fixture","attack":400,"atk":400,"hp":5000,"max_hp":5000,"mp":3000,"max_mp":3000,"skills":[id]},true)
	var r=m.grades[id][n].duplicate(true);r.merge({"appearance":body,"species_id":sid,"source_pet_key":"fixture","source_pet_uid":uid,"policy":m.policy.duplicate(true)},true)
	u[C.KEY]=r.duplicate(true);s._pet_rows["fixture"]={id:r}
	var foe=s.units.enemy1.duplicate(true)
	for i in range(1,count+1):
		var key="enemy"+str(i);var v=foe.duplicate(true);v.id=key;v.hp=5000;v.max_hp=5000;v.def=0;v.core_evade=0;s.units[key]=v
	s.order=["pet1","hero1","hero2","pet2"]
	for i in range(1,count+1):s.order.append("enemy"+str(i))
	s.actor="pet1";s.pos=0
	return s
func action_proof(e:Dictionary,r:Dictionary)->bool:
	return e.get("kind")=="cast" and e.get("skill")==r.id and e.get("rank")==r.rank and e.get("source_pet_uid")==r.source_pet_uid and e.get("source_body")==r.appearance and e.get("source_type")==r.species_id and e.get("source_route")==r.route_proof and e.get("mp_cost")==r.cost and e.get("target_count")==e.get("batch_targets",[]).size()
func rng_seed(chance:int,n:int,success:bool)->int:
	var r=RandomNumberGenerator.new()
	for seed in range(1,50000):
		r.seed=seed;var ok=true
		for _i in n:
			if (r.randi_range(1,100)<=chance)!=success:ok=false;break
		if ok:return seed
	return 0
func profile(path:String)->Dictionary:
	var j=JSON.parse_string(FileAccess.get_file_as_string(path));return j.get("profile",{}) if j is Dictionary else {}
func run():
	var args={}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):var n=a.find("=");args[a.substr(2,n-2)]=a.substr(n+1)
	var root_=str(args.get("asset-root",""));var red=str(args.get("red-profile",""));var monkey=str(args.get("monkey-profile",""))
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-batch-arts-") and root_.is_absolute_path() and red.is_absolute_path() and monkey.is_absolute_path(),"isolated root and two genuine archive paths"):done();return
	var art=A.new();art.load_local(root_)
	var m=art.batch
	if not ck(m.species.keys().filter(func(k):return C.SPEC[k][0] in OLD_IDS).size()==7 and OLD_IDS.all(func(k):return m.grades.has(k)) and row_count(m)==54 and art.rows.size()==2 and art.spring.grades.size()==9,"actual seven specific species/six roots/54 ranks, old native grades intact "+str(m.species.keys())+" / "+str(m.grades.keys())):done();return
	for id in OLD_IDS:
		for n in range(1,10):
			var r=m.grades[id][n];var f=C.row(id,n)
			ck(r==f and r.cost==C.FACT[id].mp[n-1] and r.description==C.description(id,n) and r.hits==1,"exact original known grade "+id+"/"+str(n))
	# One common source rejection mechanism exercised against isolated copies.
	var h=Helper.new();h.c.root_path=root_;h.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var egg_items=Batch.egg_items(h)
	ck(C.SPEC.keys().filter(func(k):return C.SPEC[k][0] in OLD_IDS and egg_items.has(C.SPEC[k][3])).size()==7,"seven independently matching actual ordinary ItemType egg rows")
	var pet=h.blob("ini/EudemonType.ini");var need={}
	for id in OLD_IDS:need[id]=true
	var ex=h.sections(h.blob("ini/MagicExplain.ini"),need);var magic=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false);var st=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	var dup=magic.duplicate()
	for ln in magic:
		if ln.begins_with(C.FLOWER+"\t4\t"):dup.append(ln);break
	var blocked=Batch.new();blocked.index(root_,h,pet,ex,dup,st)
	ck(blocked.grades.get(C.FLOWER,{}).size()==3 and row_count(blocked)==48,"one duplicate exact IV locks later grades only for own root")
	var wrong=ex.duplicate(true);wrong[C.CLEANSE].Explain7+="?"
	blocked.index(root_,h,pet,wrong,magic,st)
	ck(blocked.grades.get(C.CLEANSE,{}).size()==6 and row_count(blocked)==51,"conflicting VII explanation locks only that family")
	var changed=st.duplicate()
	for i in changed.size():
		if changed[i].begins_with(C.WOUND+"05\t"):changed[i]=changed[i].replace("治疗效果降低36%","治疗效果降低99%");break
	blocked.index(root_,h,pet,ex,magic,changed)
	ck(blocked.grades.get(C.WOUND,{}).size()==4 and row_count(blocked)==49,"true raw wound state mismatch stops that grade and higher")
	for sid in C.SPEC:
		var id=C.SPEC[sid][0]
		if id not in OLD_IDS:continue
		for n in range(1,10):
			var s=make(m,sid,n);var u=s.units.pet1;var r=s._pet_rows.fixture[id];var target="enemy2" if id in C.DIRECT+[C.WOUND] else "pet1" if id==C.SHIELD else "hero1"
			if id==C.CLEANSE:
				for v in s.units.values():
					if v.side=="ally":v.weak=2
				s.rng.seed=rng_seed(int(r.percent),mini(int(r.targets),4),true)
			var z=s.act(id,target);var picks=mini(int(r.targets),10 if id in C.DIRECT+[C.WOUND] else 4)
			if not ck(z.ok and z.events.size()>0 and action_proof(z.events[0],r) and z.events[0].batch_targets[0]==target and z.events[0].target_count==picks and u.mp==3000-r.cost,"actual controlled cast/source/one MP debit "+sid+"/"+str(n)):continue
			var results=z.events.filter(func(e):return e.get("skill")==id and e.get("kind") in ["damage","buff","debuff","cleanse","resist"])
			ck(results.size()==picks and results.all(func(e):return e.get("rank")==n and e.get("source_pet_uid")==r.source_pet_uid and e.get("target") in z.events[0].batch_targets),"true selected target result per grade "+sid+"/"+str(n))
			if id in C.DIRECT:
				ck(results.all(func(e):return e.kind=="damage" and e.get("requested_damage",0)>0 and e.amount>0),"one real damage application for each living foe, no duplicate media beat")
			elif id==C.CLEANSE:
				ck(results.all(func(e):return e.kind=="cleanse" and e.success and "weak" in e.removed),"actual per-target chance success and known negative removal")
			else:
				ck(results.all(func(e):var active=E.state(s.units[e.target],id);return active.get("rank")==n and active.get("turns")==2 and active.get("percent")==r.percent and e.refreshed),"actual two-turn target state and source-bound rank")
	var s=make(m,"201100",9)
	var r=s._pet_rows.fixture[C.SWEEP];var near=Batch.chosen(s,s.units.pet1,"enemy1",r)
	ck(near.size()==6 and near[0]=="enemy1" and near[1]=="enemy2" and near.count("enemy1")==1,"actual logical nearest five incl no duplicated centre")
	s.units.enemy2.hp=0;ck(not "enemy2" in Batch.chosen(s,s.units.pet1,"enemy1",r),"no corpse in sweep neighbourhood")
	var baseline=s.units.pet1.mp;r.source_pet_uid="wrong"
	ck(s.targets(C.SWEEP).is_empty() and not s.act(C.SWEEP,"enemy1").ok and s.units.pet1.mp==baseline,"wrong source UID fails before cost")
	r.source_pet_uid="fixture-201100";s.units.pet1.source_type="401800"
	ck(not s.act(C.SWEEP,"enemy1").ok and s.units.pet1.mp==baseline,"unrelated owned species cannot borrow skill")
	s=make(m,"100800",9);var z=s.act(C.SHIELD,"pet1");var u=s.units.pet1
	ck(z.ok and E.state(u,C.SHIELD).turns==2 and E.reduce(u,100)==50 and E.reduce(u,100,"periodic")==50,"actual self shield fresh, two scopes and 50%")
	var incoming=[];var hp=int(u.hp);s._apply(incoming,s.units.enemy1,u,"attack",100)
	ck(hp-u.hp==50 and incoming.any(func(e):return e.kind=="damage" and e.get("divine_shield_reduction")==50),"actual direct receiver loses only 50, receipt retains real shield reduction")
	var paid=preload("res://game/paid_pet_guard.gd");u[paid.FLAG]={"pet":u.source_pet_id,"uid":u.birth_source_uid,"coupon":"fixture","active":true,"scope":"reviewed_direct"}
	var owner_hp=int(s.units.hero1.hp);hp=int(u.hp);incoming=[]
	s._apply(incoming,s.units.enemy1,s.units.hero1,"attack",100)
	ck(s.units.hero1.hp==owner_hp and hp-u.hp==50 and incoming.any(func(e):return e.get("kind")=="book_guard_transfer" and e.get("owner_overflow")==0 and e.get("amount")==50),"received shield applies once to real paid guardian, prevented amount never leaks back")
	u.erase(paid.FLAG)
	hp=int(u.hp);u.bleed=1;u.bleed_power=100;u.bleed_from="enemy1";s.order=["hero1","pet1","hero2","pet2"];s.actor="hero1";s.pos=0;incoming=[]
	s._advance(incoming)
	ck(hp-u.hp==50 and incoming.any(func(e):return e.kind=="bleed" and e.amount==50),"actual existing bleed receiver periodic scope reduced once")
	u.weak=2;ck("weak" in Recovery.cleanse(u,true) and not E.state(u,C.SHIELD).is_empty(),"negative cleanse cannot remove positive shield")
	var other=u.duplicate(true);other.birth_source_uid="other-replacement";ck(E.state(other,C.SHIELD).is_empty(),"same seat replacement may not inherit shield")
	s._age(u);ck(E.state(u,C.SHIELD).turns==1,"recipient action ages once")
	s._age(u);ck(E.state(u,C.SHIELD).is_empty() and E.reduce(u,100)==100,"second own turn expires")
	s=make(m,"300200",9);z=s.act(C.WOUND,"enemy2");var victim=s.units.enemy2;victim.hp=4900
	ck(z.ok and E.heal(victim,80)==40 and Civil.heal_amount(s.units.enemy1,victim,400)==100 and Civil.heal_amount(s.units.enemy1,victim,80)==40,"receiving-side normal heal reduction before missing HP cap")
	victim.hp=4500;var events=[]
	Core.heal(s,events,s.units.enemy1,victim,{"id":"6197192","heal_cap":400})
	ck(victim.hp==4700 and events[-1].amount==200,"actual existing core heal consumer is reduced once")
	ck(E.heal(victim,80,"drain")==80 and E.heal(victim,80,"medicine")==80,"default does not equate absorption or item recovery with skill healing")
	var w=E.state(victim,C.WOUND);w.policy.heal_scope="all_living_recovery"
	ck(E.heal(victim,80,"drain")==40 and E.heal(victim,80,"medicine")==40,"explicit broader receiving-heal mode")
	ck("6101358" in Recovery.cleanse(victim,true) and E.state(victim,C.WOUND).is_empty() and E.heal(victim,80)==80,"existing true cleanse removes actual wound only")
	s=make(m,"403000",1);s.rng.seed=rng_seed(50,2,false);s.units.hero1.weak=2;z=s.act(C.CLEANSE,"hero1")
	ck(z.ok and z.events.filter(func(e):return e.kind=="resist" and e.skill==C.CLEANSE).size()==2 and s.units.hero1.weak>0,"real failed chance consumes only true cast; no false cleanse")
	# These two are real previous paid/hatch archives. No new actual purchase or
	# account write; teaching payment below deliberately uses an in-memory writer.
	var ledger=Birth.new()
	if not ck(ledger.open(root_,"").ok,"actual original six-dimensional birth source"):done();return
	for entry in [[red,"hatched_17",C.SHIELD,"100800"],[monkey,"hatched_18",C.CLEANSE,"403000"]]:
		var old=profile(entry[0]);var p=old.duplicate(true);var sha=FileAccess.get_sha256(entry[0])
		var proof=m.owned(p,entry[1],ledger);var q=art.offer(p,entry[1],ledger)
		if not ck(not proof.is_empty() and proof.type==entry[3] and q.ok and q.skill==entry[2] and q.get("batch_rank")==1 and proof.wins==0,"real previous egg+birth+record+I quote "+entry[3]+" "+str(q)):continue
		ck(not FileAccess.file_exists(root_.path_join("c3/monster/"+C.SPEC[entry[3]][2]+"/1.c3")),"actual cloud body missing, not a real deploy/attack")
		allow_write=false
		var b=art.learn(p,q,writer,ledger)
		ck(not b.ok and p==old,"re-read exact original source and writer refusal leaves whole archived clone unchanged")
		allow_write=true
		b=art.learn(p,q,writer,ledger)
		if not ck(b.ok and p.gold==old.gold-q.fee and m.rank_of(p.pets[entry[1]])==1 and m.owned(p,entry[1],ledger).uid==proof.uid and p.pets[entry[1]].attrs==old.pets[entry[1]].attrs and p.wins==old.wins,"controlled candidate I payment only; prior actual owner, no new real account"):continue
		var cold=JSON.parse_string(JSON.stringify(p));ck(m.rank_of(cold.pets[entry[1]])==1 and not art.next_rank(cold,entry[1],ledger).ok and FileAccess.get_sha256(entry[0])==sha,"cold memory candidate, personal 0 wins blocks II, original true archive unchanged")
		print("BATCH_OWNED_PROOF ",JSON.stringify({"type":entry[3],"key":entry[1],"uid":proof.uid,"true_old_sha":sha,"original_gold":old.gold,"quote_fee":q.fee,"controlled":true,"actual_personal_wins":proof.wins,"body_present":false}))
	done()
