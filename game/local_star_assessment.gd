extends RefCounted
## Optional, explicitly offline initial-quality score. Never a server rating.
## Source-bound ordinary birth ranges only; no calculation uses combat stats, inner cores,
## pedigree, levels, luck, fusion count, practice or any ambiguous legacy score table.
const KEYS=["hp","mp","atk","def","agi"]
const POLICY="kx.local-initial-star-policy/1"
const SCHEMA="kx.local-initial-star/1"
const MODE="kx.local-initial-star-mode/1"
const BASE="res://rules/local_star_policy.json"
const OVER="user://local_star.local.json"
const MODE_KEY="local_initial_star_mode"
const RECORD="local_initial_star"
const POINTS_PER_STAR=1000
var cfg:Dictionary={}
var error=""
func _init():load_files()
static func uint(x,lo:int,hi:int)->bool:
	return (x is int or x is float) and is_finite(float(x)) and x>=lo and x<=hi and floor(float(x))==float(x)
static func normalized_policy(raw)->Dictionary:
	if not raw is Dictionary or raw.size()!=3 or raw.get("schema")!=POLICY or not uint(raw.get("power"),1,3) or not raw.get("weights") is Dictionary or raw.weights.size()!=KEYS.size():return {}
	var weights={};var total=0
	for k in KEYS:
		if not uint(raw.weights.get(k),0,30000):return {}
		weights[k]=int(raw.weights[k]);total+=weights[k]
	if total<1000 or total>150000:return {}
	return {"schema":POLICY,"power":int(raw.power),"weights":weights}
func configure(base,override={})->Dictionary:
	cfg={};error=""
	var clean=normalized_policy(base)
	if clean.is_empty() or not override is Dictionary:error="单机初值评分规则不合法";return {"ok":false,"message":error}
	for k in override:
		if k=="power":clean.power=override.power
		elif k=="weights" and override.weights is Dictionary:
			for field in override.weights:
				if not field in KEYS:error="未知评星项 "+str(field);return {"ok":false,"message":error}
				clean.weights[field]=override.weights[field]
		else:error="未知评星配置 "+str(k);return {"ok":false,"message":error}
	cfg=normalized_policy(clean)
	if cfg.is_empty():error="单机初值评星参数范围错误；既得记录不重算";return {"ok":false,"message":error}
	return {"ok":true,"value":cfg.duplicate(true)}
func load_files()->Dictionary:
	var f=FileAccess.open(BASE,FileAccess.READ);var base=JSON.parse_string(f.get_as_text()) if f!=null and f.get_length()<16384 else null
	var patch={}
	if FileAccess.file_exists(OVER):
		var o=FileAccess.open(OVER,FileAccess.READ)
		patch=JSON.parse_string(o.get_as_text()) if o!=null and o.get_length()<16384 else null
	return configure(base,patch)
static func policy_key(rule:Dictionary)->String:
	var p=normalized_policy(rule)
	if p.is_empty():return ""
	return JSON.stringify(p,"",true).sha256_text()
static func mode_enabled(p:Dictionary)->bool:
	var m=p.get(MODE_KEY)
	return m is Dictionary and m.size()==2 and m.get("schema")==MODE and m.get("enabled") is bool and m.enabled
static func mode_valid(p:Dictionary)->bool:
	if not p.has(MODE_KEY):return true
	var m=p.get(MODE_KEY)
	return m is Dictionary and m.size()==2 and m.get("schema")==MODE and m.get("enabled") is bool
static func set_mode(p:Dictionary,enabled:bool)->void:p[MODE_KEY]={"schema":MODE,"enabled":enabled}
static func base_star(pet:Dictionary)->int:
	return int(pet.total_stars) if uint(pet.get("total_stars"),0,10000) else -1
static func same_bounds(a,b)->bool:
	if not a is Dictionary or not b is Dictionary:return false
	for k in KEYS:
		if not a.get(k) is Array or not b.get(k) is Array or a[k].size()!=2 or b[k].size()!=2:return false
		for i in 2:
			if not uint(a[k][i],0,100000) or not uint(b[k][i],0,100000) or int(a[k][i])!=int(b[k][i]):return false
	return true
static func five(v:Dictionary)->Dictionary:
	var out={}
	for k in KEYS:out[k]=v.get(k)
	return out
static func score(vals,bounds,policy)->Dictionary:
	var conf=normalized_policy(policy)
	if conf.is_empty() or not vals is Dictionary or not bounds is Dictionary:return {}
	var sum=0;var terms={};var bp={}
	for k in KEYS:
		var b=bounds.get(k)
		if not b is Array or b.size()!=2 or not uint(b[0],0,100000) or not uint(b[1],int(b[0]),100000) or not uint(vals.get(k),int(b[0]),int(b[1])):return {}
		var span=int(b[1])-int(b[0]);var q=0
		# Integer basis points keep the largest product ≤30000×10000^3=3×10^16.
		# Constant-range axes do not mint score.
		@warning_ignore("integer_division")
		if span>0:q=(int(vals[k])-int(b[0]))*10000/span
		var numerator=int(conf.weights[k]);var denominator=1
		for t in int(conf.power):
			numerator*=q;denominator*=10000
		@warning_ignore("integer_division")
		var term:int=numerator/denominator
		sum+=term;terms[k]=term;bp[k]=q
	@warning_ignore("integer_division")
	var stars:int=sum/POINTS_PER_STAR
	return {"score":sum,"stars":stars,"terms":terms,"bp":bp}
