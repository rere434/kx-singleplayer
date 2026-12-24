extends "res://tests/school_assistance_logic.gd"
const Accuracy=preload("res://game/school_accuracy.gd")
const AttributeSkills=preload("res://game/school_accuracy_skills.gd")
const R=preload("res://game/school_recovery.gd")
const Buff=preload("res://game/school_support.gd")
func finish():print("SCHOOL_ACCURACY_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func rec(id:String,turns:int=2,scale:float=1.,scope:String="all_direct")->Dictionary:
	return {"scope":Accuracy.STAT[id],"percent":(-1 if id in Accuracy.NEGATIVE else 1)*int(AttributeSkills.FACT[id].percent),"turns":turns,"rank":1,"scale":scale,"hit_scope":scope,"rounding":"nearest"}
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-accuracy-logic-"),"isolated source fixture"):finish();return
	var src="";var cache="";var potion=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
		if a=="--with-draughts":potion=true
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"actual original source"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")));var profiles={}
	for sid in [2,3]:
		var m=b.school_training if sid==2 else b.combat_school_advanced[3]
		var ids=AttributeSkills.COURSE_IDS[sid]
		if not ck(ids.all(func(id):return m.rows.has(id)),"actual six source route and status records "+m.accuracy_skills.error):finish();return
		var p=role.candidate(g,sid,0,"属性真修","adventure").profile;p.level=130;p.gold=10000
		ck(ids.all(func(id):return not m.quote(p,id).ok),"strict real prerequisites")
		for k in (["200005","200007"] if sid==2 else ["300005","300067"]):
			if not ck(learn(m,p,k),"actual base "+k):finish();return
		for id in ids:
			var row=m.rows[id];var low=p.duplicate(true);low.level=row.level-1
			ck(not m.quote(low,id).ok,"actual required player level "+id)
			var before=p.duplicate(true);var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==before,"failed transaction keeps file and tuition"):finish();return
			if not ck(learn(m,p,id) and p.gold==before.gold-row.branch_fee and int(m.read(p).known[id])==1,"exactly one initial payment and real source rank"):finish();return
			ck(row.rank==1 and row.cost==AttributeSkills.FACT[id].mp and row.turns==2 and fx.routes.has(id+":1") and AttributeSkills.Rank.exact_route(row.route_proof,fx.routes[id+":1"]),"complete original source route only")
		p=JSON.parse_string(JSON.stringify(p));profiles[sid]=p
		var s=Sim.new().setup(b);s.start(p,33);focus(s,"hero1")
		var u=s.units.hero1;var picks=["pet1","hero2"] if sid==2 else ["enemy2","enemy1"]
		var no_other="hero1" if sid==2 else ""
		var speeds={};for k in picks:speeds[k]=s.units[k].spd
		var original_order=s.order.duplicate()
		for id in ids:
			focus(s,"hero1");var start_mp=u.mp;var sk=s._skill(id)
			var res=s.act(id,picks[0]);var changes=res.events.filter(func(e):return e.skill==id and e.kind in ["buff","debuff"])
			if not ck(res.ok and u.mp==start_mp-sk.cost and changes.size()==2 and changes.map(func(e):return e.target)==picks and changes.all(func(e):return e.rank==1 and e.source_body==u.source_appearance and e.stat==Accuracy.STAT[id] and e.percent==sk.percent),"real selected pair, exact mana, affect only correct body "+str(changes)+" mp "+str(u.mp)+" vs "+str(start_mp-sk.cost)):finish();return
			ck(not res.events.any(func(e):return e.kind in ["damage","heal"] and e.skill==id),"pure attribute cast does not deal damage or heal")
			ck(no_other=="" or Accuracy.state(s.units[no_other],id).is_empty(),"nonrecipient not affected")
			for evt in changes:
				var v=s.units[evt.target];var st=Accuracy.state(v,id)
				ck(st.turns in [1,2] and st.source_id=="hero1","individual source state")
				if id in Accuracy.SPEED:
					var add=roundi(float(speeds[evt.target])*.05)*(1 if sid==2 else -1)
					ck(v.spd==speeds[evt.target]+add and evt.layer_speed_delta==add and evt.next_round_only,"real basis-only speed adjustment")
				else:ck(evt.chance_delta==float(sk.percent),"original percentage separate from actual conversion")
			evidence[id]=changes
		ck(s.order==original_order,"current order not reshuffled by casts")
		# Occupied individual statuses maintained across refresh, death, cleanse.
		var v=s.units[picks[0]];var id=ids[-1];var current=v.spd
		Accuracy.set_status(v,id,rec(id),true)
		ck(v.spd==current,"same status refresh not compounded")
		s._age(v);ck(Accuracy.state(v,id).turns==1,"one personal-turn decrement only")
		s._age(v);ck(v.spd==speeds[picks[0]] and Accuracy.state(v,id).is_empty(),"expiry restores exact permanent speed")
		if sid==3:
			for k in ids:Accuracy.set_status(v,k,rec(k),true)
			var cleaned=R.cleanse(v,true)
			ck(ids.all(func(k):return k in cleaned and Accuracy.state(v,k).is_empty()) and v.spd==speeds[picks[0]],"negative cleanse removes all three and reverses speed")
	var s=Sim.new().setup(b);s.start(profiles[2],41);var u=s.units.hero1;var v=s.units.enemy1
	var before=s.rng.state
	ck(not Accuracy.evades(s,[],u,v,"attack") and s.rng.state==before,"no new baseline miss or RNG draw")
	# Native-only check retains original probability and event envelope.
	v.core_evade=37;v.core_evade_id="6197231";v.core_evade_scope="all_direct"
	var out=[];var mirror=RandomNumberGenerator.new();mirror.state=s.rng.state;var expect=mirror.randf()<.37;var got=Accuracy.evades(s,out,u,v,"attack")
	ck(expect==got and s.rng.state==mirror.state and (not got or (out.size()==1 and out[0].skill=="6197231" and out[0].chance==37 and not out[0].has("hit_statuses"))),"legacy exact single draw and event")
	Accuracy.set_status(v,"200011",rec("200011"),true);Accuracy.set_status(u,"200010",rec("200010"),true)
	var terms=Accuracy.chance_terms(u,v,"attack");ck(terms.chance==37 and terms.dodge==20 and terms.accuracy==20 and terms.ids==["200011","200010"],"one shared native+skill formula")
	Accuracy.set_status(v,"300011",rec("300011"),true);Accuracy.set_status(u,"300010",rec("300010"),true)
	ck(Accuracy.chance_terms(u,v,"attack").chance==37,"opposing statuses cancel independently")
	Accuracy.remove(v,"300011");Accuracy.remove(u,"200010")
	ck(Accuracy.chance_terms(u,v,"attack").chance==77,"real net 37+20-(-20)")
	var misses=0
	for i in range(64):
		out=[];mirror.state=s.rng.state;expect=mirror.randf()<.77;got=Accuracy.evades(s,out,u,v,"attack")
		if not ck(expect==got and s.rng.state==mirror.state and (out.size()==1 if got else out.is_empty()),"single real RNG decision "+str(i)):finish();return
		if got:
			misses+=1
			if not ck(out[0].chance==77 and out[0].core_chance==37 and out[0].dodge_delta==20 and out[0].accuracy_delta==-20 and out[0].hit_statuses==["200011","300010"],"one true shared event, no duplicate"):finish();return
	evidence.shared_roll={"rolls":64,"misses":misses,"chance":77}
	# Core physical scope vs actual school independent scope.
	v.core_evade_scope="physical"
	ck(Accuracy.chance_terms(u,v,"100003").chance==40,"school all-direct doesn't broaden core")
	Accuracy.clear(v);Accuracy.clear(u);Accuracy.set_status(v,"200011",rec("200011",2,1.,"physical"),true)
	ck(Accuracy.chance_terms(u,v,"100003").chance==0,"explicit physical school scope")
	v.erase("core_evade");v.erase("core_evade_id")
	Accuracy.set_status(v,"200011",rec("200011",2,0.),true);before=s.rng.state
	ck(not Accuracy.evades(s,[],u,v,"attack") and s.rng.state==before,"scale zero preserves no RNG")
	Accuracy.set_status(v,"200011",rec("200011",2,5.),true);out=[];var hp=v.hp
	ck(not s._apply(out,u,v,"attack",150) and v.hp==hp and out.size()==1 and out[0].skill=="school_accuracy" and out[0].chance==100,"certain actual evasion prevents HP loss without fake Core")
	Accuracy.clear(v);Accuracy.set_status(u,"200010",rec("200010",2,5.),true);Accuracy.set_status(v,"200011",rec("200011",2,5.),true);before=s.rng.state
	ck(not Accuracy.evades(s,[],u,v,"attack") and s.rng.state==before,"100 to zero net draws nothing")
	# Legal confused same-side attack, ordinary friendly attack excluded.
	Accuracy.clear(u);var ally=s.units.hero2;Accuracy.set_status(ally,"200011",rec("200011",2,5.),true)
	out=[];before=s.rng.state
	ck(not Accuracy.evades(s,out,u,ally,"attack") and s.rng.state==before,"ordinary friendly action no miss")
	out=[{"kind":"confusion_attack","actor":u.id,"target":ally.id,"skill":"300027"}]
	ck(Accuracy.evades(s,out,u,ally,"attack") and out.size()==2,"genuine same-side forced attack uses one valid hit test")
	# A lethal evaded bleed/sleep cannot create the new effect on a missed hit.
	s.start(profiles[2],44);u=s.units.hero1;v=s.units.enemy1;focus(s,"hero1")
	u.skills.append("6101360");Accuracy.set_status(v,"200011",rec("200011",2,5.),true)
	var missed=s.act("6101360",v.id)
	ck(missed.ok and missed.events.any(func(e):return e.kind=="evade" and e.incoming_skill=="6101360") and not missed.events.any(func(e):return e.kind=="bleed_apply" and e.skill=="6101360"),"missed bite never adds bleed")
	# Speed from permanent base, not absolute medicine nor previous percent.
	s.start(profiles[2],48);u=s.units.hero1;v=s.units.hero2
	var base=v.spd;var delta=roundi(base*.05)
	if potion:
		var D=load("res://game/vital_draughts.gd")
		if not ck(D!=null,"actual QA absolute medicine source"):finish();return
		D.apply_unit(v,{"spd":{"item":"1100049","amount":500,"at":1000,"until":1010}},1001)
		ck(v.spd==base+500,"actual absolute speed +500")
		Accuracy.set_status(v,"200009",rec("200009"),true)
		ck(v.spd==base+500+delta,"percent excludes original actual medicine")
		Accuracy.set_status(v,"300009",rec("300009"),true)
		ck(v.spd==base+500,"opposite cancels without consuming absolute")
		R.cleanse(v,true);ck(v.spd==base+500+delta,"cleanse leaves absolute and positive")
		D.expire_unit(v,1011);ck(v.spd==base+delta,"original actual medicine expiration leaves percentage")
		Accuracy.age(v);Accuracy.age(v);ck(v.spd==base and not v.has(Accuracy.UNIT),"final independent expiration exact base")
	else:Accuracy.set_status(v,"200009",rec("200009"),true)
	# An actual next-round iterator respects same order until transition.
	Accuracy.set_status(v,"200009",rec("200009"),true)
	var old_order=s.order.duplicate();ck(s.order==old_order,"speed change does not reorder midround")
	s.pos=s.order.size()-1;s._advance([])
	var sorted=s.order.duplicate();sorted.sort_custom(func(a,c):return s.units[a].spd>s.units[c].spd if s.units[a].spd!=s.units[c].spd else str(a)<str(c))
	ck(s.round_no==2 and s.order==sorted and not v.has(Accuracy.DIRTY),"actual whole-round re-sort after change")
	Accuracy.clear(v);ck(v.spd==base and v.has(Accuracy.DIRTY),"death/clear reverses speed and leaves re-sort pending")
	# Actual separate body constructed after permanent data; no inherited layer.
	var p=profiles[2];var q=Infant.quote(p,src)
	if not ck(q.ok and Infant.commit(p,src,q,func(_x):return {"ok":true}).ok,"actual original Yuan contract"):finish();return
	s.start(p,51);focus(s,"hero1");u=s.units.hero1;Accuracy.set_status(u,"200009",rec("200009"),true);Accuracy.set_status(u,"200011",rec("200011"),true)
	var hspd=u.spd
	if not ck(s.enable_yuanying(p,src) and not s.yuan_reserve.has(Accuracy.UNIT) and Accuracy.state(s.yuan_reserve,"200009").is_empty() and Accuracy.state(s.yuan_reserve,"200011").is_empty(),"new true body doesn't inherit old temporary attributes"):finish();return
	var yspd=s.yuan_reserve.spd
	ck(s.switch_yuanying() and s.units.hero1.spd==yspd and s.switch_yuanying() and s.units.hero1.spd==hspd,"actual body swap independent")
	var f=FileAccess.open(AttributeSkills.LOCAL,FileAccess.WRITE);f.store_string('{"hit_scale":0.5,"hit_scope":"physical","speed_rounding":"truncate"}');f.close()
	var cfg=AttributeSkills.settings();ck(cfg.hit_scale==.5 and cfg.hit_scope=="physical" and cfg.speed_rounding=="truncate","explicit valid local accuracy conversion")
	f=FileAccess.open(AttributeSkills.LOCAL,FileAccess.WRITE);f.store_string('{"hit_scale":-1}');f.close()
	ck(AttributeSkills.settings().is_empty(),"invalid scale rejects, no silent default")
	finish()
