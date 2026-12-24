extends "res://tests/school_assistance_logic.gd"
const D=preload("res://game/shura_disarm_state.gd")
const C=preload("res://game/trio_followup_lessons.gd")
const T=preload("res://game/zen_thunder_charge_ranks.gd")
const DGrade=preload("res://game/trio_ranks.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const Recovery=preload("res://game/school_recovery.gd")
const DMP=[3,10,17,25,31,39,46,65,72,80,90,105]
const DCOUNT=[2,2,2,3,3,4,4,5,5,5,5,5]
const DPC=[10,11,12,12,14,16,18,18,20,22,24,25]
const DTURN=[2,2,2,2,2,4,4,5,5,5,5,5]
func finish():print("DISARM_THUNDER_GUARD ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func fixed_order(s):
	for id in s.units:
		var u=s.units[id]
		u.spd=100 if id=="hero1" else 120 if id=="hero2" else 80
		if u.side=="enemy":u.hp=90000;u.max_hp=90000
	s.order=s.units.keys()
	s.order.sort_custom(func(a,b):return s.units[a].spd>s.units[b].spd if s.units[a].spd!=s.units[b].spd else str(a)<str(b))
	focus(s,"hero1")
func next_turn(s):
	for i in 50:
		if s.actor=="hero1" or s.result!="":break
		var z=s.act("defend",s.actor)
		if not z.ok:break
func go():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-m64-guard-"),"isolated controlled test"):finish();return
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual original source"):finish();return
	var sh=b.combat_school_advanced[3];var zn=b.combat_school_advanced[4]
	var role=Role.new();role.load_local(src);var g=Growth.new().setup(b)
	var ps=role.candidate(g,3,0,"化兵受控","adventure").profile;ps.level=193;ps.gold=13000
	var pz=role.candidate(g,4,0,"天雷受控","adventure").profile;pz.level=193;pz.gold=13000
	if not ck(learn(zn,pz,"400028") and learn(zn,pz,"400027"),"controlled actual source prerequisites"):finish();return
	var raw=Table.new().table(sh.files[2],[D.ID,T.ID],false,{T.ID:[89]})
	var ds=[]
	var ts=[]
	for n in range(1,13):
		var i=n-1
		var row=sh.rank_row(D.ID,n);var charge=zn.rank_row(T.ID,n)
		if not ck(row.rank==n and row.cost==DMP[i] and row.targets==DCOUNT[i] and row.percent==DPC[i] and row.turns==DTURN[i] and row.status_group=="magic505_2" and row.route_proof==raw[D.ID+"%02d"%n].route,"exact original disarm "+str(n)):finish();return
		if not ck(charge.rank==n and charge.cost==T.MP[i] and charge.charge_speed_pct==T.SPD[i] and (charge.charge_flat==T.VALUE[i] if n<=4 else charge.charge_total_pct==T.VALUE[i]) and charge.route_proof==raw[T.ID+"%02d"%n].route,"exact original charge "+str(n)):finish();return
		for kv in [[sh,ps,D.ID,row],[zn,pz,T.ID,charge]]:
			var before=kv[1].duplicate(true);var q=kv[0].quote(kv[1],kv[2]);var low=kv[1].duplicate(true);low.level=kv[3].level-1
			if not ck(q.ok and not kv[0].commit(kv[1],q.token,func(_x):return {"ok":false}).ok and kv[1]==before and not kv[0].quote(low,kv[2]).ok and learn(kv[0],kv[1],kv[2]),"actual source atomic grade "+kv[2]+" "+str(n)):finish();return
		var sim=Sim.new().setup(b);var old=b.encounter.duplicate(true);Form.extend(b.encounter,10);sim.start(ps,198);b.encounter=old;focus(sim,"hero1")
		var u=sim.units.hero1;u.mp=2000;u.max_mp=2000
		var legal=sim.targets(D.ID);var target=legal.back();var hp=sim.units[target].hp
		if not ck(not sim.act(D.ID,"hero2").ok and u.mp==2000,"disarm wrong side not charged"):finish();return
		var z=sim.act(D.ID,target);var events=z.events;var c=events[0];var applied=events.filter(func(x):return x.kind=="debuff" and x.skill==D.ID)
		if not ck(z.ok and u.mp==2000-row.cost and c.rank==n and c.disarm_targets.size()==row.targets and c.disarm_targets[0]==target and applied.size()==row.targets and sim.units[target].hp==hp and not events.any(func(x):return x.kind=="damage" and x.skill==D.ID),"disarm true target cap, debit and no direct hit"):finish();return
		var v=sim.units[target]
		if not ck(applied.all(func(x):return x.rank==n and x.attempt_rank==n and x.refreshed and x.source_id==u.id and x.target_body==sim.units[x.target].source_appearance and x.source_status_group=="magic505_2" and x.source_event_group=="NULL") and D.proof(v).rank==n and D.outgoing(v,400)==roundi(400*(1.-row.percent*.01)),"actual rank and outgoing scalar "+str(n)):finish();return
		var alternate=v.duplicate(true);alternate.source_appearance="different_body"
		ck(not D.active(alternate) and D.outgoing(alternate,400)==400,"receiver-bound")
		var testrow=sh.rank_row(D.ID,1).duplicate(true);testrow.refresh_curse=false
		var ev=[{"kind":"cast","skill":D.ID,"actor":u.id,"target":v.id}]
		D.cast(sim,ev,u,v.id,[v.id],testrow)
		ck(ev[-1].rank==n and ev[-1].attempt_rank==1 and not ev[-1].refreshed and D.proof(v).rank==n,"no refresh retains actual old rank")
		for i2 in int(row.turns):D.age(v)
		ck(not D.active(v) and not v.has("huabing_proof") and D.outgoing(v,400)==400,"recipient lifetime expires exactly")
		ds.append([row.cost,row.targets,row.percent,row.turns])
		sim=Sim.new().setup(b);sim.start(pz,917);fixed_order(sim)
		u=sim.units.hero1;u.mp=2000;u.max_mp=2000
		var enemy=sim.units.enemy1;var before_hp=enemy.hp
		if not ck(not sim.act(T.ID,enemy.id).ok and u.mp==2000 and sim.targets(T.ID)==["hero1"],"charge must be self"):finish();return
		z=sim.act(T.ID,"hero1");c=z.events[0]
		if not ck(z.ok and c.rank==n and c.phase=="charge" and u.mp==2000-charge.cost and enemy.hp==before_hp and C.pending(u) and u[C.CHARGE].rank==n and u[C.CHARGE].source_body==u.source_appearance and z.events.any(func(x):return x.kind=="charge" and x.rank==n and x.source_status_group=="magic400020_statuslast"),"one cast spends exact original charge cost"):finish();return
		next_turn(sim)
		if not ck(sim.actor=="hero1" and sim.round_no==2 and C.initiative(u,2)==roundi(100*(1.+T.SPD[i]*.01)) and sim._skill(T.ID).rank==n and sim._skill(T.ID).phase=="release" and not sim._skill(T.ID).has("route_proof"),"next initiative uses stored grade, release has no native charge route"):finish();return
		# Controlled stored-charge proof: an alternate currently learned
		# grade cannot reinterpret an already paid charge.
		sim._school_rows[T.ID]=zn.rank_row(T.ID,1).duplicate(true)
		ck(sim._skill(T.ID).rank==n,"release rank frozen at charge")
		var current_mp=u.mp;var rng_state=sim.rng.state
		var raw_hit=sim._damage(u,enemy,1.)
		sim.rng.state=rng_state
		var expected=raw_hit+(roundi(T.VALUE[i]*sim._v.guard_factor) if enemy.guard else T.VALUE[i]) if n<=4 else maxi(1,roundi(raw_hit*T.VALUE[i]*.01))
		z=sim.act(T.ID,enemy.id)
		var hits=z.events.filter(func(x):return x.kind=="damage" and x.skill==T.ID)
		if not ck(z.ok and z.events[0].rank==n and z.events[0].phase=="release" and not z.events[0].has("source_route") and hits.size()==1 and hits[0].rank==n and hits[0].target_body==enemy.source_appearance and hits[0].source_body==u.source_appearance and enemy.hp==before_hp-expected and u.mp==current_mp and not C.pending(u),"one actual release exact HP formula + no second charge: "+str(n)+" expected "+str(expected)):finish();return
		ts.append([charge.cost,charge.charge_speed_pct,T.VALUE[i],expected])
	ck(not sh.quote(ps,D.ID).ok and not zn.quote(pz,T.ID).ok and zn.rank_row(T.ID,89).is_empty(),"XII is actual max; 89 not tree")
	evidence.disarm=ds;evidence.thunder=ts
	var f=FileAccess.open(DGrade.OVERRIDE,FileAccess.WRITE);f.store_string('{"disarm_duration_mode":"strict"}');f.close()
	ck(sh.rank_row(D.ID,12).is_empty() and sh.read(ps).known[D.ID]==12,"stale configured resolved upper row unavailable, save unchanged")
	sh.load_source(src)
	ck(sh.rank_catalog.limit[D.ID]==3 and sh.rank_catalog.gap[D.ID].contains("严格模式"),"strict actual version difference cap III")
	f=FileAccess.open(DGrade.OVERRIDE,FileAccess.WRITE);f.store_string('{"disarm_duration_mode":"client_table"}');f.close()
	sh.load_source(src);ck(sh.rank_row(D.ID,4).turns==3 and sh.rank_row(D.ID,5).turns==3 and sh.rank_row(D.ID,4).guide_turns==2 and sh.rank_row(D.ID,12).turns==5,"explicit actual source-duration alternative")
	var temp=Sim.new().setup(b);temp.start(ps,21);focus(temp,"hero1");var v=temp.units.enemy1
	temp.act(D.ID,v.id);Recovery.cleanse(v,true);ck(not D.active(v) and not v.has("huabing_proof"),"cleanse removes receiver proof")
	f=FileAccess.open(T.OVER,FileAccess.WRITE);f.store_string('{"enabled":false}');f.close()
	ck(zn.rank_row(T.ID,12).is_empty() and zn.read(pz).known[T.ID]==12 and not zn.rank_row(T.ID,1).is_empty(),"disabled upper charge does not erase learned XII or unrelated old I")
	finish()