static func saved(pet:Dictionary)->Dictionary:
	# Validate a previously atomically confirmed snapshot against its saved individual source.
	# Validation uses that snapshot's own frozen rule, not a new config; no write or rebasing.
	var rec=pet.get(RECORD)
	var src=pet.get("birth6")
	if not rec is Dictionary or rec.size()!=9 or rec.get("schema")!=SCHEMA or not src is Dictionary or src.get("schema")!="kx.pet-individual/1":return {}
	if src.get("client")!="5670" or rec.get("client")!=src.client or rec.get("uid")!=src.get("uid") or not rec.get("uid") is String or str(rec.get("uid","")).is_empty() or rec.get("type_id")!=pet.get("type_id") or rec.get("type_id")!=src.get("type_id") or rec.get("row_sha256")!=src.get("row_sha256") or not rec.get("row_sha256") is String or str(rec.get("row_sha256","")).length()!=64:return {}
	if not src.get("source") is Dictionary or not src.source.get("used_bounds") is Dictionary or not src.get("born") is Dictionary or not src.get("current") is Dictionary or not rec.get("values") is Dictionary or rec.values.size()!=KEYS.size():return {}
	var b=src.source.used_bounds
	if not rec.get("bounds") is Dictionary or rec.bounds.size()!=5 or not same_bounds(b,rec.bounds):return {}
	for k in KEYS:
		if not uint(src.born.get(k),int(b[k][0]),int(b[k][1])) or not uint(src.current.get(k),int(src.born[k]),int(b[k][1])) or not uint(rec.values.get(k),int(src.born[k]),int(src.current[k])):return {}
	var r=score(rec.values,rec.bounds,rec.get("policy"))
	if r.is_empty() or not uint(rec.get("score"),r.score,r.score):return {}
	return r
static func effective(pet:Dictionary)->int:
	var old=base_star(pet)
	if old<0:return old
	var q=saved(pet)
	return maxi(old,int(q.get("stars",0)))
func offer(p:Dictionary,pet:Dictionary,checked:Dictionary,after:Dictionary,selection:Variant=null)->Dictionary:
	var old=base_star(pet);var prior=saved(pet)
	var requested=mode_enabled(p) if selection==null else selection is bool and selection
	var result={"available":false,"write":false,"requested":requested,"base":old,"effective":effective(pet),"previous":prior,"message":""}
	if not mode_valid(p) or (selection!=null and not selection is bool):result.message="本机评星开关记录异常；原记录保留";return result
	if old<0 or not checked.get("ok",false):result.message="没有可核的出生范围/原存普通星；不评星";return result
	if cfg.is_empty():result.message=error;return result
	var bounds:Dictionary=checked.bounds;var src=pet.birth6
	if not src.get("source") is Dictionary or not same_bounds(bounds,src.source.get("used_bounds")):result.message="出生范围记录与当前核验不同；不评星";return result
	var current=score(checked.values,bounds,cfg);var born=score(checked.born,bounds,cfg)
	var estimated=score(after if not after.is_empty() else checked.values,bounds,cfg)
	if current.is_empty() or born.is_empty() or estimated.is_empty():result.message="个体评分数值异常";return result
	result.available=true;result.born=born;result.current=current;result.after=estimated
	result.cap=0
	for k in KEYS:result.cap+=int(cfg.weights[k])
	result.power=int(cfg.power);result.delta=estimated.score-current.score
	result.next_effective=maxi(result.effective,maxi(old,estimated.stars))
	if pet.has(RECORD):
		if prior.is_empty():result.message="已有评星记录不合法；保留且不覆盖";return result
		if policy_key(pet[RECORD].policy)!=policy_key(cfg):result.message="评分规则已改变；旧快照冻结，不静默重算";return result
		if not same_bounds(bounds,pet[RECORD].bounds):result.message="本机物种范围已改变；旧快照冻结";return result
	var positive=false
	for k in KEYS:
		var v=after.get(k,checked.values[k])
		if not uint(v,int(checked.values[k]),int(bounds[k][1])):result.message="评分预览不能减少当前初值";return result
		if int(v)>int(checked.values[k]):positive=true
	if not positive or result.delta<=0:result.message="这次没有可计分的五项正增益；不写评星、不开启模式";return result
	if not requested:result.message="未启用：只展示本机估算，不写分数或星";return result
	result.snapshot={"schema":SCHEMA,"uid":src.uid,"type_id":src.type_id,"client":src.client,"row_sha256":src.row_sha256,"bounds":five(bounds).duplicate(true),"values":five(after).duplicate(true),"policy":cfg.duplicate(true),"score":estimated.score}
	result.write=true;result.message="确认后才保存本机初值评星；新槽位及草门槛下次生效"
	return result
