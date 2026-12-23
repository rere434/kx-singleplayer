extends SceneTree
## Actual original routes, real C3 source model and cache. The isolated event
## probes verify presentation only; learned grade progression is separate.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Cues=preload("res://fx/source_combat_cues.gd")
const OldMulti=preload("res://fx/multi_hit_layout.gd")
var ar;var fx;var count=0;var errors=[]
var missing_hit=0
func ck(ok:bool,label:String):
	count+=1
	if not ok:errors.append(label);printerr("LEARNED_SWORD_FX_FAIL ",label)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func cast(grade:int=12)->Dictionary:return {"kind":"cast","skill":"100003","actor":"hero1","target":"enemy2","amount":170,"rank":grade,"learned_sword":true,"source_route":fx.describe("100003",grade)}
func damage(amount:int=777,target:String="enemy2")->Dictionary:return {"kind":"damage","skill":"100003","actor":"hero1","target":target,"amount":amount,"rank":12,"learned_sword":true,"source_body":ar.actor_sources.hero1}
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var snap=sim.snapshot();ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	var r=fx.describe("100003",1)
	ck(r.groups.map(func(q):return q.name)==["magic_100003_1","magic_100003_3"] and r.sounds.attack=="sound/skill-yjs.wav" and int(r.actions.uAtkAction)==618 and int(r.actions.uAtkDelay)==1000 and int(r.actions.uHitCount)==3 and int(r.actions.uHitInterval)==800,"actual original sword single cast, source motion, three beats and exact reference")
	for grade in range(1,13):ck(fx.describe("100003",grade)==r,"actual source route grade %d is individually verified and same named original effect"%grade)
	ck(fx.groups.get("magic_100003_1",{}).has("src") and not fx.groups.get("magic_100003_3",{}).has("src") and fx.groups.get("magic_100003_3",{}).get("missing",[]).size()==42 and fx.missing_audio_refs("100003",12)==["sound/skill-yjs.wav"],"real original starting group available; actual hit material gap 42 layers and exact sound absent")
	var c=cast();var d=damage()
	var p=Cues.sword_single([c,d],0,r.actions,ar._chest,ar._foot,ar.actor_sources.hero1)
	ck(p.pulses.size()==3 and p.pulses.all(func(v):return v.contacts.size()==1 and v.contacts[0].id=="enemy2" and v.contacts[0].pos==ar._chest("enemy2")) and p.effect_time=={1:2.6},"one true committed single-target damage is shown only at last of three original beats")
	var ko={"kind":"defeat","skill":"100003","actor":"hero1","target":"enemy2","amount":0}
	var killed=Cues.sword_single([c,d,ko],0,r.actions,ar._chest,ar._foot,ar.actor_sources.hero1)
	ck(killed.pulses[0].contacts.size()==1 and killed.pulses[1].contacts.is_empty() and killed.pulses[2].contacts.is_empty() and killed.effect_time=={1:1.},"actual defeat gets first true hit, never strike defeated body again")
	var evasion={"kind":"evade","skill":"school_accuracy","actor":"hero1","target":"enemy2","amount":0,"incoming_skill":"100003"}
	var miss=Cues.sword_single([c,evasion],0,r.actions,ar._chest,ar._foot,ar.actor_sources.hero1)
	ck(miss.effect_time.is_empty() and miss.pulses.all(func(v):return v.contacts.is_empty()),"actual failed hit has no forged target contact/damage")
	var wrong_body=d.duplicate(true);wrong_body.source_body="player_0003"
	var wrong_grade=d.duplicate(true);wrong_grade.rank=1
	var borrowed=d.duplicate(true);borrowed.erase("learned_sword")
	for seq in [[c,d,damage(777)],[c,damage(777,"enemy1")],[c,wrong_grade],[c,wrong_body],[c,borrowed]]:
		var bad=Cues.sword_single(seq,0,r.actions,ar._chest,ar._foot,ar.actor_sources.hero1)
		ck(bad.malformed and bad.effect_time.is_empty() and bad.pulses.all(func(v):return v.contacts.is_empty()),"multiple, wrong target or wrong grade results cannot create phantom formal hit")
	fx.asset_missing.connect(func(id,field,key,_why):
		if id=="100003" and field=="strHitEffect" and key=="magic_100003_3":missing_hit+=1)
	var original_fx=fx.issued_fx;var snd=fx.issued_sounds
	ar.play_events([c,d])
	print("SWORD_ACTUAL_SOURCE ",JSON.stringify({"fx_delta":fx.issued_fx-original_fx,"actor_action":ar.actors.hero1.action,"actor_path":ar.actors.hero1.info().get("path",""),"groups":fx.active.map(func(q):return q.source_group),"toast":ar.toast}))
	ck(fx.issued_fx==original_fx+1 and ar.actors.hero1.action=="source:618" and fx.active[0].source_group=="magic_100003_1" and ar.toast.contains("12阶") and ar.toast.contains("原三拍 · 单次结算") and ar.toast.contains("缺原音") and ar.toast.contains("无可用贴图"),"actual original XII source motion/rendered group, explicit actual missing hit layer/audio")
	var q=fx._queue.filter(func(x):return str(x.id)=="100003" and x.ph=="hit")
	ck(q.size()==3 and q.all(func(x):return int(x.level)==12 and x.impact.contacts.map(func(v):return v.id)==["enemy2"]) and q.map(func(x):return snappedf(float(x.time),.1))==[1.,1.8,2.6],"actual queued native three source beat times bound to only actual target")
	tick(.99);ck(ar.tips.is_empty() and missing_hit==0,"no early hit or damage pop")
	tick(.03);ck(ar.tips.is_empty() and missing_hit==1,"first actual source hit lookup; no extra damage display")
	tick(.8);ck(ar.tips.is_empty() and missing_hit==2,"second native beat does not create an extra HP result")
	tick(.8);ck(ar.tips.map(func(x):return x.text)==["−777"] and missing_hit==3 and fx.issued_fx==original_fx+1 and fx.issued_sounds==snd,"three true original hit lookups, one committed display receipt and one real start effect, no fabricated hit textures or sound")
	tick(4.);ar.tips.clear();fx.clear_fx()
	var old=cast(1);old.erase("source_route");old.erase("rank");old.erase("learned_sword")
	var d1=damage(200);d1.erase("rank");d1.erase("learned_sword");d1.erase("source_body");var d2=d1.duplicate(true);var d3=d1.duplicate(true)
	ck(not Cues.learned_sword(old) and Cues.sword_single([old,d1,d2,d3],0,r.actions,ar._chest,ar._foot,ar.actor_sources.hero1).is_empty(),"legacy trial never masquerades as formally learned source")
	var oldp=OldMulti.plan([old,d1,d2,d3],0,r.actions,ar._chest,ar._foot,"100003")
	ck(oldp.effect_time=={1:1.,2:1.8,3:2.6},"legacy trial retains its separately committed divided real segments")
	var stale=cast();var exact=fx.routes["100003:12"];fx.routes.erase("100003:12");original_fx=fx.issued_fx
	ar.play_events([stale,d])
	ck(fx.issued_fx==original_fx and ar.toast.contains("本阶缓存缺失或不匹配") and fx._queue.filter(func(x):return str(x.id)=="100003").is_empty(),"missing independently verified XII route never borrows same-named I/II recipe")
	fx.routes["100003:12"]=exact
	var unproven=cast();unproven.erase("source_route");ar.play_events([unproven,d]);ck(fx.issued_fx==original_fx and ar.toast.contains("本阶缓存缺失或不匹配"),"ranked formal event missing required proof cannot masquerade as legacy trial")
	fx.audio.shutdown();ar.queue_free();await process_frame;await create_timer(.15).timeout
	print("LEARNED_SWORD_NATIVE_FX ",JSON.stringify({"checks":count,"errors":errors,"actual_missing_original_hit_lookups":missing_hit,"scope":"actual original source recipe, avatar and rendered original C3 atlas with isolated permitted formal/legacy event fixtures"}));quit(0 if errors.is_empty() else 1)
