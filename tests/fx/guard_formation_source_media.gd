extends SceneTree
## Exact source activation diagnostics, not a learned formation or gameplay claim.
const F=preload("res://fx/guard_formation_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
var n=0;var errors=[];var facts={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("GUARD_FORMATION_SOURCE_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2:quit(2);return
	var source=a[0];var routes=N.routes_from_source(source,F.NAMES);var arrays=S.direct_array_refs(source)
	for id in F.NAMES:
		for grade in range(1,13):
			var key=id+":"+str(grade);var r=routes.get(key,{});var p=F.source_activation(id,grade,r)
			ck(F.original(id,grade,r),"exact original source route "+key)
			ck(not p.is_empty() and p.motions==[{"code":901,"at":0.}] and p.pulses==[{"contacts":[]}],"only original caster 901, explicit no false target hit "+key)
			ck(arrays.has(key) and arrays[key].size()==3,"three independent original lifecycle names, no timing assumed "+key)
			var q=r.duplicate(true);q.sounds.attack="sound/mistaken.wav"
			ck(F.source_activation(id,grade,q).is_empty(),"wrong original group/sound rejected "+key)
		ck(F.source_activation(id,13,routes[id+":12"]).is_empty(),"unverified grade not played "+id)
	var fx=FX.new();root.add_child(fx);ck(fx.setup(source,a[1]),"actual external strict original cache")
	N.install(fx,source,F.NAMES)
	var g=fx.groups.get("lineupchange",{})
	ck(g.get("status")=="ready" and int(g.get("sourceFrames",0))==61 and g.get("missing",[]).is_empty() and g.get("extra",{}).get("inferMaterialLayers",[]).is_empty(),"actual original C3+materials, no inferred substitution")
	var tex=fx._material_texture("lineupchange")
	ck(tex!=null,"actual original atlas decoded")
	for id in F.NAMES:
		var p=F.source_activation(id,12,fx.describe(id,12));var old=[fx.issued_fx,fx.issued_sounds];var cues=[]
		var cb=func(s,phase,code):cues.append([s,phase,code])
		fx.action_cue.connect(cb)
		var caster=Vector2(440,240);var victim=Vector2(40,50)
		ck(fx.play_skill(id,caster,victim,12,p.pulses),"actual original activation preview "+id)
		ck(cues==[[id,"intone",901],[id,"attack",0]],"one original raw intone, audio phase, no fabricated hit stub "+id)
		ck(fx.issued_fx==old[0]+1 and fx.active.size()==1 and fx.active[0].source_group=="lineupchange" and fx.active[0].pos==caster and fx.active[0].anchor_kind=="caster","real native activation group only at current caster "+id)
		ck(fx.missing_audio_refs(id,12)==[F.SOUND[id]] and fx.issued_sounds==old[1],"actual missing exact source voice never borrowed "+id)
		fx._process(.55)
		ck(fx.active.size()==1 and fx.active[0].time>.5,"actual original group animated across source samples "+id)
		facts[id]={"source_caster":true,"source_c3":g.extra.sourceC3,"source_frames":g.sourceFrames,"sample_frames":g.frames,"sound_missing":F.SOUND[id],"independent_array_slots":arrays[id+":12"]}
		fx.action_cue.disconnect(cb);fx.retire_turn_fx()
	fx.free()
	print("GUARD_FORMATION_SOURCE_MEDIA ",JSON.stringify({"checks":n,"errors":errors,"facts":facts,"scope":"actual source route and activation atlas only; no claimed real formation or lifecycle timing"}))
	quit(0 if errors.is_empty() else 1)
