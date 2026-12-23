extends SceneTree
const A=preload("res://app/arena.gd")
const B=preload("res://rules/rule_book.gd")
const S=preload("res://game/battle_sim.gd")
const P=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Initiative=preload("res://fx/initiative_presentation.gd")
const Grid=preload("res://game/trap_grid.gd")
var ar;var fx;var checks=0;var errors=[]
func ck(ok:bool,t:String):
	checks+=1
	if not ok:errors.append(t);printerr("ROW_INIT_FX_FAIL ",t)
func tick(dt:float):
	fx._process(dt)
	for tw in get_processed_tweens():tw.custom_step(dt)
func evt(kind:String,id:String,actor:String,target:String,amount:int)->Dictionary:return {"kind":kind,"skill":id,"actor":actor,"target":target,"amount":amount}
func cast(id:String,target:String,rank:int)->Dictionary:
	var e=evt("cast",id,"hero1",target,18);e.merge({"rank":rank,"source_route":fx.describe(id,rank)})
	return e
func damage(id:String,from:String,target:String,rank:int,amount:int)->Dictionary:
	var e=evt("damage",id,from,target,amount)
	e.merge({"rank":rank,"source_id":from,"source_body":str(ar.actor_sources[from]),"source_appearance":str(ar.actor_sources[from]),"source_pet_key":"test-main" if from=="pet1" else "","source_pet_uid":"test-birth" if from=="pet1" else "","target_body":str(ar.actor_sources[target])})
	return e
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var b=B.new();b.setup();var p=P.new().setup(b);var sim=S.new().setup(b);sim.start(p.new_profile(),63)
	var snap=sim.snapshot();var extra={}
	for u in snap.units:
		if u.id=="pet1":u.merge({"source_type":"200110","source_appearance":"monster_101","source_pet_id":"test-main","assist_uid":"test-birth","assist_stars":20},true);u.erase("starter_portrait_look")
		if u.id=="enemy2":extra=u.duplicate(true);extra.merge({"id":"enemy3","source_type":"211300","source_appearance":"monster_443"},true)
	snap.units.append(extra)
	ar=A.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",args[1]);ar.setup(args[0],{},snap);fx=ar.sk_fx
	for u in snap.units:u.source_appearance=ar.actor_sources[u.id]
	ar.update_state(snap)
	var unique={}
	for i in range(1,13):
		var r=fx.describe("400032",i)
		ck(r.groups.map(func(x):return x.name)==["magic_308_1_5","radial","trump910003_dragon","godhand_b_all"] and int(r.actions.uIntoneAction)==380 and int(r.actions.uAtkAction)==686 and int(r.actions.uBackAction)==381 and int(r.actions.uAtkDelay)==1500 and int(r.actions.uHitCount)==3 and int(r.actions.uHitInterval)==2500 and r.sounds.attack=="sound/skill-hsqj.wav","true hurricane exact source grade "+str(i))
		for q in r.groups:unique[q.name]=true
		r=fx.describe("200640",i);var suffix="" if i<=2 else "_"+str(mini(5,ceili(i/2.)))
		ck(r.groups.map(func(x):return x.name)==["magic_cd_discharge"+suffix,"magic_200640_screen"+suffix,"magic_200640"+suffix] and int(r.actions.uAtkAction)==612 and int(r.actions.uAtkDelay)==1800 and int(r.actions.uHitCount)==1 and r.sounds.attack=="sound/skill-pl-xyfm.wav","true flame exact source grade "+str(i))
		for q in r.groups:unique[q.name]=true
	ck(unique.size()==19 and unique.keys().all(func(n):return not fx.groups.get(n,{}).has("src")) and fx.audio.inventory.has("sound/skill-hsqj.wav") and fx.missing_audio_refs("200640",12).has("sound/skill-pl-xyfm.wav"),"19 exact active groups currently absent; genuine native hurricane sound present")
	var c=cast("400032","enemy1",12)
	c.merge({"source_body":ar.actor_sources.hero1,"main_pet_id":"pet1","main_pet_key":"test-main","main_pet_uid":"test-birth","main_pet_appearance":"monster_101","main_pet_stars":20,"target_count":2,"row_targets":["enemy1","enemy2"],"assist_actor":"pet1"})
	var cases=[c,damage("400032","pet1","enemy1",12,120),damage("400032","pet1","enemy2",12,190),evt("defeat","400032","pet1","enemy2",0),damage("400032","pet1","enemy3",12,901),damage("400032","hero1","enemy1",12,999)]
	var r=fx.describe("400032",12)
	var grouped=Plan.plan(cases,0,r.actions,ar._chest,ar._foot,ar.actor_sources)
	ck(Plan.star_owner(ar.source_state,ar.actor_sources,c) and grouped.pulses.size()==3 and grouped.pulses[0].contacts.map(func(v):return v.id)==["enemy1","enemy2"] and grouped.pulses[1].contacts.map(func(v):return v.id)==["enemy1"] and grouped.pulses[2].contacts.map(func(v):return v.id)==["enemy1"] and is_equal_approx(grouped.effect_time[1],6.5) and is_equal_approx(grouped.effect_time[2],1.5),"exact selected row and real main pet, actual one HP per victim, no hit after actual defeat")
	var bad=c.duplicate(true);bad.main_pet_uid="not-real";ck(not Plan.star_owner(ar.source_state,ar.actor_sources,bad),"wrong individual never presented")
	bad=c.duplicate(true);bad.row_targets=["enemy1","enemy1"];ck(not Plan.star_owner(ar.source_state,ar.actor_sources,bad),"duplicate selected row identity refused")
	bad=c.duplicate(true);bad.row_targets=["enemy1","enemy3"];ck(not Plan.star_owner(ar.source_state,ar.actor_sources,bad),"real separate projected row cannot be borrowed")
	var count=fx.issued_sounds
	ar.play_events(cases)
	ck(fx.issued_sounds==count+1 and ar.toast.contains("缺4组原演出") and ar.toast.contains("易伤表/术说明冲突") and not ar.toast.contains("缺原音"),"actual original hurricane audio issued once and absent four exact layers; no invented vulnerable state")
	ck(ar.actors.hero1.action=="source:686" if ar.actors.hero1.has_source_action(686) else ar.toast.contains("缺动作686"),"own actual hurricane source 686 or explicit missing binding")
	tick(1.52)
	ck(ar.tips.filter(func(q):return q.text=="−190").size()==1 and ar.tips.all(func(q):return q.text!="−120") and ar.actors.pet1.action=="source:401","actual original main pet motion and only dead victim first receipt")
	tick(2.5);ck(ar.tips.all(func(q):return q.text!="−120"),"middle visual beat never adds HP")
	tick(2.5);ck(ar.actors.hero1.action=="source:381" if ar.actors.hero1.has_source_action(381) else ar.toast.contains("缺动作381"),"own actual original return 381 or missing")
	ck(ar.tips.filter(func(q):return q.text=="−120").size()==1 and ar.tips.all(func(q):return q.text not in ["−901","−999"]) and fx.issued_sounds==count+1,"surviving true HP once on final original beat")
	tick(3.);ar.tips.clear();fx.clear_fx()
	var flame=cast("200640","enemy1",12);flame.target_count=3;flame.source_body=ar.actor_sources.hero1
	var fires=[flame,damage("200640","hero1","enemy1",12,101),damage("200640","hero1","enemy2",12,102),damage("200640","hero1","enemy3",12,103)]
	r=fx.describe("200640",12)
	var route=Plan.plan(fires,0,r.actions,ar._chest,ar._foot,ar.actor_sources)
	ck(route.pulses.size()==1 and route.pulses[0].contacts.size()==3 and route.effect_time.size()==3,"actual three higher-grade ground targets one visual beat")
	var air=snap.duplicate(true)
	for u in air.units:
		if u.id=="enemy3":u.airborne=true
	ck(Plan.plan(fires,0,r.actions,ar._chest,ar._foot,ar.actor_sources,air).pulses[0].contacts.size()==2,"actual explicitly flying body cannot receive invented ground effect")
	ck(Plan.selected_row({"units":[{"id":"enemy1","side":"enemy"}]},"enemy1")==["enemy1"],"actual single enemy stage row remains possible")
	ar.play_events(fires);tick(1.83)
	ck(ar.tips.filter(func(q):return q.text in ["−101","−102","−103"]).size()==3 and ar.toast.contains("12阶") and ar.toast.contains("缺原音"),"high flame rank no low source fallback, three true losses")
	tick(4.);ar.tips.clear();fx.clear_fx()
	# Current actual sample lacks the full bow class for the actor; the
	# original sword body must never be used as an invented arrow animation.
	snap.actor="enemy1";var units={}
	for u in snap.units:
		units[u.id]=u
		if u.id=="enemy1":u.local_counter_melee=true
		if u.id=="hero1":u.school_initiative={"rank":12,"chance_pct":40,"percent":10,"per_round":0}
	ar.update_state(snap)
	var marker=evt("initiative_strike","500021","hero1","enemy1",0)
	marker.merge({"rank":12,"phase":"before_basic","round":snap.round,"source_id":"hero1","source_appearance":ar.actor_sources.hero1,"chance_pct":40,"damage_pct":10,"cells":Grid.path(units,"enemy1","hero1"),"source_body":ar.actor_sources.hero1,"target_body":ar.actor_sources.enemy1})
	var strike=damage("500021","hero1","enemy1",12,45)
	var follow=evt("cast","attack","enemy1","hero1",0);var loss=evt("damage","attack","enemy1","hero1",70)
	var ev=[marker,strike,follow,loss]
	ck(not Initiative.receipt(ar.source_state,ar.actor_sources,ev,0).is_empty() and not Initiative.own_bow(ar.actors.hero1),"true approach/receiver identity, current source actor not an actual bow")
	ck(Initiative.receipt(ar.source_state,ar.actor_sources,[follow,marker,strike],1).is_empty(),"reject post-attack fabricated preemptive event")
	bad=marker.duplicate(true);bad.cells=["cell:11:9"]
	ck(Initiative.receipt(ar.source_state,ar.actor_sources,[bad,strike],0).is_empty(),"reject unrelated actual approach")
	var blocked=evt("trap_move","attack","enemy1","hero1",0);blocked.cells=marker.cells;blocked.cancelled=true
	ck(Initiative.receipt(ar.source_state,ar.actor_sources,[blocked,marker,strike],1).is_empty(),"actual trap-interrupted move forbids preemptive shot")
	var old_cue=fx.last_action
	ar.play_events(ev);tick(.31)
	ck(ar.tips.any(func(t):return t.text=="先发 −45") and ar.tips.any(func(t):return t.text=="先发制人 · 缺本人原弓动作") and ar.tips.all(func(t):return t.text!="−70") and ar.actors.hero1.action!="attack" and fx.last_action==old_cue,"real preemptive receipt precedes normal hit, no fake source table spell or sword shot")
	tick(.6)
	ck(ar.tips.any(func(t):return t.text=="−70") and ar.actors.enemy1.action=="attack","actual surviving ordinary attack follows preemptive")
	tick(4.);ar.tips.clear();fx.clear_fx()
	ar.play_events([cast("500021","hero1",12)]);tick(2.)
	ck(not fx.active.any(func(x):return x.skill_id=="500021") and fx.last_action==old_cue and ar.tips.is_empty(),"original unrelated passive raw CardShow/MP stub never cast")
	fx.audio.shutdown();ar.free();print("ROW_INIT_NATIVE_FX ",JSON.stringify({"checks":checks,"errors":errors,"active_native_groups":unique.size(),"scope":"actual original 24 source rows and media; isolated event-order/identity receipts"}));quit(0 if errors.is_empty() else 1)
