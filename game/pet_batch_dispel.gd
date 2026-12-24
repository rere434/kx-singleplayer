extends RefCounted
## Remove only known temporary positive layers through the existing source
## consumers. Do not delete a bag, passive acquisition, item effect, paid order,
## negative state, health/MP expenditure or an unknown original status.
const C=preload("res://game/pet_batch_art_contract.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const Cap=preload("res://game/school_vital_layers.gd")
const Acc=preload("res://game/school_accuracy.gd")
const Dual=preload("res://game/school_combat_dual_attributes.gd")
const Demon=preload("res://game/school_immortal_demon.gd")
const Arrays=preload("res://game/school_shushan_arrays.gd")
const School=preload("res://game/school_support.gd")
const SIMPLE=["200007","200024","200083"]
static func removable(u:Dictionary)->Array:
	if int(u.get("hp",0))<=0:return []
	var out=[]
	for id in C.POSITIVE:
		if not E.state(u,id).is_empty():out.append(id)
	for id in Cap.ALL:
		if id not in Cap.NEGATIVE and Cap.states(u).has(id) and Cap.can_apply(u,id) and not Cap.plan(u,"max_hp",Cap.states(u)).is_empty() and not Cap.plan(u,"max_mp",Cap.states(u)).is_empty():out.append(id)
	for id in Acc.ALL:
		if id not in Acc.NEGATIVE and id!=Demon.ID and not Acc.state(u,id).is_empty():out.append(id)
	if not Dual.state(u,Dual.POS).is_empty():out.append(Dual.POS)
	if not Demon.state(u).is_empty():out.append(Demon.ID)
	for id in SIMPLE:
		var v=School.state(u,id)
		if not v.is_empty() and int(v.get("percent",0))>0:out.append(id)
	if int(u.get("penglai_guardians",0))>0:out.append("200005")
	if int(u.get("formation",0))>0:
		var array=Arrays.active(u)
		if not array.is_empty():out.append(str(array.skill))
		elif not u.has(Arrays.STATE):out.append("100001") # supported legacy formation
	return out
static func remove_known(u:Dictionary)->Array:
	var actual=[]
	for id in removable(u):
		if id in C.POSITIVE:
			if E.remove(u,id):actual.append(id)
		elif id in Cap.ALL:
			if Cap.remove(u,id):actual.append(id)
		elif id in Acc.ALL and id!=Demon.ID:
			if Acc.remove(u,id):actual.append(id)
		elif id==Dual.POS:
			if Dual.remove(u,id):actual.append(id)
		elif id==Demon.ID:
			Demon.clear(u)
			if not Acc.states(u).has(id):actual.append(id)
		elif id in SIMPLE:
			if u.get(School.SKEY,{}) is Dictionary and u[School.SKEY].erase(id):
				if u[School.SKEY].is_empty():u.erase(School.SKEY)
				actual.append(id)
		elif id=="200005":
			u.erase("penglai_guardians");u.erase("penglai_guardians_pct");actual.append(id)
		elif id in Arrays.ALL_IDS:
			Arrays.clear(u)
			if not u.has(Arrays.STATE):actual.append(id)
		elif id=="100001" and not u.has(Arrays.STATE):
			u.formation=0;u.erase("formation_rate");actual.append(id)
	return actual
