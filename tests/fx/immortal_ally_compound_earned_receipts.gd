extends SceneTree
## Actual provided source-mode paid action receipts, no new battle or altered save.
const C=preload("res://fx/immortal_ally_compound_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const FX=preload("res://fx/skill_fx.gd")
var n=0;var errors=[];var outcomes={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("ALLY_COMPOUND_EARNED_FAIL ",msg)
func _initialize():run.call_deferred()
func point(_id:String)->Vector2:return Vector2(90,80)
func actual_stats(id:String,e:Dictionary,before:Dictionary)->bool:
	if id=="200113":return true
	var q=e.get("attribute_changes",{})
	if not q is Dictionary:return false
	for k in ["atk","def"]:
		var r=q.get(k,{})
		if not r is Dictionary or not r.has("base") or not r.has("delta") or r.get("before")!=before.get(k) or int(r.get("after",-1))!=int(r.base)+int(r.delta) or int(r.delta)<0:return false
	return true
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=4:quit(2);return
	var f=FileAccess.open(str(a[2]),FileAccess.READ)
	if not f or f.get_length()>16777216 or FileAccess.get_sha256(str(a[2]))!=a[3]:quit(2);return
	var obj=JSON.parse_string(f.get_as_text())
	if not obj is Dictionary or obj.is_empty():quit(2);return
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"actual local audio/source cache")
	Native.install(fx,a[0],C.NAMES);fx.audio.watch_retirement()
	for key in obj:
		var row=obj[key]
		if not row is Dictionary or not row.get("snapshot") is Dictionary or not row.get("events") is Array:ck(false,"invalid actual record "+str(key));continue
		var snap=row.snapshot;var events=row.events;var looks={};var ci=-1
		for u in snap.get("units",[]):looks[u.id]=u.get("source_appearance","")
		for i in events.size():
			if events[i].get("kind")=="cast" and C.NAMES.has(str(events[i].get("skill",""))):
				ck(ci<0,"one actual ally compound cast");ci=i
		if ci<0:ck(false,"no actual paid ally compound cast");continue
		var c=events[ci];var id=str(c.skill);var grade=Native.rank(c);var mode=str(c.get("source_mode",""));var exact=fx.describe(id,grade);var w=C.profile(id,grade,mode)
		ck(C.original(id,exact) and Ranks.exact_route(c.get("source_route",{}),exact),"actual precise source route "+str(key))
		ck(C.cast_valid(snap,looks,c) and not w.is_empty(),"actual own mode/MP/GP including I1000 distinct cost "+str(key))
		var p=C.plan(snap,looks,events,ci,point,point)
		ck(not p.is_empty(),"real ally/actual mode/two positive attributes "+str(key))
		if p.is_empty():continue
		var results=events.slice(ci+1).filter(func(e):return e.get("skill")==id and e.get("kind") in ["buff","resist"])
		var fresh=results.filter(func(e):return e.get("kind")=="buff" and e.get("refreshed",false))
		ck(p.labels.size()==results.size() and results.size()==c.target_count and p.pulses.size()==1 and p.pulses[0].contacts.map(func(x):return x.id)==fresh.map(func(x):return x.target),"actual ally results and only fresh contacts")
		ck(fresh.all(func(e):return C.stats_match(w.stats,e.compound_stats) and int(e.percent)==w.percent and e.source_mode==mode and int(e.amount)==3 and e.source_status_group=="NULL" and e.source_event_group=="NULL"),"both real state fields and three-turn original NULL media")
		ck(not events.any(func(e):return e.get("skill")==id and e.get("kind") in ["damage","defeat"]),"no synthesized direct damage by positive compound")
		for actual in fresh:
			var prior=snap.units.filter(func(u):return u.id==actual.target)
			ck(prior.size()==1 and prior[0].side=="ally" and actual_stats(id,actual,prior[0]),"actual true ally and observed attack/defense pre/post reconciled")
		fx.retire_turn_fx();var cues=[]
		var cb=func(s,phase,code):
			if s==id:cues.append([phase,code])
		fx.action_cue.connect(cb);var before=[fx.issued_fx,fx.issued_sounds]
		fx.play_skill(id,point(c.actor),point(c.target),grade,p.pulses)
		ck(cues==[["intone",902],["attack",612]] and fx.issued_sounds==before[1]+1 and fx.audio.last_ref.to_lower()=="sound/tskill-magic.wav","one actual native WAV request and original start cues")
		fx._process(1.79);ck(cues.size()==2,"no premature original hit")
		fx._process(.02);ck(cues==([["intone",902],["attack",612],["hit",320]] if not fresh.is_empty() else [["intone",902],["attack",612]]),"one native hit cue for all true allies")
		ck(fx.issued_fx==before[0],"original NULL stage/state not filled with unrelated graphics")
		fx.action_cue.disconnect(cb)
		var name=id+":"+str(grade)+":"+mode
		ck(not outcomes.has(name),"one independently paid end-grade actual action")
		outcomes[name]={"actual_targets":results.map(func(e):return e.target),"refreshed":fresh.map(func(e):return e.target),"actual_pct":fresh.map(func(e):return e.percent),"gp_before":c.gp_before,"gp_after":c.gp_after,"gp_cost":c.gp_cost,"mp":c.amount,"own_body":c.source_body,"native_cues":cues,"sound_requests":fx.issued_sounds-before[1]}
	ck(not outcomes.is_empty() and outcomes.size()==obj.size(),"each provided true action verified")
	var probes=fx.audio.retirement_probes();probes.append_array(fx.audio._streams.values().map(func(v):return weakref(v)))
	fx.retire_turn_fx();fx.audio.shutdown();fx.free()
	var t0=Time.get_ticks_msec()
	while probes.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()-t0<3000:await process_frame
	ck(not probes.any(func(w):return w.get_ref()!=null),"actual original media retires")
	print("ALLY_COMPOUND_EARNED_RECEIPTS ",JSON.stringify({"checks":n,"errors":errors,"outcomes":outcomes,"scope":"real paid external source snapshots; no repeated fight; current mode receipts only"}))
	quit(0 if errors.is_empty() else 1)
