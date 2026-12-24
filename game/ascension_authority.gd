extends RefCounted
## Independent source-bound identity, with no battle or rule-book preload.
const KEY="local_ascension_v1"
const SCHEMA="kx.local-ascension/1"
const Source=preload("res://game/disaster_source.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func slot_count(w:int)->int:
	if w<0 or w>=9:return 0
	return int(Source.SOLDIERS[w])+int(Source.KINGS[w])+(1 if w==8 else 0)
static func row11(base:String)->Dictionary:
	if Yuan.read(base,"version.dat").get_string_from_ascii().strip_edges()!="5670":return {}
	var bytes=Yuan.read(base,"ini/GodLevelType.dat",65536)
	if bytes.is_empty() or bytes.find(0)>=0:return {}
	var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var s=codec._decode(bytes,codec._utf8_probe(bytes));var lines=s.split("\n",false)
	if lines.is_empty() or not lines[0].begins_with(";level name req_level req_godbaby_level godbaby_type godbaby_time hinder_type") or not "god_power_limit" in lines[0] or not "仙阶对应的灵气回复速度" in lines[0]:return {}
	var rows={}
	for line in lines:
		if line.begins_with(";"):continue
		var a=line.strip_edges().split("\t")
		if a.is_empty() or str(a[0]) not in ["0","1","2","3","4","5","6","11"]:continue
		if rows.has(a[0]) or a.size()!=20:return {}
		for i in range(2,20):
			if not a[i].is_valid_int():return {}
		rows[a[0]]=a
	for i in range(0,7):
		var a=rows.get(str(i),[])
		if a.size()!=20 or a[13]!="0":return {}
	var lo=rows.get("6",[]);var hi=rows.get("11",[])
	if lo.size()!=20 or lo[2]!="130" or lo[3]!="130" or lo[6]!="1":return {}
	if hi.size()!=20 or hi[1]!="初级地仙下阶" or hi[2]!="130" or hi[3]!="130" or hi[6]!="2" or hi[13]!="1000" or hi[19]!="10":return {}
	var ctx=HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256)!=OK or ctx.update(bytes)!=OK:return {}
	return {"rank":11,"name":hi[1],"hero_req":130,"yuan_req":130,"gp_limit":1000,"raw_recovery":10,"sha":ctx.finish().hex_encode()}
static func valid_sha(v)->bool:
	if not v is String or v.length()!=64:return false
	for c in v:
		if not c in "0123456789abcdef":return false
	return true
static func status(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"ok":true,"phase":"mortal","rank":0}
	var r=p[KEY];var ident=Yuan.owner(p)
	if not r is Dictionary or r.size()!=8 or r.get("schema")!=SCHEMA or ident.is_empty() or not Yuan.owner_matches(r.get("owner"),ident) or r.get("phase") not in ["pending","ascended","failed"] or r.get("mode") not in ["original","practice"] or not valid_sha(r.get("source_sha")) or not Role._exact_int(r.get("rank"),0,11) or not r.get("waves") is Array or not Role._exact_int(r.get("finished_at"),1,99999999999):return no("原有单机飞升记录异常；保留原档，不覆盖。")
	var finished=r.phase in ["pending","ascended"]
	if (finished and r.waves.size()!=9) or (not finished and (r.waves.is_empty() or r.waves.size()>9)) or (int(r.rank)!=(11 if r.phase=="ascended" else 0)):return no("单机晋升的真实战绩数或阶位记录不符；不覆盖。")
	for i in r.waves.size():
		var q=r.waves[i];var win=finished or i<r.waves.size()-1
		if not q is Dictionary or q.size()!=5 or q.get("index")!=i+1 or q.get("result")!=("win" if win else "lose") or q.get("enemy_count")!=slot_count(i) or q.get("lightning_pct")!=int(Source.LIGHTNING[i]) or not Role._exact_int(q.get("actual_lightning_loss"),0,4000000000):return no("单机晋升真实波次记录不一致；不覆盖。")
	return {"ok":true,"phase":r.phase,"rank":int(r.rank),"record":r.duplicate(true)}

