extends "res://tests/school_injury_host.gd"
var presentation:Dictionary={}
var first_hits:=0
var ticks_missing:=0
var orig_cast:String=""
var initial_fx:=0
var initial_sound:=0
var joined_fx
func action(label:String,id:String,target:String)->bool:
	if id in ["400001","600003"]:
		joined_fx=ui.stage.sk_fx
		joined_fx.action_cue.connect(func(s,ph,_code):
			if s==id and ph=="hit":first_hits+=1)
		joined_fx.asset_missing.connect(func(s,field,key,_reason):
			if s=="400001" and field=="strEventEffect" and key=="beat_300":ticks_missing+=1)
		initial_fx=joined_fx.issued_fx;initial_sound=joined_fx.issued_sounds;orig_cast=id
	return super.action(label,id,target)
func ck(ok:bool,detail:String)->bool:
	var valid=super.ck(ok,detail)
	if not valid:return false
	if detail=="actual primary hit and source cost":
		var ar=ui.stage;var fx=ar.sk_fx;var live=ar.actors.hero1
		var q=fx._queue.filter(func(e):return str(e.id)=="400001" and e.ph=="hit")
		var good=super.ck(q.size()==1 and is_equal_approx(q[0].time,2.2) and q[0].impact.contacts.map(func(x):return x.id)==["enemy2"] and fx.issued_fx==initial_fx,"real tiger first actual enemy loss has exactly one original source beat, no early graphics")
		var own=ar.loaded.hero1 and live.has_source_action(380)
		good=super.ck((live.action=="source:380" and live.info().path.ends_with("/380.c3")) if own else ar.toast.contains("缺动作380"),"actual tiger instructor exact original own motion or explicit missing source") and good
		var state=Support.state(ui.sim.units.enemy2,"400001")
		good=super.ck("伤%d"%int(state.turns) in preload("res://fx/secondary_school.gd").support_status(ui.sim.units.enemy2) and ar.injury_event_ref.name=="beat_300" and ar.toast.contains("原内伤周期组缺"),"real earned injury status count and exact incomplete native periodic route") and good
		presentation={ "id":orig_cast,"caster_clip":live.info().path,"first_source":"beat_301","periodic_source":ar.injury_event_ref.name,"toast":ar.toast,"first_effect_s":q[0].time if q.size()==1 else -1}
		return good
	if detail=="actual three independent target turns including any immediate tick, no extra damage":
		return super.ck(first_hits==1,"three true injury ticks never replay original first hit")
	if detail=="real target damage heals lost own HP only":
		var ar=ui.stage;var fx=ar.sk_fx;var live=ar.actors.hero1;var actual=fx.active.filter(func(q):return q.skill_id=="600003")
		var good=super.ck(actual.size()==1 and actual[0].source_group=="bloodknife" and actual[0].pos==ar._chest("enemy2") and fx.issued_fx-initial_fx==1 and fx.issued_sounds-initial_sound==1 and fx.audio.last_ref.to_lower()=="sound/skill-xixue.wav","actual earned drink blade one source effect at true enemy and one original sound; own heal not a target")
		var own=ar.loaded.hero1 and live.has_source_action(401)
		good=super.ck((live.action=="source:401" and live.info().path.ends_with("/401.c3")) if own else ar.toast.contains("缺动作401"),"actual drink blade original native body motion or explicit missing") and good
		presentation={"id":orig_cast,"caster_clip":live.info().path,"true_source_groups":actual.map(func(q):return q.source_group),"sound":fx.audio.last_ref}
		return good
	if detail=="unsettled battle no original save mutation":
		if orig_cast=="400001":return super.ck(first_hits==1 and ticks_missing==3,"all three actual periodic events use only exact original absent beat_300; no fake sound or recast")
		return super.ck(first_hits==1,"actual drain has one hit presentation, not self heal")
	return valid
func done():
	presentation["first_hit_cues"]=first_hits;presentation["periodic_missing_calls"]=ticks_missing
	evidence["presentation"]=presentation
	super.done()
