extends SceneTree
## Genuine local recipe/icon/audio tests + explicit disposable identity guard.
## No fake ghost is placed into a playable fight. The private sample has no
## matching original ghost body. A controlled plan is not an actual revival.
const Cue=preload("res://fx/ghost_revival_presentation.gd")
const FX=preload("res://fx/skill_fx.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const LP=preload("res://runtime/local_path.gd")
const Arena=preload("res://app/arena.gd")
var n=0;var failures=[]
func ck(v:bool,k:String):
	n+=1
	if not v:failures.append(k);printerr("SHURA_GHOST_FX_FAIL ",k)
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var src=str(args[0]);var cache=str(args[1]);var fx=FX.new();root.add_child(fx)
	ck(fx.setup(src,cache),"local ready route cache")
	var routes=Native.routes_from_source(src,{Cue.ID:Cue.NAME});ck(routes.size()==9,"genuine nine native rows, no synthesized X-XII")
	for name_ in ["300078","300078grey","300078max"]:
		var path=LP.file(src,"data/magic/"+name_+".dds")
		var pic=Image.new();ck(path!="" and pic.load_dds_from_buffer(FileAccess.get_file_as_bytes(path))==OK and pic.get_size()==Vector2i(64,64),"original icon "+name_)
	var looks={"hero1":"owner_fixture","pet1":"receiver_fixture"}
	var key=["identity-fixture","owner-instance-fixture","species-fixture","receiver_fixture"]
	var owner={"id":"hero1","side":"ally","source_appearance":looks.hero1,"skills":[Cue.ID],"hp":10}
	var dead={"id":"pet1","side":"ally","source_pet_id":key[0],"assist_uid":key[1],"source_type":key[2],"source_appearance":key[3],"shura_revival_individual":key,"hp":0,"max_hp":100}
	var snap={"units":[owner,dead]}
	var chest=func(_id):return Vector2(112,39)
	var foot=func(_id):return Vector2(112,64)
	var al=[];fx.action_cue.connect(func(id,phase,code):al.append([id,phase,code]))
	for g in range(1,10):
		var native=routes.get(Cue.ID+":"+str(g),{});var r=fx.describe(Cue.ID,g)
		ck(Cue.original(native,g) and native==r,"strict original native MagicType vs exact cache "+str(g))
		var c={"kind":"cast","skill":Cue.ID,"rank":g,"actor":"hero1","target":"pet1","amount":280+15*(g-1),"source_body":looks.hero1,"target_body":key[3],"target_type":key[2],"target_pet_uid":key[1],"source_pet_id":key[0],"source_route":r}
		var e={"kind":"revive","skill":Cue.ID,"rank":g,"actor":"hero1","target":"pet1","before_hp":0,"after_hp":Cue.PCT[g-1],"amount":Cue.PCT[g-1],"base_percent":Cue.PCT[g-1],"source_body":looks.hero1,"target_body":key[3],"target_type":key[2],"uid":key[1],"source_pet_id":key[0],"target_max_hp":100}
		var p=Cue.plan(snap,looks,[c,e],0,chest,foot)
		ck(p.get("effect_time",{})=={1:1.8} and p.get("pulses",[]).size()==1 and p.pulses[0].contacts==[{"id":"pet1","pos":chest.call("pet1")}] and p.motions==[{"at":0.,"code":612}],"contract-only original 1800ms single anchor "+str(g))
		for bad in [{"before_hp":1},{"after_hp":0},{"target_type":"other"},{"uid":"other"},{"rank":g+1},{"target_max_hp":99},{"target_body":"replacement"},{"source_pet_id":"other"},{"kind":"damage"}]:
			ck(Cue.plan(snap,looks,[c,e.merged(bad,true)],0,chest,foot).is_empty(),"refuse changed result "+str(bad))
		ck(Cue.plan(snap,looks,[c,e,e],0,chest,foot).is_empty() and Cue.plan(snap,looks,[c],0,chest,foot).is_empty(),"no success OR duplicated receipt stays silent")
		for bad in [{"hp":19},{"shura_revival_individual":[]},{"side":"enemy"},{"source_pet_id":"other"},{"assist_uid":"other"}]:
			ck(Cue.plan({"units":[owner,dead.merged(bad,true)]},looks,[c,e],0,chest,foot).is_empty(),"no live/foreign recipient")
		for bad in [{"skill":"300052"},{"rank":10},{"source_body":""},{"target":"hero2"},{"target_pet_uid":"other"},{"amount":0}]:
			ck(Cue.plan(snap,looks,[c.merged(bad,true),e],0,chest,foot).is_empty(),"do not borrow cast "+str(bad))
		# Genuine source player with fixed diagnostic point, not a cast by a
		# learned character or proof an actual candidate corpse was present.
		var bfx=fx.issued_fx;var bs=fx.issued_sounds;al.clear();fx.clear_fx()
		fx.play_skill(Cue.ID,Vector2.ZERO,chest.call("pet1"),g,p.pulses)
		ck(fx.issued_sounds==bs+1 and fx.audio.last_ref.to_lower()=="sound/tskill-magic.wav" and not fx.missing_audio_refs(Cue.ID,g).size(),"true one original decoded effect sound")
		ck(fx.issued_fx==bfx and fx.material_notice(Cue.ID,g).contains("缺") and al==[[Cue.ID,"attack",612]],"current sample deliberately missing groups")
		fx._process(1.81);ck(al==[[Cue.ID,"attack",612],[Cue.ID,"hit",0]] and fx.issued_fx==bfx and fx.issued_sounds==bs+1,"single impact, no forged 320/400 or double sound")
	var only=fx.describe(Cue.ID,1).duplicate(true);only.actions.uAtkAction="400"
	ck(not Cue.original(only,1),"training animation 400 is not the battle row")
	# Stage refuses even a formally shaped cast if the ordinary loaded
	# recipients are not real, admitted, dead and individually bound.
	# No fake visual model is added to make this test look like gameplay.
	var b=preload("res://rules/rule_book.gd").new();b.setup()
	var progress=preload("res://game/progression.gd").new().setup(b)
	var sim=preload("res://game/battle_sim.gd").new().setup(b);sim.start(progress.new_profile(),63)
	var ar=Arena.new();root.add_child(ar);ar.size=Vector2(960,550);ar.set_meta("prepared_fx_cache",cache);ar.setup(src,{},sim.snapshot())
	var before=[ar.sk_fx.issued_sounds,ar.sk_fx.issued_fx]
	ar.play_events([{"kind":"cast","skill":Cue.ID,"actor":"hero1","target":"pet1","amount":280,"rank":1,"source_route":fx.describe(Cue.ID,1)},{"kind":"revive","skill":Cue.ID,"actor":"hero1","target":"pet1","amount":20}])
	ck(before==[ar.sk_fx.issued_sounds,ar.sk_fx.issued_fx] and ar.sk_fx._queue.is_empty() and ar.toast.contains("不播放") and ar.tips.is_empty(),"arena with a real ordinary roster: forged unavailable-target notifications produce no sound, group or number")
	ar.free()
	fx.free()
	print("SHURA_GHOST_FX_MEDIA ",JSON.stringify({"checks":n,"failures":failures,"scope":"native recipe/icons/Dummy playback + controlled identity contract only; current source has no real deployed qualifying corpse; no positive gameplay claim"}));quit(0 if failures.is_empty() else 1)
