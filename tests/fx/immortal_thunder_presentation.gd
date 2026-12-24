extends SceneTree
## Explicit controlled source-view receipts; does not grant actual God Power
## or claim real character progression. Actual earned-host test is separate.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Cue=preload("res://fx/immortal_thunder_presentation.gd")
const HUD=preload("res://app/battle_hud.gd")
const Meter=preload("res://app/art/godpower_meter.gd")
var ar
var fx
var n=0
var errors=[]
func ck(ok:bool,tag:String):
	n+=1
	if not ok:errors.append(tag);printerr("IMMORTAL_THUNDER_PRESENTATION_FAIL ",tag)
func tick(dt:float):
	fx._process(dt)
	for tw in get_processed_tweens():tw.custom_step(dt)
func reset_view():
	tick(4.);ar.tips.clear();fx.clear_fx()
func evt(kind:String,skill:String,actor:String,target:String,amount:int)->Dictionary:return {"kind":kind,"skill":skill,"actor":actor,"target":target,"amount":amount}
func cast(rank_:int=12,target:String="enemy2")->Dictionary:
	var e=evt("cast","600006","hero1",target,70)
	e.merge({"rank":rank_,"source_body":ar.actor_sources.hero1,"source_route":fx.describe("600006",rank_),"learned_immortal":true,"gp_cost":300,"gp_before":640,"gp_after":340,"target_count":2})
	return e
func loss(id:String,rank_:int,amount:int)->Dictionary:
	var e=evt("damage","600006","hero1",id,amount)
	e.merge({"rank":rank_,"source_body":ar.actor_sources.hero1,"target_body":ar.actor_sources[id],"learned_immortal":true})
	return e
func gain(before:int,after:int)->Dictionary:
	var e=evt("god_power_gain","","hero1","hero1",after-before)
	e.merge({"gp_before":before,"gp_after":after,"max_god_power":1000,"god_rank":11,"source_body":ar.actor_sources.hero1})
	return e
