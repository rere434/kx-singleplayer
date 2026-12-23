extends "res://tests/school_assistance_logic.gd"
const Lessons=preload("res://game/school_counter_passives.gd")
const Counter=preload("res://game/school_counter.gd")
const Power=preload("res://game/local_battle_power.gd")
const Bridge=preload("res://game/control_resistance_bridge.gd")
func finish():print("SCHOOL_COUNTER_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-counter-logic-"),"isolated actual source fixture"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok and Counter.route(src),"raw source and range list"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var ds={}
	for f in [4,6]:
		var m=b.combat_school_advanced[f];var p=role.candidate(g,f,0,"反击实证","adventure").profile;p.level=180;p.gold=10000
		var id=Lessons.IMMUNE_ZEN if f==4 else Lessons.IMMUNE_RAKSHA
		if not ck(m.rows.has(id),"original immunity row "+str(m.counter_passives.gap)):finish();return
		var low=p.duplicate(true);low.level=m.rows[id].level-1;ck(not m.quote(low,id).ok,"formal exact entrance")
		if f==4:
			if not ck(m.rows.has(Lessons.GUARD) and m.counter_passives.limit[Lessons.GUARD]==12 and not m.quote(p,Lessons.GUARD).ok,"all grades genuine and locked by prior"):finish();return
			if not ck(learn(m,p,"400028"),"true necessary original source course"):finish();return
			for tier in range(1,13):
				var row=m.rank_row(Lessons.GUARD,tier);low=p.duplicate(true);low.level=row.level-1
				ck(row.rank==tier and row.percent==Lessons.FACT[Lessons.GUARD].percent[tier-1] and row.cost==0 and row.passive==true and not m.quote(low,Lessons.GUARD).ok,"exact grade "+str(tier))
				var old=p.duplicate(true);var q=m.quote(p,Lessons.GUARD)
				if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==old and learn(m,p,Lessons.GUARD),"grade transaction "+str(tier)):finish();return
		if not ck(learn(m,p,id),"paid actual passive "+id):finish();return
		ds[f]=JSON.parse_string(JSON.stringify(p))
		ck(m.current_row(ds[f],id).threshold==Lessons.FACT[id].threshold,"cold learned real threshold")
	var s=Sim.new().setup(b)
	for sid in [4,6]:
		var p=ds[sid].duplicate(true);p.level=180
		# Test the threshold as a controlled fixture of the genuine local score,
		# separately from the actual host training and no direct save edit.
		for k in [false,true]:
			p.level=(220 if k else 100) if sid==4 else (180 if k else 100)
			s.start(p,51);s.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(s,"hero1")
			var u=s.units.hero1;var v=s.units.enemy2;var a=Power.KEY
			if not ck(u.has(a) and u.get(Counter.MELEE,false) and v.get(Counter.MELEE,false) and (int(u[a].total)>=int(u.counter_immune_threshold))==k,"real local score and actual melee source "+str(u.get(a,{}))):finish();return
			var want=Lessons.IMMUNE_ZEN if sid==4 else Lessons.IMMUNE_RAKSHA
			ck(not want in u.skills and s.targets(want).is_empty(),"passive not castable")
			u.atk=30;v.hp=10000;v.max_hp=10000
			var ev=s.act("attack",v.id)
			var starts=ev.events.filter(func(x):return x.kind=="counter_attack");var blocks=ev.events.filter(func(x):return x.kind=="counter_immune")
			if not ck(ev.ok and starts.size()==(0 if k else 1) and blocks.size()==(1 if k else 0),"actual normal attack produces correct immediate result"):finish();return
			ck(ev.events.filter(func(x):return x.kind=="damage" and x.skill==Counter.ID).size()==(0 if k else 1),"one actual damage, no recursion")
			evidence[str(sid)+str(k)]={"score":u[a],"events":ev.events}
			if not k:
				focus(s,"hero1")
				var more=s.act("attack",v.id);ck(not more.events.any(func(x):return x.kind=="counter_attack"),"same actual defender cannot repeat next attack same round")
				s.round_no+=1;focus(s,"hero1");more=s.act("attack",v.id);ck(more.events.any(func(x):return x.kind=="counter_attack"),"new round resets true defender opportunity")
	# No unknown/borrowed power or duplicate source range.
	s.start({},5);ck(not s.units.hero1.has(Power.KEY) and s.counter_rules.is_empty(),"unnamed sample unchanged")
	s.start(ds[4],13);var u=s.units.hero1;var v=s.units.enemy1;var e=[]
	ck(Bridge.school_pct(u)==95 and Bridge.school_pct(v)==0,"golden body only")
	var successes=0
	for i in 128:
		e=[];if Bridge.school_negative(s,e,v,u,"300067"):successes+=1
	ck(successes>105 and successes<128,"actual seeded 95% not immunity")
	for group in ["sleep","stone","confusion"]:
		u["core_"+group+"_resist"]=5
		var mirror=RandomNumberGenerator.new();mirror.state=s.rng.state;mirror.randf();e=[]
		ck(Bridge.resists(s,e,v,u,"300076" if group=="stone" else "300075" if group=="confusion" else "300026",group) and s.rng.state==mirror.state and e[0].school_resist_pct==95 and e[0].core_resist_pct==5 and e[0].combined_resist_pct==100,"single actual shared roll "+group)
		u.erase("core_"+group+"_resist")
	# Combined poison previously exposed an incompatible helper signature.
	var poison_count=0;var poison_exact=true
	for j in range(100):
		var mirror=RandomNumberGenerator.new();mirror.state=s.rng.state;var expected=mirror.randf()<.95;e=[]
		var caught=Bridge.resists_poison(s,e,v,u,"300043")
		if caught:poison_count+=1
		if caught!=expected or s.rng.state!=mirror.state or (caught and (e.size()!=1 or e[0].get("school_resist_pct")!=95 or e[0].get("combined_resist_pct")!=95)):poison_exact=false
	ck(poison_exact and poison_count>0 and poison_count<100,"golden body real shared poison helper has one actual draw, not failed dynamic call")
	var raw=u.duplicate(true);Counter.strip_alternate(raw);ck(Bridge.school_pct(raw)==0 and not raw.has(Power.KEY),"alternate body no copied passive score")
	var original=u[Power.KEY].total;u.counter_immune_threshold=201;ck(Counter.immune(u)=="","unknown threshold not authorized")
	evidence.resistance={"successes":successes,"attempts":128,"score":original}
	var W=preload("res://game/school_weapon.gd")
	var writer=func(_p):return {"ok":true}
	for pair in [[3,"431"],[5,"500"],[4,"410"]]:
		var p=role.candidate(g,int(pair[0]),0,"原械实证","adventure").profile;p.level=103;p.gold=10000;p.wins=1
		var w=W.new()
		if not ck(w.load_catalog(src,p),"real source weapon shelf"):finish();return
		var id=""
		for k in w.entries:
			if k.begins_with(pair[1]) and w.entries[k].required_skill==1:id=k;break
		if not ck(id!="" and w.select_item(id) and w.quote(p,"buy").ok and w.commit(p,writer).ok and w.quote(p,"wear").ok and w.commit(p,writer).ok,"real actual own worn weapon "+str(id)):finish();return
		b.iron_weapon_facts=w.facts_for(id)
		s.start(p,57);s.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(s,"hero1");u=s.units.hero1;v=s.units.enemy2
		u.atk=30;v.hp=10000;v.max_hp=10000
		var events=s.act("attack",v.id).events
		var melee=pair[1]=="410"
		ck(u.get(Counter.MELEE,false)==melee and events.any(func(z):return z.kind=="counter_attack")==melee,"original ranged500/431 exception and actual melee control")
		evidence[str(pair[1])]={"id":id,"melee":u.get(Counter.MELEE,false),"events":events}
	b.iron_weapon_facts={}
	if ck(b.load_accessories(src).ok,"actual original jewelry data"):
		var p=ds[4].duplicate(true);var gear=preload("res://game/accessory_catalog.gd")
		p.inventory["111030"]=1;s.start(p,7);var score0=s.units.hero1[Power.KEY].total
		ck(gear.change(p,"charm","111030"),"actual worn original accessory")
		s.start(p,7);var score1=s.units.hero1[Power.KEY]
		var delta=floori(float(b.catalog.items["111030"].usRequiredLevel)/float(Lessons.settings().gear_level_divisor))+int(b.catalog.items["111030"].unAddBat)
		ck(score1.total==score0+delta and score1.parts[0].id=="111030" and score1.parts[0].raw_power==int(b.catalog.items["111030"].unAddBat),"only actually worn verified individual raises score")
		p.inventory.erase("111030");s.start(p,7);ck(s.units.hero1[Power.KEY].total==score0,"unowned snapshot not scored")
	finish()
