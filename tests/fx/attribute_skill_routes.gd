extends SceneTree
## Verified original six attribute skill routes; isolated result event probes
## only. Gameplay ownership and actual hit roll are separate true host tests.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Sounds={"200009":"sound/skill-pl-qfz.wav","200010":"sound/skill-pl-smrd.wav","200011":"sound/skill-pl-ytfs.wav","300009":"sound/skill-xl-cyz.wav","300010":"sound/skill-xl-rxz.wav","300011":"sound/tskill-magic2.wav"}
const Status={"200009":"magic609_2","200010":"magic610_2","200011":"magic611_2","300009":"magic509_2","300010":"magic510_2","300011":"magic511_2"}
var ar;var fx;var checks=0;var errors=[]
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("ATTRIBUTE_FX_FAIL ",label)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func expect_groups(id:String,rank_:int)->Array:
	var grade=mini(5,ceili(float(rank_)/2.));var suffix="" if grade==1 else "_"+str(grade)
	var hit="magic_"+id+suffix
	if id=="200009":hit="magic_200009_hit"+("" if grade==1 else str(grade))
	return [("magic_fz_discharge" if id.begins_with("2") else "conjure-xiuluo")+suffix,"magic_"+id+"_screen"+suffix,hit]
func ev(id:String,target:String)->Dictionary:
	var t=Plan.SUPPORT_STATS[id];var sign_=Plan.ATTR_SIGN[id];var n=sign_*(5 if t=="spd_pct" else 20)
	var e={"kind":Plan.SUPPORT_KINDS[id],"skill":id,"actor":"hero1","target":target,"amount":2,"rank":1,"stat":t,"percent":n,"refreshed":true}
	if t=="spd_pct":e.merge({"speed_delta":50*sign_,"layer_speed_delta":50*sign_,"base_spd":1000,"absolute_spd":0,"before_spd":1000,"after_spd":1000+50*sign_,"next_round_only":true})
	else:e.chance_delta=2.5*sign_;e.hit_scope="all_direct"
	return e
