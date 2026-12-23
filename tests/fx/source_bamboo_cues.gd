extends SceneTree
## Actual simulator events + native source-bound arena. This intentionally uses independent
## presentation fixtures with the same four verified species, not trial rewards or saved progress.
const Book=preload("res://rules/rule_book.gd")
const Source=preload("res://game/source_encounters.gd")
const Growth=preload("res://game/progression.gd")
const Arena=preload("res://app/arena.gd")
const Cues=preload("res://fx/source_combat_cues.gd")
var tests={};var facts={};var rootdir="";var cache="";var book;var source;var profile={}
var probes=[]
func ck(k:String,v:bool):
	tests[k]=v
	if not v:printerr("SOURCE_CUE_FAIL ",k)
func _initialize():run.call_deferred()
func get_turn(ids:Array,actor:String,skill:String)->Dictionary:
	var r=source.make_battle(book,profile,ids,731)
	if not r.ok:return {}
	var sim=r.sim
	for i in 48:
		if sim.actor==actor:break
		if sim.result!="" or not sim.act("defend",sim.actor).ok:return {}
	if sim.actor!=actor:return {}
	var targets=sim.targets(skill)
	if targets.is_empty():return {}
	var before=sim.snapshot();var x=sim.act(skill,targets[0])
	if not x.ok:return {}
	return {"sim":sim,"before":before,"after":sim.snapshot(),"events":x.events,"actor":actor,"target":targets[0],"avatars":r.avatars}
func new_arena(t:Dictionary):
	var a=Arena.new();root.add_child(a);a.size=Vector2(1120,620)
	a.set_meta("prepared_fx_cache",cache);a.setup(rootdir,t.avatars,t.before);a.sk_fx.audio.watch_retirement()
	return a
func dispose(a):
	probes+=a.sk_fx.audio.retirement_probes()
	a.free()
func actual_motion(av,code:int)->bool:
	var info=av.info();var n=int(info.frames)
	if n<2 or not str(info.path).ends_with("/%03d.c3"%code):return false
	var first=av._parts[0].posed.duplicate()
	for probe in [n/3,n/2,n-1]:
		av.inspect_frame(int(probe))
		if first!=av._parts[0].posed:return true
	return false
func count_group(f,name_:String,p:Vector2)->int:
	return f.active.filter(func(s):return s.source_group==name_ and s.pos.is_equal_approx(p)).size()
