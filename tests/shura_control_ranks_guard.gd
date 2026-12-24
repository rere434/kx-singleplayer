extends "res://tests/school_assistance_logic.gd"
const CR=preload("res://game/shura_control_ranks.gd")
const SC=preload("res://game/school_control.gd")
const Sleep=preload("res://game/trio_branch_lessons.gd")
const Extra=preload("res://game/school_control_followups.gd")
const Recover=preload("res://game/school_recovery.gd")
const T=preload("res://game/school_accuracy_ranks.gd")
func finish():print("SHURA_CONTROLS_GUARD ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	var h=OS.get_environment("HOME").simplify_path();var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if not ck(h.get_file().begins_with("kx-m63-control-guard-") and not FileAccess.file_exists(CR.OVER),"isolated controlled fixture"):finish();return
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual source skill and original monster table"):finish();return
	var m=b.combat_school_advanced[3];var role=Role.new();role.load_local(src);var growth=Growth.new().setup(b)
	var p=role.candidate(growth,3,0,"六控受控","adventure").profile;p.level=193;p.gold=12000
	var raw=T.new().table(m.files[2],CR.IDS,false)
	var status=T.new().table(m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]),CR.IDS,true)
	for id in CR.IDS:
		var data=[]
		for n in range(1,13):
			var i=n-1;var row=m.rank_row(id,n);var key=id+"%02d"%n;var many=id in CR.MANY
			var wild=CR.MANY_WILD[i] if many else 100
			var person=CR.MANY_PERSON[i] if many else CR.SLEEP_PERSON[i] if id=="300026" else CR.ONE_PERSON[i]
			var count=CR.MANY_CAP[i] if many else 1
			var t=CR.MANY_TURNS[i] if many else CR.SLEEP_RAW_TURNS[i] if id=="300026" else CR.ONE_TURNS[i]
			if not ck(row.rank==n and row.cost==CR.RAW_MP[id][i] and row.level==CR.LV[id][i] and row.person_pct==person and row.monster_pct==wild and row.targets==count and row.turns==t and CR.exact_route(row.route_proof,raw[key].route),"exact source grade/gates/target odds/MP/lifetime "+key):finish();return
			ck(int(status[key].raw.dwTurnAmount)==t and (n==1 or row.source_turns==t),"original native status duration separately verified "+key)
			var before=p.duplicate(true);var low=p.duplicate(true);low.level=row.level-1;var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==before and not m.quote(low,id).ok and learn(m,p,id) and m.read(p).known[id]==n,"atomic source grade controlled tuition "+key):finish();return
			data.append([row.cost,row.targets,row.person_pct,row.monster_pct,row.turns])
		ck(m.rank_row(id,13).is_empty() and not m.quote(p,id).ok,"ordinary max XII");evidence[id]=data
	var sim=Sim.new().setup(b)
	for id in CR.IDS:
		var old=b.encounter.duplicate(true);Form.extend(b.encounter,10);sim.start(p,56);b.encounter=old;focus(sim,"hero1")
		var shooter=sim.units.hero1
		# Controlled observation of worst-case raw MP; never a real profile edit.
		shooter.max_mp=2000;shooter.mp=2000
		var sk=sim._skill(id);var legal=sim.targets(id);var chosen=legal.back()
		if not ck(legal.size()==10 and legal.all(func(k):return Sleep.wild_target(sim.units[k])),"controlled source-shaped ten unique native monster identities"):finish();return
		var mp=shooter.mp;var r=sim.act(id,chosen);var events=r.events
		var cast=events.filter(func(e):return e.kind=="cast" and e.skill==id)
		var kind="sleep" if id in ["300526","300026"] else SC.family(id)
		var accepted=events.filter(func(e):return e.kind==kind and e.skill==id)
		if not ck(r.ok and cast.size()==1 and mp-shooter.mp==sk.cost and cast[0].control_targets.size()==sk.targets and accepted.size()==sk.targets and accepted.all(func(e):return e.rank==12 and e.attempt_rank==12 and e.chance_pct==100 and e.source_body==shooter.source_appearance and e.target_body==sim.units[e.target].source_appearance and e.active_skill==id and e.refreshed),"XII 100% wild odds + actual source proof, exact target cap "+id):finish();return
		ck(not events.any(func(e):return e.kind=="damage" and e.skill==id),"pure control never direct skill damage")
		var v=sim.units[chosen];var state=Sleep.sleep_state_proof(v) if kind=="sleep" else SC.state(v,id)
		if not ck(state.rank==12 and state.source_body==shooter.source_appearance and state.target_seat==chosen and state.target_body==v.source_appearance,"actual receiver rank/source proof "+id):finish();return
		# Same family refresh disabled: retain actually applied old source.
		var other={"300526":"300026","300026":"300526","300027":"300076","300076":"300027","300028":"300075","300075":"300028"}[id]
		var newer=m.rank_row(other,1).duplicate(true);newer.monster_pct=100
		newer.sleep_refresh=false;newer.refresh=false
		var probe=[]
		if kind=="sleep":Sleep.apply_sleep(sim,probe,shooter,newer,chosen,[chosen],other)
		else:SC.cast(sim,probe,shooter,other,chosen,[chosen],newer)
		if not ck(probe.size()==1 and probe[0].active_skill==id and probe[0].rank==12 and probe[0].attempt_rank==1 and not probe[0].refreshed,"unrefreshed older real ID and rank preserved, no fake new application"):finish();return
		var wrong=v.duplicate(true);wrong.source_pet_id="owned-local"
		ck(not Sleep.wild_target(wrong) and SC.susceptible_pct(wrong,sk)==sk.person_pct,"same exact monster look but owned individual uses person odds")
		wrong=v.duplicate(true);wrong.source_type="999999"
		ck(not Sleep.wild_target(wrong),"substituted original species marker refuses wild classification")
		wrong=v.duplicate(true);wrong.source_appearance="other-look-but-original-type"
		ck(Sleep.wild_target(wrong),"actual original verified type, not monster-looking string determines odds")
		# Body-mismatched status must not suppress a replacement's action.
		if kind=="sleep":ck(not Sleep.actual_sleep(wrong) and not Sleep.on_turn(sim,[],wrong) and not wrong.has("shura_sleep_proof"),"mismatched sleep receiver cleared")
		else:ck(SC.state(wrong,id).is_empty() and SC.advance_control(sim,[],wrong).is_empty(),"mismatched control receiver cleared")
		if kind=="sleep":
			v.shura_escape_pct=0
			var left=int(v.shura_sleep);var actions=0
			for i in left:
				if Sleep.on_turn(sim,[],v):actions+=1
			ck(actions==left and not Sleep.actual_sleep(v) and not v.has("shura_sleep_proof"),"actual last skip and then proof expiration")
		else:
			state.escape_pct=0;var count=int(state.turns);var actions=0
			for i in count:if SC.advance_control(sim,[],v).has(id):actions+=1
			ck(actions==count and SC.state(v,id).is_empty(),"exact remaining personal control opportunities")
	var out=FileAccess.open(CR.OVER,FileAccess.WRITE);out.store_string('{"upper_conflict":"strict"}');out.close()
	m.control_ranks.parse_ranks(m)
	ck(m.rank_for("300026").limit["300026"]==1 and m.rank_for("300076").limit["300076"]==1 and m.rank_row("300075",12).rank==12 and m.rank_row("300526",12).rank==12 and m.read(p).known["300026"]==12,"strict upper conflict isolated, stored XII unchanged")
	out=FileAccess.open(CR.OVER,FileAccess.WRITE);out.store_string('{}');out.close()
	out=FileAccess.open(Extra.LOCAL,FileAccess.WRITE);out.store_string('{"sleep_duration_mode":"guide_text","stone_mana_mode":"guide_text"}');out.close()
	m.load_source(src)
	ck(m.rank_row("300026",2).turns==3 and m.rank_row("300026",2).source_turns==2 and m.rank_row("300076",2).cost==56 and m.rank_row("300076",2).source_mp==49,"existing explicit guide options extend exact disputed ordinary grades")
	finish()
