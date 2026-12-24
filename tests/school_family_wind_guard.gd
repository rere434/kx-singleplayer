extends "res://tests/school_assistance_logic.gd"
const Kin=preload("res://game/school_family_passives.gd")
const FW=preload("res://game/school_family_wind_ranks.gd")
const Vis=preload("res://fx/secondary_school.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
func finish():print("FAMILY_WIND_GUARD ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	var h=OS.get_environment("HOME").simplify_path();var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if not ck(h.get_file().begins_with("kx-m60-family-wind-guard-") and not FileAccess.file_exists(FW.OVER),"isolated controlled fixture"):finish();return
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"actual source rows"):finish();return
	var roles=Role.new();roles.load_local(src);var g=Growth.new().setup(b)
	for sid in [2,3]:
		var m=b.school_training if sid==2 else b.combat_school_advanced[3]
		var p=roles.candidate(g,sid,0,"族法受控","adventure").profile;p.gold=10000;p.level=193
		if not ck(learn(m,p,"200022" if sid==2 else "300526"),"predecessor in controlled profile"):finish();return
		var raw=Table.new().table(m.files[2],FW.SCHOOLS[sid],false)
		for id in FW.SCHOOLS[sid]:
			var passive=id!=FW.WIND
			for n in range(1,13):
				var row=m.rank_row(id,n);var key=id+"%02d"%n
				var want=n+1 if passive else FW.PCT[n-1]
				if not ck(row.rank==n and row.percent==want and row.cost==(0 if passive else FW.COST[n-1]) and row.targets==(0 if passive else 2 if n<=3 else 3),"exact rank/cost/pct/target cap "+key):finish();return
				if passive:
					if not ck(row.passive and not row.has("route_proof") and row.reviewed.size()==(22 if id==Kin.SEA else 13) and (n==1 or row.passive_source_proof==raw[key].route),"strict source stub, actual reviewed list, no active cast "+key):finish();return
				else:
					if not ck(FW.exact_route(row.route_proof,raw[key].route) and Vis.requires_exact_grade(id) and row.route_proof.actions.uAtkDelay==("1000" if n<=2 else "3000"),"exact wind source timing, no I fallback "+key):finish();return
				var low=p.duplicate(true);low.level=row.level-1;var before=p.duplicate(true);var q=m.quote(p,id)
				if not ck(q.ok and not m.commit(p,q.token,func(_d):return {"ok":false}).ok and p==before and not m.quote(low,id).ok and learn(m,p,id) and m.read(p).known[id]==n,"atomic allowed controlled tuition "+key):finish();return
			ck(not m.quote(p,id).ok and m.rank_row(id,13).is_empty(),"max XII no overcharge")
			if passive:
				var row=m.current_row(p,id);var kind="100110" if id==Kin.SEA else "300400";var look="monster_"+row.reviewed[kind]
				var pet={"id":"actual-shaped","side":"ally","source_pet_id":"native-key","source_type":kind,"source_appearance":look,"assist_uid":"kx-fixture-birth","auto_template":"controlled_only","def":100,"hp":100}
				var ac={"id":"native-key","type_id":kind,"avatar":look,"deployed":true,"birth6":{"schema":"kx.pet-individual/1","type_id":kind,"uid":"kx-fixture-birth"}}
				Kin.apply_start(pet,ac,row)
				var expected=87 if id==Kin.SEA else 113;var actual=Kin.incoming(pet,100) if id==Kin.SEA else Kin.outgoing(pet,100)
				if not ck(actual==expected and pet[Kin.KEY].rank==12 and pet[Kin.KEY].percent==13,"controlled real reviewed body 100->"+str(expected)):finish();return
				evidence[id]={"before":100,"after":actual,"row_matches":row.reviewed.size()}
				var wrong=pet.duplicate(true);wrong.assist_uid="different"
				ck(Kin.incoming(wrong,100)==100 and Kin.outgoing(wrong,100)==100 and Vis.family_label(wrong).is_empty(),"different UID gets no benefit")
				wrong=pet.duplicate(true);wrong.source_appearance="monster_wrong"
				ck(Kin.incoming(wrong,100)==100 and Kin.outgoing(wrong,100)==100,"wrong model gets no benefit")
				wrong=pet.duplicate(true);wrong.hp=0
				ck(Kin.incoming(wrong,100)==100 and Kin.outgoing(wrong,100)==100,"defeat stops benefit")
				wrong=pet.duplicate(true);wrong.erase(Kin.KEY);var reserve=ac.duplicate(true);reserve.deployed=false
				Kin.apply_start(wrong,reserve,row);ck(not wrong.has(Kin.KEY),"reserve cannot instantiate passive")
				if id==Kin.SEA:
					var def=pet.duplicate(true);def.erase(Kin.KEY);var mode=row.duplicate(true);mode.mode="defense_pct"
					Kin.apply_start(def,ac,mode);Kin.apply_start(def,ac,mode)
					ck(def.def==113 and Kin.incoming(def,100)==100,"configuration defense alternative applied only once, not stacked damage reduction")
		var sim=Sim.new().setup(b);var old=b.encounter.duplicate(true)
		if sid==3:
			if not ck(Form.extend(b.encounter,10),"controlled larger original shaped target set"):finish();return
		sim.start(p,777);b.encounter=old;focus(sim,"hero1")
		if not ck(not (Kin.SEA if sid==2 else Kin.GHOST) in sim.units.hero1.skills and sim._skill(Kin.SEA if sid==2 else Kin.GHOST).is_empty(),"passive never cast by owner"):finish();return
		if sid==3:
			var sk=sim._skill(FW.WIND);var legal=sim.targets(FW.WIND);var u=sim.units.hero1;var mp=u.mp;var snapshot=sim.snapshot()
			var result=sim.act(FW.WIND,legal.back());var events=result.events;var cast=events.filter(func(e):return e.kind=="cast" and e.skill==FW.WIND);var hits=events.filter(func(e):return e.kind=="damage" and e.skill==FW.WIND)
			if not ck(result.ok and cast.size()==1 and hits.size()==3 and cast[0].wind_targets.size()==3 and mp-u.mp==100 and hits.all(func(e):return e.rank==12 and e.source_body==u.source_appearance and e.target_body==sim.units[e.target].source_appearance),"exact three true controlled enemy recipients and single payment"):finish();return
			var looks={};for key in sim.units:looks[key]=sim.units[key].source_appearance
			var pos=func(_x):return Vector2.ZERO
			var idx=events.find(cast[0]);var timeline=Vis.plan(events,idx,sk.route_proof.actions,pos,pos,looks,snapshot)
			ck(timeline.pulses.size()==1 and timeline.pulses[0].contacts.size()==3 and timeline.first_impact==3.,"one true original rank XII impact at 3s")
			var forged=events.duplicate(true);forged[events.find(hits[0])].rank=1
			ck(Vis.plan(forged,idx,sk.route_proof.actions,pos,pos,looks,snapshot).pulses[0].contacts.size()==2,"lower-rank false contact rejected")
			ck(Vis.choose_route_grade(FW.WIND,12,true,func(_id,n):return {"I":true} if n==1 else {}).route.is_empty(),"missing XII cannot borrow I")
			evidence.wind={"cost":100,"percent":58,"hits":hits.size(),"delay":timeline.first_impact}
	var out=FileAccess.open(FW.OVER,FileAccess.WRITE);out.store_string('{"enabled":false}');out.close()
	ck(not b.school_training.family_wind.unchanged(b.school_training,Kin.SEA) and b.school_training.rank_row(Kin.SEA,12).is_empty() and b.school_training.rank_row(Kin.SEA,1).rank==1,"policy change no stale upper grade admission; first I safe")
	finish()
