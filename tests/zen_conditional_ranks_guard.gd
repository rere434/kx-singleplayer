extends "res://tests/school_assistance_logic.gd"
const Z=preload("res://game/zen_conditional_ranks.gd")
const F=preload("res://game/school_control_followups.gd")
const Seal=preload("res://game/school_control.gd")
const Sleep=preload("res://game/trio_branch_lessons.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const T=preload("res://game/school_accuracy_ranks.gd")
func finish():print("ZEN_CONDITIONS_GUARD ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	var h=OS.get_environment("HOME").simplify_path();var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if not ck(h.get_file().begins_with("kx-m62-zen-guard-") and not FileAccess.file_exists(Z.OVER),"isolated controlled fixture"):finish();return
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"actual source"):finish();return
	var role=Role.new();role.load_local(src);var g=Growth.new().setup(b);var m=b.combat_school_advanced[4];var sm=b.combat_school_advanced[3]
	var p=role.candidate(g,4,0,"禅术受控","adventure").profile;p.level=193;p.gold=10000
	for id in ["400028","400027"]:
		if not ck(learn(m,p,id),"source prior "+id):finish();return
	var raw=T.new().table(m.files[2],Z.IDS,false,{"400304":[81]})
	if not ck(raw.has("40030481") and m.rank_row("400304",81).is_empty() and Z.no_new_status(m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])),"actual special rank81 not tree and no lasting status"):finish();return
	for id in Z.IDS:
		var data=[]
		for n in range(1,13):
			var i=n-1;var row=m.rank_row(id,n);var key=id+"%02d"%n
			if not ck(row.rank==n and row.cost==Z.COST[id][i] and row.percent==Z.PCT[i] and row.bonus_pct==Z.BONUS[id][i] and row.level==Z.LV[id][i] and Z.exact_route(row.route_proof,raw[key].route),"actual exact route and original level/MP/bonus "+key):finish();return
			var low=p.duplicate(true);low.level=row.level-1;var before=p.duplicate(true);var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==before and not m.quote(low,id).ok and learn(m,p,id) and m.read(p).known[id]==n,"actual source grade gate and atomic controlled tuition "+key):finish();return
			data.append([row.level,row.cost,row.percent,row.bonus_pct])
		ck(m.rank_row(id,13).is_empty() and not m.quote(p,id).ok,"XII max");evidence[id]=data
	var shadow=role.candidate(g,3,0,"真实源跨系受控","adventure").profile;shadow.level=193;shadow.gold=10000
	for id in ["300526","300027","300026","300076"]:
		if not ck(learn(sm,shadow,id),"independently actual source condition course "+id):finish();return
	var sh=Sim.new().setup(b);sh.start(shadow,89)
	var sim=Sim.new().setup(b)
	for id in Z.IDS:
		var condition_id="300026" if id=="400306" else "300076"
		for active in [false,true]:
			sim.start(p,77);focus(sim,"hero1");var u=sim.units.hero1;var v=sim.units.enemy2;var sk=sim._skill(id);var mp=u.mp
			var condition_events=[]
			if active:
				var real=sm.current_row(shadow,condition_id)
				if condition_id=="300026":Sleep.apply_sleep(sim,condition_events,sh.units.hero1,real,v.id,[v.id],condition_id)
				else:Seal.cast(sim,condition_events,sh.units.hero1,condition_id,v.id,[v.id],real)
				if not ck(F.condition_met(v,sk.condition) and not condition_events.is_empty(),"actual independently verified source control, controlled cross-school pair"):finish();return
			var hp=v.hp;var rewind=sim.rng.state;var base=sim._damage(u,v,1.);sim.rng.state=rewind
			var percent=float(sk.percent)+(float(sk.bonus_pct) if active else 0.);var expected=mini(hp,roundi(base*percent*.01))
			var r=sim.act(id,v.id);var hits=r.events.filter(func(e):return e.kind=="damage" and e.skill==id);var cast=r.events.filter(func(e):return e.kind=="cast" and e.skill==id)
			if not ck(r.ok and hits.size()==1 and cast.size()==1 and mp-u.mp==sk.cost and hp-v.hp==expected and hits[0].amount==expected and hits[0].rank==12 and hits[0].source_body==u.source_appearance and hits[0].target_body==v.source_appearance and cast[0].source_id==u.id and cast[0].target_body==v.source_appearance and hits[0].condition_met==active and hits[0].effective_damage_pct==percent,"XII exact pre-hit condition, one actual receipt and loss "+id+"/"+str(active)):finish();return
			evidence[id+":"+str(active)]={"base":base,"actual":expected,"effective":percent}
	# A sleep-induced controlled miss must not yield conditional damage.
	sim.start(p,93);focus(sim,"hero1");var u=sim.units.hero1;var v=sim.units.enemy2
	Sleep.apply_sleep(sim,[],sh.units.hero1,sm.current_row(shadow,"300026"),v.id,[v.id],"300026")
	Accuracy.set_status(v,"200011",{"scope":"dodge_pct","turns":2,"percent":20,"rank":1,"scale":5.,"hit_scope":"all_direct"},true)
	var hp=v.hp;var miss=sim.act("400306",v.id)
	ck(miss.ok and v.hp==hp and miss.events.any(func(e):return e.kind=="evade" and e.incoming_skill=="400306" and e.rank==12 and e.target_body==v.source_appearance) and not miss.events.any(func(e):return e.kind=="damage" and e.skill=="400306"),"miss never fake condition injury")
	var setting=FileAccess.open(F.LOCAL,FileAccess.WRITE);setting.store_string('{"bonus_mode":"after_base"}');setting.close()
	ck(not m.zen_condition_ranks.unchanged(m),"config change invalidates old source admission")
	m.load_source(src)
	ck(m.rank_row("400306",12).bonus_mode=="after_base" and m.rank_row("400304",12).bonus_mode=="after_base","independent source revalidation adopts explicit multiplier option")
	sim.start(p,77);focus(sim,"hero1");u=sim.units.hero1;v=sim.units.enemy2
	Sleep.apply_sleep(sim,[],sh.units.hero1,sm.current_row(shadow,"300026"),v.id,[v.id],"300026")
	var current=sim._skill("400306");var actual_condition=F.condition_met(v,"sleep")
	var mult=sim.act("400306",v.id)
	ck(current.get("bonus_mode")=="after_base" and actual_condition and mult.ok and mult.events.any(func(e):return e.kind=="damage" and e.skill=="400306" and is_equal_approx(e.effective_damage_pct,210.25)),"alternative 145x1.45, not stacked base-add plus product "+str([current.get("bonus_mode"),actual_condition,mult.get("events",[])]))
	setting=FileAccess.open(Z.OVER,FileAccess.WRITE);setting.store_string('{"enabled":false}');setting.close()
	ck(m.rank_row("400306",12).is_empty() and m.rank_row("400306",1).rank==1 and m.read(p).known["400306"]==12,"upper off preserves existing I and stored XII")
	finish()
