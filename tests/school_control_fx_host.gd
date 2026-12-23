extends "res://tests/school_control_host.gd"
const Visual=preload("res://fx/secondary_school.gd")
var source_cues_by_id={}
var motions:Array=[]
var source_details={}
var captured:bool=false
var immediate_forced:Array=[]
func action(label:String,id:String,target:String)->bool:
	if id in [Seal.STONE,Seal.CONFUSE] and not captured:
		var stage=ui.stage
		captured=true;stage.confusion_motion.connect(func(who,dst,clip):motions.append([who,dst,clip]))
		stage.sk_fx.action_cue.connect(func(s,ph,_clip):
			if s in [Seal.STONE,Seal.CONFUSE] and ph=="hit":source_cues_by_id[s]=int(source_cues_by_id.get(s,0))+1)
	var before={}
	if id==Seal.CONFUSE:
		for k in ["enemy1","enemy2"]:before[k]=int(ui.sim.units[k].hp)
	var applied=super.action(label,id,target)
	if applied and id==Seal.CONFUSE:
		for k in before:
			var loss=before[k]-int(ui.sim.units[k].hp)
			if loss>0:immediate_forced.append({"actor":"enemy2" if k=="enemy1" else "enemy1","target":k,"amount":loss})
	return applied
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail in ["real selected source stone cost, two independently affected, no fabricated damage","actual selected source confusion spell"]:
		var id=Seal.STONE if detail.begins_with("real selected") else Seal.CONFUSE
		var ar=ui.stage;var fx=ar.sk_fx;var q=fx._queue.filter(func(x):return str(x.id)==id and x.ph=="hit")
		var actual_contacts=[]
		if q.size()==1:actual_contacts=q[0].impact.contacts.map(func(x):return x.id);actual_contacts.sort()
		var actual=ui.sim.units.values().filter(func(u):return u.side=="enemy" and not Seal.state(u,id).is_empty()).map(func(u):return u.id);actual.sort()
		good=super.ck(q.size()==1 and is_equal_approx(q[0].time,1.) and actual_contacts==["enemy1","enemy2"] and not actual.is_empty(),"truthful original one-second contact on independently controlled real enemies "+id)
		var own=ar.loaded.hero1 and ar.actors.hero1.has_source_action(611)
		good=super.ck((ar.actors.hero1.action=="source:611" if own else ar.toast.contains("缺动作611")) and ar.toast.contains("缺3组原演出") and ar.toast.contains("缺原音") and ar.toast.contains("缺原持续状态组"),"original exact motion supported or explicitly unavailable; source gaps visible "+id) and good
		good=super.ck(actual.all(func(k):return Visual.control_states(ui.sim.units[k]).has(id)) and ar.control_refs[id].name=="magic_"+id+"_sta","real status turns use verified separate original status group "+id) and good
		source_details[id]={"actual_contact":actual_contacts,"snapshot_still_affected":actual,"toast":ar.toast}
		return good
	if detail=="four total actual skipped native turns without fake HP loss":
		return super.ck(ui.sim.units.values().all(func(u):return not Visual.control_states(u).has(Seal.STONE)),"actual four skips expire original stone state")
	if detail=="actual wild enemies attack one another during controlled turns, no item or escape reinterpretation":
		return super.ck(ui.sim.units.values().all(func(u):return not Visual.control_states(u).has(Seal.CONFUSE)),"actual forced turns expire original confusion state")
	if detail=="unsettled encounter returns, no real save mutation":
		var receipts=evidence.get("forced_damage_receipts",[]).duplicate(true)
		# The base host starts collecting events only AFTER the spell action.
		# A real immediate forced action occurs within that first cast. With
		# own_side and include_self=false and exactly two original enemies,
		# the actual HP loss identifies the other monster and its receiver.
		receipts.append_array(immediate_forced)
		var observed=motions.map(func(x):return x[0]+":"+x[1])
		var actual=receipts.map(func(x):return x.actor+":"+x.target)
		# Timing receipt order may differ when independent earlier action callbacks
		# share a frame; compare multiplicity and original body clip, not fake hits.
		observed.sort();actual.sort()
		good=super.ck(receipts.reduce(func(n,h):return n+int(h.amount),0)==int(evidence.enemy_total_loss) and observed==actual and motions.size()==4 and motions.all(func(x):return x[2].ends_with("/401.c3") and x[2].begins_with("c3/monster/")),"exact four forced actions, each its own actual original monster 401 (no replacement caster)") and good
		good=super.ck(source_cues_by_id=={Seal.STONE:1,Seal.CONFUSE:1},"no false repeat of original control spell hit on later skip/forced actions") and good
		return good
	return true
func done():
	evidence["immediate_forced_from_actual_hp"]=immediate_forced;evidence["source_presentation"]=source_details;evidence["actual_forced_motion"]=motions;evidence["native_hit_cues"]=source_cues_by_id
	super.done()
