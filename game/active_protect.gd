extends RefCounted
## Battle-only declared ally protection (not a passive ability or a stored pet buff).
const ID="protect"
const Paths=preload("res://runtime/local_path.gd")
const BASE="res://rules/active_protect.json"
const LOCAL="user://active_protect.local.json"
static func source_key(text:String)->String:
	var blocks=0;var lines=0;var inside=false;var value=""
	for ln in text.split("\n",false):
		var v=ln.strip_edges().to_upper()
		if v.begins_with("["):
			inside=v=="[PROTECT]"
			if inside:blocks+=1
		elif inside and v.begins_with("KEY="):
			lines+=1;value=v.trim_prefix("KEY=").replace(" ","")
	return value if blocks==1 and lines==1 and not value.is_empty() else ""
static func settings(path:String,feedback:Dictionary={})->Dictionary:
	feedback.clear()
	var src=Paths.file(path,"ini/HotKeySetting.ini") if not path.is_empty() else ""
	var f=FileAccess.open(src,FileAccess.READ) if not src.is_empty() else null
	if f==null or f.get_length()>65536 or source_key(f.get_buffer(f.get_length()).get_string_from_ascii()).is_empty():return {}
	var over={}
	if FileAccess.file_exists(LOCAL):
		var o=FileAccess.open(LOCAL,FileAccess.READ)
		if o==null or o.get_length()>8192:feedback.reason="主动保护配置无法读取或过大；本场未启用。";return {}
		over=JSON.parse_string(o.get_as_text())
	var result=parse(JSON.parse_string(FileAccess.get_file_as_string(BASE)),over)
	if result.is_empty():feedback.reason="主动保护配置字段或类型无效；未用默认值替代。请检查 active_protect.local.json。"
	elif not result.enabled:feedback.reason="本机参数已关闭主动保护。"
	return result
static func parse(base,over)->Dictionary:
	if not base is Dictionary or base.get("schema")!="kx.active-protect/1" or base.size()!=5 or not over is Dictionary:return {}
	var v:Dictionary=base.duplicate();v.erase("schema")
	for k in over:
		if not v.has(k):return {}
		v[k]=over[k]
	if not v.get("enabled") is bool or not v.get("lifetime") in ["next_protector_turn","round_end"] or not v.get("consume") in ["attempt","landed"] or not v.get("precedence") in ["active_first","native_owner_first"]:return {}
	return v
static func available(s)->bool:
	return s.protect_config.get("enabled",false) and s.result=="" and s.units.has(s.actor) and s.units[s.actor].get("side")=="ally" and int(s.units[s.actor].get("hp",0))>0
static func targets(s)->Array:
	if not available(s):return []
	return s.units.keys().filter(func(k):var t=s.units[k];return k!=s.actor and t.get("side")=="ally" and int(t.get("hp",0))>0)
static func offer(s)->void:
	var refs={}
	for k in targets(s):refs[k]=s.units[k]
	s.protect_offer={"by":s.units.get(s.actor),"refs":refs}
static func stale_offer(s,id:String)->bool:
	var o=s.protect_offer
	if not available(s) or o.is_empty() or not is_same(o.by,s.units[s.actor]) or not o.refs.has(id):return false
	return not s.units.has(id) or not is_same(o.refs[id],s.units[id]) or int(s.units[id].hp)<=0
static func install(s,e:Array,u:Dictionary,v:Dictionary)->void:
	# Only one order from a protector at a time. Other protectors retain their own unused orders.
	s.protect_orders.erase(u.id)
	s.protect_orders[u.id]={"by":u,"to":v,"origin":s.round_no}
	s._ev(e,"protect_ready",u.id,v.id,ID)
static func alive(s,p)->bool:
	return p is Dictionary and s.units.has(p.id) and is_same(s.units[p.id],p) and int(p.hp)>0
static func death(s,u:Dictionary)->void:
	for k in s.protect_orders.keys():
		var r=s.protect_orders[k]
		if is_same(r.by,u) or is_same(r.to,u):s.protect_orders.erase(k)
static func enter(s,u:Dictionary)->void:
	s.protect_offer={}
	for k in s.protect_orders.keys():
		var r=s.protect_orders[k]
		if not alive(s,r.by) or not alive(s,r.to) or (s.protect_config.get("lifetime")=="round_end" and r.origin!=s.round_no) or (s.protect_config.get("lifetime")=="next_protector_turn" and is_same(r.by,u)):s.protect_orders.erase(k)
static func passive_candidate(s,u:Dictionary,v:Dictionary)->bool:
	if u.side!="enemy" or v.id!="hero1":return false
	var g=s.book.native_traits.guardian.values
	if int(g.get("share_percent",0))<=0:return false
	for seat in ["pet1","pet2"]:
		var p=s.units.get(seat,{})
		if p.get("native_guard_id")=="6199150" and p.get("side")=="ally" and int(p.get("hp",0))>0:return true
	return false
static func intercept(s,e:Array,u:Dictionary,v:Dictionary)->Dictionary:
	if is_same(u,v) or s.protect_orders.is_empty():return {}
	if s.protect_config.get("precedence")=="native_owner_first" and passive_candidate(s,u,v):return {}
	for k in s.protect_orders.keys():
		var r=s.protect_orders[k]
		if not alive(s,r.by) or not alive(s,r.to):s.protect_orders.erase(k);continue
		if not is_same(r.to,v) or is_same(r.by,u):continue
		# Multiple people guarding the same ally: oldest still-valid order wins (local policy).
		s._ev(e,"active_interpose",r.by.id,v.id,ID)
		e[-1].striker=u.id;e[-1].actual_target=r.by.id;e[-1].intended_target=v.id
		return r
	return {}
static func finish(s,r:Dictionary,landed:bool)->void:
	if not r.is_empty() and (s.protect_config.consume=="attempt" or landed):s.protect_orders.erase(r.by.id)
