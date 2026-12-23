extends SceneTree
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var ar;var fx;var checks=0;var errors=[];var motions=[]
func ck(ok:bool,k:String):
	checks+=1
	if not ok:errors.append(k);printerr("SHURA_CONTROL_FX_FAIL ",k)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func ev(k:String,id:String,who:String,target:String,n:int)->Dictionary:return {"kind":k,"skill":id,"actor":who,"target":target,"amount":n}
func cast(id:String,tar:String,num:int)->Dictionary:
	var e=ev("cast",id,"hero1",tar,num);e.rank=1;e.source_route=fx.describe(id).duplicate(true);return e
func set_control(snap:Dictionary,uid:String,id:String,turns:int)->void:
	for u in snap.units:
		if u.id==uid:u.school_control_status={id:{"turns":turns}} if turns>0 else {}
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},sim.snapshot());fx=ar.sk_fx
	ar.confusion_motion.connect(func(who,target,clip):motions.append([who,target,clip]))
	var stone="300027";var confusion="300028"
	for id in [stone,confusion]:
		var r=fx.describe(id)
		ck(int(r.actions.uAtkAction)==611 and int(r.actions.uAtkDelay)==1000 and int(r.actions.uHitCount)==1 and r.groups.map(func(q):return q.name)==["conjure-xiuluo","magic_"+id+"_screen","magic_"+id],"exact original cast groups, delay and action "+id)
		ck(ar.control_refs[id].name=="magic_"+id+"_sta" and not fx.groups.get("magic_"+id+"_sta",{}).has("src") and fx.missing_audio_refs(id).size()==1,"original separate state group and missing art/audio boundary "+id)
	var hit=ev("stone",stone,"hero1","enemy2",2);var miss=ev("resist",stone,"hero1","enemy1",0);miss.reason="原中招判定未成功"
	var events=[cast(stone,"enemy2",50),hit,miss]
	var p=Plan.plan(events,0,fx.describe(stone).actions,ar._chest,ar._foot)
	ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(e):return e.id)==["enemy2"] and p.effect_time=={1:1.},"only true success receives original impact, no damage or false resistance hit")
	var before=fx.issued_fx;var snd=fx.issued_sounds
	ar.play_events(events);var snap=sim.snapshot();set_control(snap,"enemy2",stone,2);ar.update_state(snap)
	ck((ar.actors.hero1.action=="source:611" if ar.actors.hero1.has_source_action(611) else ar.toast.contains("缺动作611")) and ar.toast.contains("缺3组原演出") and ar.toast.contains("缺原音") and ar.toast.contains("缺原持续状态组"),"original exact actor motion and explicit source gaps")
	ck(ar.control_pending.size()==1 and ar.control_attempted.is_empty(),"state art not requested before first actual hit")
	tick(.98);ck(fx.issued_fx==before and ar.tips.is_empty(),"no early successful control art/result")
	tick(.04);ck(fx.issued_fx==before and fx.issued_sounds==snd and ar.control_attempted.size()==1 and ar.tips.any(func(e):return e.id=="enemy2" and e.text=="石化 · 2回合"),"actual state result and missing source after original 1s beat")
	ck(Plan.control_states(snap.units.filter(func(u):return u.id=="enemy2")[0])=={stone:2},"authoritative remaining control turns")
	var count=int(fx.missing_counts.get("strStatusEffect/magic_300027_sta/not prepared",0))
	ar.update_state(snap);ck(int(fx.missing_counts.get("strStatusEffect/magic_300027_sta/not prepared",0))==count,"missing persistent original group not repeatedly retried")
	# A temporary routing marker is NOT client art; verifies future selection
	# and lifetime independently of the actual sample's absent status groups.
	var mark=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);mark.fill(Color.CYAN)
	var key="magic_300028_sta";fx.groups[key]={"src":"atlases/test-status-only.webp","frames":1,"duration":.2,"fps":1,"w":8,"h":8,"cols":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[0.5,0.5]};fx._textures[key]=ImageTexture.create_from_image(mark)
	tick(4.);ar.tips.clear();set_control(snap,"enemy2",stone,0);ar.update_state(snap)
	ck(ar.control_attempted.is_empty() and fx.active.is_empty(),"escaped/expired original state cleaned")
	var conf=ev("confusion",confusion,"hero1","enemy1",2);ar.play_events([cast(confusion,"enemy1",150),conf]);set_control(snap,"enemy1",confusion,2);ar.update_state(snap)
	ck(fx.active.is_empty(),"future native state art waits original first beat")
	tick(1.01)
	ck(fx.active.size()==1 and fx.active[0].source_group==key and fx.active[0].pos==ar._chest("enemy1"),"only exact native state group at true confused actor")
	tick(.85);ck(fx.active.size()==1 and fx.active[0].time<.2,"local persistent original animation loops while true status active")
	set_control(snap,"enemy1",confusion,1);ar.update_state(snap);ck(fx.active.size()==1,"real remaining state retains single original layer")
	var forced=ev("confusion_attack",confusion,"enemy1","enemy2",0);var damage=ev("damage","attack","enemy1","enemy2",76);damage.phase="confusion"
	ck(not Plan.confusion_forced([forced,ev("damage","attack","enemy2","enemy1",50)],0),"unrelated ordinary attack cannot create a false confusion motion")
	before=fx.issued_fx;ar.tips.clear();ar.play_events([forced,damage]);tick(.2)
	ck(motions.size()==1 and motions[0][0]=="enemy1" and motions[0][1]=="enemy2" and motions[0][2].ends_with("/401.c3") and ar.actors.enemy1.action=="attack","actual forced outcome uses its own original model's basic action")
	tick(.12);ck(ar.tips.any(func(e):return e.id=="enemy2" and e.text=="−76") and fx.active.filter(func(q):return q.skill_id==confusion and not q.has("status_key")).is_empty(),"true ordinary damage once; no confusion spell recast")
	set_control(snap,"enemy1",confusion,0);ar.update_state(snap)
	ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),"expired confusion state removes persistent native group")
	ar.free();print("SHURA_CONTROL_FX ",JSON.stringify({"checks":checks,"errors":errors,"forced_motion":motions,"scope":"actual original native assets and missing group evidence; one temporary synthetic routing marker, no invented original art"}));quit(0 if errors.is_empty() else 1)
