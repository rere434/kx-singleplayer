extends "res://tests/earned_dao_counter_rules.gd"
const G=preload("res://game/pet_dao_reflect.gd")
const Sim=preload("res://game/battle_sim.gd")
const Cue=preload("res://fx/dao_reflect_presentation.gd")
func done():
	print("EARNED_DAO_REFLECT_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var src="";var file="";var ranged_file=""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):src=x.trim_prefix("--asset-root=")
		elif x.begins_with("--seed="):file=x.trim_prefix("--seed=")
		elif x.begins_with("--weapon-seed="):ranged_file=x.trim_prefix("--weapon-seed=")
	if not ck(src.is_absolute_path() and FileAccess.file_exists(file),"actual source + earned 20 victory cactus save"):done();return
	var raw=FileAccess.get_file_as_bytes(file);var p=JSON.parse_string(raw.get_string_from_utf8()).profile;var uid=p.pets.starter.birth6.uid
	var b=Book.new();b.setup();var native=b.load_native_traits(src);var birth=Birth.new();birth.open(src);b.attach_egg_source(src,birth);var core=b.pet_core
	ck(native.ok and core.journal_record(p,"starter",p.pets.starter).wins==20 and p.pets.starter.type_id=="402600","actual provenance and 20 individual wins")
	var base=JSON.parse_string(FileAccess.get_file_as_string(G.BASE));var cfg=G.settings()
	ck(cfg.authority=="compendium" and cfg.basis=="settled_hp" and not cfg.allow_lethal_melee,"specific source override defaults")
	for o in [{"authority":"guess"},{"basis":"incoming_raw"},{"returned_mitigation":"round"},{"allow_lethal_melee":2}]:ck(G.config(base,o).is_empty(),"unknown parameter denied")
	var mapping=JSON.parse_string(FileAccess.get_file_as_string(G.REVIEW)).species
	for typ in mapping:
		var rec=mapping[typ]
		for sid in rec.rows:
			var f=rec.rows[sid];var admit={str(int(f.rank))+":"+sid:true};var raw_rows=core.source_plan(typ,int(f.rank)).filter(func(x):return x.id==sid)
			ck(birth.rows.get(typ,{}).get("name")==rec.name and raw_rows.size()==1 and raw_rows[0].effect=="dao_reflect","source matrices verified reviewed particular species stage "+typ+"/"+sid+" "+str([birth.rows.get(typ,{}).get("name"),raw_rows.size()]))
			var choice=G.resolve(sid,typ,rec.name,cfg,admit);ck(choice.chance==f.chance and choice.pct==f.pct and choice.authority=="宝典","actual matching compendium per-skill parameters")
			var native_=G.resolve(sid,typ,rec.name,G.config(base,{"authority":"5670"}),admit);ck(native_.chance==G.NATIVE[sid].chance and native_.authority=="5670","independent original 5670 vs reviewed")
			var strict=G.resolve(sid,typ,rec.name,G.config(base,{"authority":"strict"}),admit);ck(strict.is_empty()==choice.conflict,"strict locks only this conflict, identical ranged survives")
	# Independent previously purchased/owned 431010, actual weapon source record,
	# copied into controlled enemy only to check exact category behavior (not live PvP).
	var ranged_raw=FileAccess.get_file_as_bytes(ranged_file);if not ck(not ranged_raw.is_empty(),"real formerly paid right-hand ranged weapon slot"):done();return
	var wp=JSON.parse_string(ranged_raw.get_string_from_utf8()).profile
	var arm=preload("res://game/school_weapon.gd").new();var weapon=preload("res://game/iron_weapon.gd")
	var actual_id=weapon.hand(wp)
	if not ck(arm.load_catalog(src,wp) and actual_id=="431010" and arm.equipped_state(wp,true).ok and weapon.recognized(wp,actual_id),"true equipped right weapon and ownership from independent actual save"):done();return
	b.iron_weapon_facts=arm.facts_for(actual_id)
	var test_weapon=Sim.new().setup(b);test_weapon.start(wp,4)
	var exact_range=test_weapon.units.hero1.get(G.RANGE,{})
	if not ck(G.distance(test_weapon.units.hero1)=="ranged" and exact_range.get("actual_item")==actual_id,"actual normal entry tags verified 431 ranged, not all missing 401s"):done();return
	b.iron_weapon_facts={}
	var q=core.quote(p,"starter");ck(q.ok and q.gain==100000 and q.after_rank==4,"20 true wins at default gives rank4 not5")
	var novice=Sim.new().setup(b);novice.start(p,1);ck(not novice.units.pet1.has(G.MARK),"not gained real cultivation no passive")
	var yes=func(_x):return {"ok":true}
	if not ck(core.commit(p,q,yes).ok,"actual existing win grant only in controlled memory"):done();return
	var fourth=Sim.new().setup(b);fourth.start(p,2)
	var rows=fourth.units.pet1.get(G.MARK,{}).get("rows",{})
	if not ck(rows.get("melee",{}).get("chance")==50 and rows.melee.pct==30 and rows.melee.id=="6298071" and not rows.has("ranged"),"actual rank4 highest melee grade, not rank1 or new reflection"):done();return
	# Explicit comparator uses actual 20 wins, isolated pace8500, no disk or extra historical wins.
	p.pets.starter[Core.KEY].points=170000
	ck(core.view(p,"starter").rank==5 and core.journal_record(p,"starter",p.pets.starter).wins==20,"same legitimate count, controlled 8500-per-win threshold")
	var high=Sim.new().setup(b);high.start(p,3)
	var f=high.units.pet1[G.MARK];ck(f.rows.ranged.chance==70 and f.rows.ranged.pct==50 and f.rows.ranged.id=="6198072" and f.uid==uid,"rank5 only now permits exact remote return")
	var unknown={"local_counter_melee":false};ck(G.distance(unknown)=="","absence of melee proof is never ranged")
	ck(G.distance({"local_counter_melee":true})=="melee","existing exact 401 melee interpretation")
	for cls in ["431000","500000"]:
		var a={};G.weapon(a,cls);ck(G.distance(a)=="ranged","confirmed raw weapon class mapping "+cls);a.local_counter_melee=true;ck(G.distance(a)=="","inconsistent both-range state refuses")
	for ranged in [false,true]:
		var hit=0;var miss=0;var cue=false
		for rngseed in range(1,60):
			var s=Sim.new().setup(b);s.start(p,rngseed);s.actor="enemy1";s.pos=s.order.find("enemy1");var u=s.units.enemy1;var v=s.units.pet1
			if ranged:
				# Controlled enemy carries actual source verified weapon category;
				# this is not a claim the normal field enemy owns it.
				u.erase("local_counter_melee");u[G.RANGE]=exact_range.duplicate(true)
			var before=int(v.hp);var attacking=int(u.hp);var snap=s.snapshot();var looks={}
			for a in snap.units:looks[a.id]=a.source_appearance
			var e=[];var landed=s._apply(e,u,v,"attack",100)
			var receipts=e.filter(func(x):return x.kind=="dao_reflect_contact")
			if not ck(receipts.size()==1 and receipts[0].uid==uid and receipts[0].chance==(70 if ranged else 50),"one source bound attack contact"):done();return
			var z=receipts[0];var back=e.filter(func(x):return x.kind=="damage" and x.get("phase")=="dao_reflected")
			if z.triggered:
				hit+=1
				ck(back.size()==1 and attacking-u.hp==z.returned and z.returned==floori(.01*z.pct*z.basis) and z.draw<=z.chance,"exact returned real HP with one draw")
				ck((not landed and v.hp==before and z.prevented>0) if ranged else (landed and before-v.hp==z.basis and z.prevented==0),"near actual primary positive vs far successful no self HP loss")
			else:
				miss+=1;ck(landed and v.hp<before and back.is_empty() and z.draw>z.chance,"miss does normal damage, no return")
			cue=cue or not Cue.label(snap,looks,z).is_empty()
			ck(G.owns_action(e,u,v) and G.window(s,e,u,v,"attack",100).is_empty() and e.filter(func(x):return x.kind=="dao_reflect_contact").size()==1 and not G.direct(s,[],u,v,{},10,10,false),"no generic reaction branch and no orphan return")
			if hit>=2 and miss>=2 and cue:break
		ck(hit>=2 and miss>=2 and cue,"both outcomes and exact source UI provenance "+str(ranged))
	# Full act() main engine and after_basic branch with actual verified near actor.
	var actual=Sim.new().setup(b);actual.start(p,7);actual.actor="enemy1";actual.pos=actual.order.find("enemy1")
	var r=actual.act("attack","pet1");ck(r.ok and r.events.filter(func(x):return x.kind=="dao_reflect_contact").size()==1 and not r.events.any(func(x):return x.kind in ["counter_attack","pet_counter_contact","dao_counter_contact"]),"main action routes this entire contact to earned reflex only")
	var s=Sim.new().setup(b);s.start(p,7);s.actor="enemy1";s.pos=s.order.find("enemy1");var u=s.units.enemy1;var v=s.units.pet1
	var e=[];var first=v.hp;s._apply(e,u,v,"100003",50);ck(not e.any(func(x):return x.kind=="dao_reflect_contact"),"unclassified spell no native proc")
	e=[];v.hp=1;s._apply(e,u,v,"attack",999999);ck(e.any(func(x):return x.kind=="defeat") and not e.any(func(x):return x.kind=="damage" and x.get("phase")=="dao_reflected"),"default lethal receipt not reflected even if innate revival")
	var badunit=v.duplicate(true);badunit.birth_source_uid="other";ck(not G.same(badunit,badunit[G.MARK]),"same model different birth does not inherit")
	ck(FileAccess.get_file_as_bytes(ranged_file)==ranged_raw,"independent real equipped weapon slot untouched");ck(FileAccess.get_file_as_bytes(file)==raw,"actual history unchanged in all controlled samples");done()
