extends SceneTree
const Gate=preload("res://fx/turn_presentation_gate.gd")
const Policy=preload("res://fx/turn_presentation_policy.gd")
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
var checks=0;var errors=[];var ar;var fx
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("PRESENT_GATE_FAIL ",label)
func tick(dt:float):
	ar._process(dt)
	fx._process(dt)
func cast(id:String,level:=1)->Dictionary:
	var e={"kind":"cast","skill":id,"actor":"hero1","target":"enemy2","amount":10,"rank":level,"source_route":fx.describe(id,level)}
	if id=="100003":e.learned_sword=true
	return e
func sword()->Array:
	return [cast("100003",12),{"kind":"damage","skill":"100003","actor":"hero1","target":"enemy2","amount":777,"rank":12,"source_body":ar.actor_sources.hero1,"learned_sword":true}]
func missing()->Array:
	return [cast("400304"),{"kind":"damage","skill":"400304","actor":"hero1","target":"enemy2","amount":125,"rank":1,"source_body":ar.actor_sources.hero1,"condition":"stone","condition_met":true,"bonus_pct":15,"effective_damage_pct":125}]
func _initialize():run.call_deferred()
func run():
	var p=OS.get_cmdline_user_args();if p.size()!=2:quit(2);return
	var cfg=Policy.DEFAULT.duplicate();var fast=cfg.duplicate();fast.mode="fast"
	ck(Policy.valid_patch(cfg) and not Policy.valid_patch({"mode":"instant"}) and not Policy.valid_patch({"tail_ms":-1}) and not Policy.valid_patch({"max_hold_ms":10}),"validated user presentation parameters")
	var h=OS.get_environment("HOME").simplify_path()
	if h.get_file().begins_with("kx-turn-presentation-test-"):
		ck(Policy.settings(false).mode=="native" and Policy.save_mode("fast") and Policy.settings(false).mode=="fast","actual independent persistent player setting")
		OS.set_environment(Policy.ENV,"native");ck(Policy.settings(true).mode=="native" and Policy.settings(true).override and Policy.settings(false).mode=="fast","explicit runtime override never mutates user preference")
		OS.unset_environment(Policy.ENV);ck(Policy.save_mode("native"),"restore test setting")
		var patch=FileAccess.open(Policy.LOCAL,FileAccess.WRITE);patch.store_string('{"mode":"fast","tail_ms":300,"missing_ms":500}');patch.close()
		ck(Policy.settings(false).valid and Policy.settings(false).mode=="fast" and int(Policy.settings(false).tail_ms)==300 and int(Policy.settings(false).missing_ms)==500,"unified developer field-only override accepted")
		ck(Policy.save_mode("native") and Policy.settings(false).mode=="native" and int(Policy.settings(false).tail_ms)==300 and int(Policy.settings(false).missing_ms)==500,"settings mode preserves developer tail and missing parameters")
		patch=FileAccess.open(Policy.LOCAL,FileAccess.WRITE);patch.store_string('{"schema":"wrong","mode":"fast"}');patch.close()
		var raw=FileAccess.get_file_as_bytes(Policy.LOCAL)
		ck(not Policy.settings(false).valid and Policy.settings(false).mode=="native" and not Policy.save_mode("fast") and FileAccess.get_file_as_bytes(Policy.LOCAL)==raw,"explicit wrong schema diagnosed; do not overwrite invalid config")
	var g=Gate.new();var order=[]
	g.begin();g.add(2.6,func():order.append(1));g.add(2.6,func():order.append(2));var rec=g.seal(cfg,2.6,true)
	ck(is_equal_approx(rec.hold,2.84) and g.blocked() and rec.scale==1.,"native true timing plus buffer")
	g.step(2.59);ck(order.is_empty() and g.blocked(),"not before actual beat")
	g.step(.02);ck(order==[1,2] and g.blocked(),"same-time receipt order and gate cushion")
	g.step(.25);ck(not g.blocked(),"actual open after tail")
	g.begin();g.add(4.,func():order.append(3));var compressed=g.seal(cfg,4.,false)
	ck(is_equal_approx(compressed.hold,.42) and compressed.scale<.1,"complete missing media not long blank lock")
	g.step(.3);ck(order.back()==3 and g.blocked(),"actual missing result promptly before short gate opens")
	g.invalidate();var old_epoch=g.epoch
	g.begin();g.add(1.,func():order.append(4));g.seal(fast,1.,true);g.invalidate();g.step(2.)
	ck(g.epoch>old_epoch and order==[1,2,3] and not g.blocked(),"retired scene callbacks invalidated")
	g.begin();g.add(.1,func():g.add_during(8.,func():order.append(5)));g.seal(fast,.1,true);g.step(.12);g.step(.5)
	ck(order.back()==5 and not g.blocked(),"nested reset cannot extend gate or cross next action")
	var b=Book.new();b.setup();var pr=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(pr.new_profile(),63)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",p[1]);ar.setup(p[0],{},sim.snapshot());fx=ar.sk_fx
	var before=sim.snapshot().duplicate(true)
	var art0=fx.issued_fx;var missed={"n":0}
	fx.asset_missing.connect(func(id,field,key,_why):
		if id=="100003" and field=="strHitEffect" and key=="magic_100003_3":missed.n+=1)
	rec=ar.present_turn(sword(),cfg)
	ck(rec.ok and rec.usable_media and rec.scale==1. and rec.hold>=4.1 and ar.presentation_blocked() and fx.issued_fx==art0+1 and ar.actors.hero1.action=="source:618","real original renderable C3 start and own exact clip keep native beat duration")
	ck(fx._queue.filter(func(q):return str(q.id)=="100003" and q.ph=="hit").map(func(q):return snappedf(float(q.time),.1))==[1.,1.8,2.6],"managed native same raw three beats")
	ck(not ar.present_turn(missing(),cfg).ok and fx.issued_fx==art0+1,"same shared scene gate rejects early new presentation")
	tick(.99);ck(ar.tips.is_empty() and missed.n==0 and ar.presentation_blocked(),"before first true source beat no result")
	tick(.04);tick(.8);ck(ar.tips.is_empty() and missed.n==2,"two real source lookups, no damage duplication")
	tick(.8);ck(ar.tips.map(func(q):return q.text)==["−777"] and missed.n==3 and ar.presentation_blocked(),"one actual native receipt after final true beat, source atlas still owns gate")
	print("TURN_NATIVE_RECEIPT ",JSON.stringify(rec));tick(ar.presentation_remaining()+.05);tick(.02);ck(not ar.presentation_blocked() and sim.snapshot()==before,"gate opens without simulator mutation")
	rec=ar.present_turn(missing(),cfg);print("TURN_MISSING_RECEIPT ",JSON.stringify(rec))
	ck(rec.ok and not rec.usable_media and rec.raw_span>=4. and is_equal_approx(rec.hold,.42) and rec.scale<.1 and ar.toast.contains("缺2组原演出"),"real source missing 4-second cast compresses absence into short truthful feedback")
	tick(.32);ck(ar.tips.any(func(q):return q.text=="−125 · 石化增伤15%") and ar.presentation_blocked(),"missing exact hit still yields one true readable result before next turn")
	tick(.13);tick(.02);ck(not ar.presentation_blocked() and fx._queue.is_empty(),"no latent 4-second source cue follows next command")
	rec=ar.present_turn(sword(),fast);print("TURN_FAST_RECEIPT ",JSON.stringify(rec));ck(rec.ok and rec.usable_media and rec.mode=="fast" and is_equal_approx(rec.hold,.42) and rec.scale<.1,"explicit fast compresses real source presentation")
	tick(.30);ck(ar.tips.filter(func(q):return q.text=="−777").size()==1,"fast actual receipt once")
	tick(.15);tick(.02);ck(not ar.presentation_blocked(),"fast gate opens")
	rec=ar.present_turn(sword(),cfg)
	ck(rec.ok and ar.presentation_blocked(),"next native presentation after explicitly fast")
	ar.invalidate_presentation();tick(8.)
	ck(not ar.presentation_blocked() and fx._queue.is_empty() and ar.tips.is_empty() and fx.active.is_empty(),"scene invalidations retire stale FX queues and callbacks")
	ck(sim.snapshot()==before,"visual modes never change simulator state")
	fx.audio.shutdown();ar.queue_free();await process_frame
	print("TURN_PRESENTATION_GATE ",JSON.stringify({"checks":checks,"errors":errors,"scope":"real original source cache and bodies; isolated event schedule probe (mechanism live separate)"}))
	quit(0 if errors.is_empty() else 1)
