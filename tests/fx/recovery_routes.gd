extends SceneTree
## Explicit isolated presentation-state fixtures, not substitute combat outcomes.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Progress=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const HUD=preload("res://app/battle_hud.gd")
const Plan=preload("res://fx/secondary_school.gd")
const GROUPS={"200032":["magic_200032","magic_200032"],"200024":["magic_zl_discharge","magic_200024"],"200012":["magic_fz_discharge","magic_200012"]}
var count=0;var errors=[];var ar;var fx;var selected=[]
func ck(ok:bool,k:String):
	count+=1
	if not ok:errors.append(k);printerr("RECOVERY_FX_FAIL ",k)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func event(kind:String,id:String,tar:String,num:int)->Dictionary:return {"kind":kind,"skill":id,"actor":"hero1","target":tar,"amount":num}
func source_cast(id:String,tar:String,num:int)->Dictionary:
	var e=event("cast",id,tar,num);e.rank=1;e.source_route=fx.describe(id).duplicate(true);return e
func hp(s:Dictionary,id:String,value:int):
	for u in s.units:
		if u.id==id:u.hp=value
func marker(n:String):
	# In-memory route marker only. Not a native art approximation; never delivered.
	var image=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);image.fill(Color.CYAN)
	fx.groups[n]={"src":"atlases/route-marker-only.webp","frames":1,"duration":4.,"fps":1,"w":8,"h":8,"cols":1}
	fx._textures[n]=ImageTexture.create_from_image(image)
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),85)
	var snap=sim.snapshot();snap.actor="hero1"
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",args[1]);ar.setup(args[0],{},snap);fx=ar.sk_fx
	var h=HUD.new();ar.add_child(h);h.setup(args[0]);h.sync(snap,[{"id":"200032","name":"召魂术","cost":34,"enabled":true}],false)
	ar.target_picked.connect(func(id):selected.append(id))
	for id in GROUPS:
		var r=fx.describe(id);ck(r.groups.map(func(q):return q.name)==GROUPS[id] and int(r.actions.uAtkAction)==612 and int(r.actions.uHitCount)==1 and int(r.actions.uAtkDelay)==1800,"real exact source route "+id)
		ck(r.groups.all(func(q):return fx.groups.get(q.name,{}).get("status")=="source_group_missing"),"current exact group absence "+id)
		ck(fx.missing_audio_refs(id)==(["sound/skill-pl-yqxj.wav"] if id=="200024" else []),"actual source-specific audio availability "+id)
		ck(h.command_art.lookup(id,0)!=null and h.command_art.lookup(id,1)!=null,"real ability icons "+id)
	ck(ar.hot_event_ref=={"name":"magic_200024","field":"strEventEffect","anchor":"target"},"true SkillStatus exact periodic effect not cast group guess")
	ck(Plan.hot_tick_ref("user://not-a-client").is_empty(),"unavailable source has no invented periodic route")
	var dead=snap.duplicate(true);hp(dead,"hero2",0);hp(dead,"enemy1",0);hp(dead,"pet1",0)
	var old=ar.actors.hero2;var body=old.unit_id;var foot=old.position;var old_generation=int(ar._seat_generation.hero2)
	ck(ar.loaded.hero2 and old.action=="idle","actual original companion 3D body ready")
	ar.update_state(dead)
	h.arm("attack");ar.show_legal_targets(["enemy1","enemy2"])
	ck(ar._target_at(ar._foot("enemy1"))=="" and ar._target_at(ar._chest("enemy2"))=="enemy2","ordinary attack never targets dead foe")
	h.arm("200032");ar.show_legal_targets(["hero2","hero1","enemy1"])
	ck(ar._target_at(ar._chest("hero2"))=="hero2" and ar._target_at(ar._foot("hero2"))=="hero2","revive can click valid dead friendly chest AND foot ring")
	ck(ar._target_at(ar._foot("enemy1"))=="" and ar._target_at(ar._foot("hero1"))=="" and ar._target_at(ar._foot("pet1"))=="","revive rejects dead enemy, live friend, unavailable dead friend even with malformed UI list")
	var click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true;click.position=ar._foot("hero2");ar._gui_input(click)
	ck(selected==["hero2"],"real stage pointer handler forwards only valid dead occupant")
	ar._after(.7,func():ar._pop("hero2","old life",Color.WHITE),["hero2"])
	var revival=[source_cast("200032","hero2",34),event("revive","200032","hero2",50)]
	var p=Plan.plan(revival,0,fx.describe("200032").actions,ar._chest,ar._foot)
	ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(q):return q.id)==["hero2"] and p.effect_time=={1:1.8},"exact own revive contact and source timing")
	var snd=fx.issued_sounds;var issued=fx.issued_fx
	ar.play_events(revival);ck(fx.issued_sounds==snd+1 and ar.toast.contains("缺1组原演出") and ar.toast.contains("缺动作612") and ar.toast.contains("恢复原待机"),"actual TSkill audio and honest missing revive art")
	var alive=dead.duplicate(true);hp(alive,"hero2",50);ar.update_state(alive)
	ck(ar.actors.hero2==old and old.unit_id==body and old.position==foot and not ar.flags.hero2.has("ko") and int(ar._seat_generation.hero2)==old_generation+1 and old.action=="idle","same original body and seat restored, new life generation")
	tick(.9);ck(old.action=="idle" and not ar.flags.hero2.has("ko") and ar.tips.is_empty(),"old delayed KO and stale popup cannot affect revived actor")
	tick(.92);ck(ar.tips.map(func(q):return q.text)==["复起 +50"] and ar.tips[0].id=="hero2" and fx.issued_fx==issued,"new life receipt still shown after authoritative snapshot, no fake texture")
	h.arm("200032");ar.show_legal_targets(["hero2"]);ck(ar._target_at(ar._foot("hero2"))=="","already alive not revivable")
	ar.update_state(dead);tick(.26);ck(old.action=="ko" and ar.flags.hero2.has("ko"),"separate later death still plays same original KO clip")
	fx.clear_fx();ar.tips.clear();ar.play_events(revival);ar.update_state(alive);tick(1.81)
	ck(old.action=="idle" and ar.tips.map(func(q):return q.text)==["复起 +50"] and int(ar._seat_generation.hero2)==old_generation+2,"second legitimate same-life restoration")
	tick(3.);ar.tips.clear();fx.clear_fx()
	var heal=event("buff","200024","hero2",2);heal.merge({"stat":"heal_over_time","percent":18,"refreshed":true})
	var hot=[source_cast("200024","hero2",62),heal];ar.play_events(hot);tick(1.81)
	ck(ar.tips.map(func(q):return q.text)==["玉清 · 18% · 2回合"] and ar.toast.contains("缺2组原演出") and ar.toast.contains("缺原音"),"initial periodic heal applies actual timed status not fake HP")
	var status={"hp":50,"school_support_status":{"200007":{"turns":1,"percent":10},"200024":{"turns":2,"percent":18}}}
	ck(Plan.support_status(status)==["护1","疗2"],"actual true status durations coexist")
	status.school_support_status["200024"].turns=0;ck(Plan.support_status(status)==["护1"],"expired HoT removed")
	tick(3.);ar.tips.clear();fx.clear_fx();snd=fx.issued_sounds;issued=fx.issued_fx
	var heal_tick=event("heal","200024","hero2",125);heal_tick.phase="tick"
	var last=fx.last_action;ar.play_events([heal_tick]);tick(.16)
	ck(ar.tips.map(func(q):return q.text)==["玉清 +125"] and fx.issued_sounds==snd and fx.issued_fx==issued and fx.last_action==last,"true periodic recovery no recast, no substituted FX")
	tick(3.);ar.tips.clear();fx.clear_fx();marker("magic_200024");marker("magic_zl_discharge")
	heal_tick.amount=0;ar.play_events([heal_tick]);tick(.16)
	ck(ar.tips.map(func(q):return q.text)==["玉清 · 生命已满"] and fx.active.size()==1 and fx.active[0].source_group=="magic_200024" and fx.active[0].pos==ar._chest("hero2") and fx.issued_fx==issued+1 and fx.issued_sounds==snd and fx.last_action==last,"only exact periodic event group on actual receiver, no replay full cast or audio")
	tick(5.);ar.tips.clear();fx.clear_fx();issued=fx.issued_fx
	ar.hot_event_ref={};ar.play_events([heal_tick]);tick(.16);ck(fx.issued_fx==issued,"without proven status row, periodic marker not used")
	tick(4.);ar.tips.clear();fx.clear_fx()
	var cleanse=event("cleanse","200012","hero2",2);cleanse.removed=["shura_sleep","300067"]
	var cleanses=[source_cast("200012","hero2",141),cleanse]
	var r=fx.describe("200012");p=Plan.plan(cleanses,0,r.actions,ar._chest,ar._foot)
	ck(p.pulses[0].contacts.map(func(q):return q.id)==["hero2"] and p.effect_time=={1:1.8},"actual cleansed target one source pulse")
	ar.play_events(cleanses);tick(1.81)
	ck(ar.tips.map(func(q):return q.text)==["解除2项不良状态"] and fx.issued_fx==issued and fx.issued_sounds==snd+1 and ar.toast.contains("缺2组原演出"),"actual cleanse effect count and own true sound, no fake particles")
	cleanse.removed=[];ck(not Plan.support_result("200012",cleanse),"contradictory removal count cannot fabricate cleanse success")
	cleanse.amount=0;ck(Plan.support_label(cleanse)=="无不良状态","empty cleanse accurately labeled")
	ar.free();print("RECOVERY_FX_ROUTES ",JSON.stringify({"checks":count,"errors":errors,"scope":"real source routes, actual original bodies and pointer handling; isolated presentation state fixtures and temporary markers only"}));quit(1 if not errors.is_empty() else 0)
