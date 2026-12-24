extends SceneTree
## Read the mechanism seat's private actually earned action snapshots/events.
## No generated action, edited save, repeated battle or claim of original server.
const C=preload("res://fx/immortal_compound_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const FX=preload("res://fx/skill_fx.gd")
var n=0;var errors=[];var outcomes={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("IMMORTAL_COMPOUND_EARNED_FAIL ",msg)
func _initialize():run.call_deferred()
func point(_id:String)->Vector2:return Vector2(100,110)
func true_stat_changes(id:String,e:Dictionary,before:Dictionary)->bool:
	# Further actual evidence, not a recreation of damage from the source.
	if id=="300101":return true
	var q=e.get("attribute_changes",{})
	if not q is Dictionary:return false
	for key in (["atk","def"] if id=="300102" else ["max_hp","max_mp"]):
		var r=q.get(key,{})
		if not r is Dictionary or not r.has("base") or not r.has("delta"):return false
		if id=="300102":
			if r.get("before")!=before.get(key) or int(r.get("after",-1))!=int(r.base)+int(r.delta) or int(r.delta)>0:return false
		else:
			var current="hp" if key=="max_hp" else "mp"
			if r.get("before_max")!=before.get(key) or r.get("before_current")!=before.get(current) or int(r.get("after_max",-1))!=int(r.base)+int(r.get("absolute",0))+int(r.delta) or int(r.get("after_current",-1))!=mini(int(r.before_current),int(r.after_max)):return false
	return true
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=4:quit(2);return
	var f=FileAccess.open(str(a[2]),FileAccess.READ)
	if not f or f.get_length()>16777216 or FileAccess.get_sha256(str(a[2]))!=a[3]:quit(2);return
	var obj=JSON.parse_string(f.get_as_text())
	if not obj is Dictionary or obj.is_empty():quit(2);return
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"local original media cache")
	Native.install(fx,a[0],C.NAMES);fx.audio.watch_retirement()
	var ranks={}
	for key in obj:
		var row=obj[key]
		if not row is Dictionary or not row.get("snapshot") is Dictionary or not row.get("events") is Array:ck(false,"invalid exact receipt "+str(key));continue
		var snap=row.snapshot;var events=row.events;var looks={};var ci=-1
		for u in snap.get("units",[]):looks[u.id]=u.get("source_appearance","")
		for i in events.size():
			if events[i].get("kind")=="cast" and C.NAMES.has(str(events[i].get("skill",""))):
				ck(ci<0,"one actual compound cast per input receipt");ci=i
		if ci<0:ck(false,"missing actual learned compound cast");continue
		var c=events[ci];var id=str(c.skill);var grade=Native.rank(c);var exact=fx.describe(id,grade)
		ck(C.original(id,grade,exact) and Ranks.exact_route(c.get("source_route",{}),exact),"actual current original grade "+str(key))
		var paid=C.cast_valid(snap,looks,c)
		ck(paid,"actual GP−500/MP/owner/rank exactly verified "+str(key))
		var p=C.plan(snap,looks,events,ci,point,point)
		ck(not p.is_empty(),"real target/state/identity and retained/resist proof "+str(key))
		if p.is_empty():continue
		var results=events.slice(ci+1).filter(func(e):return e.get("skill")==id and e.get("kind") in ["debuff","resist"])
		var fresh=results.filter(func(e):return e.get("kind")=="debuff" and e.get("refreshed",false))
		ck(p.labels.size()==results.size() and results.size()==c.target_count and p.pulses.size()==1 and p.pulses[0].contacts.map(func(r):return r.id)==fresh.map(func(r):return r.target),"one combined state/result per true chosen enemy, only fresh contacts")
		ck(not events.any(func(e):return e.get("skill")==id and e.get("kind") in ["damage","defeat"]),"no direct HP harm event fabricated for either attribute")
		ck(fresh.all(func(e):return C.stats_match(id,grade,e.compound_stats) and e.percent==-C.PCTS[id][grade-1] and e.amount==3),"both actual correct attributes; exact original three turns")
		for actual in fresh:
			var prior=snap.units.filter(func(u):return u.id==actual.target)
			ck(prior.size()==1 and true_stat_changes(id,actual,prior[0]),"actual observed pre/post stat/cap receipt reconciled "+id)
		fx.retire_turn_fx();var cues=[]
		var cb=func(s,phase,code):
			if s==id:cues.append([phase,code])
		fx.action_cue.connect(cb);var before=[fx.issued_fx,fx.issued_sounds]
		fx.play_skill(id,point(c.actor),point(c.target),grade,p.pulses)
		ck(cues==[["attack",612]] and fx.issued_sounds==before[1]+1 and fx.audio.last_ref.to_lower()=="sound/tskill-magic.wav","one actual source sound request at native cast")
		fx._process(1.79);ck(cues.size()==1,"no premature hit")
		fx._process(.02);ck(cues==([["attack",612],[ "hit",320]] if not fresh.is_empty() else [["attack",612]]),"one native source impact, never two per pair of attributes")
		if exact.groups.all(func(x):return not fx.groups.get(x.name,{}).has("src")):ck(fx.issued_fx==before[0],"actual missing groups never substituted")
		fx.action_cue.disconnect(cb)
		var actual_key=id+":"+str(grade)
		ck(not ranks.has(actual_key),"independent actual end-grade action "+actual_key)
		ranks[actual_key]=true
		outcomes[actual_key]={"receipt":str(key),"actual_targets":results.map(func(e):return e.target),"refreshed":fresh.map(func(e):return e.target),"actual_pct":fresh.map(func(e):return e.percent),"motion_codes":cues,"sound_requests":fx.issued_sounds-before[1],"source_body":c.source_body,"gp_before":c.gp_before,"gp_after":c.gp_after,"mp":c.amount}
	ck(not outcomes.is_empty() and outcomes.size()==obj.size(),"all provided actual independent action records verified")
	var refs=fx.audio.retirement_probes();refs.append_array(fx.audio._streams.values().map(func(v):return weakref(v)))
	fx.retire_turn_fx();fx.audio.shutdown();fx.free()
	var t0=Time.get_ticks_msec()
	while refs.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()-t0<3000:await process_frame
	ck(not refs.any(func(w):return w.get_ref()!=null),"native playback resources retire")
	print("IMMORTAL_COMPOUND_EARNED_RECEIPTS ",JSON.stringify({"checks":n,"errors":errors,"outcomes":outcomes,"scope":"actual provided paid cast receipts; no repeated progression, native media only"}));quit(0 if errors.is_empty() else 1)
