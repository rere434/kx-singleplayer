extends SceneTree
## Actual native avatar/source routes and isolated logical outcome fixtures.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var ar;var fx;var checks=0;var errors=[]
func ck(ok:bool,t:String):
	checks+=1
	if not ok:errors.append(t);printerr("SHURA_POISON_FX_FAIL ",t)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func ev(k:String,id:String,a:String,v:String,n:int)->Dictionary:return {"kind":k,"skill":id,"actor":a,"target":v,"amount":n}
func cast(id:String,v:String)->Dictionary:
	var x=ev("cast",id,"hero1",v,1);x.rank=1;x.source_route=fx.describe(id).duplicate(true)
	if id=="300072":x.merge({"main_pet_id":"pet1","main_pet_key":"main-fixture","main_pet_uid":"birth-fixture","main_pet_appearance":"monster_101","main_pet_stars":20,"target_count":3,"assist_actor":"pet1"})
	return x
func dot(id:String,who:String,v:String,n:int)->Dictionary:
	var x=ev("debuff",id,who,v,3);x.merge({"stat":"group_injury" if id=="300072" else "blood_poison","damage_per_turn":n,"refreshed":true});return x
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),91)
	var snap=sim.snapshot();var extra={}
	for u in snap.units:
		if u.id=="pet1":u.merge({"source_type":"200110","source_appearance":"monster_101","source_pet_id":"main-fixture","assist_uid":"birth-fixture","assist_stars":20},true);u.erase("starter_portrait_look")
		if u.id=="enemy2":extra=u.duplicate(true);extra.merge({"id":"enemy3","source_type":"211300","source_appearance":"monster_443","name":"孙悟空原身路由夹具"},true)
	snap.units.append(extra);ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	var group=fx.describe("300072");var blood=fx.describe("300042")
	ck(group.groups.map(func(q):return q.name)==["conjure-dnfg_5","xlskill_sc","xlskill_at","xlskill_be"] and int(group.actions.uAtkAction)==642 and int(group.actions.uAtkDelay)==1800 and int(group.actions.uHitCount)==2 and int(group.actions.uHitInterval)==1500 and group.sounds.is_empty(),"actual source authentic original group strike two beats, raw no sound")
	ck(blood.groups.map(func(q):return q.name)==["conjure-xiuluo","magic_300043","magic_300043"] and int(blood.actions.uAtkAction)==611 and int(blood.actions.uAtkDelay)==1000 and int(blood.actions.uHitCount)==1 and "sound/skill-xds.wav" in blood.sounds.values(),"actual source original blood poison and repeated exact group with distinct source fields")
	ck(ar.control_refs["300072"].name=="eud_skill_sy_2" and ar.control_refs["300042"].name=="buff_542" and not fx.groups.get("eud_skill_sy_2",{}).has("src") and not fx.groups.get("buff_542",{}).has("src") and Plan.periodic_tick_ref(a[0],"300072").is_empty() and Plan.periodic_tick_ref(a[0],"300042").is_empty(),"separate actual status groups and source NULL periodic events")
	var w=[cast("300072","enemy3"),ev("damage","300072","pet1","enemy3",220),dot("300072","pet1","enemy3",11),ev("damage","300072","pet1","enemy2",190),dot("300072","pet1","enemy2",10),ev("damage","300072","pet1","enemy1",250),ev("defeat","300072","pet1","enemy1",0),ev("damage","300072","hero1","enemy3",999)]
	var periodic=ev("damage","300072","old-retired-pet","enemy3",11);periodic.phase="tick";periodic.source_body="monster_101"
	var p=Plan.plan(w,0,group.actions,ar._chest,ar._foot)
	ck(Plan.star_owner(ar.source_state,ar.actor_sources,w[0]) and p.pulses.size()==2 and p.pulses[0].contacts.map(func(x):return x.id)==["enemy3","enemy2","enemy1"] and p.pulses[1].contacts.map(func(x):return x.id)==["enemy3","enemy2"] and p.effect_time.size()==5 and is_equal_approx(p.effect_time[1],3.3) and is_equal_approx(p.effect_time[5],1.8),"one real main-pet damage/affected status each, dead receiver no later hit and source actor mismatch ignored")
	var start=fx.issued_fx;var snd=fx.issued_sounds;ar.play_events(w)
	ck(ar.toast.contains("缺4组原演出") and ar.toast.contains("缺原持续状态组") and ar.toast.contains("原周期事件组空") and (ar.actors.hero1.action=="source:642" if ar.actors.hero1.has_source_action(642) else ar.toast.contains("缺动作642")),"exact original source gaps displayed, no fabricated sprite")
	tick(1.79);ck(ar.tips.is_empty() and ar.actors.pet1.action=="idle","no early fake primary attack")
	tick(.03);ck(ar.actors.pet1.action=="source:401" and ar.actors.pet1.info().path.ends_with("monster/101/401.c3") and ar.tips.map(func(x):return x.text)==["−250"],"original real contributing body at first 1.8s and correct single defeated loss")
	tick(1.49)
	ck(fx.issued_fx==start and fx.issued_sounds==snd and ar.tips.map(func(x):return x.text)==["−250","−220","群魔 · 每回合 −11 · 3回合","−190","群魔 · 每回合 −10 · 3回合"],"single actual survivor numerical losses and true periodic status at second original beat")
	tick(4.);ar.tips.clear();fx.clear_fx();var last=fx.last_action;var prior=ar.actors.pet1.action
	ar.play_events([periodic]);tick(.16)
	ck(ar.tips.map(func(x):return x.text)==["群魔 −11"] and ar.tips[0].id=="enemy3" and fx.issued_fx==start and fx.issued_sounds==snd and fx.last_action==last and ar.actors.pet1.action==prior,"actual periodic victim loss, old/retired caster never recasts, original event NULL")
	tick(4.);ar.tips.clear();fx.clear_fx()
	var z=[cast("300042","enemy2"),ev("damage","300042","hero1","enemy2",170),dot("300042","hero1","enemy2",170)]
	p=Plan.plan(z,0,blood.actions,ar._chest,ar._foot)
	ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(x):return x.id)==["enemy2"] and p.effect_time=={1:1.,2:1.},"blood poison original one paid initial beat and actual status for same target")
	ar.play_events(z)
	ck(ar.toast.contains("缺2组原演出") and ar.toast.contains("缺原音") and ar.toast.contains("原周期事件组空"),"blood original repeated source group deduplicated; no fake event audio")
	tick(1.02);ck(ar.tips.map(func(x):return x.text)==["−170","血毒 · 每回合 −170 · 3回合"] and fx.issued_fx==start,"actual single initial loss and status, no source substitute")
	tick(4.);ar.tips.clear();fx.clear_fx();last=fx.last_action;var future=ev("damage","300042","former-caster","enemy2",170);future.phase="tick"
	ar.play_events([future]);tick(.16)
	ck(ar.tips.map(func(x):return x.text)==["血毒 −170"] and fx.issued_fx==start and fx.last_action==last,"blood poison original event NULL, only real later loss")
	# Temporary marker tests future exact shared group; it is not recovered art.
	var img=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);img.fill(Color.CYAN)
	fx.groups.buff_542={"src":"atlases/route-marker-only.webp","frames":1,"duration":.2,"fps":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5],"cols":1};fx._textures.buff_542=ImageTexture.create_from_image(img)
	var status={"400001":{"turns":2,"percent":5},"300042":{"turns":3,"percent":10}}
	for u in snap.units:
		if u.id=="enemy2":u.school_support_status=status
	ar.update_state(snap)
	var slots=fx.active.filter(func(x):return x.has("status_key"))
	ck(slots.size()==1 and slots[0].source_group=="buff_542" and slots[0].pos==ar._chest("enemy2"),"same actual original shared status reference rendered once on real receiver, no duplicate layers")
	status.erase("300042");ar.update_state(snap);ck(fx.active.filter(func(x):return x.has("status_key")).size()==1,"other genuinely remaining status retains its exact shared raw group")
	status.clear();ar.update_state(snap);ck(fx.active.filter(func(x):return x.has("status_key")).is_empty(),"only when both actual statuses expire remove shared original layer")
	ar.free();print("SHURA_POISON_FX ",JSON.stringify({"checks":checks,"errors":errors,"scope":"real native bodies and exact original route media; one temporary shared routing marker, not recovered graphics"}));quit(0 if errors.is_empty() else 1)