func mark(group:String):
	var im=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);im.fill(Color.CYAN)
	fx.groups[group]={"src":"atlases/test-only.webp","frames":1,"duration":.2,"fps":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5],"cols":1};fx._textures[group]=ImageTexture.create_from_image(im)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var snap=sim.snapshot();ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	for id in Plan.ATTR_SIGN:
		var good=Plan.ATTR_SIGN[id]>0;var delay=1.8 if good else 1.;var code=612 if good else 611
		for rank_ in range(1,13):
			var route=fx.describe(id,rank_)
			ck(route.groups.map(func(q):return q.name)==expect_groups(id,rank_) and route.sounds.attack==Sounds[id] and int(route.actions.uAtkAction)==code and is_equal_approx(float(route.actions.uAtkDelay)*.001,delay) and int(route.actions.uHitAction)==(0 if good else 320) and int(route.actions.uHitCount)==1,"%s %d exact original groups/timing/action/audio"%[id,rank_])
			var ref=ar._exact_status_ref(id,rank_);ck(ref.get("name")==Status[id] and ar._exact_status_ref(id,rank_,true).is_empty(),"%s %d independently verified original persistent NULL-event state"%[id,rank_])
		ck(expect_groups(id,1).all(func(k):return not fx.groups.get(k,{}).has("src")) and not fx.groups.get(Status[id],{}).has("src") and fx.missing_audio_refs(id,1).size()==(0 if id=="300011" else 1),id+" native media availability and exact original audio disclosed")
		var targets=["hero2","pet1"] if good else ["enemy2","enemy1"]
		var cast={"kind":"cast","skill":id,"actor":"hero1","target":targets[0],"rank":1,"amount":10,"source_route":fx.describe(id,1)}
		var x=ev(id,targets[0]);var y=ev(id,targets[1])
		var bad=x.duplicate(true);bad.percent*=-1;var wrong=x.duplicate(true);wrong.kind="damage"
		var malformed=x.duplicate(true)
		if x.stat=="spd_pct":malformed.next_round_only=false
		else:malformed.erase("chance_delta")
		var bogus=x.duplicate(true)
		if x.stat=="spd_pct":bogus.layer_speed_delta+=1
		else:bogus.chance_delta*=-1
		ck(not Plan.support_result(id,bogus),id+" reject drift from actual permanent/absolute speed base or wrong signed chance conversion")
		ck(Plan.support_result(id,x) and not Plan.support_result(id,bad) and not Plan.support_result(id,wrong) and not Plan.support_result(id,malformed),id+" accepts only true signed state/actual conversion, rejects phantom damage")
		var p=Plan.plan([cast,x,y,wrong],0,cast.source_route.actions,ar._chest,ar._foot)
		ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(q):return q.id)==targets and p.effect_time=={1:delay,2:delay},id+" true two recipients, precisely one original hit beat")
		var issued=fx.issued_fx;var audio=fx.issued_sounds
		ar.play_events([cast,x,y,wrong])
		ck(ar.toast.contains("缺3组原演出") and ar.toast.contains("缺原持续状态组") and ar.toast.contains("缺原音")!=(id=="300011"),id+" actual absent cast and persistent media reported; audio not borrowed")
		tick(delay-.01);ck(ar.tips.is_empty(),id+" no premature status or fake HP change")
		tick(.03)
		ck(ar.tips.map(func(q):return q.text)==[Plan.support_label(x),Plan.support_label(y)] and fx.issued_fx==issued and fx.issued_sounds==audio+(1 if id=="300011" else 0),id+" actual signed state-only receipt and original audio if present")
		var label=Plan.support_label(x)
		ck(label.contains("下轮生效") and label.contains("1000→"+str(x.after_spd)) if x.stat=="spd_pct" else label.contains("2.5百分点"),id+" actual next-round speed vs percentage points; no raw probability guess")
		tick(3.);ar.tips.clear();fx.clear_fx();mark(Status[id])
		var unit=snap.units.filter(func(u):return u.id==targets[0])[0]
		unit.school_support_status={id:{"turns":2,"percent":x.percent,"rank":1,"scope":x.stat}}
		ar.play_events([cast,x]);ar.update_state(snap)
		ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),id+" future source group only at original actual onset")
		tick(delay+.02);ck(fx.active.filter(func(q):return q.has("status_key")).size()==1 and fx.active[0].source_group==Status[id] and Plan.support_status(unit).size()==1,id+" exact signed state layer/label, no periodic replay")
		unit.school_support_status.clear();ar.update_state(snap);ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),id+" actual expiry prunes matching source group")
		tick(3.);ar.tips.clear();fx.clear_fx();fx.groups.erase(Status[id])
	var hit={"kind":"evade","skill":"school_accuracy","actor":"enemy1","target":"pet1","amount":0,"incoming_skill":"attack","core_chance":0.,"dodge_delta":4.,"accuracy_delta":-5.,"chance":9.,"hit_statuses":["200011","300010"]}
	var mixed=hit.duplicate(true);mixed.skill="6197200";mixed.core_chance=5.;mixed.chance=14.
	ck(Plan.attribute_evade(hit) and Plan.attribute_evade(mixed),"pure true attribute and combined true inner-core share one actual roll")
	var wrong=hit.duplicate(true);wrong.hit_statuses=["200009"];ck(not Plan.attribute_evade(wrong),"speed state cannot fabricate dodge result attribution")
	var false_chance=hit.duplicate(true);false_chance.chance=100.;ck(not Plan.attribute_evade(false_chance),"true final result must equal real bounded core/dodge/accuracy contribution; no invented odds")
	for e in [hit,mixed]:
		var issued=fx.issued_fx;var audio=fx.issued_sounds;var action=fx.last_action
		ar.play_events([e]);tick(.16)
		ck(ar.tips.map(func(q):return q.text)==[Plan.attribute_evade_label(e)] and fx.issued_fx==issued and fx.issued_sounds==audio and fx.last_action==action,"one actual evasion label, no replay of six original spells or core cast")
		tick(3.);ar.tips.clear();fx.clear_fx()
	fx.audio.shutdown();ar.queue_free();await process_frame;await create_timer(.15).timeout;print("ATTRIBUTE_NATIVE_FX ",JSON.stringify({"checks":checks,"errors":errors,"scope":"exact source ordinary ranks & isolated event probes; actual gameplay gate/roll tested separately, synthetic marker is never source art"}));quit(0 if errors.is_empty() else 1)
