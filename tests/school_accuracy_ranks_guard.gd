extends "res://tests/school_assistance_logic.gd"
const Attr=preload("res://game/school_accuracy.gd")
const AR=preload("res://game/school_accuracy_ranks.gd")
const AS=preload("res://game/school_accuracy_skills.gd")
const V=preload("res://fx/secondary_school.gd")
func finish():print("ATTRIBUTE_RANKS_GUARD ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func put(d:Dictionary):
	var f=FileAccess.open(AR.LOCAL_RANK,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func go():
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-m59-attribute-guard-") and not FileAccess.file_exists(AR.LOCAL_RANK),"isolated controlled fixture"):finish();return
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"real original source"):finish();return
	var role=Role.new();role.load_local(src);var g=Growth.new().setup(b)
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	var profiles={}
	for sid in [2,3]:
		var m=b.school_training if sid==2 else b.combat_school_advanced[3]
		var p=role.candidate(g,sid,0,"属性阶受控","adventure").profile
		p.level=193;p.gold=10000
		for id in (["200005","200007"] if sid==2 else ["300005","300067"]):if not ck(learn(m,p,id),"controlled prior "+id):finish();return
		for id in AS.COURSE_IDS[sid]:
			var rows=[]
			for n in range(1,13):
				var row=m.rank_row(id,n);var key=id+":"+str(n)
				if not ck(not row.is_empty() and row.rank==n and V.requires_exact_grade(id) and fx.routes.has(key) and AR.exact_route(row.route_proof,fx.routes[key]),"exact native row and cache key "+key):finish();return
				var expected=100 if id=="200011" and n==6 else AR.RAW_MP[id][n-1]
				var signed=AR.pct(id,n-1)*(1 if sid==2 else -1)
				if not ck(row.cost==expected and row.level==AR.LV[id][n-1] and row.percent==signed and row.targets==AR.CAP[n-1] and row.turns==AR.CAP[n-1] and row.get("gp_cost",0)==0,"source cost/level/target cap/pct/time "+key):finish();return
				var prev=p.duplicate(true);var fee=int(m.cfg.fees[id]) if n==1 else m.tuition(id,n) if sid==2 else m.rank_for(id).fee(id,n)
				var low=p.duplicate(true);low.level=row.level-1
				if not ck(not m.quote(low,id).ok,"lower-level fails "+key):finish();return
				var q=m.quote(p,id)
				if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==prev and learn(m,p,id) and p.gold==prev.gold-fee and m.read(p).known[id]==n,"atomic simulated legal selection and tuition "+key):finish();return
				rows.append([row.cost,row.targets,row.turns,row.percent])
			ck(not m.quote(p,id).ok and m.rank_row(id,13).is_empty(),"XII stops "+id);evidence[id]=rows
		profiles[sid]=p
		var old=b.encounter.duplicate(true)
		if not ck(Form.extend(b.encounter,10),"controlled large real-source-shaped fixture"):finish();return
		var sim=Sim.new().setup(b);sim.start(p,312);b.encounter=old
		for id in AS.COURSE_IDS[sid]:
			focus(sim,"hero1");var legal=sim.targets(id);var chosen=legal.back();var row=sim._skill(id)
			var snapshot=sim.snapshot();var u=sim.units.hero1;var mp=u.mp
			var r=sim.act(id,chosen);var events=r.events
			var casts=events.filter(func(e):return e.kind=="cast" and e.skill==id);var results=events.filter(func(e):return e.kind==("buff" if sid==2 else "debuff") and e.skill==id)
			if not ck(r.ok and casts.size()==1 and casts[0].attribute_targets[0]==chosen and results.size()==mini(5,legal.size()) and mp-u.mp==row.cost and results.all(func(e):return e.rank==12 and e.attempt_rank==12 and e.target in legal and e.target_body==sim.units[e.target].source_appearance),"rank XII exactly up to five legal real-shaped targets "+id):finish();return
			var looks={};for k in sim.units:looks[k]=sim.units[k].source_appearance
			var pos=func(_k):return Vector2.ZERO
			var ix=events.find(casts[0]);var plan=V.plan(events,ix,row.route_proof.actions,pos,pos,looks,snapshot)
			if not ck(not plan.is_empty() and plan.pulses[0].contacts.size()==results.size(),"all actual grade XII contacts only "+id):finish();return
			var wrong=events.duplicate(true);wrong[ix].attribute_targets.append("wrong")
			ck(V.plan(wrong,ix,row.route_proof.actions,pos,pos,looks,snapshot).is_empty(),"extra fake roster refuses plan")
			wrong=events.duplicate(true);wrong[events.find(results[0])].target_body="wrong"
			ck(V.plan(wrong,ix,row.route_proof.actions,pos,pos,looks,snapshot).pulses[0].contacts.size()==results.size()-1,"wrong body refuses one contact")
			ck(V.choose_route_grade(id,12,true,func(_id,n):return {"I":true} if n==1 else {}).route.is_empty(),"missing XII never borrows I")
			var v=sim.units[chosen]
			if not ck(Attr.state(v,id).rank==12,"real layer preserved after cast"):finish();return
			for i in range(5):Attr.age(v)
			ck(Attr.state(v,id).is_empty(),"five recipient own turns expire")
	var pm=b.school_training;var sm=b.combat_school_advanced[3]
	put({"cloud_vi_mp":"strict","dream_tail":"strict"})
	ck(not pm.accuracy_ranks.unchanged(pm) and not sm.accuracy_ranks.unchanged(sm),"policy changes reject stale high grades")
	pm.accuracy_ranks.parse_accuracy(pm);sm.accuracy_ranks.parse_accuracy(sm)
	ck(pm.rank_limit("200011")==5 and pm.rank_row("200011",6).is_empty() and pm.rank_limit("200009")==12 and pm.rank_limit("200010")==12,"strict only blocks disputed cloud rank chain")
	ck(sm.rank_for("300011").limit["300011"]==8 and sm.rank_row("300011",9).is_empty() and sm.rank_row("300010",12).rank==12,"strict only blocks duplicated dream tail")
	ck(pm.read(profiles[2]).known["200011"]==12 and sm.read(profiles[3]).known["300011"]==12,"cannot erase saved earned rank under strict policy")
	put({"cloud_vi_mp":"client_table"});pm.accuracy_ranks.parse_accuracy(pm)
	ck(pm.rank_row("200011",6).cost==10 and pm.rank_row("200011",12).cost==200,"explicit client 10MP mode only at VI")
	put({"enabled":false});pm.accuracy_ranks.parse_accuracy(pm)
	ck(pm.rank_row("200011",1).rank==1 and pm.rank_row("200011",2).is_empty(),"upper feature disabled preserves verified I")
	# Synthetic manipulation confined to an in-memory string, not source assets.
	var raw=sm.text(sm.files[0]);var want=AR.texts(raw,"300011","verified_guide_sequence")
	ck(want.get("dream_duplicate_verified",false) and AR.text_matches("300011",11,want.get("Explain12","")),"exact four original duplicate keys reconciled")
	ck(AR.texts(raw.replace("消耗160点法力，施展迷魂","消耗161点法力，施展迷魂"),"300011","verified_guide_sequence").is_empty(),"differing duplicate tuple rejected")
	finish()
