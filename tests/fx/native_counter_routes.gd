extends SceneTree
const C=preload("res://fx/native_counter_presentation.gd")
const A=preload("res://app/arena.gd")
const B=preload("res://rules/rule_book.gd")
const S=preload("res://game/battle_sim.gd")
const P=preload("res://game/progression.gd")
var checks=0;var errors=[];var stage;var fx;var motions=[]
func ck(ok:bool,name_:String):
	checks+=1
	if not ok:errors.append(name_);printerr("COUNTER_FX_FAIL ",name_)
func tick(dt:float):
	stage._process(dt);fx._process(dt)
	for tw in get_processed_tweens():tw.custom_step(dt)
func e(kind:String,s:String,a:String,b:String,n:int=0)->Dictionary:return {"kind":kind,"skill":s,"actor":a,"target":b,"amount":n}
func marker(kind:String,s:String,a:String,b:String)->Dictionary:
	var m=e(kind,s,a,b)
	m.merge({"source_body":stage.actor_sources[a],"target_body":stage.actor_sources[b],"round":1})
	return m
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var b=B.new();b.setup();var prog=P.new().setup(b);var sim=S.new().setup(b);sim.start(prog.new_profile(),63)
	var snap=sim.snapshot();stage=A.new();root.add_child(stage);stage.size=Vector2(1200,620);stage.set_meta("prepared_fx_cache",args[1]);stage.setup(args[0],{},snap);fx=stage.sk_fx
	stage.counter_motion.connect(func(a,b,clip):motions.append([a,b,clip]))
	# Isolated visual routing metadata only, not a claim of live learned passive.
	for u in snap.units:
		u.source_appearance=stage.actor_sources[u.id]
		u.local_counter_melee=true
		if u.id=="hero1":
			u.school_bad_resist_rank=12;u.school_bad_resist_pct=95
			u.counter_immune_skill="400039";u.counter_immune_threshold=200
			u.local_battle_power={"schema":"kx.local-battle-power/1","total":220}
	stage.update_state(snap)
	ck(fx.describe("900003",1).is_empty() and stage.loaded.enemy2 and stage.actors.enemy2.has_source_action(401),"no original active recipe for 900003, actual counter body has own original ordinary animation")
	var primary=[e("cast","attack","hero1","enemy2"),e("damage","attack","hero1","enemy2",50)]
	var m=marker("counter_attack","900003","enemy2","hero1");m.local_damage_pct=50
	var d=e("damage","900003","enemy2","hero1",42)
	var seq=primary+[m,d]
	ck(C.result_index(snap,stage.actor_sources,seq,2)==3,"reverse real initiating damage and unique actual counter result")
	var wrong=m.duplicate(true);wrong.source_body="monster_469"
	ck(C.result_index(snap,stage.actor_sources,primary+[wrong,d],2)<0,"wrong body cannot borrow attack")
	wrong=m.duplicate(true);wrong.round=2
	ck(C.result_index(snap,stage.actor_sources,primary+[wrong,d],2)<0,"wrong round cannot fake a counter")
	ck(C.result_index(snap,stage.actor_sources,[m,d],0)<0 and C.result_index(snap,stage.actor_sources,primary+[m],2)<0 and C.result_index(snap,stage.actor_sources,primary+[m,d,d],2)<0,"reject missing initiating attack/missing result/two forged outcomes")
	var evade=e("evade","school_accuracy","enemy2","hero1");evade.incoming_skill="900003"
	ck(C.result_index(snap,stage.actor_sources,primary+[m,evade],2)==3,"actual zero evade is also valid counter cue, no fake hit")
	ck(C.result_index(snap,stage.actor_sources,primary+[e("defeat","attack","hero1","enemy2"),m,d],3)<0,"defeated counter actor never replays")
	var prior=fx.issued_fx
	stage.play_events(seq);tick(.16)
	ck(stage.tips.any(func(q):return q.id=="enemy2" and q.text=="−50") and motions.is_empty(),"primary actual result before counter animation")
	tick(.13)
	ck(motions.size()==1 and motions[0][0]=="enemy2" and motions[0][1]=="hero1" and motions[0][2].ends_with("/401.c3") and stage.actors.enemy2.action=="attack","same actual actor's 401, explicitly local ordinary counter adaptation")
	tick(.13)
	ck(stage.tips.filter(func(q):return q.id=="hero1" and q.text=="反击 −42").size()==1 and fx._queue.filter(func(q):return str(q.id)=="900003").is_empty(),"one real counter HP label, no fabricated native spell phase")
	tick(2.);stage.tips.clear();fx.clear_fx()
	var block=marker("counter_immune","400039","hero1","enemy2");block.battle_power=220;block.threshold=200
	ck(C.immunity_label(snap,stage.actor_sources,primary+[block],2)=="佛光护体 · 免反","real actual 220 >=200 receipt")
	var fake=block.duplicate(true);fake.battle_power=199
	ck(C.immunity_label(snap,stage.actor_sources,primary+[fake],2)=="" and C.immunity_label(snap,stage.actor_sources,primary+[block,m,d],2)=="","no fake below-threshold or actual counter plus immunity contradiction")
	stage.play_events(primary+[block]);tick(.35)
	ck(stage.tips.filter(func(q):return q.id=="hero1").map(func(q):return q.text)==["佛光护体 · 免反"] and motions.size()==1,"only true immunity receipt, no return attack animation")
	tick(2.);stage.tips.clear();fx.clear_fx()
	var resist=e("resist","300026","enemy2","hero1")
	resist.merge({"school_resist_skill":"400033","school_resist_pct":95,"combined_resist_pct":100})
	ck(C.resistance_label(snap,stage.actor_sources,resist)=="抵抗 · 金刚+95%（合计100%）","one actual combined resistance distinguishes learned contribution")
	var bad=resist.duplicate(true);bad.school_resist_pct=94
	ck(C.resistance_label(snap,stage.actor_sources,bad)=="" and C.resistance_label(snap,stage.actor_sources,e("resist","300026","enemy2","hero1"))=="","no invented contribution without actual correct event")
	stage.play_events([resist]);tick(.21)
	ck(stage.tips.filter(func(q):return q.id=="hero1").map(func(q):return q.text)==["抵抗 · 金刚+95%（合计100%）"],"one shared roll receipt only")
	tick(2.);stage.tips.clear()
	# Native pet presentation has its own receipt loop. It must use the same
	# true combined label rather than additionally drawing generic resist.
	var pet_resist=e("resist","6101342","enemy2","hero1")
	pet_resist.merge({"school_resist_skill":"400033","school_resist_pct":95,"combined_resist_pct":100})
	var spell=e("cast","6101342","enemy2","hero1",10);spell.rank=1
	stage.play_events([spell,pet_resist]);tick(8.)
	ck(stage.tips.filter(func(q):return q.id=="hero1").map(func(q):return q.text)==["抵抗 · 金刚+95%（合计100%）"],"native pet spell shows one combined resistance rather than duplicate generic status")
	tick(2.);stage.tips.clear();prior=fx.issued_fx
	stage.play_events([e("cast","400033","hero1","hero1"),e("cast","400039","hero1","hero1"),e("cast","400043","hero1","hero1"),e("cast","900003","enemy2","hero1")]);tick(4.)
	ck(fx.issued_fx==prior and fx._queue.is_empty() and stage.tips.is_empty(),"passive MagicType stubs and absent 900003 never execute a fake cast")
	fx.audio.shutdown();stage.queue_free();await process_frame
	print("NATIVE_COUNTER_FX ",JSON.stringify({"checks":checks,"errors":errors,"scope":"actual source 401 body; event fixtures including real mechanism contract, no fake counter art"}));quit(0 if errors.is_empty() else 1)
