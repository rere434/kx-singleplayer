extends SceneTree
## Read-only native presentation diagnostics. No skill unlock, no combat simulation.
const A=preload("res://units/unit_avatar.gd")
const FX=preload("res://fx/skill_fx.gd")
const EXPECT={
	"100007":{"motions":[901,641],"beats":2,"delay":1800,"gap":500,"ready":["shhill_scre","shhill_si"],"missing":3,"issued":3,"audio":false},
	"400001":{"motions":[380,602],"beats":1,"delay":2200,"gap":300,"ready":["beat_301"],"missing":0,"issued":1,"audio":false},
	"600003":{"motions":[901,401],"beats":1,"delay":0,"gap":0,"ready":["bloodknife"],"missing":0,"issued":1,"audio":true},
	"600006":{"motions":[903],"beats":1,"delay":0,"gap":0,"ready":["100knife1_conjure","twilightdance_hit"],"missing":0,"issued":2,"audio":true},
	"600007":{"motions":[903],"beats":3,"delay":0,"gap":0,"ready":["100knife1_conjure"],"missing":1,"issued":1,"audio":true},
	"200080":{"motions":[902,610],"beats":2,"delay":2000,"gap":1500,"ready":["eudattackice"],"missing":6,"issued":2,"audio":false}}
var count=0;var errors=[];var report={}
func ck(ok:bool,n:String):
	count+=1
	if not ok:errors.append(n);printerr("NATIVE_CANDIDATE_FAIL ",n)
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var path=args[0];var avatars=[]
	for sex in ["player_0001","player_0003"]:
		var a=A.new();root.add_child(a);var ok=a.configure(path,sex,"idle","");ck(ok and a._anim_dir.ends_with("/420"),"actual base body source "+sex);avatars.append(a)
	var fx=FX.new();root.add_child(fx);ck(fx.setup(path,args[1]),"actual source cache")
	for id in EXPECT:
		var w=EXPECT[id];var r=fx.describe(id);var a=r.actions;var motions=[]
		for k in [["bHasIntone","uIntoneAction"],["bHasAtk","uAtkAction"],["bHasBack","uBackAction"]]:
			if int(a[k[0]]) and int(a[k[1]])>0:motions.append(int(a[k[1]]))
		ck(motions==w.motions and int(a.uHitCount)==w.beats and int(a.uAtkDelay)==w.delay and int(a.uHitInterval)==w.gap,"exact enabled original motions, single source hit schedule "+id)
		var ready=r.groups.filter(func(g):return fx.groups.get(g.name,{}).has("src")).map(func(g):return g.name)
		ck(ready==w.ready and r.groups.size()-ready.size()==w.missing,"actual available original group list "+id)
		var avs=[]
		for av in avatars:
			var got=[];var absent=[]
			for code in motions:
				var ok=av.has_source_action(code)
				ck(ok==(code!=602),"actual compatible source motion "+av.unit_id+":"+str(code))
				if ok:
					ck(av.play_source_action(code) and av.info().frames>0 and av.info().path.ends_with("/%03d.c3"%code),"source clips actually bind and play")
					av.inspect_frame(mini(4,av.info().frames-1));got.append({"code":code,"frames":av.info().frames,"source":av.info().path.trim_prefix(path+"/")})
				else:absent.append(code)
			avs.append({"unit":av.unit_id,"clips":got,"absent":absent})
		var start=fx.issued_fx;var snd=fx.issued_sounds;fx.clear_fx()
		ck(fx.play_skill(id,Vector2(120,110),Vector2(380,220)),"direct source presentation diagnostic "+id)
		# Only the true input atlases and sound; no marker/placeholder image sources.
		for i in 90:fx._process(.05)
		ck(fx.issued_fx-start==w.issued and fx.issued_sounds-snd==(1 if w.audio else 0),"actually decoded native atlas and audio cues "+id)
		ck(ready.all(func(g):return fx._textures.has(g)),"native atlas decoded from real cache "+id)
		report[id]={"ready":ready,"missing_groups":w.missing,"decoded_fx_cues":fx.issued_fx-start,"decoded_audio_cues":fx.issued_sounds-snd,"body_motion_evidence":avs,"notice":fx.material_notice(id)}
		for group in ready:
			var x=fx.groups[group];report[id][group]={"status":x.status,"source":x.source,"source_frames":x.sourceFrames,"missing_layers":x.get("missing",[]),"inferred_material_layers":x.extra.get("inferMaterialLayers",[])}
	fx.free();for av in avatars:av.free()
	print("NATIVE_CANDIDATE_AUDIT ",JSON.stringify({"checks":count,"errors":errors,"receipt":report,"scope":"six source-referenced native presentation diagnostics, not unlocked game skills; body directories 420 only"}));quit(1 if not errors.is_empty() else 0)
