extends SceneTree
## Source-backed original rows and actual Arena event receipt routing.
## Temporary in-memory markers prove future exact group positions only.
const Arena=preload("res://app/arena.gd")
const Plan=preload("res://fx/secondary_school.gd")
const B=preload("res://rules/rule_book.gd")
const S=preload("res://game/battle_sim.gd")
const P=preload("res://game/progression.gd")
var ar;var fx;var checks=0;var errors=[]
func ck(ok:bool,t:String):
	checks+=1
	if not ok:errors.append(t);printerr("GRADED_DOT_FX_FAIL ",t)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func marker(group:String):
	var im=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);im.fill(Color.CYAN)
	fx.groups[group]={"src":"atlases/test-only.webp","frames":1,"duration":.5,"fps":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5],"cols":1}
	fx._textures[group]=ImageTexture.create_from_image(im)
func cast(id:String,dst:String,grade:int)->Dictionary:
	return {"kind":"cast","actor":"hero1","target":dst,"skill":id,"rank":grade,"amount":1,"source_route":fx.describe(id,grade)}
func receipt(kind:String,id:String,dst:String,grade:int,amount:int,turns:int=5)->Dictionary:
	var from=str(ar.actor_sources.hero1);var target=str(ar.actor_sources[dst]);var r={"kind":kind,"actor":"hero1","target":dst,"skill":id,"rank":grade,"amount":amount,"source_id":"hero1","source_body":from,"source_appearance":from,"source_pet_key":"","source_pet_uid":"","target_body":target}
	if kind=="damage":r.phase="initial"
	else:r.merge({"stat":Plan.DOT_KINDS[id],"damage_per_turn":20,"amount":turns,"source_status_group":Plan.GRADED_STATUS[id][0],"source_event_group":"NULL","refreshed":false},true)
	return r
func initial(id:String,dst:String,grade:int)->Dictionary:return receipt("damage",id,dst,grade,150)
func periodic(id:String,dst:String,grade:int)->Dictionary:
	var r=receipt("damage",id,dst,grade,20);r.merge({"source_status_group":Plan.GRADED_STATUS[id][0],"source_event_group":"NULL","phase":"tick"},true);return r