func moving_art(f,name_:String)->bool:
	var g=f.groups.get(name_,{})
	if not g.has("src"):return false
	var image=Image.load_from_file(cache.path_join(g.src));if image==null or image.is_empty():return false
	var size=Vector2i(int(g.cellW),int(g.cellH))
	var sample=int(g.get("extra",{}).get("bestSample",1))
	var at=Vector2i(sample%int(g.cols),floori(float(sample)/float(g.cols)))*size
	var first=image.get_region(Rect2i(Vector2i.ZERO,size));var other=image.get_region(Rect2i(at,size))
	if other.get_used_rect().has_area() and other.get_data()!=first.get_data():return true
	# Some strongest frame metadata is frame 0; test alternate original animation cells too.
	for i in [int(g.frames)/3,int(g.frames)/2,int(g.frames)-1]:
		var rect=Rect2i(Vector2i(int(i)%int(g.cols),floori(float(i)/float(g.cols)))*size,size)
		var x=image.get_region(rect)
		if x.get_used_rect().has_area() and x.get_data()!=first.get_data():return true
	return false
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	rootdir=args[0];cache=args[1]
	ck("duplicate sound key rejected",Cues.rows("0146.999.0401=sound/one\n0146.999.0401=sound/two",false).is_empty())
	ck("source path traversal rejected",Cues.rows("0146.999.0401=sound/../else",false).is_empty())
	ck("duplicate effect key rejected",Cues.rows("0146.0401.000.999=one\n0146.0401.000.999=two",true).is_empty())
	book=Book.new()
	source=Source.new()
	if not book.setup().ok or not source.load_local(rootdir).ok:quit(3);return
	profile=Growth.new().setup(book).new_profile()
	var cases=[{"ids":["100110","300800"],"who":"enemy1","model":"400","stem":"pet014atc","group":"monster400b_401"},
		{"ids":["100110","300800"],"who":"enemy2","model":"469","stem":"pet053act","group":""},
		{"ids":["311700","401800"],"who":"enemy1","model":"146","stem":"m048atc_01","group":"monster146_401"},
		{"ids":["311700","401800"],"who":"enemy2","model":"480","stem":"pet056atc","group":"monster480_401"}]
	for c in cases:
		var t=get_turn(c.ids,c.who,"attack")
		ck(c.model+" legitimate attack",not t.is_empty())
		if t.is_empty():continue
		var a=new_arena(t);var av=a.actors[c.who];var f=a.sk_fx
		ck(c.model+" native bound",a.loaded[c.who] and av.unit_id=="monster_"+c.model)
		var link=a.source_cues.basic_link(av)
		ck(c.model+" exact ActionSound & Action3DEffect",link.get("sound_stem","")=="sound/"+c.stem and link.get("group","")==c.group)
		var before=f.issued_fx
		a.play_events(t.events)
		ck(c.model+" genuine original 401 motion",av.action=="attack" and actual_motion(av,401))
		var fs=c.stem+".wav";var sound=f.audio.inventory.has("sound/"+fs)
		# Current supplied sample is missing these exact files. A later local complete root may provide them.
		ck(c.model+" only exact available sound",f.audio.last_ref.to_lower()=="sound/"+fs if sound else f.audio.last_ref=="" and a.toast.contains("缺原普攻音"))
		var shown=c.group!="" and f.groups.get(c.group,{}).has("src")
		ck(c.model+" explicit art only",f.issued_fx-before==int(shown) and (shown or a.toast.contains("原普攻光效")))
		ck(c.model+" presentation did not mutate combat",t.sim.snapshot()==t.after)
		facts[c.model]={"name":c.model,"frames401":av.info().frames,"sound_stem":link.sound_stem,"source_sound_played":f.audio.last_ref,"effect_ref":link.group,"effect_shown":shown,"notice":a.toast}
		dispose(a)
	for c in [cases[0],cases[3]]:
		var t=get_turn(c.ids,c.who,"6101360")
		ck(c.model+" legitimate absolute bite",not t.is_empty())
		if t.is_empty():continue
		var a=new_arena(t);var av=a.actors[c.who];var f=a.sk_fx;var n=int(f.issued_fx)
		var row=f.describe("6101360",1)
		ck(c.model+" source row 901/1800/320 silent",not row.is_empty() and int(row.actions.uAtkAction)==901 and int(row.actions.uAtkDelay)==1800 and int(row.actions.uHitAction)==320 and row.sounds.is_empty())
		var hits=t.events.filter(func(e):return e.kind=="damage" and e.actor==c.who and e.skill=="6101360" and int(e.amount)>0)
		ck(c.model+" one real damage contact",hits.size()==1)
		a.play_events(t.events)
		ck(c.model+" actual own 901 not generic 520",av.action=="source:901" and actual_motion(av,901))
		var target=a._chest(t.target)
		ck(c.model+" startup original caster art",f.issued_fx-n==1 and count_group(f,"monster408_403",a._chest(c.who))==1)
		f._process(1.79)
		ck(c.model+" no premature hit",f.issued_fx-n==1 and count_group(f,"5_561_320",target)==0)
		f._process(.02)
		ck(c.model+" exactly original target impact",f.issued_fx-n==2 and count_group(f,"5_561_320",target)==1)
		ck(c.model+" skill NULL sound stays silent",f.issued_sounds==0 and f.audio.last_ref=="")
		ck(c.model+" actual moving textures",moving_art(f,"monster408_403") and moving_art(f,"5_561_320"))
		ck(c.model+" no simulation writes",t.sim.snapshot()==t.after)
		facts[c.model]["bite"]={"frames901":av.info().frames,"cast_effect":"monster408_403","hit_effect":"5_561_320","source_hit_delay_ms":1800,"actual_hit_events":hits.size(),"native_audio":f.issued_sounds}
		f.routes.erase("6101360:1");av.set_action("idle");f.clear_fx();var old_fx=f.issued_fx
		a.play_events(t.events)
		ck(c.model+" absent exact source row never uses 520",av.action=="idle" and f.issued_fx==old_fx and a.toast.contains("无本机技能缓存"))
		dispose(a)
	var t=get_turn(["100110","300800"],"hero1","100003")
	ck("real sword spell",not t.is_empty())
	if not t.is_empty():
		var a=new_arena(t);var f=a.sk_fx;var av=a.actors.hero1
		var r=f.describe("100003",1)
		ck("sword exact source 618",int(r.actions.uAtkAction)==618)
		a.play_events(t.events)
		ck("sword uses own 618 mesh",av.action=="source:618" and actual_motion(av,618))
		ck("sword caster atlas animated",count_group(f,"magic_100003_1",a._chest("hero1"))==1 and moving_art(f,"magic_100003_1"))
		var source_hit=f.groups.get("magic_100003_3",{}).has("src")
		var snd=f.audio.inventory.has("sound/skill-yjs.wav")
		ck("sword missing parts surfaced",source_hit or a.toast.contains("无可用贴图") or a.toast.contains("缺1组"))
		ck("sword no WAV substitution",f.audio.last_ref.to_lower()=="sound/skill-yjs.wav" if snd else f.audio.last_ref=="" and a.toast.contains("缺原音"))
		ck("sword no simulation writes",t.sim.snapshot()==t.after)
		facts.sword={"frames618":av.info().frames,"original_cast":true,"hit_group_available":source_hit,"wav":f.audio.last_ref,"notice":a.toast}
		var plan=preload("res://fx/multi_hit_layout.gd").plan(t.events,0,r.actions,a._chest,a._foot,"100003")
		ck("sword actual three single-target pulse clocks",plan.pulses.size()==3 and plan.pulses.all(func(p):return p.contacts.size()==1) and is_equal_approx(plan.effect_time.values()[0],1.) and is_equal_approx(plan.effect_time.values()[2],2.6))
		f.routes.erase("100003:1");av.set_action("idle");f.clear_fx();var old_fx=f.issued_fx
		a.play_events(t.events)
		ck("sword missing exact row never uses 520",av.action=="idle" and f.issued_fx==old_fx and a.toast.contains("无本机技能缓存"))
		dispose(a)
	# Real positive-control native WAV where the actual source model has a sword binding.
	var plain=get_turn(["100110","300800"],"hero1","attack")
	if not plain.is_empty():
		var a=new_arena(plain);a.play_events(plain.events);var f=a.sk_fx
		ck("known real human sword WAV still plays",f.audio.last_ref.to_lower()=="sound/m_girl_sword_atk.wav" and not f.audio._voices.is_empty() and f.audio._voices[-1].playing)
		dispose(a)
	profile.clear()
	var t0=Time.get_ticks_msec()
	while probes.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()-t0<3000:await process_frame
	ck("real playback resources retire",not probes.any(func(w):return w.get_ref()!=null))
	print("SOURCE_BAMBOO_CUES ",JSON.stringify({"passed":tests.values().count(true),"total":tests.size(),"checks":tests,"facts":facts}))
	quit(1 if false in tests.values() else 0)