## The effective grade is derived only from the original first-ascent record
## and complete advanced local earned receipts, never a free saved rank integer.
const Progress=preload("res://game/immortal_progress_record.gd")
const Heaven=preload("res://game/heaven_ascension_record.gd")
const HeavenLater=preload("res://game/heaven_progress_record.gd")
const Golden=preload("res://game/golden_progress_record.gd")
const REQUIREMENTS=[130,135,140,145,150,155,160,165,170]
const CAPS=[1000,1100,1210,1331,1464,1611,1772,1949,2144]
const ATTR=[5,5,5,10,10,10,15,15,20]
const TITLES=["初级地仙下阶","初级地仙中阶","初级地仙高阶","中级地仙下阶","中级地仙中阶","中级地仙高阶","高级地仙下阶","高级地仙中阶","高级地仙高阶"]
static func row_grade(base:String,r:int)->Dictionary:
	var begin=row11(base);var i=r-11
	var is_heaven=r>=Heaven.GRADE and r<=HeavenLater.MAX_RANK
	var is_golden=r>=Golden.GRADE and r<=Golden.MAX_RANK
	if begin.is_empty() or (not is_heaven and not is_golden and (i<0 or i>=REQUIREMENTS.size())):return {}
	var bytes=Yuan.read(base,"ini/GodLevelType.dat",65536)
	var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var s=codec._decode(bytes,codec._utf8_probe(bytes));var target=[]
	for ln in s.split("\n",false):
		var a=ln.strip_edges().split("\t")
		if a.is_empty() or a[0]!=str(r):continue
		if not target.is_empty():return {}
		# Exactly these two 5670 rows have one extra blank after the Golden count.
		if r in [31,32]:
			if a.size()!=21 or a[17]!="" or a[18]!="0" or a[19]!="0":return {}
			a.remove_at(17)
		if a.size()!=20:return {}
		target=a
	if is_heaven:
		var h=r-21;var lvl=HeavenLater.need_level(r)
		if target.size()!=20 or target[1]!=HeavenLater.TITLES[h] or target[2]!=str(lvl) or target[3]!=str(lvl) or target[6]!=str(11+h) or target[13]!=str(HeavenLater.CAPS[h]) or target[14]!="20" or target[15]!=str(HeavenLater.POINTS[h]) or target[16]!="0" or target[17]!="0" or target[18]!="0" or target[19]!=str(19+h):return {}
	elif is_golden:
		var g=r-Golden.GRADE;var lvl=Golden.need_level(r)
		if target.size()!=20 or target[1]!=Golden.TITLES[g] or target[2]!=str(lvl) or target[3]!=str(lvl) or target[6]!=str(20+g) or target[13]!=str(Golden.CAPS[g]) or target[14]!="20" or target[15]!="25" or target[16]!=str(Golden.POINTS[g]) or target[17]!="0" or target[18]!="0" or target[19]!=str(28+g):return {}
		for j in range(2,20):
			if not target[j].is_valid_int():return {}
	elif target.size()!=20 or target[1]!=TITLES[i] or target[2]!=str(REQUIREMENTS[i]) or target[3]!=str(REQUIREMENTS[i]) or target[6]!=str(i+2) or target[13]!=str(CAPS[i]) or target[14]!=str(ATTR[i]) or target[19]!=str(i+10):return {}
	# Both original-row reads must be the same file bytes.
	var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(bytes)
	if ctx.finish().hex_encode()!=begin.sha:return {}
	if is_golden:return {"rank":r,"name":target[1],"hero_req":Golden.need_level(r),"yuan_req":Golden.need_level(r),"gp_limit":Golden.CAPS[r-Golden.GRADE],"raw_recovery":28+r-Golden.GRADE,"points_limit":20,"heaven_points_limit":25,"golden_points_limit":Golden.POINTS[r-Golden.GRADE],"sha":begin.sha}
	if is_heaven:return {"rank":r,"name":target[1],"hero_req":HeavenLater.need_level(r),"yuan_req":HeavenLater.need_level(r),"gp_limit":HeavenLater.CAPS[r-21],"raw_recovery":19+r-21,"points_limit":20,"heaven_points_limit":HeavenLater.POINTS[r-21],"sha":begin.sha}
	return {"rank":r,"name":target[1],"hero_req":REQUIREMENTS[i],"yuan_req":REQUIREMENTS[i],"gp_limit":CAPS[i],"raw_recovery":i+10,"points_limit":ATTR[i],"sha":begin.sha}
static func effective_status(p:Dictionary,base:String="")->Dictionary:
	var first=status(p)
	if not first.ok:return first
	if first.phase!="ascended":return no("未完成真实初次飞升。")
	var progress=Progress.status(p,first)
	if not progress.ok:return progress
	var h=Heaven.status(p,progress,first.record.owner,first.record.source_sha)
	if not h.ok:return h
	var later=HeavenLater.status(p,h,first.record.owner,first.record.source_sha)
	if not later.ok:return later
	var gold=Golden.status(p,later,h.get("record",{}),first.record.owner,first.record.source_sha)
	if not gold.ok:return gold
	var out={"ok":true,"rank":int(gold.rank),"record":first.record,"history":progress.history}
	if h.exists:out.heaven=h.record
	if int(later.rank)>=Heaven.GRADE:out.heaven_history=later.history;out.heaven_stage=later.stage
	if int(later.rank)>=29:out.golden_history=gold.history;out.golden_stage=gold.stage
	if base!="":
		var a=row_grade(base,out.rank)
		if a.is_empty() or a.sha!=first.record.source_sha:return no("原仙阶表来源与已获得的真实资格不符。")
		out.source=a
	return out
static func training_cap(p:Dictionary,base:String="")->int:
	var status_=effective_status(p,base)
	if not status_.ok:return 130
	if int(status_.rank)>=29:
		var r=int(status_.rank);var next=Golden.next_rank(r)
		if next==0:return Golden.need_level(r)
		if base=="":return Golden.need_level(next)
		var g=row_grade(base,next)
		return int(g.yuan_req) if not g.is_empty() and g.sha==status_.record.source_sha else (188 if r==29 else Golden.need_level(r))
	if int(status_.rank)>=Heaven.GRADE:
		var r=int(status_.rank)
		if r>=HeavenLater.MAX_RANK:return HeavenLater.need_level(r)
		if base=="":return HeavenLater.need_level(r+1)
		var later=row_grade(base,r+1)
		return int(later.yuan_req) if not later.is_empty() and later.sha==status_.record.source_sha else HeavenLater.need_level(r)
	if int(status_.rank)==19:
		if base=="":return Heaven.LEVEL
		var h=row_grade(base,Heaven.GRADE)
		return int(h.yuan_req) if not h.is_empty() and h.sha==status_.record.source_sha else 170
	var next=int(status_.rank)+1
	if next>19:return 170
	if base=="" :return REQUIREMENTS[next-11]
	var a=row_grade(base,next)
	return int(a.yuan_req) if not a.is_empty() and a.sha==status_.record.source_sha else 130
