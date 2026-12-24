extends RefCounted
## Current 5670 GodLevelType 地仙基础属性点次数限制; one local bonus
## per allocation count, not the historical nine free-point reward formula.
const Rank=preload("res://game/ascension_authority.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const KEY="local_immortal_attributes_v1"
const SCHEMA="kx.immortal-points/1"
const BASE="res://rules/immortal_points.json"
const OVER="user://immortal_points.local.json"
const FIELDS=["hp","mp","atk","def","spd"]
const LABEL={"hp":"生命","mp":"法力","atk":"攻击","def":"防御","spd":"敏捷"}
static func empty_vector()->Dictionary:
	var r={}
	for k in FIELDS:r[k]=0
	return r
static func vector(v,lo:int,hi:int)->bool:
	return v is Dictionary and v.size()==FIELDS.size() and FIELDS.all(func(k):return Role._exact_int(v.get(k),lo,hi))
static func sum(v:Dictionary)->int:
	var n=0
	for k in FIELDS:n+=int(v[k])
	return n
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=7 or p.get("schema")!=SCHEMA:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not p.has(k):return {}
			p[k]=q[k]
	if not p.get("enabled") is bool:return {}
	for k in FIELDS:
		if not Role._exact_int(p.get(k+"_per"),1,1000):return {}
	return p
static func source_coeff(p:Dictionary)->Dictionary:
	var out={}
	for k in FIELDS:out[k]=int(p[k+"_per"])
	return out
static func deny(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func status(p:Dictionary,base:String)->Dictionary:
	var q=Rank.effective_status(p,base);var cfg=settings()
	if not q.ok or cfg.is_empty() or (not cfg.enabled and not p.has(KEY)) or not q.get("source") is Dictionary:return deny("先真实飞升并读取同源地仙属性次数表；本机分配规则须有效。")
	var cap=int(q.source.points_limit);var owner=Yuan.owner(p)
	var d=p.get(KEY,{"schema":SCHEMA,"owner":owner,"source_sha":q.source.sha,"points":empty_vector(),"coeff":source_coeff(cfg)})
	if not d is Dictionary or d.size()!=5 or d.get("schema")!=SCHEMA or not Yuan.owner_matches(d.get("owner"),owner) or d.get("source_sha")!=q.source.sha or not vector(d.get("points"),0,cap) or sum(d.points)>cap or not vector(d.get("coeff"),1,1000):return deny("已有独立仙阶分配账异常；原档不覆盖。")
	return {"ok":true,"rank":q.rank,"limit":cap,"spent":sum(d.points),"remaining":cap-sum(d.points),"record":d.duplicate(true),"config":cfg}
static func preview(p:Dictionary,base:String,delta:Dictionary)->Dictionary:
	var s=status(p,base)
	if not s.ok:return s
	if not s.config.enabled or not vector(delta,0,s.remaining) or sum(delta)<1 or sum(delta)>s.remaining:return deny("超出当前原始可分配次数或未选择。")
	var after=p.duplicate(true);var record=s.record
	for k in FIELDS:record.points[k]=int(record.points[k])+int(delta[k])
	after[KEY]=record
	if not status(after,base).ok:return deny("候选分配记录错误。")
	return {"ok":true,"profile":after,"delta":delta.duplicate(true),"rank":s.rank,"config":s.config,"message":"已使用%d次本机仙阶独立分配；原表次数、增益为明确本机默认。"%sum(delta)}
static func bonus(p:Dictionary,base:String)->Dictionary:
	var out=empty_vector()
	if p.has(KEY):
		var s=status(p,base)
		if not s.ok:return out
		for k in FIELDS:out[k]=int(s.record.points[k])*int(s.record.coeff[k])
	var Heaven=load("res://game/heaven_points.gd")
	if p.has(Heaven.KEY):
		var b=Heaven.bonus(p,base)
		for k in FIELDS:out[k]+=int(b[k])
	var Golden=load("res://game/golden_points.gd")
	if p.has(Golden.KEY):
		var b=Golden.bonus(p,base)
		for k in FIELDS:out[k]+=int(b[k])
	return out
