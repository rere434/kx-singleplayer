extends SceneTree
## Source media and renderer tests only. Controlled snapshots are separate from
## formal gameplay's actually earned lesson and finite per-owner GP ledger.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Prog=preload("res://game/progression.gd")
const S=preload("res://fx/immortal_spring_presentation.gd")
const Curse=preload("res://fx/secondary_school.gd")
var checks=0;var fails=[];var ar;var fx;var snap
func ck(ok:bool,msg:String):
	checks+=1;if not ok:fails.append(msg);printerr("SPRING_MEDIA_FAIL ",msg)
func time_step(n:float):
	fx._process(n)
	for tw in get_processed_tweens():tw.custom_step(n)
func reset_view():
	time_step(4.0);ar.tips.clear();fx.clear_fx()
func make_cast(n:int)->Dictionary:
	return {"kind":"cast","skill":S.ID,"actor":"hero1","target":"hero1","amount":72 if n==1 else 140,"rank":n,"gp_before":800,"gp_after":300,"gp_cost":500,"target_count":3,"learned_immortal":true,"source_body":ar.actor_sources.hero1,"source_route":fx.describe(S.ID,n).duplicate(true)}
func spring_buff(n:int,u:Dictionary)->Dictionary:
	var g=10 if n==1 else 23
	return {"kind":"buff","skill":S.ID,"actor":"hero1","target":u.id,"amount":3,"stat":"both","rank":n,"learned_immortal":true,"refreshed":true,"percent":g,"source_body":ar.actor_sources.hero1,"target_body":ar.actor_sources[u.id],"hp_cap_before":u.max_hp,"hp_cap_after":int(u.max_hp)+15,"mp_cap_before":u.max_mp,"mp_cap_after":int(u.max_mp)+12}
# Deliberately isolated 5-enemy battle layout for XII's upper bound. No
# combat profile, playable character, real progress or atlas is fabricated.
func test_curse_rank_caps(id:String):
	var looks={"hero1":"given-owner"};var units=[{"id":"hero1","side":"ally","hp":1000}]
	for j in 6:
		var key="e"+str(j);looks[key]="given-"+key;units.append({"id":key,"side":"enemy","hp":1000})
	var pos=func(dst):return Vector2(12+looks.keys().find(dst)*20,20)
	for grade in range(1,13):
		var row=fx.describe(id,grade);var want=[2,2,2,3,3,4,4,5,5,5,5,5][grade-1]
		var suffix="" if grade<=2 else "_"+str(mini(5,ceili(grade*.5)))
		var own_group="magic_300000" if id=="300000" else "magic501_1"
		ck(row.groups.map(func(a):return a.name)==["conjure-xiuluo"+suffix,"magic_"+id+"_screen"+suffix,own_group+suffix],"inspect original curse variant for %s:%d"%[id,grade])
		var probe={"id":"e0","side":"enemy","hp":200,"source_appearance":looks.e0,"school_support_status":{id:{"turns":2,"percent":-6,"scope":Curse.SUPPORT_STATS[id],"rank":grade,"source_body":looks.hero1,"target_body":looks.e0,"target_seat":"e0"}}}
		ck(Curse.lasting_states(probe).get(id,0)==2 and Curse.state_rank(probe,id)==grade,"exact remaining state can bind its own receiver and grade")
		probe.source_appearance="replacement"
		ck(not Curse.lasting_states(probe).has(id),"replacement body cannot inherit prior target art")
		var ca={"kind":"cast","actor":"hero1","target":"e0","skill":id,"rank":grade,"source_body":looks.hero1,"source_route":row}
		var ev=[ca]
		for j in 6:
			var dst="e"+str(j);ev.append({"kind":"debuff","skill":id,"actor":"hero1","target":dst,"stat":Curse.SUPPORT_STATS[id],"rank":grade,"percent":-6,"source_body":looks.hero1,"target_body":looks[dst],"base_max":1000,"absolute_max":0,"skill_delta":-60,"before_max":1000,"after_max":940,"before_current":990,"after_current":940,"amount":2})
		var result=Curse.plan(ev,0,row.actions,pos,pos,looks,{"units":units})
		ck(not result.is_empty() and result.effect_time.size()==want and result.pulses.size()==1 and result.pulses[0].contacts.size()==want and result.effect_time.values().all(func(t):return is_equal_approx(t,1.)),"exact tier target count unchanged/rendered at the authentic beat %s:%d"%[id,grade])
		var bad=ev.duplicate(true);bad.resize(2);bad[1].target_body="other"
		ck(Curse.plan(bad,0,row.actions,pos,pos,looks,{"units":units}).effect_time.is_empty(),"wrong-body receipt cannot create a target %s:%d"%[id,grade])
