extends RefCounted
const P=preload("res://game/pet_core_counter_proof.gd")
const OLD=preload("res://game/pet_book_counter.gd")
const LEG=preload("res://game/school_counter.gd")
## An admitted Dao response owns the entire choice, including a later 30% miss. No second 20%/generic roll.
static func answer(sim,e:Array,u:Dictionary,v:Dictionary,first:int)->bool:
	if not P.has_skill(v,P.RESPONSE) or u.get("side")!="enemy" or sim.actor!=u.get("id") or not is_same(sim.units.get(v.id),v) or not is_same(sim.units.get(u.id),u):return false
	if first<0 or first>=e.size() or int(u.get("hp",0))<=0 or not OLD.alive_uncontrolled(v) or u.get(LEG.MELEE)!=true:return false
	var hit=false;var f=v[P.FLAG]
	for x in e.slice(first):
		if x.get("kind")=="dao_counter_contact" and x.get("uid")==f.uid:return true
		if x.get("kind") in ["defeat","revive"] and x.get("target") in [v.id,u.id]:return false
		if x.get("kind")=="damage" and x.get("skill")=="attack" and x.get("actor")==u.id and x.get("target")==v.id and x.get("amount",0)>0:hit=true
	if not hit:return false
	var interval=int(sim.round_no) if f.policy.first_window=="round" else 0
	var st=sim.core_counter_contacts.get(f.uid,{})
	if st.get("interval",-1)!=interval:st={"interval":interval,"count":0}
	st.count+=1;sim.core_counter_contacts[f.uid]=st
	var chance=100 if st.count==1 else 30
	sim._ev(e,"dao_counter_contact",v.id,u.id,P.RESPONSE,0);var audit:Dictionary=e[-1]
	audit.merge({"uid":f.uid,"pet_key":f.key,"dao_rank":f.rank,"round":sim.round_no,"sequence":st.count,"chance":chance,"draw":0,"triggered":false,"window":f.policy.first_window})
	var blocked=LEG.immune(u)
	if blocked!="":
		audit.blocked=blocked;sim._ev(e,"counter_immune",u.id,v.id,blocked,0);e[-1].counter_skill=P.RESPONSE;return true
	if chance<100:
		audit.draw=sim.rng.randi_range(1,100)
		if audit.draw>chance:return true
	audit.triggered=true
	var amount=maxi(1,roundi(sim._damage(v,u,1.)*.01*int(f.policy.damage_pct)))
	sim._ev(e,"counter_attack",v.id,u.id,P.RESPONSE,0)
	e[-1].merge({"uid":f.uid,"source_body":v.get("source_appearance",""),"target_body":u.get("source_appearance",""),"round":sim.round_no,"local_damage_pct":int(f.policy.damage_pct),"dao_rank":f.rank})
	var at=e.size();sim._apply(e,v,u,P.RESPONSE,amount)
	for i in range(at,e.size()):
		if e[i].get("kind")=="damage" and e[i].get("skill")==P.RESPONSE:e[i].phase="dao_counter";e[i].source_pet_uid=f.uid
	return true
