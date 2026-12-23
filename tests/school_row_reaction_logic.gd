extends "res://tests/school_assistance_logic.gd"
const L=preload("res://game/school_row_reaction_lessons.gd")
const R=preload("res://game/school_row_reaction.gd")
const C=preload("res://game/school_counter.gd")
const O=preload("res://game/school_penglai_offense.gd")
const G=preload("res://game/trap_grid.gd")
func finish():print("ROW_REACTION_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-row-reaction-logic-"),"isolated fixture"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual original source"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src);var profiles={}
	for id in L.IDS:
		var f=L.FACT[id];var m=b.school_training if f.sid==2 else b.combat_school_advanced[f.sid]
		var p=role.candidate(g,f.sid,0,"本门真修","adventure").profile;p.level=193;p.gold=10000
		if not ck(m.rows.has(id) and m.row_lessons.limit.get(id,0)==12,"all 12 source ranks "+id+" : "+str(m.row_lessons.gap)):finish();return
		ck(not m.quote(p,id).ok,"exact true original precondition")
		var prerequisites=["400028","400033"] if id==L.HURRICANE else ["501001","501003","500011","500052"] if id==L.INITIATIVE else ["200022"]
		for pre in prerequisites:
			if not ck(learn(m,p,pre),"actual prerequisite "+pre):finish();return
		for tier in range(1,13):
			var r=m.rank_row(id,tier);var low=p.duplicate(true);low.level=r.level-1
			ck(r.rank==tier and r.level==f.level[tier-1] and r.cost==f.mp[tier-1] and r.percent==f.percent[tier-1] and not m.quote(low,id).ok,"actual exact tier "+id+"/"+str(tier))
			var before=p.duplicate(true);var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==before and learn(m,p,id),"actual paid row and save rollback"):finish();return
			if id==L.INITIATIVE:ck(r.passive and not r.has("route_proof") and r.chance_pct==f.chance[tier-1],"passive original stub never cast")
			elif id==L.HURRICANE:ck(r.route_proof.actions.uHitCount=="3" and r.source_unapplied_status_pct==f.status[tier-1],"real three visual beats, unresolved extra status not granted")
			else:ck(r.targets==f.targets[tier-1] and r.ghost_pct==f.ghost[tier-1] and r.route_proof.actions.uHitCount=="1","exact grade target/ghost/media source")
		if not ck(m.current_row(JSON.parse_string(JSON.stringify(p)),id).rank==12 and not m.quote(p,id).ok,"actual cold learned XII and no XIII"):finish();return
		profiles[id]=p
	var s=Sim.new().setup(b);var original=b.encounter.duplicate(true)
	# Controlled star fixtures exercise source-derived real bodies; no claim
	# that this early-stage source sample naturally earns 60 stars.
	for pair in [[0,1],[10,2],[20,3],[40,4],[60,5],[80,5]]:
		var p=profiles[L.HURRICANE].duplicate(true);p.pets.starter.total_stars=pair[0]
		b.encounter=original.duplicate(true)
		if not ck(Form.extend(b.encounter,10),"true ten-seat formation"):finish();return
		s.start(p,37);b.encounter=original;focus(s,"hero1");var pet=s.units.pet1;var h=s.units.hero1
		var candidates=s.targets(L.HURRICANE);var pick=R.picks(s,"enemy2",candidates,pair[1]);var mp=h.mp;var pet_mp=pet.mp
		if not ck(int(s._skill(L.HURRICANE).targets)==pair[1] and pick.size()==mini(4,pair[1]) and pick.all(func(id):return id in ["enemy1","enemy2","enemy3","enemy4"]),"current actual star and real row capacity"):finish();return
		var before=s.rng.state;var expected=[]
		for id in pick:expected.append(mini(s.units[id].hp,maxi(1,roundi(s._damage(pet,s.units[id],1.)*.35))))
		s.rng.state=before
		var e=s.act(L.HURRICANE,"enemy2")
		var hits=e.events.filter(func(z):return z.kind=="damage" and z.skill==L.HURRICANE)
		if not ck(e.ok and h.mp==mp-180 and pet.mp==pet_mp and hits.map(func(z):return z.target)==pick and hits.map(func(z):return z.amount)==expected and hits.all(func(z):return z.actor==pet.id and z.rank==12 and z.source_body==pet.source_appearance and z.source_pet_key==pet.source_pet_id),"true pet hits one each, owner pays"):finish();return
		var cast=e.events[0]
		ck(cast.row_targets==pick and cast.target_count==pick.size() and cast.main_pet_uid==pet.assist_uid and cast.main_pet_appearance==pet.source_appearance and cast.main_pet_id==pet.id,"actual source identity and row cast")
		if pair[0]==60:evidence.hurricane={"star":pair[0],"cast":cast,"hits":hits}
	var p=profiles[L.HURRICANE];s.start(p,12);focus(s,"hero1")
	var h=s.units.hero1;var mp=h.mp;var rr=s.rng.state;s.units.pet1.hp=0
	ck(not s.act(L.HURRICANE,"enemy1").ok and h.mp==mp and s.rng.state==rr,"no dead main or unrelated reserve")
	# 3 formation existing third seat is a different row. Dead gap never
	# borrows another row. Same source projection for 4..10.
	b.encounter=original.duplicate(true);Form.extend(b.encounter,3);s.start(p,4);b.encounter=original
	ck(R.picks(s,"enemy3",["enemy1","enemy2","enemy3"],5)==["enemy3"] and R.picks(s,"enemy1",["enemy1","enemy3"],5)==["enemy1"],"no across-row substitution")
	ck(R.enemy_row("enemy1",1)==["enemy1"],"one real enemy disaster row")
	p=profiles[L.INITIATIVE];s.start(p,7);var a=s.units.enemy2;h=s.units.hero1
	if not ck(h.has(R.MARK) and a.get(C.MELEE,false) and not L.INITIATIVE in h.skills and not s._school_rows[L.INITIATIVE].has("route_proof"),"owned actual passive with real incoming melee proof"):finish();return
	# Deterministic isolated RNG proof; actual ordinary intent via act(),
	# not direct fake trigger. Preserve normal attack sequence.
	var seeded=0
	for num in range(1,256):
		var probe=RandomNumberGenerator.new();probe.seed=num
		if probe.randf()<.4:seeded=num;break
	if not ck(seeded>0,"known successful RNG fixture"):finish();return
	focus(s,a.id);var old_hp=a.hp;var saved_hp=h.hp;var mana=h.mp;s.rng.seed=seeded
	var ev=s.act("attack",h.id)
	var initial=ev.events.filter(func(z):return z.kind=="initiative_strike")
	var harm=ev.events.filter(func(z):return z.kind=="damage" and z.skill==L.INITIATIVE)
	var normal=ev.events.filter(func(z):return z.kind=="cast" and z.skill=="attack")
	evidence.initiative_check={"initial":initial,"harm":harm,"normal":normal,"events":ev.events,"mp":[mana,h.mp],"enemy_hp":[old_hp,a.hp]}
	if not ck(initial.size()==1 and harm.size()==1 and normal.size()==1 and ev.events.find(initial[0])<ev.events.find(harm[0]) and ev.events.find(harm[0])<ev.events.find(normal[0]) and h.mp==mana and old_hp-a.hp==ev.events.filter(func(z):return z.kind=="damage" and z.target==a.id).reduce(func(sum,z):return sum+int(z.amount),0),"actual first-before-basic, single damage, no mana or false active cast"):finish();return
	ck(initial[0].cells==G.path(s.units,a.id,h.id) and initial[0].source_body==h.source_appearance and harm[0].target_body==a.source_appearance and initial[0].rank==12 and initial[0].chance_pct==40,"real approach and exact ordinal")
	evidence.initiative={"incoming_hero_hp":[saved_hp,h.hp],"events":ev.events,"seed":seeded}
	s.start(p,seeded);a=s.units.enemy2;h=s.units.hero1;focus(s,a.id);a.hp=1;s.rng.seed=seeded
	var killed=s.act("attack",h.id)
	evidence.killed=killed.events
	ck(killed.events.any(func(z):return z.kind=="defeat" and z.skill==L.INITIATIVE and z.target==a.id) and not killed.events.any(func(z):return z.kind=="cast" and z.skill=="attack" and z.actor==a.id),"true original attacker death cancels pending hit")
	s.start(p,seeded);a=s.units.enemy2;h=s.units.hero1;focus(s,a.id);a.erase(C.MELEE)
	ck(not s.act("attack",h.id).events.any(func(z):return z.kind=="initiative_strike"),"range-unproven ordinary attack gets no reactive roll")
	s.start(p,seeded);a=s.units.enemy2;h=s.units.hero1;focus(s,a.id);h.sleep=1
	ck(not s.act("attack",h.id).events.any(func(z):return z.kind=="initiative_strike"),"asleep defender cannot react")
	s.start(p,seeded);a=s.units.enemy2;h=s.units.hero1;focus(s,h.id)
	ck(not s.act(L.INITIATIVE,a.id).ok,"cannot manually invoke passive")
	var clone=h.duplicate(true);R.strip_alternate(clone)
	ck(not clone.has(R.MARK),"other body never inherits")
	# Actual flame high rank three normal ground targets and only reviewed
	# identity gets ghost bonus. Source sample has no real ghost model.
	p=profiles[L.FLAME];b.encounter=original.duplicate(true);Form.extend(b.encounter,5);s.start(p,23);b.encounter=original;focus(s,"hero1");h=s.units.hero1
	s.units.enemy3.airborne=true;mp=h.mp
	var legal=s.targets(L.FLAME);var before=s.rng.state;var want=[]
	var order_=["enemy2","enemy1","enemy4"]
	for id in order_:want.append(mini(s.units[id].hp,maxi(1,roundi(s._damage(h,s.units[id],1.)*.60))))
	s.rng.state=before
	ev=s.act(L.FLAME,"enemy2")
	var hits=ev.events.filter(func(z):return z.kind=="damage" and z.skill==L.FLAME)
	if not ck(ev.ok and h.mp==mp-55 and hits.size()==3 and hits.map(func(z):return z.target)==order_ and hits.map(func(z):return z.amount)==want and not "enemy3" in legal and hits.all(func(z):return not z.ghost_bonus and z.rank==12 and z.source_body==h.source_appearance),"high original flame three true ground direct hits no guessed ghost"):finish();return
	var flame=s._school_rows[L.FLAME]
	ck(not flame.ghost_reviewed.is_empty(),"actual reviewed source ghost rows available")
	if not flame.ghost_reviewed.is_empty():
		var ghost_id=flame.ghost_reviewed.keys()[0];var marker={"source_type":ghost_id,"source_appearance":"monster_"+str(flame.ghost_reviewed[ghost_id]),"original_monster_target":true}
		ck(is_equal_approx(O.hit_ratio(marker,flame),.69),"reviewed actual identity relative 15%")
		marker.source_appearance="monster_480";ck(is_equal_approx(O.hit_ratio(marker,flame),.60),"wrong-body no bonus")
	evidence.flame={"hits":hits,"target_count":ev.events[0].target_count}
	var coverage={}
	for school in range(1,7):
		var m=b.school_training if school==2 else b.combat_school_advanced[school];var ranks={}
		for id in m.visible_ids():
			var n=0
			for i in range(1,13):
				if m.rank_row(id,i).is_empty():break
				n=i
			ranks[id]=n
		coverage[str(school)]=ranks
	evidence.coverage=coverage
	finish()
