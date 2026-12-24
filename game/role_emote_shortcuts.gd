extends RefCounted
## Local per-character preference only; never a combat entitlement or source skill.
const Role=preload("res://game/role_creation.gd")
const Pet=preload("res://game/individual_stroll_shortcut.gd")
const Skill=preload("res://game/learned_skill_shortcut.gd")
const KEY="local_field_action_keys_v1"
static func owner(p:Dictionary)->String:
	var r=Role.get_role(p)
	return "" if r.is_empty() else "%s/%s/%d"%[r.name,r.avatar,int(r.school_id)]
static func reserved(p:Dictionary,n:int)->bool:
	return n==8 and int(Role.get_role(p).get("school_id",0))==1
static func state(p:Dictionary)->Dictionary:
	var id=owner(p)
	if id=="":return {"ok":false}
	if not p.has(KEY):return {"ok":true,"slots":{}}
	var d=p[KEY];if not d is Dictionary or d.size()!=3 or not Role._exact_int(d.get("v"),1,3) or d.get("owner")!=id or not d.get("slots") is Dictionary or d.slots.size()>8:return {"ok":false}
	var slots={}
	for k in d.slots:
		if not k is String or k not in ["1","2","3","4","5","6","7","8"]:return {"ok":false}
		var v=d.slots[k]
		if reserved(p,int(k)):return {"ok":false}
		if v is Dictionary:
			if not ((int(d.v)>=2 and Pet.canonical(v)) or (int(d.v)==3 and Skill.canonical(v) and int(v.school)==int(Role.get_role(p).school_id))):return {"ok":false}
			slots[k]=v.duplicate(true)
			if Skill.canonical(v):slots[k].school=int(v.school) # JSON numeric 1.0 is the same original sect; normalise view only.
		elif Role._exact_int(v,1,999):slots[k]=int(v)
		else:return {"ok":false}
	return {"ok":true,"slots":slots}
static func propose(p:Dictionary,n:int,code)->Dictionary:
	var d=state(p)
	if not d.ok or n<1 or n>8 or not ((code is Dictionary and (Pet.canonical(code) or (Skill.owned_receipt(p,code)))) or Role._exact_int(code,-1,999)) or ((code is Dictionary or int(code)>0) and reserved(p,n)):return {"ok":false,"message":"此存档或快捷位不可改动"}
	var s=d.slots.duplicate()
	if not code is Dictionary and int(code)==-1:s.clear()
	elif not code is Dictionary and int(code)==0:s.erase(str(n))
	else:s[str(n)]=code.duplicate(true) if code is Dictionary else int(code)
	if s==d.slots:return {"ok":false,"message":"快捷位没有变化"}
	var q=p.duplicate(true)
	if s.is_empty():q.erase(KEY)
	else:q[KEY]={"v":3 if s.values().any(func(v):return Skill.canonical(v)) else 2 if s.values().any(func(v):return v is Dictionary) else 1,"owner":owner(p),"slots":s}
	return {"ok":true,"candidate":q}
