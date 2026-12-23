extends SceneTree
const Arena=preload("res://app/arena.gd")
const Plan=preload("res://fx/jianqi_motion.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Growth=preload("res://game/progression.gd")
var checks={};var frames={};var probes=[]
func ck(id:String,test:bool):
	checks[id]=test
	if not test:printerr("FAIL ",id)
func _initialize():call_deferred("go")
func go():
	var args=OS.get_cmdline_user_args();if args.size()!=1:quit(2);return
	var b=Book.new();b.setup();var s=Sim.new().setup(b)
	s.start(Growth.new().setup(b).new_profile(),84)
	for i in 30:
		if s.actor=="hero1":break
		s.act("defend",s.actor)
	var support=s.snapshot()
	var result=s.act(Plan.ID,"enemy1");ck("source game command succeeded",result.ok)
	var event=result.events;var done=s.snapshot()
	for body in ["player_0001","player_0003"]:
		var snap=support.duplicate(true)
		for u in snap.units:
			if u.id=="hero1":u.source_appearance=body
		var a=Arena.new();a.set_meta("prepared_fx_cache","user://no_m19_fixture");root.add_child(a);a.size=Vector2(1120,620);a.setup(args[0],{},snap)
		a.sk_fx.audio.watch_retirement()
		var skill=a.sk_fx.describe(Plan.ID,1);var t=Plan.timeline(skill.get("actions",{}))
		ck(body+" exact uncached row",t==[{"at":0.0,"code":901},{"at":0.0,"code":641}])
		a.play_events(event);var av=a.actors.hero1;var info=av.info();frames[body]=info.frames
		ck(body+" actual 641 not generic 520",info.action=="source:641" and info.path.ends_with("/420/641.c3") and int(info.frames)>25)
		var part_count=info.parts.size();var first=av._parts[0].posed.duplicate()
		av.inspect_frame(mini(26,int(info.frames)-1))
		ck(body+" actual mesh moves",part_count>=3 and first.size()==av._parts[0].posed.size() and first!=av._parts[0].posed)
		for w in get_processed_tweens():w.custom_step(.95)
		ck(body+" not returned to idle at 0.80",av.action=="source:641")
		a._action("hero1","attack");var serial=a.clips.hero1
		# Advancing the older cast restoration cannot supersede this newer order.
		a._source_cast("hero1",901)
		ck(body+" older serial can no longer own the actor",a.clips.hero1>serial)
		a.sk_fx.routes.erase(Plan.ID+":1");av.set_action("idle")
		a.play_events(event)
		ck(body+" missing route leaves idle (no generic attack)",av.action=="idle" and a.sk_fx.missing_counts.has("skill/100008/level absent"))
		ck(body+" no sound falsely substituted",a.sk_fx.issued_sounds==0)
		probes+=a.sk_fx.audio.retirement_probes();a.free()
	ck("no combat outcome writes",s.snapshot()==done)
	ck("honors absent gates",Plan.timeline({"bHasIntone":"0","bHasAtk":"0","uAtkAction":"641"}).is_empty())
	ck("honors nonzero input timings",Plan.timeline({"bHasIntone":1,"uIntoneAction":901,"uIntoneDelay":250,"bHasAtk":1,"uAtkAction":641,"uTimeDelayBeforeStart":10})==[{"at":.01,"code":901},{"at":.26,"code":641}])
	var deadline=Time.get_ticks_msec()+3000
	while probes.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()<deadline:await process_frame
	ck("native playbacks retired",not probes.any(func(w):return w.get_ref()!=null))
	print("JIANQI_REAL_MOTION ",JSON.stringify({"ok":not false in checks.values(),"n":checks.size(),"frames":frames,"checks":checks}))
	quit(1 if false in checks.values() else 0)
