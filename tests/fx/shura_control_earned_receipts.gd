extends SceneTree
## Verify actual captured legitimate action records in a lightweight process.
## The test never edits the source save, reruns a battle, or creates a game action.
const Native=preload("res://fx/native_pet_presentation.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const FX=preload("res://fx/skill_fx.gd")
const IDS={"300026":true,"300526":true,"300027":true,"300028":true,"300075":true,"300076":true}
var checks=0
var errors=[]
var seen={}
var actions=0
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("EARNED_CONTROL_MEDIA_FAIL ",label)
func _initialize():run.call_deferred()
func point(_dst:String)->Vector2:return Vector2(100,100)
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<3:quit(2);return
	var src=str(args[0]);var cache=str(args[1]);var fx=FX.new();root.add_child(fx);fx.setup(src,cache);Native.install(fx,src,IDS)
	for path in args.slice(2):
		var f=FileAccess.open(str(path),FileAccess.READ)
		if not f or f.get_length()>16777216:ck(false,"missing or oversized private receipt");continue
		var obj=JSON.parse_string(f.get_as_text())
		if not obj is Dictionary or obj.is_empty():ck(false,"empty private action log");continue
		for id in obj:
			var row=obj[id]
			if not IDS.has(id) or not row is Dictionary or not row.get("snapshot") is Dictionary or not row.get("events") is Array:ck(false,"invalid record shape");continue
			var snap:Dictionary=row.snapshot;var events:Array=row.events;var looks={}
			for u in snap.get("units",[]):looks[str(u.id)]=str(u.get("source_appearance",""))
			for ci in range(events.size()):
				var c=events[ci]
				if c.get("kind")!="cast" or c.get("skill")!=id:continue
				actions+=1;var g=Native.rank(c);var key=id+":"+str(g);var r=fx.describe(id,g)
				var stats=seen.get(key,{"count":0,"fresh":0,"retained":0,"resist":0});stats.count+=1
				ck(g>=1 and g<=12 and (not row.has("rank") or g==int(row.rank)) and Ranks.exact_route(c.get("source_route",{}),r),"exact actual paid source proof "+key)
				var p=Plan.plan(events,ci,r.get("actions",{}),point,point,looks,snap)
				ck(not p.is_empty() and p.get("first_impact",-1)==1. and p.get("motions",[])==[{"at":0.,"code":611}],"actual planned original timing "+key)
				var fresh=[];var retained=[];var resisted=[]
				for i in range(ci+1,events.size()):
					var ev=events[i]
					if ev.get("kind")=="cast":break
					if ev.get("skill")!=id or ev.get("actor")!=c.actor:continue
					if ev.get("kind")=="resist":resisted.append(ev.get("target"));continue
					if ev.get("kind")!=Plan.CONTROL_KINDS[id]:continue
					if ev.get("refreshed",false):fresh.append(str(ev.target))
					else:retained.append(i)
				ck(p.get("pulses",[]).size()==1 and p.pulses[0].contacts.map(func(q):return q.id)==fresh and p.get("retained_indices",[])==retained,"actual applied targets only; retained not a new hit "+key)
				ck(not fresh.any(func(dst):return dst in resisted) and p.get("effect_time",{}).size()==fresh.size()+retained.size(),"resisted units never get contact and one label per actual outcome "+key)
				if p.is_empty():continue
				# Real original route is scheduled into the actual FX engine,
				# but the sample's missing original art remains unavailable.
				fx.clear_fx();var cues=[]
				var cue=func(s,phase,code):
					if s==id:cues.append([phase,code])
				fx.action_cue.connect(cue)
				var before=[fx.issued_fx,fx.issued_sounds]
				fx.play_skill(id,point(c.actor),point(c.target),g,p.pulses)
				ck(cues==[["attack",611]],"actual caster source cue "+key)
				fx._process(.99);ck(cues.size()==1,"no early original hit "+key)
				fx._process(.02);ck(cues==([["attack",611],["hit",320]] if not fresh.is_empty() else [["attack",611]]),"actual successful hit cue only "+key)
				if r.groups.all(func(q):return not fx.groups.get(q.name,{}).has("src")) and fx.missing_audio_refs(id,g).size()==r.sounds.size():
					ck(before==[fx.issued_fx,fx.issued_sounds],"missing native sample groups/audio remain absent "+key)
				fx.action_cue.disconnect(cue)
				stats.fresh+=fresh.size();stats.retained+=retained.size();stats.resist+=resisted.size();seen[key]=stats
	ck(actions>0,"at least one actual action accepted")
	fx.free();print("EARNED_CONTROL_MEDIA ",JSON.stringify({"checks":checks,"errors":errors,"actions":actions,"actual_rows":seen,"scope":"actual saved legal battle receipts; exact source timing and targets; no cold reload or simulated action"}));quit(0 if errors.is_empty() else 1)
