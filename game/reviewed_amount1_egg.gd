extends RefCounted
## Explicit offline supplementation; this is NOT the meaning of uAmountLimit.
## Bulk ordinary identities and a separate, non-deployable riding reserve.
const Review=preload("res://game/reviewed_dedicated_egg_links.gd")
const Links=preload("res://game/direct_egg_sources.gd")
const Role=preload("res://game/role_creation.gd")
const MANIFEST="res://rules/reviewed_amount1_egg_links.json"
const BASE="res://rules/reviewed_amount1_egg_policy.json"
const OVER="user://reviewed_amount1_egg.local.json"
const LIMIT_CAP=30 # Explicit local technical limit; not source-server quota.
var verifier=Review.new()
static func cfg(path:String=OVER)->Dictionary:
	var j=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not j is Dictionary or j.size()!=5 or j.get("schema")!="kx.reviewed-amount1-egg-policy/1":return {}
	var d=DirAccess.open(ProjectSettings.globalize_path(path).get_base_dir())
	if d==null or d.is_link(path.get_file()) or d.dir_exists(path.get_file()):return {}
	if FileAccess.file_exists(path):
		var f=FileAccess.open(path,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var p=JSON.parse_string(f.get_as_text());if not p is Dictionary:return {}
		for k in p:
			if k=="schema" or not j.has(k):return {}
			j[k]=p[k]
	for k in ["allow_ordinary","allow_riding_reserve"]:
		if not j.get(k) is bool:return {}
	for k in ["ordinary_lifetime_cap","riding_lifetime_cap"]:
		if not Role._exact_int(j.get(k),1,LIMIT_CAP):return {}
	return j
func identities(births,syn:String,buy:String,trade:String)->Dictionary:
	var j=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not j is Dictionary or j.size()!=3 or j.get("schema")!="kx.reviewed-amount1-egg-links/1" or j.get("client")!="5670" or not j.get("rows") is Dictionary or j.rows.size()>128:return {}
	var base={}
	for e in j.rows:
		var r=j.rows[e]
		if not r is Dictionary or r.size()!=9 or not (r.get("mount")=="0" or Links.digits(r.get("mount"),8)) or not Role._exact_int(r.get("price"),1,1000000):return {}
		var kind="premium_hold" if int(r.price)!=3 else ("ordinary" if r.mount=="0" else "riding")
		if r.get("kind")!=kind:return {}
		var identity={}
		for key in ["type","name","look","pid","family","bounds_proof"]:identity[key]=r.get(key)
		base[e]=identity
	var accepted=verifier.prepare(births,syn,buy,trade,{"schema":"kx.reviewed-dedicated-egg-links/1","client":"5670","rows":base})
	var checked=Links.parse(syn,buy)
	var out={}
	for e in accepted:
		var r=j.rows[e]
		if checked.listing.get(e,[]).size()==3 and checked.listing[e][2]==str(int(r.price)):out[e]=r.duplicate(true)
	return out
func current(deep:bool=false)->bool:
	return verifier.catalog==null or verifier.current(deep)
# This linked table only identifies known riding configuration groups. It
# does not itself prove a saddle, riding, flight or special combat mechanism.
static func riding_groups(text:String)->Dictionary:
	var rows={};var duplicates={};var invalid={}
	for line in text.split("\n",false):
		var l=line.strip_edges()
		if l=="" or l.begins_with(";") or l.begins_with("#"):continue
		var a=l.split("=",true)
		if a.size()!=2:continue
		var k=a[0].split(".",true)
		if k.size()!=2 or not Links.digits(k[0],8) or not Links.digits(k[1],8):continue
		if rows.has(a[0]):duplicates[k[1]]=true
		var v=Array(a[1].split(" ",false))
		if v.size()!=2 or not v.all(func(x):return x.is_valid_float() and is_finite(float(x)) and float(x)>0 and float(x)<=100):invalid[k[1]]=true;continue
		rows[a[0]]=k[1]
	var groups={}
	for code in rows.values():
		if not duplicates.has(code) and not invalid.has(code):groups[code]=true
	return groups
static func source_reason(r:Dictionary,groups:Dictionary)->String:
	if r.kind=="premium_hold":return "原价较高且为带坐骑配置线索的特殊候选；尚未准入，不收费。"
	# Two sampled identities lack their original linked group; a later
	# client tree adding a same-number group is not yet a reviewed variant.
	if (r.type=="102100" and r.mount=="56001") or (r.type=="312300" and r.mount=="63001"):return "现有原件未核其坐骑配置组 %s；需另审新原件，目前仅只读，不消费。"%r.mount
	if r.kind=="riding" and not groups.has(r.mount):return "原坐骑配置组 %s 未核；仅只读候选，不消费。"%r.mount
	return ""
static func reason(r:Dictionary,policy:Dictionary)->String:
	if r.is_empty():return ""
	if r.get("hold","")!="":return r.hold
	if policy.is_empty():return "本机旗1补完参数无效，仅此补完停止新购；原持蛋不受影响。"
	if r.kind=="ordinary" and not policy.allow_ordinary:return "本机普通旗1补完默认关闭，可在开发参数表启用；原旗1并非已证购买限额。"
	if r.kind=="riding" and not policy.allow_riding_reserve:return "本机坐骑储备补完默认关闭，可独立启用；不附送骑乘或特殊出征。"
	if r.kind not in ["ordinary","riding"]:return "此特殊候选仍未开放。"
	return ""
static func cap(r:Dictionary,policy:Dictionary)->int:
	if reason(r,policy)!="" or r.is_empty():return 0
	return int(policy.ordinary_lifetime_cap if r.kind=="ordinary" else policy.riding_lifetime_cap)
static func evidence(egg:String,r:Dictionary)->Array:
	return ["reviewed-amount1-source/1",JSON.stringify([Review.evidence(egg,r),r.mount,int(r.price),r.kind]).sha256_text()]
