extends "res://tests/school_healing_ranks_host.gd"
const GP=preload("res://game/god_power.gd")
const Rise=preload("res://game/local_ascension.gd")
const Cue=preload("res://fx/immortal_thunder_presentation.gd")
var wanted_rank=0
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("IMMORTAL_THUNDER_FX_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func bad(tag:String,info={})->bool:
	printerr("IMMORTAL_THUNDER_FX_HOST_STEP ",tag," ",JSON.stringify(info));return false
func write_cfg(path:String,data:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(data));f.close()
func wait_visual(stage,old:Array)->Array:
	var seen=[];var out=[];var t=Time.get_ticks_msec()+25000
	while is_instance_valid(stage) and Time.get_ticks_msec()<t:
		ui.auto_t.stop()
		for tip in stage.tips:
			if old.any(func(q):return is_same(q,tip)) or seen.any(func(q):return is_same(q,tip)):continue
			seen.append(tip);out.append([tip.id,tip.text])
		if not stage.present_gate.active:break
		await process_frame
	return out
func verify_current_battle(before:Dictionary,grade:int)->bool:
	var s=ui.sim;var stage=ui.stage;var hud=stage.get_node("BattleHUD");var fx=stage.sk_fx;var u=s.units.hero1
	if not await hero_turn():return bad("actual owner turn")
	# The real learned owner and another active body share the battle
	# seat, not the Power value or skill. Actual free swap returns same
	# owner ledger before any action/payment.
	var before_swap=int(u.god_power);var look=u.source_appearance
	if not ck(click("辅助") and click("元婴参战") and s.yuan_active=="yuan" and not hud.god_power_meter.visible and not s.units.hero1.has("god_power") and not GP.SKILL in s.units.hero1.skills,"actual current Yuan cannot display or borrow learned owner's GP"):return false
	if not ck(click("辅助") and click("人物参战") and s.yuan_active=="hero" and s.units.hero1.source_appearance==look and int(s.units.hero1.god_power)==before_swap and hud.god_power_meter.visible and hud.god_power_meter.current==before_swap,"actual same source owner returns with true prior GP and meter"):return false
	u=s.units.hero1
	var sk=s._skill(GP.SKILL)
	var legal=s.targets(GP.SKILL);var legal_before={}
	for id in legal:legal_before[id]=int(s.units[id].hp)
	if legal.size()<2 or int(sk.rank)!=grade or u.god_power<300 or not ck(hud.god_power_meter.visible and hud.god_power_meter.original and hud.god_power_meter.current==int(u.god_power) and hud.god_power_meter.cap==int(u.max_god_power),"real cold balance in native meter"):return false
	var prior_gp=int(u.god_power);var prior_mp=int(u.mp);var source_body=u.source_appearance
	var prior_fx=fx.issued_fx;var prior_sound=fx.issued_sounds;var old=stage.tips.duplicate()
	var cues=[];var spell_voices=[]
	fx.action_cue.connect(func(id,phase,action):
		if id==GP.SKILL:
			cues.append([phase,action])
			# Hit follows the intone voice; victory has a separate sound after the cast.
			if phase=="hit":spell_voices.append(fx.audio.last_ref.to_lower()))
	OS.set_environment("KX_PRESENTATION_MODE","native")
	var limit=Time.get_ticks_msec()+12000
	while stage.size.x<160 and Time.get_ticks_msec()<limit:ui.auto_t.stop();await process_frame
	var source_label="%s　·　%d 法力 / %d 神力"%[sk.name,int(sk.cost),int(sk.gp_cost)]
	if not click("法术") or not click(source_label) or hud.chosen!=GP.SKILL or stage._target_at(stage._foot(legal[0]))!=legal[0]:return bad("actual double-cost source menu and real target selection",{"stage":str(stage.size),"legal":legal,"label":source_label})
	var r=s.act(GP.SKILL,legal[0])
	if not r.ok or int(u.mp)!=prior_mp-70:return bad("actual source legal payment",r)
	var cast_rows=r.events.filter(func(e):return e.kind=="cast" and e.skill==GP.SKILL)
	var hits=r.events.filter(func(e):return e.kind=="damage" and e.skill==GP.SKILL)
	var gains=r.events.filter(func(e):return e.kind=="god_power_gain")
	if cast_rows.size()!=1 or hits.size()!=2 or gains.size()>1:return bad("actual legal two independent HP receipts",r)
	var c=cast_rows[0]
	if not Cue.cast_valid(stage.source_state,stage.actor_sources,c) or c.rank!=grade or c.gp_before!=prior_gp or c.gp_after!=prior_gp-300:return bad("actual original source and true balance debit",c)
	var got={};var hp_proof={}
	for d in hits:
		var id=str(d.target)
		if got.has(id) or not legal_before.has(id) or d.rank!=grade or d.source_body!=source_body or d.target_body!=s.units[id].source_appearance or int(d.amount)!=int(legal_before[id])-int(s.units[id].hp):return bad("actual current body and exact lost HP",d)
		got[id]=true;hp_proof[id]=[legal_before[id],int(s.units[id].hp),int(d.amount),d.target_body]
	var earned=0
	if not gains.is_empty():
		var gg=gains[0];earned=int(gg.amount)
		if earned<=0 or gg.gp_before!=prior_gp-300 or gg.gp_after!=prior_gp-300+earned:return bad("real positive recovery after debit",gg)
	if int(u.god_power)!=prior_gp-300+earned:return bad("actual resulting balance")
	ui.handle_turn(r)
	var groups=fx.active.filter(func(g):return g.skill_id==GP.SKILL)
	if not ck(stage.actors.hero1.action=="source:903" and stage.actors.hero1.info().path.ends_with("/903.c3") and fx.issued_fx-prior_fx==3 and fx.issued_sounds-prior_sound==1 and spell_voices==["sound/skill-ltzr.wav"] and cues==[["intone",903],["hit",320]] and groups.filter(func(g):return g.source_group=="100knife1_conjure" and g.pos==stage._chest("hero1")).size()==1 and groups.filter(func(g):return g.source_group=="twilightdance_hit").map(func(g):return g.pos)==hits.map(func(d):return stage._chest(d.target)),"real same original caster903, exact two target original groups and one WAV"):return false
	evidence.media={"action":stage.actors.hero1.action,"actor_file":stage.actors.hero1.info().path.get_file(),"motion_cues":cues.duplicate(true),"original_audio":spell_voices,"voice_requests":fx.issued_sounds-prior_sound,"group_names":groups.map(func(g):return g.source_group),"hit_targets":hits.map(func(d):return d.target),"mp_before_after":[prior_mp,int(u.mp)]}
	if not ck(hud.god_power_meter.current==int(u.god_power) and int(hud.god_power_meter.meter.value)==int(u.god_power) and hud.god_power_meter.caption.text=="神力:%d/%d"%[int(u.god_power),int(u.max_god_power)],"real resulting GP shown in original meter"):return false
	var tips=await wait_visual(stage,old);var expected=hits.all(func(d):return tips.count([d.target,"−%d"%int(d.amount)])==1)
	if earned>0:expected=expected and tips.count(["hero1","神力 +%d"%earned])==1
	if not ck(expected and cues.size()==2,"every true HP value once, actual gain once, native gate completed"):return false
	evidence.cast=c;evidence.hp=hp_proof;evidence.tips=tips;evidence.gains=gains;evidence.gp=[prior_gp,int(u.god_power)]
	# Complete the actual normal fight. The real ordinary win's receipt
	# can include later real actions; no balance or result assigned.
	OS.set_environment("KX_PRESENTATION_MODE","fast")
	if s.result=="" and not click("自动 / 手动"):return bad("actual ordinary auto control")
	limit=Time.get_ticks_msec()+120000
	while s.result=="" and Time.get_ticks_msec()<limit:
		ui.auto_t.timeout.emit();await process_frame
	if s.result!="win":return bad("actual ordinary finish",s.snapshot())
	var receipt=s.snapshot().get(GP.RECEIPT,{})
	var after=disk().profile
	if not ck(not receipt.is_empty() and receipt.spend>=300 and int(after[GP.KEY].gp)==int(receipt.after) and int(after[GP.KEY].spent)==int(before[GP.KEY].spent)+int(receipt.spend) and int(after.wins)==int(before.wins)+1 and after[GP.KEY].last_ticket==receipt.ticket,"real ordinary win CAS persisted exact GP receipt once"):return false
	evidence.ordinary_receipt=receipt
	limit=Time.get_ticks_msec()+25000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<limit:await process_frame
	return click("返回地图") and await reload_host() and int(disk().profile[GP.KEY].gp)==int(receipt.after)
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rank="):wanted_rank=int(a.trim_prefix("--rank="))
	if not ck(h.get_file().begins_with("kx-immortal-thunder-fx-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"true copied earned isolated fixture only"):done();return
	write_cfg("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"reward_xp":45})
	write_cfg("user://yuanying.local.json",{"level_xp":1,"hp":5000,"atk":600,"def":300})
	# Current default real GP recovery 10/accepted owner action; the peer's
	# expedited legitimate earned slot may have used an isolated accelerator.
	OS.set_environment("KX_PRESENTATION_MODE","fast")
	var p=disk().profile;var rank_=int(p.get("martial_lessons",{}).get("known",{}).get(GP.SKILL,0))
	if not ck(Rise.status(p).rank==11 and p.get(GP.KEY,{}).get("gp",0)>=300 and rank_>=1 and rank_<=12 and (wanted_rank==0 or wanted_rank==rank_) and await start_host(),"true completed rank11, learned source tier and sufficient previously earned GP"):done();return
	if not ck(click("进入斗法") and await verify_current_battle(p,rank_),"actual learned original thunder and persisted real ordinary GP result"):done();return
	if not ck(Rise.status(ui.profile).rank==11 and ui.profile[GP.KEY].gp==disk().profile[GP.KEY].gp,"cold actual GP ledger retained, not view-only"):done();return
	done()
