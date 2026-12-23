extends RefCounted
## Actual raw client rows, with an explicit interpretation contract. The
## original player/pet files have no column names; only the separate
## DblCultivationType file labels its own level XP/ordinary battle XP columns.
## Inferred threshold column is opt-in, never silently activated on a save.
const Codec=preload("res://runtime/content_db.gd")
const FILES={"hero":"levexp.dat","pet":"Eudemonlevexp.dat","cultivation":"DblCultivationType.ini"}
const SCHEMA="kx.xp-curve-source/1"
const MAX_LEVEL=250
const MAX_CELL=100000000000
const MAX_TOTAL=1000000000000000
var rows:Dictionary={}
var meta:Dictionary={}
var source=""
var error=""
static func integer(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and floor(float(v))==v and v>=lo and v<=hi
static func bad(why:String)->Dictionary:return {"ok":false,"message":why}
static func parse_rows(raw:String,width:int,cultivation:=false)->Dictionary:
	var table={};var kinds={}
	for line in raw.split("\n",false):
		line=line.strip_edges();if line.is_empty() or line.begins_with(";"):continue
		var cells=line.replace("\t"," ").split(" ",false)
		if cells.size()!=width:return bad("源经验行列数不符")
		var nums=[]
		for c in cells:
			if c.length()>12 or not c.is_valid_int() or not integer(int(c),0,MAX_CELL):return bad("源经验字段不是范围内的整数")
			nums.append(int(c))
		var kind=int(nums[0]) if cultivation else 0;var shift=1 if cultivation else 0
		var level:int=nums[shift];var key="%d:%d"%[kind,level]
		if level<1 or level>MAX_LEVEL or (cultivation and kind not in [1,2,4]) or nums[shift+1]<1 or table.has(key):return bad("等级/职业类型重复、非法或空门槛")
		table[key]=nums;kinds[kind]=int(kinds.get(kind,0))+1
	if kinds.size()!=(3 if cultivation else 1):return bad("源职业类型缺失")
	for kind in kinds:
		if kinds[kind]!=MAX_LEVEL:return bad("源等级1–250不连续")
	return {"ok":true,"rows":table,"count":table.size(),"kinds":kinds.keys()}
func open(base:String)->Dictionary:
	rows={};meta={};source=base;error=""
	var c=Codec.new();c.root_path=base
	var next={};var signatures={}
	for k in FILES:
		var p=c._safe_file(["ini",FILES[k]])
		var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()>1000000 or f.get_length()==0:error="缺少合法来源 "+FILES[k];return bad(error)
		var b=f.get_buffer(f.get_length())
		if b.find(0)>=0:error="经验来源不是文本 "+FILES[k];return bad(error)
		# The only non-ASCII row in the verified sample is the commented
		# cultivation heading. Never decode arbitrary source into executable code.
		var parsed=parse_rows(b.get_string_from_ascii(),8 if k=="hero" else 6,k=="cultivation")
		if not parsed.ok:error=FILES[k]+": "+parsed.message;return bad(error)
		var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(b)
		next[k]=parsed.rows;signatures[k]=hash_.finish().hex_encode()
	rows=next;meta={"schema":SCHEMA,"signatures":signatures,"counts":{"hero":rows.hero.size(),"pet":rows.pet.size(),"cultivation":rows.cultivation.size()},"interpretation":"人物/幻兽第2列用途为基于文件结构和旁证的解释；双修表列有明确标题，类型号尚未映射具体身份。"}
	return {"ok":true,"counts":meta.counts.duplicate()}
func fresh()->bool:
	if meta.is_empty() or source.is_empty():return false
	var db=Codec.new();db.root_path=source
	for kind in FILES:
		var p=db._safe_file(["ini",FILES[kind]])
		if p=="" or FileAccess.get_size(p)>1000000 or FileAccess.get_sha256(p)!=meta.signatures[kind]:return false
	return true
func original_row(kind:String,level:int,source_kind:=0)->Array:
	if kind not in FILES or not integer(level,1,MAX_LEVEL):return []
	if kind!="cultivation" and source_kind!=0:return []
	return rows.get(kind,{}).get("%d:%d"%[source_kind,level],[]).duplicate()
func threshold(kind:String,level:int,numerator:=1,denominator:=1,source_kind:=0)->int:
	if not integer(numerator,1,10000) or not integer(denominator,1,10000):return -1
	# Cultivation type is intentionally NOT guessed from actual role/body type.
	var r=original_row(kind,level,source_kind)
	if r.is_empty():return -1
	var c:int=r[2 if kind=="cultivation" else 1]
	@warning_ignore("integer_division")
	return maxi(1,(c*numerator+denominator-1)/denominator)
func advance(kind:String,level:int,xp:int,earned:int,numerator:=1,denominator:=1,cap:=MAX_LEVEL,source_kind:=0)->Dictionary:
	# Pure transactional preview; caller controls when a normalized value may be
	# written. No fallback if the requested source is missing or out of scope.
	if not integer(level,1,MAX_LEVEL) or not integer(cap,level,MAX_LEVEL) or not integer(xp,0,MAX_TOTAL) or not integer(earned,0,MAX_TOTAL-xp):return bad("等级或经验超范围")
	var start_need=threshold(kind,level,numerator,denominator,source_kind)
	if start_need<=0 or xp>=start_need:return bad("等级经验状态不符合选定门槛，不能静默迁移")
	if level==cap:return {"ok":true,"level":level,"xp":xp,"levels":0,"accepted":0,"discarded":earned,"need":start_need}
	var cur=level;var total=xp+earned;var need=start_need
	while cur<cap and total>=need:
		total-=need;cur+=1;need=threshold(kind,cur,numerator,denominator,source_kind)
		if need<=0:return bad("后续原等级门槛缺失")
	var remain=0 if cur==cap else total;var discarded=total-remain
	return {"ok":true,"level":cur,"xp":remain,"levels":cur-level,"accepted":earned-discarded,"discarded":discarded,"need":need}
func identity(kind:String,numerator:int,denominator:int,source_kind:=0)->String:
	if threshold(kind,1,numerator,denominator,source_kind)<=0:return ""
	return JSON.stringify([SCHEMA,kind,meta.signatures[kind],numerator,denominator,source_kind]).sha256_text()
