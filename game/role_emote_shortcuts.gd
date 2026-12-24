extends RefCounted
## Local per-character preference only; never a combat entitlement or source skill.
const Role=preload("res://game/role_creation.gd")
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
	var d=p[KEY];if not d is Dictionary or d.size()!=3 or not Role._exact_int(d.get("v"),1,1) or d.get("owner")!=id or not d.get("slots") is Dictionary or d.slots.size()>8:return {"ok":false}
	var slots={}
	for k in d.slots:
		if not k is String or k not in ["1","2","3","4","5","6","7","8"]:return {"ok":false}
		var v=d.slots[k]
		if reserved(p,int(k)) or not Role._exact_int(v,1,999):return {"ok":false}
		slots[k]=int(v)
	return {"ok":true,"slots":slots}
static func propose(p:Dictionary,n:int,code:int)->Dictionary:
	var d=state(p)
	if not d.ok or n<1 or n>8 or code< -1 or code>999 or (code>0 and reserved(p,n)):return {"ok":false,"message":"此存档或快捷位不可改动"}
	var s=d.slots.duplicate()
	if code==-1:s.clear()
	elif code==0:s.erase(str(n))
	else:s[str(n)]=code
	if s==d.slots:return {"ok":false,"message":"快捷位没有变化"}
	var q=p.duplicate(true)
	if s.is_empty():q.erase(KEY)
	else:q[KEY]={"v":1,"owner":owner(p),"slots":s}
	return {"ok":true,"candidate":q}
