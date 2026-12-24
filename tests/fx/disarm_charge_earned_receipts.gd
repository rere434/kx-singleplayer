extends SceneTree
## Real pre-action snapshots/events from the existing earned host, no simulated battle.
const Native=preload("res://fx/native_pet_presentation.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const FX=preload("res://fx/skill_fx.gd")
const IDS={"300005":true,"400020":true}
var checks=0
var errors=[]
var actions={}
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("DISARM_CHARGE_EARNED_FAIL ",label)
func _initialize():run.call_deferred()
func point(_id:String)->Vector2:return Vector2(100,100)
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()<3:quit(2);return
	var src=str(a[0]);var fx=FX.new();root.add_child(fx);fx.setup(src,str(a[1]));Native.install(fx,src,IDS)
	for path in a.slice(2):
		var f=FileAccess.open(str(path),FileAccess.READ)
		if not f or f.get_length()>16777216:ck(false,"missing/oversized private record");continue
		var data=JSON.parse_string(f.get_as_text())
		if not data is Dictionary or data.is_empty():ck(false,"no original actions");continue
		for key in data:
			var row=data[key]
			if not row is Dictionary or not row.get("snapshot") is Dictionary or not row.get("events") is Array:ck(false,"bad receipt shape");continue
			var snap:Dictionary=row.snapshot;var evs:Array=row.events;var looks={}
			for u in snap.get("units",[]):looks[str(u.id)]=str(u.get("source_appearance",""))
			var cast=[]
			for i in range(evs.size()):
				if evs[i].get("kind")=="cast" and IDS.has(str(evs[i].get("skill",""))):cast.append(i)
			if not cast.size()==1:ck(false,"need one actual native ID per record "+str(key));continue
			var ci=cast[0];var c=evs[ci];var id=str(c.skill);var grade=Native.rank(c);var r=fx.describe(id,grade)
			var key_=id+":"+str(grade)+(":"+str(c.get("phase","")) if id=="400020" else "")
			if actions.has(key_):ck(false,"duplicated actual action proof "+key_);continue
			var p=Plan.plan(evs,ci,r.get("actions",{}),point,point,looks,snap)
			var before=[fx.issued_fx,fx.issued_sounds]
			var cues=[]
			var cue=func(s,phase,code):
				if s==id:cues.append([phase,code])
			fx.clear_fx();fx.action_cue.connect(cue)
			if id=="300005":
				var success=evs.slice(ci+1).filter(func(x):return x.get("kind")=="debuff" and x.get("skill")==id and x.get("actor")==c.actor and x.get("refreshed",false))
				ck(grade>=1 and grade<=12 and Ranks.exact_route(c.get("source_route",{}),r),"real original disarm route "+key_)
				ck(not p.is_empty() and p.first_impact==1. and p.pulses[0].contacts.map(func(x):return x.id)==success.map(func(x):return x.target),"real paid disarm selected target contacts "+key_)
				ck(not evs.any(func(x):return x.get("kind")=="damage" and x.get("skill")==id),"disarm not fabricated HP loss "+key_)
				fx.play_skill(id,point(c.actor),point(c.target),grade,p.get("pulses",[]));ck(cues==[["attack",611]],"own 611 begins")
				fx._process(.99);ck(cues.size()==1,"no premature hit")
				fx._process(.02);ck(cues==([["attack",611],["hit",320]] if not success.is_empty() else [["attack",611]]),"one actual hit cue")
				actions[key_]={"fresh_targets":success.map(func(x):return x.target)}
			elif c.get("phase")=="charge":
				var actual=evs.slice(ci+1).filter(func(x):return x.get("kind")=="charge" and x.get("skill")==id)
				ck(grade>=1 and grade<=12 and Ranks.exact_route(c.get("source_route",{}),r),"real charged rank source "+key_)
				ck(actual.size()==1 and Plan.charge_result(actual[0]) and not p.is_empty() and p.first_impact==0. and p.pulses[0].contacts.map(func(x):return x.id)==[c.actor],"actual self charge no attack victim "+key_)
				fx.play_skill(id,point(c.actor),point(c.target),grade,p.get("pulses",[]))
				ck(cues==[["intone",613],["attack",613],["hit",320]],"only actual self original charge cues")
				actions[key_]={"target":c.actor,"actual_rank":grade}
			elif c.get("phase")=="release":
				var res=Plan.release_effect_time(evs,ci,looks,snap)
				ck(not c.has("source_route") and p.is_empty() and res.size()==1 and res.values()[0]==.15,"actual spent grade release has only numeric result "+key_)
				if res.size()==1:
					var hit=evs[res.keys()[0]]
					ck(hit.rank==grade and hit.target==c.target and hit.amount>0,"actual release HP receipt "+key_)
					actions[key_]={"target":hit.target,"actual_loss":int(hit.amount)}
				ck(cues.is_empty() and fx._queue.is_empty(),"release never replays charge cues")
			else:ck(false,"unknown actual charge phase")
			# All these exact group/voice references are absent from current sample.
			if r.groups.all(func(q):return not fx.groups.get(q.name,{}).has("src")) and fx.missing_audio_refs(id,grade).size()==r.sounds.size():ck(before==[fx.issued_fx,fx.issued_sounds],"no substituted art or voice "+key_)
			fx.action_cue.disconnect(cue)
	ck(not actions.is_empty(),"at least one real receipt verified")
	fx.free();print("EARNED_DISARM_CHARGE_MEDIA ",JSON.stringify({"checks":checks,"errors":errors,"actions":actions,"scope":"real saved paid action receipts, source timing only where proven; original release unverified, numeric-only"}));quit(0 if errors.is_empty() else 1)
