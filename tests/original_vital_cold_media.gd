extends "res://tests/school_immortal_thunder_fx_host.gd"
## Fresh host instance on one isolated copy of an actually earned school I/XII
## slot. Uses real selectable commands, not re-learning or edited balances.
const Vit=preload("res://game/original_vital_ranks.gd")
const Spring=preload("res://fx/immortal_spring_presentation.gd")
const Cue2=preload("res://fx/secondary_school.gd")
var school=0
var unascended_caps=false
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("VITAL_COLD_MEDIA ",JSON.stringify({"school":school,"grade":wanted_rank,"passed":passed,"failed":failures,"proof":evidence}));quit(0 if failures.is_empty() else 1)
func probe(id:String)->bool:
	var p0=disk().profile
	OS.set_environment("KX_PRESENTATION_MODE","fast")
	if not ck(click("进入斗法") and await hero_turn(),"actual formal ordinary owner turn "+id):return false
	var st=ui.stage;var fx=st.sk_fx;var s=ui.sim;var h=st.get_node("BattleHUD");var u=s.units.hero1
	var legal=s.targets(id);var a=s._skill(id)
	if not ck(not legal.is_empty() and a.get("rank")==wanted_rank and a.get("route_proof") is Dictionary and preload("res://game/martial_ranks.gd").exact_route(a.route_proof,fx.describe(id,wanted_rank)),"exact current learned source route "+id):return false
	var dst=legal[0];var prior_mp=int(u.mp);var prior_gp=int(u.get("god_power",0))
	var cap_before={}
	for uid in legal:
		var v=s.units[uid]
		cap_before[uid]={"hp":int(v.hp),"mp":int(v.mp),"max_hp":int(v.max_hp),"max_mp":int(v.max_mp),"body":str(v.source_appearance)}
	var cost=int(a.cost);var gp=int(a.get("gp_cost",0));var label="%s　·　%d 法力"%[a.name,cost]
	if gp>0:label+=" / %d 神力"%gp
	var cues=[];var entry_sounds=[]
	fx.action_cue.connect(func(ident,phase,code):
		if ident!=id:return
		cues.append([phase,code])
		if phase=="hit":entry_sounds.append(fx.audio.last_ref.to_lower()))
	var wait_end=Time.get_ticks_msec()+8000
	while st.size.x<160 and Time.get_ticks_msec()<wait_end:ui.auto_t.stop();await process_frame
	if not ck(click("法术") and click(label) and h.chosen==id and st._target_at(st._foot(dst))==dst,"real original menu and chosen seat "+id):return false
	var pre_fx=int(fx.issued_fx);var pre_snd=int(fx.issued_sounds);var old=st.tips.duplicate()
	OS.set_environment("KX_PRESENTATION_MODE","native")
	var r=s.act(id,dst)
	if not ck(r.get("ok",false) and int(u.mp)==prior_mp-cost,"actual MP charge "+id):return false
	var casts=r.events.filter(func(e):return e.skill==id and e.kind=="cast")
	var results=r.events.filter(func(e):return e.skill==id and e.kind in ["buff","debuff"])
	var resists=r.events.filter(func(e):return e.skill==id and e.kind=="resist")
	if not ck(casts.size()==1 and casts[0].source_body==u.source_appearance and casts[0].rank==wanted_rank and not results.is_empty(),"true actor/count from actual simulator "+id):return false
	if gp>0 and not ck(Spring.paid(st.source_state,st.actor_sources,casts[0]),"real 500-GP original debit"):return false
	var spring=id==Spring.ID;var want={};var evidence_units={}
	for e in results:
		var uid=str(e.target)
		if want.has(uid) or not cap_before.has(uid) or e.rank!=wanted_rank or e.source_body!=u.source_appearance or e.target_body!=cap_before[uid].body:return bad("wrong original seat on real result",e)
		var prior=cap_before[uid];var v=s.units[uid]
		var states=v.get("school_support_status",{});var state=states.get(id,{})
		if state.get("rank")!=wanted_rank or state.get("target_body")!=e.target_body:return bad("new actual timed state did not preserve source identity",e)
		if spring:
			if e.stat!="both" or e.hp_cap_before!=prior.max_hp or e.mp_cap_before!=prior.max_mp or e.hp_cap_after!=v.max_hp or e.mp_cap_after!=v.max_mp or v.hp!=prior.hp or v.mp!=prior.mp-(cost if uid=="hero1" else 0):return bad("actual cap must not heal or give MP",e)
			want[uid]="生命上限 %d→%d · 法力上限 %d→%d · %d回合"%[e.hp_cap_before,e.hp_cap_after,e.mp_cap_before,e.mp_cap_after,e.amount]
			evidence_units[uid]={"hp":[e.hp_cap_before,e.hp_cap_after],"mp":[e.mp_cap_before,e.mp_cap_after],"body":e.target_body}
		else:
			if e.stat!=Cue2.SUPPORT_STATS[id] or e.before_max!=prior[e.stat] or e.after_max!=v[e.stat]:return bad("actual resource cap not bound to receiver",e)
			want[uid]=Cue2.support_label(e)
			evidence_units[uid]={"cap":[e.before_max,e.after_max],"current":[e.before_current,e.after_current],"body":e.target_body}
	if not ck(not want.is_empty(),"current source capacities and non-healing/non-damaging separation"):return false
	ui.handle_turn(r)
	var toast=st.toast
	var actual_route=fx.describe(id,wanted_rank)
	if not ck(fx.issued_fx==pre_fx and fx.issued_sounds==pre_snd+(1 if spring else 0),"genuine sample exact source availability and no synthetic audiovisual "+id):return false
	var q=fx._queue.filter(func(e):return str(e.id)==id and e.ph=="hit")
	if not ck(q.size()==1 and is_equal_approx(float(q[0].time),(1.8 if spring or unascended_caps else 1.)*float(st.last_presentation.scale)) and int(q[0].level)==wanted_rank and q[0].impact.contacts.map(func(e):return e.id)==want.keys(),"one authentic timed command bound only to affected recipients "+id):return bad("timeline detail",{"queue":q,"expected":want.keys(),"toast":toast,"presentation":st.last_presentation,"cues":cues})
	if not ck((toast.contains("原表无光效组") and toast.contains("缺本人动作612") and st.actors.hero1.info().path.ends_with("/902.c3")) if spring else (toast.contains("缺原音") and toast.contains("缺3组原演出") and toast.contains("缺动作612" if unascended_caps else "缺动作611")),"report exactly what is native and missing "+id):return false
	var messages=await wait_visual(st,old)
	if not ck(cues==([["intone",902],["attack",612],["hit",320]] if spring else ([["attack",612],["hit",0]] if unascended_caps else [["attack",611],["hit",320]])) and (not spring or entry_sounds==["sound/tskill-magic.wav"]) and want.keys().all(func(uid):return messages.count([uid,want[uid]])==1),"exact visible cap figures and native cues/voice "+id):return bad("visible detail",{"messages":messages,"wanted":want,"cues":cues,"voices":entry_sounds})
	var gains=r.events.filter(func(e):return e.kind=="god_power_gain")
	if unascended_caps:
		if not ck(gains.is_empty() and gp==0 and not u.has("god_power") and s.god_context.is_empty() and not h.god_power_meter.visible,"unascended originals cannot conjure GP ledger or bar"):return false
	elif not ck(gains.size()<=1 and int(u.god_power)==prior_gp-gp+(0 if gains.is_empty() else int(gains[0].amount)) and h.god_power_meter.current==u.god_power,"actual GP balance shown "+id):return false
	var detail={"mp_cost":cost,"gp_debit":gp,"gp_before":prior_gp,"gp_after_action":int(u.get("god_power",0)),"original_group_rows":actual_route.groups.map(func(e):return e.name),"original_groups_drawn":fx.issued_fx-pre_fx,"original_audio":entry_sounds if spring else [],"original_voices":fx.issued_sounds-pre_snd,"request_cues":cues,"affected":evidence_units,"resisted":resists.size(),"unsupported_own_motion":612 if spring or unascended_caps else 611}
	OS.set_environment("KX_PRESENTATION_MODE","fast")
	if s.result=="" and not click("自动 / 手动"):return bad("ordinary auto click")
	wait_end=Time.get_ticks_msec()+160000
	while s.result=="" and Time.get_ticks_msec()<wait_end:ui.auto_t.timeout.emit();await process_frame
	if not ck(s.result=="win","real ordinary victory "+id):return false
	var receipt=s.snapshot().get(GP.RECEIPT,{})
	wait_end=Time.get_ticks_msec()+15000
	while (not s.battle_id in disk().profile.claimed or ui.battle_presentation_blocked()) and Time.get_ticks_msec()<wait_end:await process_frame
	var persisted=disk().profile
	var stable=not persisted.has(GP.KEY) and receipt.is_empty() if unascended_caps else not receipt.is_empty() and int(persisted[GP.KEY].gp)==int(receipt.after)
	if not ck(stable and int(persisted.wins)==int(p0.wins)+1 and click("返回地图"),"actual once-only GP/cap receipt and return to map "+id):return false
	detail.cold_gp=receipt.get("after",null);evidence[id]=detail
	return true