func _initialize():run.call_deferred()
func run():
	var aa=OS.get_cmdline_user_args()
	if aa.size()!=2:quit(2);return
	root.size=Vector2i(1240,720)
	var b=Book.new();b.setup();var p=Prog.new().setup(b);var sim=Sim.new().setup(b);sim.start(p.new_profile(),67);snap=sim.snapshot()
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1240,720);ar.set_meta("prepared_fx_cache",aa[1]);ar.setup(aa[0],{},snap);fx=ar.sk_fx
	for u in snap.units:
		u.source_appearance=ar.actor_sources[u.id]
		if u.id=="hero1":u.merge({"god_power":800,"max_god_power":1000,"god_rank":11},true)
	ar.update_state(snap)
	var allies=snap.units.filter(func(u):return u.side=="ally" and int(u.hp)>0)
	var gain={"kind":"god_power_gain","actor":"hero1","target":"hero1","skill":"","amount":10,"god_rank":11,"max_god_power":1000,"gp_before":300,"gp_after":310,"source_body":ar.actor_sources.hero1}
	var cues=[]
	fx.action_cue.connect(func(id,ph,code):
		if id==S.ID:cues.append([ph,code]))
	for grade in [1,12]:
		var c=make_cast(grade);var ev=[c]
		for j in 3:ev.append(spring_buff(grade,allies[j]))
		ev.append(gain)
		var proof=S.plan(snap,ar.actor_sources,ev,0)
		ck(not proof.is_empty() and proof.labels.size()==3 and S.gain_label(snap,ar.actor_sources,ev,4)=="神力 +10","native rank "+str(grade)+" only authentic bound GP, living bodies, two separate caps")
		var wrong=ev.duplicate(true);wrong[1].target_body="unavailable-body"
		ck(S.plan(snap,ar.actor_sources,wrong,0).is_empty(),"mismatched friendly body refused")
		wrong=ev.duplicate(true);wrong[2]=wrong[1].duplicate(true)
		ck(S.plan(snap,ar.actor_sources,wrong,0).is_empty(),"duplicate recipient refused")
		wrong=ev.duplicate(true);wrong[0].gp_after=301
		ck(S.plan(snap,ar.actor_sources,wrong,0).is_empty() and S.gain_label(snap,ar.actor_sources,wrong,4)=="","forged GP debit refused")
		var f0=fx.issued_fx;var v0=fx.issued_sounds;ar.play_events(ev)
		ck(cues==[["intone",902],["attack",612]] and ar.actors.hero1.info().path.ends_with("/902.c3") and ar.toast.contains("原表无光效组") and ar.toast.contains("缺本人动作612") and fx.issued_fx==f0 and fx.issued_sounds==v0+1 and fx.audio.last_ref=="sound/tskill-magic.wav","actual supplied 902 and original attack WAV only; missing 612 never replaced")
		time_step(1.79);ck(not ar.tips.any(func(t):return str(t.text).contains("生命上限")),"no pre-hit HP/MP cap figures")
		time_step(.03);ck(cues==[["intone",902],["attack",612],["hit",320]] and allies.slice(0,3).all(func(u):return ar.tips.filter(func(z):return z.id==u.id and str(z.text).contains("生命上限") and str(z.text).contains("法力上限")).size()==1) and fx.issued_fx==f0,"three correct cap labels; one timing beat, never heals or fake particles")
		reset_view();cues.clear()
		var key=S.ID+":"+str(grade);var row=fx.routes[key];fx.routes.erase(key);v0=fx.issued_sounds
		ar.play_events(ev);time_step(.4)
		ck(ar.toast.contains("缺本阶原缓存") and cues.is_empty() and fx.issued_sounds==v0 and fx.issued_fx==f0 and ar.tips.filter(func(z):return str(z.text).contains("法力上限")).size()==3,"exact grade missing preserves figures and refuses other grade/voice")
		fx.routes[key]=row;reset_view();cues.clear()
	# Distinct registered state records per grade, not all extrapolated from I.
	for id in [S.CURSE,"300001"]:
		ck(Curse.requires_exact_grade(id) and range(1,13).all(func(n):return ar.graded_status.has(id+":"+str(n))),"12 independently read status records for "+id)
		test_curse_rank_caps(id)
	ar.free();print("IMMORTAL_SPRING_NATIVE ",JSON.stringify({"checks":checks,"failed":fails,"scope":"5670 sample and controlled display receipts, not earned GP or server fidelity"}));quit(0 if fails.is_empty() else 1)
