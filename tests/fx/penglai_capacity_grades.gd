extends "res://tests/fx/vital_caps_routes.gd"
# Media routing, not a synthetic playable five-slot team or a learning receipt.
func run():
	var aa=OS.get_cmdline_user_args()
	if aa.size()!=2:quit(2);return
	var b=Book.new();b.setup();var sim=Sim.new().setup(b);sim.start(Progress.new().setup(b).new_profile(),99)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,640);ar.set_meta("prepared_fx_cache",aa[1]);ar.setup(aa[0],{},sim.snapshot());fx=ar.sk_fx
	for id in ["200000","200001"]:
		var looks={"hero1":"given-owner"};var units=[{"id":"hero1","side":"ally","hp":500,"source_appearance":looks.hero1}]
		for j in 6:
			var uid="ally"+str(j);looks[uid]="given-"+uid;units.append({"id":uid,"side":"ally","hp":500,"source_appearance":looks[uid]})
		var pos=func(dst):return Vector2(20*looks.keys().find(dst),50)
		for n in range(1,13):
			var key=id+":"+str(n);var row=fx.describe(id,n)
			var variant=mini(5,ceili(n*.5));var suffix="" if variant==1 else "_%d"%variant
			var hit="magic_200000"+suffix if id=="200000" else "magic_200001_hit"+("" if variant==1 else str(variant))
			var groups=row.groups
			ck(groups.map(func(q):return q.name)==["magic_fz_discharge"+suffix,"magic_"+id+"_screen"+suffix,hit] and groups.map(func(q):return q.anchor)==["caster","ground" if id=="200000" else "screen","target"],"original variant and anchor "+key)
			ck(int(row.actions.uHitAction)==0 and int(row.actions.uHitCount)==1 and int(row.actions.uAtkAction)==612 and int(row.actions.uAtkDelay)==1800,"no invented impact/receiver motion "+key)
			ck(Plan.requires_exact_grade(id) and ar.graded_status.has(key) and ar._exact_status_ref(id,n).get("name")==("magic600_2" if id=="200000" else "magic601_2"),"independent local state "+key)
			var c={"kind":"cast","skill":id,"actor":"hero1","target":"ally0","rank":n,"source_route":row,"source_body":looks.hero1}
			var events=[c]
			for j in 6:
				var uid="ally"+str(j);var e_=e(id,uid,6)
				e_.merge({"rank":n,"target_body":looks[uid],"source_body":looks.hero1},true);events.append(e_)
			var plan=Plan.plan(events,0,row.actions,pos,pos,looks,{"units":units})
			var max_n=Plan.GRADE_TURNS[n-1]
			ck(plan.effect_time.size()==max_n and plan.pulses.size()==1 and plan.pulses[0].contacts.size()==max_n and plan.effect_time.values().all(func(t):return is_equal_approx(t,1.8)),"no target over/under allocation "+key)
			var broken=events.slice(0,2).duplicate(true);broken[1].target_body="some other skin"
			ck(Plan.plan(broken,0,row.actions,pos,pos,looks,{"units":units}).effect_time.is_empty(),"mismatched body refuses art "+key)
			var wrong=units.duplicate(true);wrong[1].side="enemy"
			ck(Plan.plan(events.slice(0,2),0,row.actions,pos,pos,looks,{"units":wrong}).effect_time.is_empty(),"hostile cannot receive allied cue "+key)
			broken=events.slice(0,2).duplicate(true);broken[1].rank=13-n
			ck(Plan.plan(broken,0,row.actions,pos,pos,looks,{"units":units}).effect_time.is_empty(),"wrong grade dropped "+key)
			var wearer=units[1].duplicate(true);wearer.school_support_status={id:{"turns":2,"percent":6,"scope":Plan.SUPPORT_STATS[id],"rank":n,"source_body":looks.hero1,"target_body":wearer.source_appearance,"target_seat":wearer.id}}
			ck(Plan.lasting_states(wearer).get(id)==2 and Plan.state_rank(wearer,id)==n,"real same target state "+key)
			wearer.source_appearance="other-body";ck(not Plan.lasting_states(wearer).has(id),"another body cannot wear stale state "+key)
	ar.free();print("PENGLAI_CAP_GRADES_FX ",JSON.stringify({"checks":checks,"errors":errors,"scope":"exact original 24 grades plus isolated presentation/hypothetical target count only"}));quit(0 if errors.is_empty() else 1)
