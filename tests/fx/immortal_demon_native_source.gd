extends SceneTree
## Actual source 600004 media; not a learned skill or original server rule.
const D=preload("res://fx/immortal_demon_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("DEMON_SOURCE_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2:quit(2);return
	var routes=N.routes_from_source(a[0],D.NAMES);var states=S._match_status_rows(a[0],D.source_status_specs())
	ck(routes.size()==13 and routes.has(D.ID+":89"),"12 original ordinary rows, separate 89 not admitted")
	ck(states.size()==12,"12 exact original persistent-group and NULL event rows")
	for grade in range(1,13):
		var key=D.ID+":"+str(grade);var r=routes.get(key,{})
		ck(D.original(grade,r) and r==routes[D.ID+":1"],"original same exact per-rank route "+key)
		var p=D.source_activation(grade,r)
		ck(p.get("motions")==[{"code":401,"at":0.}] and p.get("pulses")==[{"contacts":[]}] and p.get("state_group")==D.STATE and p.get("state_event_group")=="NULL","no dormant 901 or self-hit 320, original only")
		ck(states[key]==[D.ID+"%02d"%grade,D.STATE,"NULL","4"],"actual original status source row independent of gameplay mode")
		var wrong=r.duplicate(true);wrong.actions.bHasIntone="1";ck(D.source_activation(grade,wrong).is_empty(),"do not activate latent intone")
		wrong=r.duplicate(true);wrong.sounds.attack="sound/unrelated.wav";ck(D.source_activation(grade,wrong).is_empty(),"do not borrow true other skill voice")
		wrong=r.duplicate(true);wrong.groups.append({"field":"strHitEffect","phase":"hit","anchor":"target","name":"unrelated"});ck(D.source_activation(grade,wrong).is_empty(),"no invented own damage")
	ck(not D.original(89,routes[D.ID+":89"]),"non-tree actual rank89 rejected")
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"external original cache, no rendered substitute")
	N.install(fx,a[0],D.NAMES)
	var p=D.source_activation(12,fx.describe(D.ID,12));var cues=[];fx.action_cue.connect(func(id,phase,code):cues.append([id,phase,code]))
	var before=[fx.issued_fx,fx.issued_sounds]
	fx.play_skill(D.ID,Vector2(70,90),Vector2(70,90),12,p.pulses);fx._process(.25)
	ck(cues==[[D.ID,"attack",401]],"only actual original native 401 cue/no fake own hit")
	ck(fx.issued_fx==before[0] and fx.issued_sounds==before[1] and fx.missing_audio_refs(D.ID,12)==[D.SOUND],"current original group/WAV absent, remain silent")
	fx.retire_turn_fx();fx.free()
	print("DEMON_NATIVE_SOURCE ",JSON.stringify({"checks":n,"errors":errors,"scope":"actual source ordinary route/status rows, controlled missing original media preview; not actual learned game"}))
	quit(0 if errors.is_empty() else 1)
