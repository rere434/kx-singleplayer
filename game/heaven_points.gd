extends RefCounted
## Original天仙基础属性次数5 separate from prior earth20 and Yuan points.
## Coefficients are explicit local policy, not original server formula.
const Rec=preload("res://game/heaven_ascension_record.gd")
const Later=preload("res://game/heaven_progress_record.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const KEY="local_heaven_attributes_v1"
const SCHEMA="kx.heaven-points/1"
const BASE="res://rules/heaven_points.json"
const OVER="user://heaven_points.local.json"
const FIELDS=["hp","mp","atk","def","spd"]
const LABEL={"hp":"生命","mp":"法力","atk":"攻击","def":"防御","spd":"敏捷"}
static func empty_vector()->Dictionary:
	var a={}
	for k in FIELDS:a[k]=0
	return a
static func vector(a,lo:int,hi:int)->bool:
	return a is Dictionary and a.size()==FIELDS.size() and FIELDS.all(func(k):return Role._exact_int(a.get(k),lo,hi))
static func sum(a:Dictionary)->int:
	var n=0
	for k in FIELDS:n+=int(a[k])
	return n
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=7 or p.get("schema")!=SCHEMA:return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var h=FileAccess.open(OVER,FileAccess.READ)
		if h==null or h.get_length()>4096:return {}
		var q=JSON.parse_string(h.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not p.has(k):return {}
			p[k]=q[k]
	if not p.get("enabled") is bool:return {}
	for k in FIELDS:
		if not Role._exact_int(p.get(k+"_per"),1,1000):return {}
	return p
static func coeff(cfg:Dictionary)->Dictionary:
	var out={}
	for k in FIELDS:out[k]=int(cfg[k+"_per"])
	return out
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func status(p:Dictionary,base:String)->Dictionary:
	var e=Rank.effective_status(p,base);var cfg=settings()
	if not e.ok or e.rank<Rec.GRADE or e.rank>Later.MAX_RANK or not e.get("source") is Dictionary or e.source.get("heaven_points_limit")!=Later.POINTS[int(e.rank)-Rec.GRADE] or cfg.is_empty() or (not cfg.enabled and not p.has(KEY)):return no("先真实取得原天仙阶与当前独立源累计次数。")
	var cap=int(e.source.heaven_points_limit);var own=Yuan.owner(p);var receipt=str(e.heaven.purchase.uid)
	var d=p.get(KEY,{"schema":SCHEMA,"owner":own,"source_sha":e.source.sha,"ascension_uid":receipt,"points":empty_vector(),"coeff":coeff(cfg)})
	if not d is Dictionary or d.size()!=6 or d.get("schema")!=SCHEMA or not Yuan.owner_matches(d.get("owner"),own) or d.get("source_sha")!=e.source.sha or d.get("ascension_uid")!=receipt or not vector(d.get("points"),0,cap) or sum(d.points)>cap or not vector(d.get("coeff"),1,1000):return no("原天仙独立分配账不符；不覆盖、不重发。")
	return {"ok":true,"limit":cap,"spent":sum(d.points),"remaining":cap-sum(d.points),"record":d.duplicate(true),"config":cfg}
static func preview(p:Dictionary,base:String,delta:Dictionary)->Dictionary:
	var s=status(p,base)
	if not s.ok:return s
	if not s.config.enabled or not vector(delta,0,s.remaining) or sum(delta)<1 or sum(delta)>s.remaining:return no("超出当前真实天仙独立累计次数，或未选择。")
	var out=p.duplicate(true);var r=s.record
	for k in FIELDS:r.points[k]=int(r.points[k])+int(delta[k])
	out[KEY]=r
	if not status(out,base).ok:return no("天仙配点候选校验失败；地仙、元婴与原点数不变。")
	return {"ok":true,"profile":out,"message":"实际天仙独立分配%d次；不消费或重发原地仙20次数。增量为明确本机参数。"%sum(delta)}
static func bonus(p:Dictionary,base:String)->Dictionary:
	var out=empty_vector()
	if not p.has(KEY):return out
	var s=status(p,base)
	if not s.ok:return out
	for k in FIELDS:out[k]=int(s.record.points[k])*int(s.record.coeff[k])
	return out
