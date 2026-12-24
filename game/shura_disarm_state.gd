extends RefCounted
## A single original outgoing-damage curse per receiving body. No direct hit,
## no additive stacking, no later replay against a different receiver.
const Branch=preload("res://game/trio_branch_lessons.gd")
const Resist=preload("res://game/control_resistance_bridge.gd")
const ID="300005"
static func proof(u:Dictionary)->Dictionary:
	var p=u.get("huabing_proof",{})
	return p if p is Dictionary and int(u.get("huabing",0))>0 and Branch.proof_for_receiver(p,u) else {}
static func active(u:Dictionary)->bool:
	return int(u.get("huabing",0))>0 and (not u.has("huabing_proof") or not proof(u).is_empty())
static func clear(u:Dictionary):
	if u.has("huabing"):u.huabing=0
	u.erase("huabing_pct");u.erase("huabing_proof")
static func age(u:Dictionary):
	if not active(u):clear(u);return
	u.huabing-=1
	if int(u.huabing)<=0:clear(u)
static func outgoing(u:Dictionary,damage:int)->int:
	return roundi(damage*(1.-.01*int(u.get("huabing_pct",10)))) if active(u) else damage
static func cast(sim,e:Array,u:Dictionary,target:String,legal:Array,sk:Dictionary):
	var picks=[target];var tier=int(sk.get("rank",1))
	for uid in legal:
		if uid!=target and picks.size()<int(sk.get("targets",2)):picks.append(uid)
	e[-1].merge(Branch.control_actor_proof(u,tier),true)
	e[-1].merge({"disarm_targets":picks.duplicate(),"target_count":picks.size(),"target_body":str(sim.units[target].get("source_appearance",""))},true)
	for uid in picks:
		var v=sim.units[uid]
		if Resist.school_negative(sim,e,u,v,ID):
			e[-1].merge(Branch.control_actor_proof(u,tier),true)
			e[-1].merge({"target_body":str(v.get("source_appearance","")),"attempt_rank":tier},true)
			continue
		var changed=bool(sk.get("refresh_curse",true)) or not active(v)
		if changed:
			v.huabing=int(sk.get("turns",2));v.huabing_pct=int(sk.get("percent",10))
			v.huabing_proof=Branch.control_state_proof(u,v,ID,sk)
			# Only genuine parsed source carries the media group. Old explicit
			# fixture rows retain compatibility but do not invent native media.
		var p=proof(v)
		sim._ev(e,"debuff",u.id,uid,ID,int(v.huabing))
		e[-1].merge({"stat":"outgoing_damage","percent":int(v.huabing_pct),"attempt_rank":tier,"refreshed":changed},true)
		e[-1].merge(p,true)
		e[-1].merge({"source_status_group":p.get("status_group","NULL"),"source_event_group":p.get("tick_group","NULL")},true)
