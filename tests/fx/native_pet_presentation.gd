extends SceneTree
const Arena=preload("res://app/arena.gd")
const Pet=preload("res://fx/native_pet_presentation.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Prog=preload("res://game/progression.gd")
const HUD=preload("res://app/battle_hud.gd")
var checks={};var ar
func ck(tag:String,x:bool):checks[tag]=x
func ev(k:String,s:String,a:String,d:String,n:=1)->Dictionary:
	return {"kind":k,"skill":s,"rank":n,"actor":a,"target":d,"amount":2 if k in ["debuff","stun"] else 79,"stat":"incoming_damage","percent":10}
func tick(dt:float):
	ar.sk_fx._process(dt)
	for tw in get_processed_tweens():tw.custom_step(dt)
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:quit(2);return
	var b=Book.new();b.setup();var g=Prog.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),27)
	var snap=sim.snapshot()
	for u in snap.units:
		if u.id=="pet1":u.source_appearance="monster_101";u.source_type="200110"
		if u.id=="pet2":u.source_appearance="monster_443";u.source_type="211300"
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620)
	ar.set_meta("prepared_fx_cache","user://missing-for-test");ar.setup(args[0],{},snap)
	var h=HUD.new();ar.add_child(h);h.setup(args[0]);var acts=[]
	for s in Pet.NAMES:acts.append({"id":s,"name":Pet.NAMES[s],"cost":1,"enabled":true})
	h.sync(snap,acts,false);h.open_mode("magic")
	var fx=ar.sk_fx;fx.audio.watch_retirement()
	ck("real 101 and 443 bodies",ar.loaded.pet1 and ar.loaded.pet2)
	for s in Pet.NAMES:
		ck(s+" exact uncached levels",not fx.describe(s,1).is_empty() and not fx.describe(s,9).is_empty() and fx.describe(s,10).is_empty())
		ck(s+" actual button icons",h.command_art.lookup(s,0)!=null and h.command_art.lookup(s,1)!=null)
		ck(s+" no source waves",fx.describe(s,1).get("sounds",{}).is_empty() and fx.describe(s,1).get("groups",[]).size()==2)
	var a="6101374";var mon="6101342"
	var to_debuff=[ev("cast",a,"pet1","enemy2"),ev("debuff",a,"pet1","enemy2"),ev("debuff",a,"pet1","enemy1")]
	var wrong=ev("debuff",a,"pet1","hero1");wrong.stat="outgoing_damage";to_debuff.append(wrong)
	ar.play_events(to_debuff);tick(.02)
	ck("real absent 950 no substitute 401",not ar.actors.pet1.has_source_action(950) and ar.actors.pet1.action=="idle" and ar.toast.contains("950") and ar.toast.contains("缺2组"))
	var marks=ar.tips.filter(func(x):return x.text.contains("易伤"))
	ck("two actual recipients only",marks.map(func(x):return x.id)==["enemy2","enemy1"])
	var ee=[ev("cast",mon,"pet2","enemy1"),ev("damage",mon,"pet2","enemy1"),ev("stun",mon,"pet2","enemy1")]
	var old=int(ar.clips.pet2);ar.play_events(ee)
	var shot=ar.actors.pet2.info()
	ck("real 443 original 975 starts just once",int(ar.clips.pet2)==old+1 and shot.path=="c3/monster/443/975.c3" and shot.frames>1)
	ck("no premature damage label",ar.tips.filter(func(x):return x.text=="−79").is_empty());tick(1.02)
	ck("own source target hit clip 320 at impact",ar.actors.enemy1.has_source_action(320) and ar.actors.enemy1.info().path.ends_with("/320.c3"))
	ck("damage at specified point",ar.tips.any(func(x):return x.id=="enemy1" and x.text=="−79"));tick(.14)
	ck("stun shown separately",ar.tips.any(func(x):return x.id=="enemy1" and x.text.contains("眩晕")))
	ar.tips.clear();ar.play_events([ev("skip",mon,"enemy1","enemy1")])
	ck("skip one report no cast",ar.tips.size()==1 and ar.tips[0].text.contains("跳过"))
	ck("no fake spark/audio",fx.issued_fx==0 and fx.issued_sounds==0)
	# Nonexistent rank cannot fall back to a source animation, even when rank 1 exists.
	var prev=int(ar.clips.pet2);ar.play_events([ev("cast",mon,"pet2","enemy2",10),ev("damage",mon,"pet2","enemy2",10)])
	ck("unavailable rank never disguised as first rank",int(ar.clips.pet2)==prev and ar.toast.contains("无本机技能缓存"))
	ck("malformed rank rejected",Pet.rank({"rank":true})==-1 and Pet.rank({"rank":1.5})==-1 and Pet.rank({"rank":"1"})==-1)
	ar.tips.clear();ar.play_events([ev("cast",mon,"pet1","enemy2"),ev("damage",mon,"pet1","enemy2")])
	ck("does not use another creature clip",ar.toast.contains("施法者外形不符") and ar.actors.pet1.action!="source:975")
	# Synthetic sentinel only: position routing, not evidence that the missing original textures exist.
	var tiny=Image.create(8,8,false,Image.FORMAT_RGBA8);tiny.fill(Color.WHITE)
	for sid in Pet.NAMES:
		for section in fx.describe(sid,1).groups:
			fx.groups[section.name]={"src":"atlases/synthetic.webp","duration":8.,"frames":1,"fps":1.,"cols":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.}
			fx._textures[section.name]=ImageTexture.create_from_image(tiny)
	fx.clear_fx();ar.play_events(to_debuff);tick(.1)
	ck("synthetic sentinel: one caster and exactly two distinct debuffed targets",fx.active.size()==3 and fx.active.map(func(t):return t.pos).has(ar._chest("enemy1")) and fx.active.map(func(t):return t.pos).has(ar._chest("enemy2")))
	fx.clear_fx();ar.play_events(ee);tick(1.15)
	ck("synthetic sentinel: one cast and one hit only, stun does not double-hit",fx.active.size()==2 and fx.active.map(func(t):return t.pos).has(ar._chest("pet2")) and fx.active.map(func(t):return t.pos).has(ar._chest("enemy1")))
	var snd=fx.audio.retirement_probes();ar.free()
	var until=Time.get_ticks_msec()+3000
	while snd.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()<until:await process_frame
	print("PET_PRESENTATION ",JSON.stringify({"checks":checks,"monkey_frames":shot.frames,"ok":not false in checks.values()}));quit(1 if false in checks.values() else 0)