func run():
	root.size=Vector2i(1280,800)
	var arg=OS.get_cmdline_user_args()
	for a in arg:
		if a.begins_with("--rank="):wanted_rank=int(a.trim_prefix("--rank="))
		if a=="--unascended-penglai-caps":unascended_caps=true
		if a.begins_with("--school="):school=int(a.trim_prefix("--school="))
	var home=OS.get_environment("HOME")
	if not ck(school in [2,3] and wanted_rank in [1,12] and home.get_file().begins_with("kx-original-vital-cold-media-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated earned fixture only"):done();return
	write_cfg("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"reward_xp":45})
	write_cfg("user://yuanying.local.json",{"level_xp":1,"hp":5000,"atk":600,"def":300})
	OS.set_environment("KX_PRESENTATION_MODE","fast");var p=disk().profile;var ids=["200000","200001"] if unascended_caps else ([Vit.SPRING] if school==2 else Vit.CURSES)
	var ascension_ok=school==2 and not p.has(Rise.KEY) and not p.has(GP.KEY) if unascended_caps else Rise.status(p).rank==11
	if not ck(ascension_ok and int(p.created_role.school_id)==school and ids.all(func(x):return int(p.get("penglai_lessons" if school==2 else "martial_lessons",{}).get("known",{}).get(x,0))==wanted_rank) and await start_host(),"legitimate earned, paid and cold opened "+str(school)):done();return
	for id in ids:
		if not await probe(id):ck(false,"live media and GP "+id);done();return
	if not ck(await reload_host() and (not ui.profile.has(GP.KEY) if unascended_caps else int(ui.profile[GP.KEY].gp)==int(evidence[ids[-1]].cold_gp)),"actual cold persistence after native actions"):done();return
	done()
