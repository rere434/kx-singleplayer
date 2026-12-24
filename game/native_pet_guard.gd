extends RefCounted
## New-player guardian diversion. The qualitative trigger is sourced; the split is local, not an official rate.
const BASE="res://rules/native_guard_policy.json"
const LOCAL="user://native_guard.local.json"
const Auth=preload("res://game/role_creation.gd")
const DIRECT={"6101360":true,"6100003":true,"6102319":true,"6100320":true,"6101173":true}
var values={};var error=""
static func parse(base,over)->Dictionary:
	if not base is Dictionary or base.get("schema")!="kx.native-guard/1" or base.size()!=4 or not over is Dictionary:return {"ok":false,"message":"本机护主规则结构错误"}
	var out=base.duplicate();out.erase("schema")
	for k in over:
		if not out.has(k):return {"ok":false,"message":"本机护主规则不认识字段 "+str(k)}
		out[k]=over[k]
	if not Auth._exact_int(out.get("share_percent"),0,100):return {"ok":false,"message":"分担当为0至100的整数百分比"}
	if not out.get("scope") in ["basic_only","basic_and_catalogued_single"]:return {"ok":false,"message":"不支持的护主范围"}
	if not out.get("pet_guard") in ["owner_only","owner_then_pet"]:return {"ok":false,"message":"不支持的宿主/宠物防御动作顺序"}
	out.share_percent=int(out.share_percent);return {"ok":true,"value":out}
func load_rules()->Dictionary:
	values={};error=""
	var patch={}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>16384:error="无法读取护主参数";return {"ok":false,"message":error}
		patch=JSON.parse_string(f.get_as_text())
	var r=parse(JSON.parse_string(FileAccess.get_file_as_string(BASE)),patch)
	if r.ok:values=r.value
	else:error=r.message
	return r
## Called once per direct hit, after original recipient guard/mitigation but before capping to owner HP.
## Returns carry removed from original recipient. Secondary loss is never recursively intercepted.
func divert(sim,events:Array,att:Dictionary,to:Dictionary,id:String,damage:int)->int:
	if values.is_empty() or int(values.share_percent)<=0 or damage<=0 or to.get("id")!="hero1" or to.get("side")!="ally" or att.get("side")!="enemy" or to.get("hp",0)<=0:return 0
	if id!="attack":
		if values.scope!="basic_and_catalogued_single" or not DIRECT.has(id) or not sim.book.catalog.skills.has(id):return 0
	for seat in ["pet1","pet2"]:
		var p:Dictionary=sim.units.get(seat,{})
		if p.get("native_guard_id","")!="6199150" or p.get("side")!="ally" or p.get("hp",0)<=0:continue
		# Cannot divert more raw damage than living pet HP. No unabsorbed overflow is discarded.
		var claimed=mini(int(p.hp),roundi(float(damage)*int(values.share_percent)/100.))
		if claimed<=0:return 0
		var lost=claimed
		if values.pet_guard=="owner_then_pet" and p.get("guard",false):
			lost=clampi(roundi(float(claimed)*float(sim._v.guard_factor)),1,claimed)
		lost=load("res://game/pet_batch_art_effects.gd").reduce(p,sim.core_reduce_damage(p,lost),"direct")
		p.hp-=lost
		sim._ev(events,"native_cover",str(p.id),str(to.id),"6199150",claimed);events[-1].pet_loss=lost
		sim._ev(events,"damage",str(att.id),str(p.id),id,lost)
		if p.hp==0:sim._defeat(events,str(att.id),p,id)
		return claimed
	return 0
