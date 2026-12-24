extends SceneTree
## Existing actual paid I/XII action records; no generated action or changed save.
const Native=preload("res://fx/native_pet_presentation.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const FX=preload("res://fx/skill_fx.gd")
var checks=0
var errors=[]
var outcomes={}
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("GHOST_CURSE_EARNED_MEDIA_FAIL ",label)
func _initialize():run.call_deferred()
func point(_id:String)->Vector2:return Vector2(100,100)
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=3:quit(2);return
	var f=FileAccess.open(str(a[2]),FileAccess.READ)
	if not f or f.get_length()>16777216:quit(2);return
	var obj=JSON.parse_string(f.get_as_text())
	if not obj is Dictionary or obj.is_empty():quit(2);return
	var fx=FX.new();root.add_child(fx);fx.setup(str(a[0]),str(a[1]));Native.install(fx,str(a[0]),{"300012":true})
	for key in obj:
		var row=obj[key];if not row is Dictionary or not row.get("snapshot") is Dictionary or not row.get("events") is Array:ck(false,"invalid receipt record");continue
		var snap=row.snapshot;var events=row.events;var looks={}
		for u in snap.get("units",[]):looks[u.id]=u.get("source_appearance","")
		var ci=-1
		for i in range(events.size()):
			if events[i].get("kind")=="cast" and events[i].get("skill")=="300012":
				ck(ci<0,"one legitimate cast only");ci=i
		if ci<0:ck(false,"no actual cast");continue
		var c=events[ci];var grade=Native.rank(c);var r=fx.describe("300012",grade)
		ck(int(key)==grade and Ranks.exact_route(c.get("source_route",{}),r),"paid grade own original source route "+str(key))
		var p=Plan.plan(events,ci,r.actions,point,point,looks,snap)
		var hits=events.slice(ci+1).filter(func(e):return e.get("kind")=="debuff" and e.get("skill")=="300012" and e.get("actor")==c.actor and e.get("refreshed",false))
		ck(not p.is_empty() and p.first_impact==1. and p.pulses[0].contacts.map(func(q):return q.id)==hits.map(func(e):return e.target) and p.effect_time.size()==hits.size(),"real enemy successful curse recipients, no new damage "+str(key))
		ck(hits.all(func(e):return Plan.ghost_curse_result(e) and Plan.support_label(e).begins_with("受野鬼直接攻击")) and not events.any(func(e):return e.get("skill")=="300012" and e.get("kind")=="damage"),"real scoped effect only no cast HP synthesis "+str(key))
		fx.clear_fx();var cues=[]
		var cb=func(id,phase,code):
			if id=="300012":cues.append([phase,code])
		fx.action_cue.connect(cb);var before=[fx.issued_fx,fx.issued_sounds]
		fx.play_skill("300012",point(c.actor),point(c.target),grade,p.get("pulses",[]))
		ck(cues==[["attack",611]],"actual own caster cue")
		fx._process(.99);ck(cues.size()==1,"no early source hit")
		fx._process(.02);ck(cues==([["attack",611],["hit",320]] if not hits.is_empty() else [["attack",611]]),"one real timed source cue")
		ck(before==[fx.issued_fx,fx.issued_sounds] and r.sounds.is_empty(),"missing original sample art / raw no sound no substitutes")
		fx.action_cue.disconnect(cb);outcomes[key]={"rank":grade,"target_count":hits.size(),"targets":hits.map(func(q):return q.target),"actual_pct":hits.map(func(q):return q.percent),"actual_turns":hits.map(func(q):return q.amount)}
	ck(outcomes.size()==2 and outcomes.has("1") and outcomes.has("12"),"both actual endpoints")
	fx.free();print("GHOST_CURSE_EARNED_MEDIA ",JSON.stringify({"checks":checks,"errors":errors,"outcomes":outcomes,"scope":"actual paid I/XII snapshots and original events, native timing/receiver/media boundaries only"}));quit(0 if errors.is_empty() else 1)
