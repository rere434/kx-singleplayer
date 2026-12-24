extends "res://tests/school_assistance_logic.gd"
const Curse=preload("res://game/shura_ghost_curse.gd")
const S=preload("res://game/school_support.gd")
const R=preload("res://game/school_recovery.gd")
const Tab=preload("res://game/school_accuracy_ranks.gd")
func finish():print("SHURA_GHOST_CURSE_GUARD ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-m65-guard-"),"isolated controlled scenario"):finish();return
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual source and family evidence"):finish();return
	var m=b.combat_school_advanced[3];var role=Role.new();role.load_local(src);var growth=Growth.new().setup(b)
	var p=role.candidate(growth,3,0,"受控魔神","adventure").profile;p.level=193;p.gold=12000
	if not ck(not m.quote(p,Curse.ID).ok and learn(m,p,"300005") and learn(m,p,"300067"),"source prerequisites cannot be skipped"):finish();return
	var raw=Tab.new().table(m.files[2],[Curse.ID],false);var stat=Tab.new().table(m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]),[Curse.ID],true)
	var out=[]
	for grade in range(1,13):
		var i=grade-1;var row=m.rank_row(Curse.ID,grade);var key=Curse.ID+"%02d"%grade
		if not ck(row.rank==grade and row.cost==Curse.MP[i] and row.level==Curse.LV[i] and row.targets==Curse.TARGETS[i] and row.percent==Curse.BONUS[i] and row.turns==Curse.GUIDE_TURNS[i] and row.source_turns==Curse.RAW_TURNS[i] and int(stat[key].raw.dwTurnAmount)==row.source_turns and row.route_proof==raw[key].route and row.reviewed.size()==13,"actual source grade, guide/state difference and reviewed 13 candidate types "+key):finish();return
		var prev=p.duplicate(true);var q=m.quote(p,Curse.ID);var low=p.duplicate(true);low.level=row.level-1
		if not ck(q.ok and not m.commit(p,q.token,func(_v):return {"ok":false}).ok and p==prev and not m.quote(low,Curse.ID).ok and learn(m,p,Curse.ID) and m.read(p).known[Curse.ID]==grade,"single true price in controlled save "+key):finish();return
		var sim=Sim.new().setup(b);var original=b.encounter.duplicate(true);Form.extend(b.encounter,10);sim.start(p,801);b.encounter=original;focus(sim,"hero1")
		var u=sim.units.hero1;var legal=sim.targets(Curse.ID);var selected=legal.back();var v=sim.units[selected];u.mp=2000;u.max_mp=2000
		v.hp=9000;v.max_hp=9000
		if not ck(not sim.act(Curse.ID,u.id).ok and u.mp==2000,"friendly target rejected without fee"):finish();return
		var r=sim.act(Curse.ID,selected)
		var cast=r.events[0];var buffs=r.events.filter(func(e):return e.kind=="debuff" and e.skill==Curse.ID)
		if not ck(r.ok and cast.ghost_curse_targets.size()==row.targets and cast.ghost_curse_targets[0]==selected and cast.rank==grade and u.mp==2000-row.cost and buffs.size()==row.targets and buffs.all(func(e):return e.rank==grade and e.attempt_rank==grade and e.refreshed and e.stat=="ghost_incoming_damage" and e.target_body==sim.units[e.target].source_appearance and e.source_status_group=="magic512_2" and e.source_event_group=="NULL") and v.hp==9000 and not r.events.any(func(e):return e.kind=="damage" and e.skill==Curse.ID),"actual curse target cap and rank, no HP damage"):finish();return
		var a=sim.units.pet1;var events=[];var before=v.hp
		# This is deliberately a controlled in-memory source-shaped attacker,
		# not a naturally acquired or edited saved pet.
		var active={"id":"fixture-ghost","avatar":"monster_"+row.reviewed["300400"],"type_id":"300400","deployed":true,"birth6":{"schema":"kx.pet-individual/1","type_id":"300400","uid":"controlled-fixture-uid"}}
		a.source_type=active.type_id;a.source_pet_id=active.id;a.source_appearance=active.avatar;a.assist_uid="controlled-fixture-uid";a.auto_template="controlled_source_body"
		Curse.mark_source(a,active,row)
		if not ck(not Curse.actual_ghost(a).is_empty() and Curse.incoming_proof(sim,a,v).ghost_attacker_type=="300400","actual source species and body/owned UID fixture match"):finish();return
		var expect=roundi(100*(1.+row.percent*.01))
		sim._apply(events,a,v,"attack",100)
		var e=events.filter(func(x):return x.kind=="damage")
		if not ck(e.size()==1 and before-v.hp==expect and e[0].amount==expect and e[0].ghost_curse_rank==grade and e[0].ghost_attacker_uid==a.assist_uid and e[0].ghost_curse_pre_pipeline_delta==expect-100,"one actual increased hit only for verified ghost identity "+key):finish();return
		var falsecopy=a.duplicate(true);ck(Curse.incoming_proof(sim,falsecopy,v).is_empty(),"same look and copied proof outside actual living unit refuses")
		var oldtype=a.source_type;a.source_type="unknown_type";before=v.hp;events=[];sim._apply(events,a,v,"attack",100)
		ck(before-v.hp==100 and not events[-1].has("ghost_curse_rank"),"changed type cannot borrow real ghost status")
		a.source_type=oldtype;var olduid=a.assist_uid;a.assist_uid="another-unit";ck(Curse.incoming_proof(sim,a,v).is_empty(),"foreign UID refuses");a.assist_uid=olduid
		var own=sim.units.hero1;before=v.hp;events=[];sim._apply(events,own,v,"attack",100)
		ck(before-v.hp==100 and not events[-1].has("ghost_curse_rank"),"ordinary person not a ghost attack")
		v[Curse.STATE]["300067"]={"turns":3,"percent":50,"scope":"all_direct"};before=v.hp;events=[];sim._apply(events,a,v,"attack",100)
		ck(before-v.hp==150 and not events[-1].has("ghost_curse_rank"),"default strongest avoids duplicate general vulnerability")
		v[Curse.STATE].erase("300067");Curse.state(v).stacking="multiplicative";v[Curse.STATE]["300067"]={"turns":3,"percent":50,"scope":"all_direct"}
		before=v.hp;events=[];sim._apply(events,a,v,"attack",100)
		ck(before-v.hp==roundi(150*(1.+row.percent*.01)) and events[-1].ghost_curse_rank==grade,"explicit independent multiplier local option")
		v[Curse.STATE].erase("300067")
		var alt=v.duplicate(true);alt.source_appearance="different-original-body";ck(Curse.state(alt).is_empty(),"can't apply old curse to another body")
		var lowrow=m.rank_row(Curse.ID,1).duplicate(true);lowrow.refresh=false;var keep=[{"kind":"cast","actor":u.id,"target":selected,"skill":Curse.ID}]
		Curse.cast(sim,keep,u,selected,[selected],lowrow)
		ck(keep[-1].attempt_rank==1 and keep[-1].rank==grade and not keep[-1].refreshed,"no refresh retains real applied rank")
		for nx in int(row.turns):S.age(v)
		ck(Curse.state(v).is_empty(),"exact personal turn expiration")
		# Scope still survives source-model mismatch as no damage, and cleanse is real.
		Curse.cast(sim,[{"kind":"cast","actor":u.id,"target":selected,"skill":Curse.ID}],u,selected,[selected],row)
		ck(Curse.ID in R.cleanse(v,true) and Curse.state(v).is_empty(),"proper curse cleanse")
		out.append([row.cost,row.targets,row.percent,row.turns,expect])
	evidence.grades=out
	ck(m.rank_row(Curse.ID,13).is_empty() and not m.quote(p,Curse.ID).ok,"native ordinary XII maximum")
	var f=FileAccess.open(Curse.OVER,FileAccess.WRITE);f.store_string('{"effect_mode":"strict"}');f.close()
	ck(m.rank_row(Curse.ID,12).is_empty() and m.read(p).known[Curse.ID]==12,"no stale policy reuse, preserved actual stored grade")
	m.load_source(src);ck(not m.visible_ids().has(Curse.ID) and m.read(p).known[Curse.ID]==12,"strict source semantic conflict disabled, no erased save")
	f=FileAccess.open(Curse.OVER,FileAccess.WRITE);f.store_string('{"duration_mode":"client_table","stacking":"multiplicative","refresh":false}');f.close()
	m.load_source(src);ck(m.rank_row(Curse.ID,12).turns==5 and m.rank_row(Curse.ID,12).guide_turns==4 and m.rank_row(Curse.ID,12).stacking=="multiplicative" and not m.rank_row(Curse.ID,12).refresh,"valid alternate local rule reaches actual ranked row")
	finish()
