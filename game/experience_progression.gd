extends RefCounted
## Narrow common XP transaction. Legacy saves have no marker and retain their
## supplied flat per-level value. A newly enrolled source-linked save owns its
## validated curve identity; root/scale changes never re-interpret earned XP.
const HeroLimit=preload("res://game/hero_growth_limit.gd")
const SourceCurve=preload("res://game/experience_curve.gd")
const KEY="experience_curve_v1"
const VERSION=1
const NATIVE_LIMIT=250
const MAX=1000000000000000
const KINDS=["hero","pet","breeder"]
static func integer(v,lo:int,hi:int)->bool:return SourceCurve.integer(v,lo,hi)
static func fail(s:String)->Dictionary:return {"ok":false,"message":s}
static func digest(a:Array)->String:
	# JSON round-trip can represent ints as floats. Canonical integer arrays
	# ensure cold load verifies the same bytes of numeric meaning, not syntax.
	var values=[]
	for n in a:
		if not integer(n,1,MAX):return ""
		values.append(int(n))
	return JSON.stringify(values).sha256_text()
static func enroll(p:Dictionary,src:SourceCurve,num:int,den:int)->Dictionary:
	if p.has(KEY) or src==null or not p.get("created_role") is Dictionary or not integer(p.get("level"),1,NATIVE_LIMIT) or p.get("xp")!=0 or not integer(num,1,10000) or not integer(den,1,10000):return fail("只允许正式新人物显式选择源曲线；旧档不得自动迁移。")
	var bundle={"version":VERSION,"mode":"interpreted_source", "numerator":num,"denominator":den}
	for k in ["hero","pet"]:
		var hs=src.identity(k,num,den);if hs.is_empty():return fail("当前来源经验表未核。")
		var values=[]
		for i in range(1,NATIVE_LIMIT+1):
			var amount=src.threshold(k,i,num,den);if amount<=0:return fail("原等级门槛缺失。")
			values.append(amount)
		bundle[k]={"identity":hs,"thresholds":values,"digest":digest(values)}
	return {"ok":true,"marker":bundle}
static func marker(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"ok":true,"native":false}
	var d=p[KEY]
	if not d is Dictionary or d.size()!=6 or d.get("version")!=VERSION or d.get("mode")!="interpreted_source" or not integer(d.get("numerator"),1,10000) or not integer(d.get("denominator"),1,10000):return fail("已保存经验曲线声明损坏；不切回平坦规则。")
	for k in ["hero","pet"]:
		var r=d.get(k,{})
		if not r is Dictionary or r.size()!=3 or not r.get("identity") is String or r.identity.length()!=64 or not r.get("thresholds") is Array or r.thresholds.size()!=NATIVE_LIMIT or not r.get("digest") is String or r.digest!=digest(r.thresholds) or r.digest=="":return fail("原经验曲线保存内容不完整或改变；未自动迁移。")
	return {"ok":true,"native":true,"data":d}
static func source_matches(p:Dictionary,source:SourceCurve)->bool:
	var q=marker(p);if not q.ok:return false
	if not q.native:return true
	if source==null or not source.fresh():return false
	var d=q.data
	for k in ["hero","pet"]:
		if source.identity(k,int(d.numerator),int(d.denominator))!=d[k].identity:return false
		for n in range(1,NATIVE_LIMIT+1):
			if source.threshold(k,n,int(d.numerator),int(d.denominator))!=int(d[k].thresholds[n-1]):return false
	return true
static func threshold(p:Dictionary,kind:String,level:int,legacy:int)->int:
	if kind not in KINDS or not integer(level,0 if kind=="breeder" else 1,1000000):return -1
	var q=marker(p);if not q.ok:return -1
	if not q.native:return legacy if integer(legacy,1,MAX) else -1
	if level>NATIVE_LIMIT:return -1
	# Official breeder has the same need as player; initial rank zero is a
	# local state, using the first player threshold. No Yuan type is guessed.
	var key="pet" if kind=="pet" else "hero"
	return int(q.data[key].thresholds[maxi(1,level)-1])
static func preview(p:Dictionary,kind:String,level:int,xp:int,gain:int,legacy:int,cap:=1000000)->Dictionary:
	if not integer(xp,0,MAX) or not integer(gain,0,MAX-xp) or not integer(cap,1,1000000) or not integer(level,0 if kind=="breeder" else 1,cap):return fail("等级或经验超范围。")
	var q=marker(p);if not q.ok:return q
	if q.native:cap=mini(cap,NATIVE_LIMIT)
	if level>cap:return fail("原曲线不覆盖当前等级。")
	var need=threshold(p,kind,level,legacy)
	if need<1 or xp>=need:return fail("经验与已选等级门槛不符；不能静默重新归档。")
	if level==cap:return {"ok":true,"level":level,"xp":xp,"levels":0,"accepted":0,"discarded":gain,"need":need}
	var total=xp+gain;var cur=level
	if not q.native:
		@warning_ignore("integer_division")
		var steps=mini(cap-cur,total/need)
		cur+=steps;total-=steps*need
	else:
		var key="pet" if kind=="pet" else "hero"
		var a:Array=q.data[key].thresholds
		while cur<cap and total>=need:
			total-=need;cur+=1;need=int(a[maxi(1,cur)-1])
	var after=0 if cur==cap else total
	return {"ok":true,"level":cur,"xp":after,"levels":cur-level,"accepted":gain-(total-after),"discarded":total-after,"need":need}
static func hero_preview(p:Dictionary,gain:int,legacy:int,cap:=1000000)->Dictionary:
	if not integer(p.get("level"),1,1000000) or not integer(p.get("xp"),0,MAX):return fail("人物等级/经验并非有效整数。")
	var effective=HeroLimit.effective(int(p.level),cap)
	if effective<1:return fail("独立人物等级上限规则无效；不领取或覆盖原档。")
	return preview(p,"hero",int(p.level),int(p.xp),gain,legacy,effective)
static func apply_hero(p:Dictionary,gain:int,legacy:int,cap:=1000000)->Dictionary:
	var r=hero_preview(p,gain,legacy,cap)
	if r.ok:p.level=r.level;p.xp=r.xp
	return r
