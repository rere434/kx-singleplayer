extends "res://tests/earned_dao_counter_rules.gd"
const G=preload("res://game/pet_dao_control.gd")
const Sim=preload("res://game/battle_sim.gd")
const Rec=preload("res://game/school_recovery.gd")
const Cue=preload("res://fx/dao_control_presentation.gd")
func done():
	print("EARNED_DAO_CONTROL_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seeds=[]
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):path=x.trim_prefix("--asset-root=")
		elif x.begins_with("--seed="):seeds.append(x.trim_prefix("--seed="))
	if not ck(path.is_absolute_path() and seeds.size()==2 and seeds.all(func(x):return FileAccess.file_exists(x)),"two distinct real earned slots"):done();return
	var book=Book.new();book.setup();var native=book.load_native_traits(path);var b=Birth.new();b.open(path);book.attach_egg_source(path,b);var core=book.pet_core
	if not ck(native.ok and core.plans.has("200110") and core.plans.has("301800"),"original dual matrices ready"):done();return
	for t in [["301800",2,"6197174",30],["200110",4,"6197175",35],["100110",4,"6197175",35]]:
		var r=core.source_plan(t[0],t[1]).filter(func(x):return x.id==t[2])
		ck(r.size()==1 and r[0].effect=="dao_control" and r[0].amount==t[3] and r[0].cost==800 and int(r[0].route_proof.actions.uHitCount)==(2 if t[2]=="6197174" else 1) and not core.source_plan(t[0],t[1]-1).any(func(x):return x.id==t[2]),"own exact rank, not lower rank "+str(t[0]))
	var d=JSON.parse_string(FileAccess.get_file_as_string(G.BASE));var cfg=G.settings()
	for o in [{"damage_percent":0},{"damage_percent":251},{"require_damage":1},{"paralysis_effect":"all_skills"},{"enabled":1},{"authority":"guess"}]:ck(G.config(d,o).is_empty(),"invalid config "+str(o))
	ck(cfg.authority=="compendium" and cfg.damage_percent==100 and cfg.require_damage and cfg.paralysis_effect=="skip_action" and G.config(d,{"paralysis_effect":"damage_only"}).paralysis_effect=="damage_only","disclosed configurable damage and paralysis interpretation")
	var pids=[["captured_1","pet2","6197175",800,654],["starter","pet1","6197174",400,988]]
	var map=JSON.parse_string(FileAccess.get_file_as_string(G.REVIEWED)).species
	for typ in map:
		var z=map[typ];var plan={str(int(z.rank))+":"+z.id:true}
		ck(b.rows.get(typ,{}).get("name")==z.name and core.source_plan(typ,z.rank).any(func(x):return x.id==z.id and x.effect=="dao_control"),"reviewed actual name, independent mirrored original Dao route "+typ)
		var choice=G.resolve(z.id,typ,z.name,cfg,plan)
		ck(choice.get("cost")==z.cost and choice.get("chance")==z.chance and choice.authority=="宝典","specific reviewed compendium parameter "+typ)
		var raw=G.config(d,{"authority":"5670"});var native_=G.resolve(z.id,typ,z.name,raw,plan)
		ck(native_.cost==800 and native_.chance==G.CHANCES[z.id] and native_.authority=="5670","option uses independent raw 5670 "+typ)
		var strict=G.resolve(z.id,typ,z.name,G.config(d,{"authority":"strict"}),plan)
		ck(strict.is_empty()==choice.conflict,"strict only disables actual parameter divergence "+typ)
	ck(G.resolve("6197175","200110","wrong name",cfg,{"4:6197175":true}).authority=="5670" and G.resolve("6197175","200110","火云老道",cfg,{}).reviewed.is_empty(),"no review across names or absent original Dao route")

	for i in range(2):
		var raw=FileAccess.get_file_as_bytes(seeds[i]);var p=JSON.parse_string(raw.get_string_from_utf8()).profile;var key=pids[i][0];var seat=pids[i][1];var skill=pids[i][2];var cost=pids[i][3];var ix=pids[i][4];var uid=p.pets[key].birth6.uid
		var first=Sim.new().setup(book);first.start(p,13);first.actor=seat;first.pos=first.order.find(seat)
		if not ck(not skill in first.units[seat].skills and first.targets(skill).is_empty(),"untrained owner cannot use "+skill):done();return
		var q=core.quote(p,key)
		if not ck(q.ok and q.use>=20 and q.uid==uid and core.commit(p,q,func(_p):return {"ok":true}).ok,"derive only already genuine victories in memory "+skill):done();return
		var hits=0;var failed=0;var clean=false;var skip=false;var cue_ok=false;var lethal_ok=false
		for j in range(1,80):
			var s=Sim.new().setup(book);s.start(p,j);s.actor=seat;s.pos=s.order.find(seat);var u=s.units[seat];var v=s.units.enemy1;var sk=s._skill(skill)
			if j==1:
				ck(G.valid(u,skill,sk) and u[G.MARK].uid==uid and int(u.mp)>=cost and sk.cost==cost and sk.chance==50 and sk.choice.reviewed.index==ix and s.targets(skill).has(v.id) and not "hero1" in s.targets(skill),"one real same-UID actor, actual MP and legal foes "+skill)
				var wrong=u.duplicate(true);wrong.birth_source_uid="other";ck(not G.valid(wrong,skill,sk),"sibling/body substitution not valid")
				var shown=s.actions().filter(func(x):return x.id==skill)
				ck(shown.size()==1 and shown[0].enabled,"real actions UI does not reject its own display field")
				u.mp=cost-1;var a=s.act(skill,v.id);ck(not a.ok and u.mp==cost-1 and not s.actions().filter(func(x):return x.id==skill)[0].enabled,"insufficient mana cannot pay or act");u.mp=cost
				a=s.act(skill,"hero1");ck(not a.ok and u.mp==cost,"allies cannot be selected")
			var prior=u.mp;var prev=v.hp;var snap=s.snapshot();var looks={}
			for a in snap.units:looks[a.id]=a.source_appearance
			var r=s.act(skill,v.id)
			if not r.ok:continue
			var cast=r.events.filter(func(x):return x.kind=="cast" and x.skill==skill)
			var damage=r.events.filter(func(x):return x.kind=="damage" and x.skill==skill)
			var rolls=r.events.filter(func(x):return x.kind=="dao_control_roll")
			if not ck(cast.size()==1 and cast[0].uid==uid and cast[0].authority=="宝典" and cast[0].reviewed_index==ix and cast[0].amount==cost and cast[0].mp_before-cast[0].mp_after==cost and prior-cast[0].mp_after==cost and damage.size()<=1 and rolls.size()<=1,"once mana, never per visual beat"):
				done();return
			if not damage.is_empty() and damage[0].amount>0:
				var at=r.events.find(cast[0]);var plan=Cue.cast_plan(snap,looks,r.events,at);cue_ok=cue_ok or (plan.get("damage")==damage[0].amount)
				if j==1:
					var bad_events=r.events.duplicate(true);bad_events[at].uid="another"
					ck(Cue.cast_plan(snap,looks,bad_events,at).is_empty(),"wrong UID never produces native original media")
					var forged=plan.get("proof",{}).duplicate(true)
					if not forged.is_empty():
						forged.actions.uAtkAction="401"
						ck(not Cue.exact(plan.proof,forged,{}),"never substitutes old normal attack route for 901")
			if rolls.is_empty():continue
			var roll=rolls[0]
			if roll.applied:
				hits+=1;ck(roll.draw<=50 and roll.after_turns==2,"success uses exact original probability")
				var direct=v.duplicate(true);direct.pet_stun=2;direct.pet_stun_proof={"skill":skill};clean=clean or ("pet_stun" in Rec.cleanse(direct,true) and not direct.has("pet_stun_proof"))
				var skipped=r.events.filter(func(x):return x.kind=="skip" and x.skill==skill and x.get("status_source_pet_uid")==uid and x.actor=="enemy1").size()
				for turn in range(18):
					if s.result!="" or skipped>=2:break
					var next=s.act("defend",s.actor)
					if not next.ok:break
					skipped+=next.events.filter(func(x):return x.kind=="skip" and x.skill==skill and x.get("status_source_pet_uid")==uid and x.actor=="enemy1").size()
				skip=skip or skipped==2
			else:
				failed+=1;ck(roll.draw>50 or roll.reason!="未触发","nontrigger natural controlled roll")
			if hits>=2 and failed>=2 and skip and cue_ok:break
		ck(hits>=2 and failed>=2 and clean and skip and cue_ok,"both controlled seeded outcomes, actual two skipped turns, cleanse and source presentation %s: %s"%[skill,[hits,failed,clean,skip,cue_ok]])
		var ward=Sim.new().setup(book);ward.start(p,1);ward.actor=seat;ward.pos=ward.order.find(seat);var victim=ward.units.enemy1;victim.hp=1;victim.core_evade=0;var result=ward.act(skill,"enemy1")
		ck(result.ok and result.events.any(func(x):return x.kind=="defeat" and x.target=="enemy1") and not result.events.any(func(x):return x.kind=="dao_control_roll") and not victim.has("pet_stun_proof"),"lethal attack never creates stale control on corpse")
		ck(FileAccess.get_file_as_bytes(seeds[i])==raw,"no writes to real histories")
	done()
