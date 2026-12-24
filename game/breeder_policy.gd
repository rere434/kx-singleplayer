extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Official principle: ordinary field character XP is redirected, each level lowers new egg time by 9s.
## Level thresholds are the SAME local character XP thresholds, not reconstructed server experience.
const Role=preload("res://game/role_creation.gd")
const KEY="nursery_training_v1"
const BASE="res://rules/breeder_policy.json"
const OVER="user://breeder.local.json"
const MAX_LEVEL=100000
const MAX_XP=1000000000
const MAX_NATIVE_XP=1000000000000000
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func uint(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func eligible(p:Dictionary)->bool:return not Role.get_role(p).is_empty() and Role.opening_mode(p)=="adventure"
static func empty()->Dictionary:return {"version":1,"active":false,"level":0,"xp":0}
static func state(p:Dictionary)->Dictionary:
	if not p.has(KEY):return empty()
	var v=p[KEY]
	if not v is Dictionary or v.size()!=4 or not uint(v.get("version"),1,1) or not v.get("active") is bool or not uint(v.get("level"),0,MAX_LEVEL) or not uint(v.get("xp"),0,MAX_NATIVE_XP if p.has(XPProgress.KEY) else MAX_XP):return {}
	return {"version":1,"active":v.active,"level":int(v.level),"xp":int(v.xp)}
static func active(p:Dictionary)->bool:
	var s=state(p);return eligible(p) and not s.is_empty() and s.active
static func read(path:String,optional:bool)->Dictionary:
	if optional and not FileAccess.file_exists(path):return {"ok":true,"data":{}}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<2 or f.get_length()>1024:return no("保育员规则不可读。")
	var txt=f.get_as_text().strip_edges()
	if not txt.begins_with("{") or not txt.ends_with("}"):return no("保育员规则必须是简单JSON对象。")
	var d={};var inner=txt.substr(1,txt.length()-2).strip_edges()
	if inner.is_empty():return {"ok":true,"data":d}
	for elem in inner.split(",",true):
		var p=elem.split(":",true)
		if p.size()!=2:return no("保育员规则字段无效。")
		var k=p[0].strip_edges();var v=p[1].strip_edges()
		if k not in ['"enabled"','"seconds_per_level"','"min_seconds"']:return no("保育员规则含未知字段。")
		k=k.substr(1,k.length()-2)
		if d.has(k):return no("保育员规则重复字段。")
		if k=="enabled":
			if v not in ["true","false"]:return no("启用字段只接受布尔。")
			d[k]=v=="true"
		else:
			if not v.is_valid_int() or str(int(v))!=v or not uint(int(v),0 if k=="seconds_per_level" else 1,2592000):return no("保育员秒数规则超出范围。")
			d[k]=int(v)
	return {"ok":true,"data":d}
static func rules()->Dictionary:
	var b=read(BASE,false);var o=read(OVER,true)
	if not b.ok or not o.ok or b.data.size()!=3:return {}
	var d=b.data;d.merge(o.data,true);return d
static func status(p:Dictionary,threshold:int,policy:Dictionary)->Dictionary:
	var s=state(p)
	if s.is_empty():return no("保育员记录无效；未自动修复。")
	if not eligible(p):return no("仅本人正式冒险档开放保育员。")
	threshold=XPProgress.threshold(p,"breeder",int(s.level),threshold)
	if threshold<=0:return no("本机人物升级经验规则无效。")
	var ready=not policy.is_empty() and policy.get("enabled",false)
	return {"ok":true,"enabled":ready,"active":s.active,"level":s.level,"xp":s.xp,"threshold":threshold,"seconds_saved":int(policy.get("seconds_per_level",0))*s.level if ready else 0,"message":"当前修行有效。" if ready else "本机保育员规则已关闭或无效；如已进入，可退出，不自动清理旧记录。"}
static func change(p:Dictionary,wanted:bool,writer:Callable)->Dictionary:
	if not eligible(p) or not writer.is_valid():return no("当前不是可保存的本人正式冒险角色。")
	var s=state(p)
	if s.is_empty():return no("保育员记录无效，未改档。")
	if s.active==wanted:return no("修行状态没有改变。")
	if wanted:
		var master=preload("res://game/pet_master.gd").state(p)
		if master.is_empty() or master.active:return no("请先退出养宠大师；不覆盖其他专修。")
		var policy=rules()
		if policy.is_empty() or not policy.enabled or s.level>=MAX_LEVEL:return no("当前保育员规则不可启用。")
	var next=p.duplicate(true);s.active=wanted;next[KEY]=s
	var saved=writer.call(next)
	if not saved is Dictionary or not saved.get("ok",false):return no("保存失败；修行、经验和其它进度不变。")
	p.assign(next)
	return {"ok":true,"message":"已进入保育员；普通野外胜利人物经验将转入修行。" if wanted else "已退出保育员；等级保留，普通胜利恢复人物经验。"}
static func divert(p:Dictionary,xp:int,threshold:int,ordinary:bool)->Dictionary:
	# No state means exactly the old behavior; other battle entry points never divert.
	if not ordinary or not p.has(KEY):return {"ok":true,"diverted":false}
	if not eligible(p):return {"ok":true,"diverted":false}
	var s=state(p)
	if s.is_empty():return no("保育员状态记录损坏，普通奖未登记。")
	if not s.active:return {"ok":true,"diverted":false}
	var policy=rules()
	if policy.is_empty() or not policy.enabled:return no("保育员规则已改变。请恢复规则或在探索中退出状态，未发奖励。")
	if p.has(XPProgress.KEY):
		var converted=XPProgress.preview(p,"breeder",int(s.level),int(s.xp),xp,threshold,250)
		if not converted.ok:return converted
		s.level=converted.level;s.xp=converted.xp
		return {"ok":true,"diverted":true,"state":s,"xp":converted.accepted,"levels":converted.levels}
	if not uint(xp,0,MAX_XP) or threshold<1 or threshold>MAX_XP or xp+s.xp>MAX_XP:return no("修行经验超范围，未发奖励。")
	var total=s.xp+xp;var steps:int=total/threshold
	if s.level+steps>MAX_LEVEL:return no("保育员经验到达本机上限，未发奖励。")
	s.level+=steps;s.xp=total-steps*threshold
	return {"ok":true,"diverted":true,"state":s,"xp":xp,"levels":steps}
static func duration(p:Dictionary,base:int,policy:Dictionary)->Dictionary:
	if base<1:return no("原本机孵化时长无效。")
	# Old/experience profiles are unaffected, regardless of the optional rules.
	if not eligible(p) or not p.has(KEY):return {"ok":true,"seconds":base,"saved":0,"level":0}
	var s=state(p)
	if s.is_empty():return no("保育员状态记录无效；新购蛋暂缓，旧蛋保留。")
	if policy.is_empty():return no("保育员规则无效；新购蛋暂缓，旧蛋保留。")
	var cut=int(policy.seconds_per_level)*s.level if policy.enabled else 0
	var result=mini(base,maxi(int(policy.min_seconds),base-cut))
	return {"ok":true,"seconds":result,"saved":base-result,"level":s.level}