func state(snap:Dictionary,id:String,dst:String,grade:int,turns:int):
	for u in snap.units:
		if u.id!=dst:continue
		u.school_support_status={} if turns==0 else {id:{"turns":turns,"percent":10,"scope":"personal_turn","power":20,"rank":grade,"source_id":"hero1","source_body":ar.actor_sources.hero1,"source_appearance":ar.actor_sources.hero1,"source_pet_key":"","source_pet_uid":"","status_group":Plan.GRADED_STATUS[id][0],"tick_group":"NULL"}}
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var b=B.new();b.setup();var p=P.new().setup(b);var sim=S.new().setup(b);sim.start(p.new_profile(),63)
	var snap=sim.snapshot();ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",args[1]);ar.setup(args[0],{},snap);fx=ar.sk_fx
	for u in snap.units:u.source_appearance=ar.actor_sources[u.id]
	ar.update_state(snap)
	var unique={}
	for id in Plan.ADVANCED_DOT:
		for rank in range(1,13):
			var route=fx.describe(id,rank);var acts=route.actions
			var attack="conjure-xiuluo" if id=="300043" else "magic_406";var tier=mini(5,ceili(rank/2.))
			if rank>2:attack+="_"+str(tier)
			var groups=[attack,"magic_300043_hit","magic_300042_beat"] if id=="300043" else [attack,"beat_shot"]
			ck(route.groups.map(func(q):return q.name)==groups and int(acts.uAtkAction)==(611 if id=="300043" else 751) and int(acts.uHitCount)==(1 if id=="300043" else 3) and int(acts.uAtkDelay)==(1000 if id=="300043" else 700),"actual exact native grade and one/three visual beat "+id+":"+str(rank))
			var ref=ar._exact_status_ref(id,rank)
			ck(ref.name==Plan.GRADED_STATUS[id][0] and ar._exact_status_ref(id,rank,true).is_empty() and ref.anchor==("target" if id=="300043" else "ground"),"actual independent original status and NULL periodic group "+id+":"+str(rank))
			for q in groups:unique[q]=true
			unique[ref.name]=true
	ck(unique.keys().all(func(k):return not fx.groups.get(k,{}).has("src")) and fx.missing_audio_refs("300043",12).has("sound/skill-xl-sxdf.wav") and fx.missing_audio_refs("500006",12).has("sound/skill-wjcx.wav"),"15 actual native groups missing, both exact audio files absent")
	var id="500006";var grade=12;var target="enemy2";var hit=initial(id,target,grade);var st=receipt("debuff",id,target,grade,3,3)
	var event=[cast(id,target,grade),hit,st,initial(id,"enemy1",grade)]
	var r=fx.describe(id,grade);var plan=Plan.plan(event,0,r.actions,ar._chest,ar._foot,ar.actor_sources)
	ck(plan.pulses.size()==3 and plan.pulses.all(func(q):return q.contacts.map(func(v):return v.id)==[target]) and plan.effect_time.size()==2 and is_equal_approx(plan.effect_time[1],1.) and is_equal_approx(plan.effect_time[2],1.),"arrow visual three beats, single HP receipt and one status on real selected victim")
	var wrong=hit.duplicate(true);wrong.source_body="player_unrelated"
	var reject=Plan.plan([event[0],wrong],0,r.actions,ar._chest,ar._foot,ar.actor_sources)
	ck(reject.pulses.all(func(q):return q.contacts.is_empty()),"wrong source body invents no victim contact")
	var dead=hit.duplicate(true);dead.amount=200
	plan=Plan.plan([event[0],dead,{"kind":"defeat","skill":id,"actor":"hero1","target":target,"amount":0}],0,r.actions,ar._chest,ar._foot,ar.actor_sources)
	ck(plan.pulses[0].contacts.size()==1 and plan.pulses[1].contacts.is_empty() and plan.pulses[2].contacts.is_empty() and is_equal_approx(plan.effect_time[1],.7),"actual same-attack defeat forbids later phantom beams "+str(plan))
	var start=fx.issued_fx;var snd=fx.issued_sounds
	ar.play_events(event.slice(0,3))
	ck(ar.toast.contains("原三拍 · 单次初伤") and ar.toast.contains("缺原持续状态组") and ar.toast.contains("原周期事件组空") and ar.toast.contains("缺原音"),"actual source shortage and explicit local target-bound burning")
	tick(1.03)
	ck(ar.tips.filter(func(z):return z.text=="−150").size()==1 and ar.tips.filter(func(z):return z.text=="火雨 · 每回合 −20 · 3回合").size()==1 and fx.issued_fx==start and fx.issued_sounds==snd,"one real arrow initial HP display; no invented native media "+str(ar.tips))
	tick(4.);ar.tips.clear();fx.clear_fx();marker("magic_406_ground");state(snap,id,target,grade,3);ar.update_state(snap)
	ck(fx.active.any(func(z):return z.has("status_key") and z.source_group=="magic_406_ground" and z.pos.is_equal_approx(ar._foot(target))),"future exact original ground group attaches only to actual victim feet")
	var future=periodic(id,target,grade)
	ck(Plan.advanced_tick_receipt(ar.source_state,ar.actor_sources,[future],0),"actual stored rank and historical body match later real tick")
	var bad=future.duplicate(true);bad.rank=11
	ck(not Plan.advanced_tick_receipt(ar.source_state,ar.actor_sources,[bad],0),"mislabelled grade not same historical state")
	bad=future.duplicate(true);bad.source_event_group="beat_shot"
	ck(not Plan.advanced_tick_receipt(ar.source_state,ar.actor_sources,[bad],0),"reject fabricated arrow periodic source")
	var old=fx.last_action;start=fx.issued_fx
	ar.play_events([future]);tick(.28)
	ck(ar.tips.filter(func(z):return z.text=="火雨 −20" and z.id==target).size()==1 and fx.last_action==old and fx.issued_fx==start,"actual later loss only, no source hit replay")
	state(snap,id,target,grade,0);ar.update_state(snap)
	ck(fx.active.filter(func(z):return z.has("status_key")).is_empty() and not Plan.advanced_tick_receipt(ar.source_state,ar.actor_sources,[future],0),"actual state expiry clears group and rejects stale tick")
	tick(4.);ar.tips.clear();fx.clear_fx()
	id="300043";r=fx.describe(id,12)
	var ps=receipt("debuff",id,"enemy1",12,5,5);var ph=initial(id,"enemy1",12);var other=initial(id,"enemy2",12)
	var resist={"kind":"resist","actor":"hero1","target":"enemy2","skill":id,"rank":12,"amount":0,"reason":"本机抵抗"}
	var evs=[cast(id,"enemy1",12),ph,ps,other,resist]
	plan=Plan.plan(evs,0,r.actions,ar._chest,ar._foot,ar.actor_sources)
	ck(plan.pulses.size()==1 and plan.pulses[0].contacts.size()==2 and plan.effect_time.size()==3 and not plan.effect_time.has(4),"poison contacts both real initial victims; only actually afflicted victim gets state")
	ck(Plan.advanced_tick_receipt(ar.source_state,ar.actor_sources,[ps,periodic(id,"enemy1",12)],1),"same action newly applied state can tick on next actual turn")
	ar.play_events(evs);marker("magic_300043_sta");state(snap,id,"enemy1",12,5);ar.update_state(snap);tick(1.03)
	ck(ar.tips.filter(func(z):return z.text=="嗜血 · 每回合 −20 · 5回合").size()==1 and fx.active.filter(func(z):return z.has("status_key") and z.source_group=="magic_300043_sta").size()==1,"one real successful state, resisted other receives no persistent original group "+str(ar.tips)+" / "+str(fx.active.map(func(z):return z.source_group)))
	future=periodic(id,"enemy1",12)
	# The valid original state keeps its historical caster even if current
	# look map differs. The target is still validated.
	var replaced=ar.actor_sources.duplicate(true);replaced.hero1="player_0003"
	ck(Plan.advanced_tick_receipt(ar.source_state,replaced,[future],0),"stored source actor proof survives caster replacement")
	var passive={"kind":"cast","actor":"hero1","target":"hero1","skill":"100709","amount":0,"rank":12,"source_route":fx.describe("100709",12)}
	var code=fx.last_action;ar.play_events([passive]);tick(2.)
	ck(fx.last_action==code and not fx.active.any(func(z):return z.skill_id=="100709"),"passive money skill never plays raw table stub")
	fx.audio.shutdown();ar.free();print("GRADED_DOT_NATIVE_FX ",JSON.stringify({"checks":checks,"errors":errors,"actual_source_groups":unique.size(),"scope":"original 24 exact rows, current native asset gap; temporary marker-only receipt positioning"}));quit(0 if errors.is_empty() else 1)
