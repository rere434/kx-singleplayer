extends SceneTree
const Arena=preload("res://app/arena.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Proof=preload("res://game/martial_ranks.gd")
var n=0;var errors=[];var ar;var fx
func ck(ok:bool,l:String):
	n+=1
	if not ok:errors.append(l);printerr("FAIL ",l)
func mark(r:Dictionary):
	for ref in r.groups:
		var tex=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);tex.fill(Color.PURPLE)
		fx.groups[ref.name]={"src":"atlases/test-only.webp","frames":1,"duration":3.,"fps":1,"w":8,"h":8,"cols":1}
		fx._textures[ref.name]=ImageTexture.create_from_image(tex)
func tick(t:float):
	fx._process(t)
	for tr in get_processed_tweens():tr.custom_step(t)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),83)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},sim.snapshot());fx=ar.sk_fx
	for id in ["501001","501003"]:
		var beats=3 if id=="501001" else 5
		var source_sound="sound/skill-wy-lhj.wav" if id=="501001" else "sound/skill-wy-t-wjcx.wav"
		var originals=[]
		for rank in range(1,13):
			var r=fx.describe(id,rank);var suffix=str(3 if rank<5 else 4 if rank<9 else 5)
			var groups=["magic_501001_"+suffix,"magic_lhj_hit_"+suffix] if id=="501001" else ["magic_wjcx_arrow_"+suffix,"beat_shot"]
			ck(r.groups.map(func(x):return x.name)==groups and int(r.actions.uHitCount)==beats and r.sounds.attack==source_sound,"exact cache grade "+id+":"+str(rank))
			ck(r.groups.all(func(x):return fx.groups.get(x.name,{}).get("status")=="source_group_missing") and fx.missing_audio_refs(id,rank)==[source_sound],"actual sample omissions "+id+":"+str(rank))
			originals.append(r.duplicate(true))
		# The native group refs are unchanged. Only these temporary marker atlases
		# let us test the exact original-route branching when files become available.
		for r in originals:mark(r)
		for rank in range(1,13):
			var r=originals[rank-1];var wanted=r.groups.map(func(x):return x.name)
			var e=[{"kind":"cast","skill":id,"actor":"hero1","target":"enemy2","amount":10,"rank":rank,"source_route":r.duplicate(true)},{"kind":"damage","skill":id,"actor":"hero1","target":"enemy2","amount":40}]
			fx.clear_fx();ar.tips.clear();var old=fx.issued_fx
			ar.play_events(e);tick(1.9)
			ck(fx.issued_fx-old==1+beats and fx.active.all(func(q):return q.source_group in wanted) and fx.active.filter(func(q):return q.anchor_kind=="target").size()==beats,"grade uses only exact source groups and exact beats "+id+":"+str(rank))
			ck(ar.tips.filter(func(q):return q.id=="enemy2").map(func(q):return q.text)==["−40"],"one actual result label despite beats "+id+":"+str(rank))
			if rank>1:ck(ar.toast.contains("%d阶"%rank),"grade label "+id+":"+str(rank))
			tick(4.)
		var hi=originals[8];var cast={"kind":"cast","skill":id,"actor":"hero1","target":"enemy2","amount":10,"rank":9}
		var ev=[cast,{"kind":"damage","skill":id,"actor":"hero1","target":"enemy2","amount":48}]
		fx.clear_fx();var before=fx.issued_fx
		ar.play_events(ev);tick(2.)
		ck(fx.issued_fx==before and ar.toast.contains("本阶缓存缺失或不匹配"),"missing grade proof cannot use first rank "+id)
		cast.source_route=hi.duplicate(true);fx.routes.erase(id+":9");fx.clear_fx()
		ar.play_events(ev);tick(2.)
		ck(fx.issued_fx==before and ar.toast.contains("本阶缓存缺失或不匹配"),"missing different IX route cannot substitute I "+id)
		fx.routes[id+":9"]=hi
		# Grade II explicitly source-identical to I; only if proof is identical.
		cast.rank=2;cast.source_route=originals[1];fx.routes.erase(id+":2");fx.clear_fx()
		ar.play_events(ev);tick(1.9)
		ck(Proof.exact_route(originals[1],originals[0]) and fx.issued_fx-before==1+beats,"only exact source-identical II may read I metadata "+id)
	ar.free();print("WANGYUE_FX_RANKS ",JSON.stringify({"tests":n,"errors":errors,"scope":"all 24 actual row refs; synthetic exact-route markers only"}));quit(1 if not errors.is_empty() else 0)
