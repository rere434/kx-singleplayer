extends SceneTree
## All 36 raw source ranks. Two passives' original stubs stay silent.
## Controlled negative-stage probes and real source player timing; not earned gameplay.
const Native=preload("res://fx/native_pet_presentation.gd")
const FX=preload("res://fx/skill_fx.gd")
const Arena=preload("res://app/arena.gd")
const LP=preload("res://runtime/local_path.gd")
const IDs={"200041":"种族被动","300053":"种族被动","300054":"烈风蚀骨"}
var checks=0
var errors=[]
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("GALE_NATIVE_SOURCE_FAIL ",label)
func _initialize():run.call_deferred()
func rows(src:String)->Dictionary:
	var w=LP.file(src,"ini/sdb_tsv/SkillStatus.tsv")
	if w=="":return {}
	var f=FileAccess.open(w,FileAccess.READ)
	var cols=f.get_line().strip_edges().trim_prefix("\uFEFF").split("\t")
	var a=cols.find("dwSkillID");var b=cols.find("strStatusEffect");var c=cols.find("strEventEffect")
	var result={}
	if mini(a,mini(b,c))<0:return result
	while f.get_position()<f.get_length():
		var v=f.get_line().split("\t")
		if v.size()!=cols.size() or not v[0].begins_with("300054"):continue
		if result.has(v[a]):return {}
		result[v[a]]=[v[b],v[c]]
	return result
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var src=str(args[0]);var cache=str(args[1]);var n=Native.routes_from_source(src,IDs)
	var b=preload("res://rules/rule_book.gd").new();b.setup()
	var grow=preload("res://game/progression.gd").new().setup(b);var s=preload("res://game/battle_sim.gd").new().setup(b);s.start(grow.new_profile(),63)
	var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",cache);ar.setup(src,{},s.snapshot())
	var fx=ar.sk_fx;ck(n.size()==36,"all genuine 36 source rows")
	var state=rows(src);ck(state.size()==9,"gale only nine native status rows")
	ck(fx.groups.get("lineupchange",{}).has("src") and fx.audio.source_length("sound/tskill-magic.wav")>0,"real available original positive passive stub media; must still be silent")
	for rank_ in range(1,13):
		var suff=mini(5,ceili(float(rank_)/2.))
		var tail="" if suff==1 else "_"+str(suff)
		for id in ["200041","300053"]:
			var r=fx.describe(id,rank_)
			ck(r==n.get(id+":"+str(rank_)) and r.groups.map(func(x):return x.name)==(["lineupchange"] if id=="200041" else ["conjure-xiuluo"+tail]) and r.sounds==({"attack":"sound/tskill-magic.wav"} if id=="200041" else {}),"exact real passive stub "+id+":"+str(rank_))
			var before=[fx.issued_fx,fx.issued_sounds];var q=fx._queue.size()
			# Deliberately invalid controlled cast; actual passive cannot issue one.
			ar.play_events([{"kind":"cast","actor":"hero1","target":"hero1","skill":id,"rank":rank_,"source_route":r}])
			ck(before==[fx.issued_fx,fx.issued_sounds] and q==fx._queue.size(),"no active playback even if original passive art/audio exists "+id+":"+str(rank_))
		var route=fx.describe("300054",rank_)
		var delay=1. if rank_<=2 else 3.
		var beat=500 if rank_<=2 else 4000
		ck(route==n.get("300054:"+str(rank_)) and route.groups.map(func(q):return q.name)==["magic_300054"+tail,"magic_300054_hit"+("" if suff==1 else str(suff)),"magic_300042_beat"] and route.sounds=={"attack":"sound/skill-xl-lfsg.wav"} and int(route.actions.uAtkAction)==611 and int(route.actions.uHitAction)==320 and int(route.actions.uHitCount)==1 and float(route.actions.uAtkDelay)*.001==delay and int(route.actions.uHitInterval)==beat and route.actions.bHasFly=="0" and route.actions.bHasBack=="0","exact original gale ordinal group/action/timing "+str(rank_))
		ck((state.get("300054%02d"%rank_,[])==["NULL","NULL"] if rank_<=9 else not state.has("300054%02d"%rank_)) and ar._exact_status_ref("300054",rank_).is_empty() and ar._exact_status_ref("300054",rank_,true).is_empty(),"no invented lasting/periodic source "+str(rank_))
		ck(route.groups.all(func(g):return not fx.groups.get(g.name,{}).has("src")) and fx.missing_audio_refs("300054",rank_)==["sound/skill-xl-lfsg.wav"],"current exact source unavailable; no material/audio substitute")
		var cues=[];var callback=func(id,phase,code):
			if id=="300054":cues.append([phase,code])
		fx.action_cue.connect(callback)
		var before=[fx.issued_fx,fx.issued_sounds]
		var contact={"id":"enemy1","pos":Vector2(110,40)}
		fx.play_skill("300054",Vector2(45,40),contact.pos,rank_,[{"contacts":[contact],"ground":Vector2(110,60)}])
		ck(cues==[["attack",611]] and fx._queue.size()==1,"one original pending hit "+str(rank_))
		fx._process(delay-.01);ck(cues==[["attack",611]],"no early original hit "+str(rank_))
		fx._process(.02);ck(cues==[["attack",611],["hit",320]] and before==[fx.issued_fx,fx.issued_sounds] and fx._queue.is_empty(),"one original delayed hit; no borrowed original media "+str(rank_))
		fx.action_cue.disconnect(callback)
	ar.free()
	print("GALE_PASSIVES_SOURCE ",JSON.stringify({"checks":checks,"errors":errors,"scope":"36 actual source rows, controlled non-cast and real source playback timeline, not actual earned battle"}));quit(0 if errors.is_empty() else 1)
