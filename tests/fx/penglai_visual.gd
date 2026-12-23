extends SceneTree
## Two support-spell routes in the current supplied root + a clearly synthetic colour/audio
## fixture to check a future complete external root can actually play its own files.
const Host=preload("res://app/arena.gd")
const Hud=preload("res://app/battle_hud.gd")
const Layout=preload("res://fx/penglai_presentation.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Game=preload("res://game/progression.gd")
var checks:Dictionary={}
func ck(k:String,b:bool):
	checks[k]=b
	if not b:printerr("FAIL ",k)
func _initialize():call_deferred("run")
func finish():
	print("PENGLAI_VISUAL ",JSON.stringify({"ok":not false in checks.values(),"checks":checks}));quit(1 if false in checks.values() else 0)
func events(sid:String)->Array:
	var e=[{"kind":"cast","actor":"hero1","target":"hero2","skill":sid}]
	for t in (["hero1","hero2","pet1"] if sid=="200022" else ["hero2","hero1"]):
		e.append({"kind":"heal" if sid=="200022" else "buff","actor":"hero1","target":t,"skill":sid,"amount":(0 if t=="pet1" else 12) if sid=="200022" else 2,"percent":10})
	return e
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2:ck("needs two external arguments",false);finish();return
	root.size=Vector2i(1280,760)
	var b=Book.new();b.setup();var game=Game.new().setup(b);var sim=Sim.new().setup(b);sim.start(game.new_profile(),83);var snap=sim.snapshot()
	var a=Host.new();root.add_child(a);a.size=Vector2(1000,600);a.set_meta("prepared_fx_cache",args[1]);a.setup(args[0],{},snap)
	var h=Hud.new();a.add_child(h);h.setup(args[0]);h.sync(snap,[{"id":"200022","name":"先天愈伤术","cost":2,"enabled":true},{"id":"200005","name":"神兵护法","cost":3,"enabled":false}],false);h.open_mode("magic")
	for id in ["200022","200005"]:
		var found:Button
		for obj in h.menu.get_children():
			if obj is Button and obj.get_meta("skill_id","")==id:found=obj
		var art=h.command_art
		ck(id+" original icon used by actual button",found!=null and found.has_meta("original_skill_icon") and found.icon.get_width()>8)
		ck(id+" indexed normal/grey/max source",art.lookup(id,0)!=null and art.lookup(id,1)!=null and art.lookup(id,2)!=null)
		ck(id+" frame0 pointer",art.paths[id+":0"]==("data/magic/200022.dds" if id=="200022" else "data/magic/200003.dds"))
	var f=a.sk_fx;f.audio.watch_retirement();var pending:Array=[]
	var expected={"200022":["magic_zl_discharge","magic_200022_screen","magic_200022"],"200005":["magic_fz_discharge","magic_200005_screen","magic_200005"]}
	for sid in expected:
		var r=f.describe(sid)
		if r.is_empty():ck(sid+" full or ranged cache required",false);continue
		ck(sid+" original three group routes",r.groups.map(func(x):return x.name)==expected[sid])
		ck(sid+" original 612 + 1800ms + once",int(r.actions.uAtkAction)==612 and int(r.actions.uAtkDelay)==1800 and int(r.actions.uHitCount)==1)
		ck(sid+" sample lacks original three groups and one named sound",f.material_notice(sid)=="缺3组原演出" and f.missing_audio_refs(sid)==[r.sounds.attack])
		var e=events(sid);var p=Layout.plan(e,0,r.actions,a._chest,a._foot)
		var want=3 if sid=="200022" else 2
		ck(sid+" recipients (includes valid full-health ally)",p.pulses[0].contacts.size()==want and p.effect_time.values().all(func(t):return is_equal_approx(t,1.8)))
		var noises=f.issued_sounds;var cnt=f.issued_fx
		a.play_events(e);f._process(1.81)
		ck(sid+" current sources never substitute flash or audio",f.issued_fx==cnt and f.issued_sounds==noises and a.toast.contains("缺3组") and a.toast.contains("缺动作612") and a.toast.contains("缺原音"))
		# No other skill or next cast leaks contacts into this one.
		var polluted=e.duplicate(true);polluted.append(e[1]);polluted.append({"kind":"cast","actor":"hero1","skill":sid})
		polluted.append({"kind":Layout.KINDS[sid],"actor":"hero1","target":"enemy1","skill":sid})
		ck(sid+" duplicate events and next cast ignored",Layout.plan(polluted,0,r.actions,a._chest,a._foot).pulses[0].contacts.size()==want)
	var p1=a.actors.hero1
	ck("same human model accepts actual authored 610, not absent 612",p1.play_source_action(610) and p1.info().path.ends_with("610.c3") and not p1.play_source_action(612) and not p1.play_source_action(-1))
	# Make presentation feedback observable at its original time using each real SceneTween.
	for tw in get_processed_tweens():tw.custom_step(1.81)
	var labels=a.tips.map(func(p):return p.text)
	ck("friendly buff != sword array and targets not hit",labels.count("伤害 +10% · 2回合")==2 and not labels.has("剑阵"))
	ck("health delta distinguished from already full",labels.count("+12")==2 and labels.has("生命已满"))
	# Positive renderer self-test with an explicitly labelled generated cache. Actual
	# healing/damage are not computed here; no game source assets are reassigned.
	if args.size()>2:
		var mock=preload("res://fx/skill_fx.gd").new();root.add_child(mock);mock.setup(args[2],str(args[2]).path_join("cache"));var id="200022"
		mock.audio.watch_retirement();var es=events(id);var pp=Layout.plan(es,0,mock.describe(id).actions,a._chest,a._foot)
		mock.play_skill(id,a._chest("hero1"),a._chest("hero2"),1,pp.pulses)
		ck("synthetic marker genuine external WAV once and single caster",mock.issued_sounds==1 and mock.issued_fx==1 and mock.missing_audio_refs(id).is_empty())
		mock._process(1.81)
		var tar=mock.active.filter(func(l):return l.anchor_kind=="target")
		ck("synthetic marked atlas on three distinct ally anchors",mock.issued_fx==5 and tar.size()==3 and tar.map(func(l):return l.pos).all(func(v):return v in [a._chest("hero1"),a._chest("hero2"),a._chest("pet1")]))
		ck("screen layer once for group",mock.active.filter(func(l):return l.anchor_kind=="screen").size()==1)
		pending.append_array(mock.audio.retirement_probes());pending.append_array(mock.audio._streams.values().map(func(v):return weakref(v)))
		mock.free()
	pending.append_array(f.audio.retirement_probes());pending.append_array(f.audio._streams.values().map(func(v):return weakref(v)))
	a.free();var until=Time.get_ticks_msec()+3000
	while pending.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()<until:await process_frame
	ck("test arena native audio handles actually retired",not pending.any(func(w):return w.get_ref()!=null));finish()
