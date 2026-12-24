extends SceneTree
## Original-source media diagnostics only; no skill learning or battle is granted.
const A=preload("res://units/unit_avatar.gd")
const FX=preload("res://fx/skill_fx.gd")
const LocalPath=preload("res://runtime/local_path.gd")
var count=0;var failed=[];var evidence={}
func ck(ok:bool,why:String):
	count+=1
	if not ok:failed.append(why);printerr("IMMORTAL_THUNDER_SOURCE_FAIL ",why)
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var path=args[0]
	var group_names=["100knife1_conjure","twilightdance_hit"]
	for sex in ["player_0001","player_0003"]:
		var a=A.new();root.add_child(a)
		var valid=a.configure(path,sex,"idle","") and a._anim_dir.ends_with("/420")
		ck(valid and a.has_source_action(903) and a.play_source_action(903) and a.info().frames==60 and a.info().path.ends_with("/903.c3"),"genuine 420 body 903 clip: "+sex)
		if valid:evidence[sex]=a.info().path.trim_prefix(path+"/")
		a.free()
	var fx=FX.new();root.add_child(fx)
	ck(fx.setup(path,args[1]),"genuine private source cache")
	var first=fx.describe("600006",1)
	var hit_pos=[Vector2(268,154),Vector2(402,196)]
	var one=Vector2(118,202)
	var cue=[];var missing=[]
	fx.action_cue.connect(func(id,phase,action):cue.append([id,phase,action]))
	fx.asset_missing.connect(func(id,field,group,reason):missing.append([id,field,group,reason]))
	for rank_ in range(1,13):
		var r=fx.describe("600006",rank_);var a=r.get("actions",{})
		ck(not r.is_empty() and r==first and r.groups.map(func(g):return g.name)==group_names and r.sounds=={"intone":"sound/skill-ltzr.wav"},"same exact cached source at all original grades "+str(rank_))
		ck(int(a.get("bHasIntone",0))==1 and int(a.get("uIntoneAction",0))==903 and int(a.get("bHasAtk",1))==0 and int(a.get("uAtkAction",0))==401 and int(a.get("bHasHit",0))==1 and int(a.get("uHitAction",0))==320 and int(a.get("uHitCount",0))==1 and int(a.get("uHitInterval",-1))==0 and int(a.get("uAtkDelay",-1))==0 and int(a.get("uIntoneDelay",-1))==0 and int(a.get("bHasBack",1))==0,"real 903→320, one immediate beat, disabled 401 never played "+str(rank_))
		var before_fx=fx.issued_fx;var before_audio=fx.issued_sounds
		cue.clear();missing.clear();fx.clear_fx()
		# Two positions are deliberately isolated diagnostic inputs, not a
		# simulated battle or claim of actual target selection.
		var impacts=[{"contacts":[{"id":"source-diagnostic-1","pos":hit_pos[0]},{"id":"source-diagnostic-2","pos":hit_pos[1]}]}]
		var accepted=fx.play_skill("600006",one,hit_pos[0],rank_,impacts)
		ck(accepted and fx.issued_fx-before_fx==3 and fx.issued_sounds-before_audio==1 and cue==[["600006","intone",903],["600006","hit",320]] and missing.is_empty(),"one actual original caster atlas, two exact hit atlases, one original sound "+str(rank_))
		ck(fx.active.filter(func(g):return g.source_group=="100knife1_conjure" and g.pos==one).size()==1 and fx.active.filter(func(g):return g.source_group=="twilightdance_hit").map(func(g):return g.pos)==hit_pos and fx.active.all(func(g):return g.texture!=null),"actual native atlases at requested two distinct positions "+str(rank_))
	if not group_names.all(func(k):return fx.groups.get(k,{}).get("status")=="ready" and fx.groups[k].get("missing",[]).is_empty() and fx.groups[k].get("sourceErrors",[]).is_empty() and fx.groups[k].extra.get("inferMaterialLayers",[]).is_empty()):failed.append("original group complete cache")
	for k in group_names:
		var g=fx.groups.get(k,{})
		evidence[k]={"source":g.get("source"),"source_frames":g.get("sourceFrames"),"source_info":g.get("extra",{})}
	# Read actual original TGA frames independently from runtime root;
	# verify their real usable rectangles. Do not assert original screen
	# layout or currently generated/paid GP because neither is implemented.
	for f in ["godpowerpic.tga","godpowerbg.tga"]:
		var source=LocalPath.file(path,"data/interface/public/"+f)
		var im=Image.load_from_file(source) if not source.is_empty() else null
		var good=im!=null and im.get_size()==Vector2i(128,8) and im.get_used_rect()==Rect2i(0,0,90,8)
		ck(good,"real original 90×8 visible region "+f)
		if good:evidence[f]={"texture":str(im.get_size()),"used":str(im.get_used_rect())}
	fx.free()
	print("IMMORTAL_THUNDER_SOURCE ",JSON.stringify({"checks":count,"failed":failed,"evidence":evidence,"scope":"actual original source-route/cache and body/media dispatch diagnostics, not actual GP gameplay or speaker output"}))
	quit(0 if failed.is_empty() else 1)