func _initialize():run.call_deferred()
func run():
	root.size=Vector2i(1200,620)
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var b=Book.new();b.setup();var p=Progress.new().setup(b);var s=Sim.new().setup(b);s.start(p.new_profile(),63);var snap=s.snapshot()
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",args[1]);ar.setup(args[0],{},snap);fx=ar.sk_fx
	for u in snap.units:
		u.source_appearance=ar.actor_sources[u.id]
		if u.id=="hero1":u.merge({"god_power":640,"max_god_power":1000,"god_rank":11},true)
	ar.update_state(snap)
	var hud=HUD.new();root.add_child(hud);hud.setup(args[0]);hud.sync(snap,[{"id":"600006","name":"雷霆之刃","cost":70,"gp_cost":300,"enabled":true}],false)
	var gp=hud.god_power_meter
	ck(gp.visible and gp.original and int(gp.meter.value)==640 and int(gp.meter.max_value)==1000 and gp.meter.texture_progress.get_size()==Vector2(90,8) and gp.meter.texture_under.get_size()==Vector2(90,8) and gp.caption.text=="神力:640/1000","actual original GP skin crop, persisted numbers exclusively from verified owner snapshot")
	hud.open_mode("magic")
	ck(hud.buttons.has("雷霆之刃　·　70 法力 / 300 神力") and not hud.buttons["雷霆之刃　·　70 法力 / 300 神力"].disabled,"both actual cost labels in real command menu")
	var c=cast();var e1=loss("enemy1",12,123);var e2=loss("enemy2",12,156);var inc=gain(340,350)
	var all=[c,e2,e1,inc]
	var plan=Cue.plan(snap,ar.actor_sources,all,0,ar._chest,ar._foot)
	ck(plan.get("pulses",[]).size()==1 and plan.pulses[0].contacts.map(func(x):return x.id)==["enemy2","enemy1"] and plan.effect_time.size()==2 and Cue.gain_label(snap,ar.actor_sources,all,3)=="神力 +10","exact same tier paid owner, one real contact per distinct enemy and true gain after payment")
	var f0=fx.issued_fx;var snd0=fx.issued_sounds;var cues=[]
	fx.action_cue.connect(func(id,ph,code):
		if id=="600006":cues.append([ph,code]))
	ar.play_events(all)
	ck(ar.actors.hero1.action=="source:903" and ar.actors.hero1.info().path.ends_with("/903.c3") and fx.issued_fx==f0+3 and fx.issued_sounds==snd0+1 and cues==[["intone",903],["hit",320]] and ar.toast.contains("神力−300"),"actual native 903, one original group and two distinct target layers, one actual sound, disabled401 never requests")
	ck(fx.active.filter(func(x):return x.source_group=="twilightdance_hit").map(func(g):return g.pos)==[ar._chest("enemy2"),ar._chest("enemy1")] and fx.active.filter(func(x):return x.source_group=="100knife1_conjure").size()==1,"only actual two target anchors, native distinct original group, never substitute 100knife1_atk")
	tick(.35)
	ck(ar.tips.map(func(z):return [z.id,z.text]).count(["enemy1","−123"])==1 and ar.tips.map(func(z):return [z.id,z.text]).count(["enemy2","−156"])==1 and ar.tips.map(func(z):return [z.id,z.text]).count(["hero1","神力 +10"])==1,"single actual HP receipt each plus independent real GP recovery, no repeated cost or fake spell")
	reset_view()
	# These synthetic malformed event variations are strictly isolated visual
	# guards; the simulation/production player state is unchanged.
	var bad=c.duplicate(true);bad.gp_before=639;ck(not Cue.cast_valid(snap,ar.actor_sources,bad),"stale GP balance fails closed")
	bad=c.duplicate(true);bad.gp_after=341;ck(not Cue.cast_valid(snap,ar.actor_sources,bad),"wrong actual GP deduction fails closed")
	bad=c.duplicate(true);bad.target_count=1;ck(not Cue.cast_valid(snap,ar.actor_sources,bad),"fake target count inconsistent with actual prior live seats")
	bad=c.duplicate(true);bad.learned_immortal=false;ck(not Cue.cast_valid(snap,ar.actor_sources,bad),"unlearned source stub cannot be played")
	bad=c.duplicate(true);bad.source_body="monster_101";ck(not Cue.cast_valid(snap,ar.actor_sources,bad),"wrong actual caster body fails closed")
	bad=c.duplicate(true);bad.source_route.groups[1].name="100knife1_atk";ck(not Cue.cast_valid(snap,ar.actor_sources,bad),"similar other skill media not valid exact original")
	ck(Cue.plan(snap,ar.actor_sources,[c,e2,e2],0,ar._chest,ar._foot).is_empty(),"duplicate true contact candidate cannot inflate media count")
	bad=e1.duplicate(true);bad.rank=1;ck(Cue.plan(snap,ar.actor_sources,[c,e2,bad],0,ar._chest,ar._foot).is_empty(),"wrong historical target grade fails closed")
	bad=e1.duplicate(true);bad.target_body="monster_101";ck(Cue.plan(snap,ar.actor_sources,[c,e2,bad],0,ar._chest,ar._foot).is_empty(),"wrong target body fails closed")
	bad=inc.duplicate(true);bad.gp_after=351;ck(Cue.gain_label(snap,ar.actor_sources,[c,e1,e2,bad],3).is_empty(),"contradictory recovery rejected")
	ck(Cue.gain_label(snap,ar.actor_sources,[gain(640,650)],0)=="神力 +10" and Cue.gain_label(snap,ar.actor_sources,[gain(640,650),gain(650,660)],1).is_empty(),"ordinary actual action gain, no duplicate recovery")
	var one=snap.duplicate(true)
	for u in one.units:
		if u.id=="enemy1":u.hp=0
	var single=c.duplicate(true);single.target_count=1
	var one_plan=Cue.plan(one,ar.actor_sources,[single,e2],0,ar._chest,ar._foot)
	ck(one_plan.pulses[0].contacts.size()==1 and one_plan.pulses[0].contacts[0].id=="enemy2","true sole survivor one visual contact")
	var evade=Cue.plan(snap,ar.actor_sources,[c,evt("evade","600006","hero1","enemy2",0)],0,ar._chest,ar._foot)
	ck(evade.pulses[0].contacts.is_empty(),"actual no hit still caster-only, no fake target contact")
	f0=fx.issued_fx;snd0=fx.issued_sounds;cues.clear()
	ar.play_events([c,e2,e2]);tick(.4)
	ck(fx.issued_fx==f0 and fx.issued_sounds==snd0 and ar.tips.is_empty() and cues.is_empty(),"malformed source receipt no skill replay")
	reset_view()
	# Both end ranks are checked separately. Leave the opposite route real
	# and readable: a client silently borrowing it would be caught here.
	for tier in [1,12]:
		var missing_cast=cast(tier)
		var key="600006:%d"%tier
		var other="600006:%d"%(12 if tier==1 else 1)
		var exact=fx.routes[key];fx.routes.erase(key)
		ar.play_events([missing_cast,loss("enemy2",tier,156),loss("enemy1",tier,123),inc]);tick(.35)
		var labels=ar.tips.map(func(z):return [z.id,z.text])
		ck(fx.routes.has(other) and fx.issued_fx==f0 and fx.issued_sounds==snd0 and cues.is_empty() and ar.actors.hero1.action!="source:401" and ar.toast.contains("缺本阶精确原缓存") and labels.count(["enemy2","−156"])==1 and labels.count(["enemy1","−123"])==1 and labels.count(["hero1","神力 +10"])==1,"missing exact grade %d keeps true HP/GP; never borrows another grade, legacy 401, or a voice"%tier)
		fx.routes[key]=exact;reset_view()
	var changed=snap.duplicate(true)
	for u in changed.units:
		if u.id=="hero1":u.god_power=350
	hud.sync(changed,[],false);ck(gp.visible and gp.caption.text=="神力:350/1000" and int(gp.meter.value)==350,"actual post-action snapshot updates displayed GP")
	changed.yuanying={"active":"yuan"}
	hud.sync(changed,[],false);ck(not gp.visible and Cue.owner(changed,ar.actor_sources).is_empty(),"current Yuan does not borrow owner's meter")
	changed.erase("yuanying")
	for u in changed.units:
		if u.id=="hero1":u.god_power=2000
	hud.sync(changed,[],false);ck(not gp.visible,"malformed or out-of-range source snapshot does not display invented GP")
	for u in changed.units:
		if u.id=="hero1":
			u.erase("god_power");u.erase("max_god_power");u.erase("god_rank")
	hud.sync(changed,[],false);ck(not gp.visible,"old mortal save has no fake GP display")
	var no_skin=Meter.new();root.add_child(no_skin);no_skin.setup("");no_skin.sync(snap)
	ck(no_skin.visible and not no_skin.original and not no_skin.meter.visible and no_skin.caption.text.contains("640/1000") and no_skin.caption.text.contains("缺原条"),"absent skin honest numeric fallback, no borrowed texture")
	no_skin.free();hud.free();ar.free()
	print("IMMORTAL_THUNDER_PRESENTATION ",JSON.stringify({"checks":n,"failed":errors,"scope":"real original assets, deliberately isolated visual receipts and snapshot guard, not earned player mechanics"}));quit(0 if errors.is_empty() else 1)
