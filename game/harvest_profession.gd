extends RefCounted
## 5670 woodworker/miner source type and actual level thresholds. No original
## award rate or threshold interpretation is inferred as certain. The local
## ledger starts with actual new completed gathering only, never old stock.
const Reader=preload("res://world/source_reader.gd")
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const CFG="res://rules/harvest_profession.json"
const LOCAL="user://harvest_profession.local.json"
const KEY="local_harvest_profession_v1"
const RAW="singleplayer_raw_collection"
const TOOLS="local_production_tools_v1"
const NAMES={"3001":"木工（伐木）","4001":"矿工"}
const SOURCE_NAMES={"3001":"木工","4001":"矿工"}
const FAMILY={"3001":"812","4001":"811"}
const MATERIAL={"100":"4001","110":"4001","120":"4001","121":"4001","200":"3001","210":"3001","220":"3001"}
const FILES=["ini/ViceProfessionType.ini","ini/ViceProfessionLevel.ini","ini/StrRes.ini","ini/Card.ini"]
const MAX_EVENTS=8192
const CAP=2000000000
var source=""
var raw_source=""
var sig=""
var policy={}
var levels={}
var seals={}
var why=""
static var source_cache={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
func bad(s:String)->bool:why=s;sig="";levels={};return false
static func config()->Dictionary:
	var q=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not q is Dictionary or q.size()!=6 or q.get("schema")!="kx.local-harvest-profession/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>1024:return {}
		var text=f.get_as_text();var a=JSON.parse_string(text)
		if not a is Dictionary or a.is_empty():return {}
		for k in a:
			if k=="schema" or not q.has(k) or text.count('"'+str(k)+'"')!=1:return {}
			q[k]=a[k]
	if not q.get("enabled") is bool or not q.get("strict_tool_level") is bool or (q.strict_tool_level and not q.enabled) or not Role._exact_int(q.get("xp_per_unit"),1,10000) or not Role._exact_int(q.get("threshold_divisor"),1,100000) or q.get("threshold_mode") not in ["cumulative","incremental"]:return {}
	q.xp_per_unit=int(q.xp_per_unit);q.threshold_divisor=int(q.threshold_divisor)
	return q
static func digest(x)->bool:return x is String and x.length()==64 and x.is_valid_hex_number()
static func integer(x:String,lo:int,hi:int)->bool:return x.is_valid_int() and x==str(int(x)) and int(x)>=lo and int(x)<=hi
static func family_prof(kind:String)->String:return "4001" if kind=="811" else "3001" if kind=="812" else ""
static func utf8_all(b:PackedByteArray)->bool:
	var i=0
	while i<b.size():
		var x=int(b[i]);i+=1
		if x<128:continue
		var n=1 if x>=194 and x<=223 else 2 if x>=224 and x<=239 else 3 if x>=240 and x<=244 else -1
		if n<0 or i+n>b.size():return false
		var first=int(b[i])
		if x==224 and first<160 or x==237 and first>=160 or x==240 and first<144 or x==244 and first>=144:return false
		for j in n:
			if (int(b[i+j])&192)!=128:return false
		i+=n
	return true
func prepare(root:String,raw_sig:String)->bool:
	source=root;raw_source=raw_sig;sig="";levels={};seals={};policy=config()
	if policy.is_empty() or not digest(raw_source):return bad("采集职业本机参数/原原料身份无效。")
	var r=Reader.new();r.open(root)
	var version=r.locate("version.dat")
	if version=="" or FileAccess.get_size(version)>128 or FileAccess.get_file_as_string(version).strip_edges()!="5670":return bad("原双职业仅核5670来源。")
	seals["version.dat"]=[version,FileAccess.get_size(version),FileAccess.get_modified_time(version),FileAccess.get_sha256(version)]
	var meta={"version.dat":[version,FileAccess.get_size(version),FileAccess.get_modified_time(version)]}
	for rel in FILES:
		var p=r.locate(rel);var size_=FileAccess.get_size(p) if p!="" else 0
		if p=="" or size_<1 or size_>8388608:return bad("缺原职业资料 "+rel)
		meta[rel]=[p,size_,FileAccess.get_modified_time(p)]
	if source_cache.get("meta")==meta and source_cache.get("source")==root and source_cache.get("raw")==raw_source:
		seals=source_cache.seals.duplicate(true);levels=source_cache.levels.duplicate(true);sig=source_cache.sig;why=source_cache.why;return true
	var db=DB.new();db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));var decoded={}
	for rel in FILES:
		var p=str(meta[rel][0]);var f=FileAccess.open(p,FileAccess.READ)
		if f==null or f.get_length()!=meta[rel][1]:return bad("原职业资料变化 "+rel)
		var b=f.get_buffer(f.get_length());if b.has(0):return bad("原职业源未经明文验证 "+rel)
		var utf=utf8_all(b)
		if b.size()>=3 and b[0]==239 and b[1]==187 and b[2]==191 and not utf:return bad("原职业源UTF8标记与实际编码不一致 "+rel)
		decoded[rel]=db._decode(b,utf).trim_prefix("\uFEFF")
		var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);var digest_=h.finish().hex_encode()
		if FileAccess.get_sha256(p)!=digest_ or FileAccess.get_modified_time(p)!=meta[rel][2]:return bad("原职业源读取中变更。")
		seals[rel]=[p,b.size(),meta[rel][2],digest_]
	var types={}
	for line in decoded[FILES[0]].split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty() or not NAMES.has(a[0]):continue
		if a.size()!=13 or types.has(a[0]) or a[1]!=SOURCE_NAMES[a[0]] or a[12]!=a[1]:return bad("原双职业类型行冲突或名称不符。")
		types[a[0]]=true
	var rows={};var ids={}
	for line in decoded[FILES[1]].split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<2 or not NAMES.has(a[1]):continue
		if a.size()!=27 or not integer(a[0],1,1000000) or ids.has(a[0]) or not integer(a[2],1,10) or not integer(a[3],30,120) or not integer(a[5],0,1000000000):return bad("原双职业等级数字行不符。")
		ids[a[0]]=true;var kind=a[1];var lv=int(a[2])
		if int(a[3])!=20+lv*10 or (lv==10 and a[5]!="0") or (lv<10 and int(a[5])<=0):return bad("原人物门槛30～120或等级阈值终端改变。")
		if not rows.has(kind):rows[kind]={}
		if rows[kind].has(lv):return bad("原双职业等级重复。")
		rows[kind][lv]={"id":a[0],"hero":int(a[3]),"raw_next":int(a[5])}
	if types.size()!=2 or rows.size()!=2:return bad("原两职业资料缺失。")
	for k in NAMES:
		if rows[k].size()!=10:return bad("原职业各十等级资料不齐。")
		var ordered=[];var prev=0
		for lv in range(1,11):
			var x=rows[k].get(lv,{})
			if x.is_empty() or (lv<10 and x.raw_next<=prev):return bad("原经验数列异常。")
			ordered.append(x);prev=x.raw_next
		levels[k]=ordered
	var strings=decoded[FILES[2]]
	for s in ["161435=要求伐木工等级%d级","161436=挖矿等级需求：%d级","215506=您尚未获得矿工职业资格","215511=您尚未获得伐木工职业资格","215538=%s等级提升后，装备需要伐木工等级为%d级以上，将暂时无法装备。","215539=%s等级提升后，装备需要矿工等级为%d级以上，将暂时无法装备。"]:
		if strings.count(s)!=1:return bad("原职业资格或工具职业等级说明不唯一。")
	var cards=decoded[FILES[3]]
	for pair in [["130010","成为矿工"],["130011","矿工等级提升"],["130012","成为伐木工"],["130013","伐木工等级提升"]]:
		var key="["+pair[0]+"]"
		if cards.count(key)!=1:return bad("原职业资格/等级卡记录不唯一。")
		var section=cards.substr(cards.find(key));var next=section.find("[",key.length())
		if next>=0:section=section.left(next)
		if section.count("Name="+pair[1])!=1:return bad("原职业卡名称与类型不符。")
	var keys=seals.keys();keys.sort();var hashes=[]
	for k in keys:hashes.append(k+":"+str(seals[k][3]))
	sig="|".join(hashes).sha256_text()
	why="5670双职业各10行、人物等级及工具职业条件已核；经验获得和阈值解释为本机可配置。"
	source_cache={"source":source,"raw":raw_source,"meta":meta.duplicate(true),"seals":seals.duplicate(true),"levels":levels.duplicate(true),"sig":sig,"why":why}
	return true
func fresh(deep:bool=true)->bool:
	if sig=="" or policy!=config() or seals.size()!=FILES.size()+1:return false
	var r
	if deep:r=Reader.new();r.open(source)
	for rel in seals:
		var s=seals[rel];var p=r.locate(rel) if deep else str(s[0])
		if p=="" or p!=s[0] or FileAccess.get_size(p)!=s[1] or FileAccess.get_modified_time(p)!=s[2] or (deep and FileAccess.get_sha256(p)!=s[3]):return false
	return true
func threshold(kind:String,lv:int,div:int,mode:String)->int:
	if lv<=1:return 0
	var a=levels.get(kind,[])
	if lv>10 or a.size()!=10 or div<1:return CAP
	var total=int(a[lv-2].raw_next)
	if mode=="incremental":
		total=0
		for i in range(lv-1):total+=int(a[i].raw_next)
	return ceili(float(total)/div)
func rank_for(kind:String,xp:int,hero:int,div:int,mode:String)->int:
	var lv=0
	for i in range(1,11):
		if hero>=int(levels[kind][i-1].hero) and xp>=threshold(kind,i,div,mode):lv=i
	return lv
static func good_tool(kind:String,id)->bool:
	if not FAMILY.has(kind) or not id is String or id.length()!=6 or id.left(3)!=FAMILY[kind] or not id.substr(3,2).is_valid_int() or not id.right(1).is_valid_int():return false
	var lv=int(id.substr(3,2));var grade=int(id.right(1))
	return lv>=1 and lv<=10 and grade>=0 and grade<=4 and id==FAMILY[kind]+"%02d%d"%[lv,grade]
static func good_uid(id:String,uid)->bool:return digest(uid) or (id in ["811010","812010"] and uid=="legacy_"+id)
static func good_site(site,material:String)->bool:
	if not site is String or site.length()>150:return false
	var a=site.split("/",true)
	if a.size()!=3 or a[0].is_empty() or a[0].length()>64 or a[0]!=a[0].to_lower() or a[2]!=material:return false
	for ch in a[0].to_ascii_buffer():
		if not (ch>=97 and ch<=122 or ch>=48 and ch<=57 or ch in [45,95]):return false
	var b=a[1].split(",",true)
	return b.size()==2 and integer(b[0],0,100000) and integer(b[1],0,100000)
func blank(p:Dictionary)->Dictionary:
	return {"v":1,"owner":Rest.owner(p),"source":sig,"raw_source":raw_source,"events":[]}
func inspect(p:Dictionary)->Dictionary:
	if sig=="" or levels.size()!=2 or Rest.owner(p)=="":return {}
	var d=p.get(KEY,blank(p))
	if not d is Dictionary or d.size()!=5 or not Role._exact_int(d.get("v"),1,1) or d.get("owner")!=Rest.owner(p) or d.get("source")!=sig or d.get("raw_source")!=raw_source or not d.get("events") is Array or d.events.size()>MAX_EVENTS:return {}
	var stats={"3001":{"rank":0,"xp":0,"jobs":0},"4001":{"rank":0,"xp":0,"jobs":0}}
	var seen={};var seq=0;var last=0
	for e in d.events:
		seq+=1
		if not e is Array or e.size()!=15 or not Role._exact_int(e[0],seq,seq) or not e[1] in NAMES or not Role._exact_int(e[2],maxi(1,last),Rest.MAX_TIME) or not Role._exact_int(e[3],30,100000) or not good_tool(e[1],e[4]) or not good_uid(str(e[4]),e[5]) or MATERIAL.get(e[6],"")!=e[1] or not good_site(e[7],e[6]) or not Role._exact_int(e[8],1,10000) or not Role._exact_int(e[9],1,10000) or not Role._exact_int(e[10],1,100000) or e[11] not in ["cumulative","incremental"]:return {}
		var key=e[7]+":"+str(int(e[2]))
		if seen.has(key):return {}
		seen[key]=true;last=int(e[2])
		var s=stats[e[1]]
		var gain=0 if s.rank==0 else mini(CAP-int(s.xp),int(e[8])*int(e[9]))
		var xp=int(s.xp)+gain
		var rank=1 if s.rank==0 else maxi(int(s.rank),rank_for(e[1],xp,int(e[3]),int(e[10]),e[11]))
		if not Role._exact_int(e[12],gain,gain) or not Role._exact_int(e[13],xp,xp) or not Role._exact_int(e[14],rank,rank):return {}
		s.rank=rank;s.xp=xp;s.jobs+=1
	return {"ledger":d,"stats":stats,"last":last,"seen":seen}
func effective(p:Dictionary,kind:String,earned:int)->int:
	var lim=0
	if levels.has(kind):
		for row in levels[kind]:
			if int(p.get("level",0))>=int(row.hero):lim+=1
	return mini(earned,lim)
func status(p:Dictionary,kind:String,review:Dictionary={})->Dictionary:
	if review.is_empty():review=inspect(p)
	if review.is_empty() or not NAMES.has(kind):return {"ok":false,"rank":0,"effective":0,"xp":0,"next":0,"hero":30,"jobs":0}
	var s=review.stats[kind];var r=int(s.rank);var next=mini(10,r+1)
	return {"ok":true,"rank":r,"effective":effective(p,kind,r),"xp":s.xp,"jobs":s.jobs,"next":threshold(kind,next,int(policy.threshold_divisor),policy.threshold_mode) if r<10 else 0,"hero":levels[kind][next-1].hero}
## Optimistic record budget: assumes every new work awards maximum configured
## batch and that the player reaches the actual hero gate (120). No grants.
func record_budget(stats:Dictionary,used:int,batch:int)->Dictionary:
	var needed=0
	var effective_batch=maxi(1,batch)*int(policy.xp_per_unit)
	for kind in NAMES:
		var a=stats[kind]
		if int(a.rank)>=10:continue
		var missing=maxi(0,threshold(kind,10,int(policy.threshold_divisor),policy.threshold_mode)-int(a.xp))
		needed+=(1 if int(a.rank)==0 else 0)+maxi(1,ceili(float(missing)/float(effective_batch)))
	var remaining=maxi(0,MAX_EVENTS-used)
	return {"used":used,"remaining":remaining,"needed":needed,"insufficient":needed>remaining,"near":remaining<=128}
func work_rule(p:Dictionary,kind:String,req:int,needs_status:bool=true)->Dictionary:
	if policy.is_empty() or config()!=policy:return no("采集职业开发参数无效或已变，请重开资料。")
	# Default UI visit only needs the legacy-compatible eligibility result.
	# Full history is independently revalidated at work commit/strict gate.
	if not policy.strict_tool_level and not needs_status:return {"ok":true}
	var review=inspect(p) if sig!="" else {}
	var s=status(p,kind,review) if not review.is_empty() else {"ok":false,"rank":0,"effective":0,"xp":0}
	# Compatibility preserves existing tools and work; no fake rank or hidden XP.
	if not policy.strict_tool_level:return {"ok":true,"state":s,"message":"本机兼容，原职业条件另列，不冒称取得相应职业。"}
	if not s.ok or int(p.level)<30:return no("严格职业条件：需真实原表、有效职业账及原人物30级；未满足不开始。")
	if int(s.rank)<10 and review.ledger.events.size()>=MAX_EVENTS:return no("职业成长流水已满8192条；严格模式保留旧记录，未达上限职业不可再发成长。可关闭严格继续只采材料。")
	var possible=1 if int(s.rank)==0 else int(s.effective)
	if req>possible:return no("严格模式：唯一现持工具要求原%s Lv%d，当前有效Lv%d；保留工具。可关闭严格参数走兼容工作养成后再开启，不免费降级。"%[NAMES[kind],req,s.effective])
	return {"ok":true,"state":s,"message":"严格原职业门槛已核。"}
func upgrade_notice(p:Dictionary,kind:String,req:int)->Dictionary:
	var q=work_rule(p,kind,req)
	if not q.ok:return q
	var s=q.state
	var text="原%s等级需求%d；当前实际有效Lv%d。"%[NAMES[kind],req,int(s.get("effective",0))]
	if not s.get("ok",false):text+="原双职业资料或记录未核；本机兼容，不授原资格。"
	elif req>int(s.get("effective",0)):
		text+="原提示：未达职业等级将暂无法装备；本机兼容保留原工具可工作，不自动授等级。" if not policy.strict_tool_level else "基础工具须真实工作取得资格。"
	return {"ok":true,"notice":text,"rank":int(s.get("rank",0)),"effective":int(s.get("effective",0)),"source":sig,"policy":policy.duplicate(true),"receipt_sha":JSON.stringify(p.get(KEY,{})).sha256_text()}
func stage(before:Dictionary,after:Dictionary,material:String,site:String,units:int,now:int,tool:String,uid:String)->Dictionary:
	if not policy.get("enabled",false):return {"ok":true,"changed":false,"message":"本机采集职业成长已关闭；旧记录保留。"}
	if not fresh() or not MATERIAL.has(material):return no("原职业来源或调参已变，未记职业成长。")
	var kind=MATERIAL[material];var hero=int(before.get("level",0))
	if hero<30:return {"ok":true,"changed":false,"message":"原人物30级方可取双职业资格；现在是本机练习工作，不授职业。"}
	var state=inspect(before)
	if state.is_empty() or not Role._exact_int(now,maxi(1,int(state.last)),Rest.MAX_TIME) or not Role._exact_int(units,1,10000) or not good_tool(kind,tool) or not good_uid(tool,uid) or not good_site(site,material) or before.get("inventory",{}).get(tool,0)!=1 or Rest.owner(before)!=Rest.owner(after):return no("真实工具、职业或工作收据未核；未记职业成长。")
	# A real raw completion candidate must already contain exactly this new
	# cargo and matching cooldown, with no unrelated changes.
	var old=before.get(RAW,{}).get("cargo",{});var next=after.get(RAW,{})
	if not next.get("cargo") is Dictionary or next.get("source")!=raw_source or not Role._exact_int(next.get("last"),now,now) or not Role._exact_int(next.get("until",{}).get(site),now+1,4102444800):return no("真实原货候选/时间未核；未记职业成长。")
	var expected=old.duplicate(true);expected[material]=int(expected.get(material,0))+units
	if not Compare.same_data(expected,next.cargo) or not Compare.same_data(before.inventory,after.inventory) or not Compare.same_data(before.get(TOOLS,{}),after.get(TOOLS,{})) or before.gold!=after.gold or before.wins!=after.wins or before.level!=after.level:return no("非同一真实工作候选，未记职业成长。")
	var s=state.stats[kind]
	if int(s.rank)>=10:return {"ok":true,"changed":false,"message":"已达原职业等级上限10；本次合法工作继续发原料，不再追加职业XP或流水。"}
	if state.ledger.events.size()>=MAX_EVENTS or state.seen.has(site+":"+str(now)):return no("职业流水已满或重复工作票；未记职业成长。")
	var l=state.ledger.duplicate(true)
	var gain=0 if s.rank==0 else mini(CAP-int(s.xp),units*int(policy.xp_per_unit));var xp=int(s.xp)+gain
	var rank=1 if s.rank==0 else maxi(int(s.rank),rank_for(kind,xp,hero,int(policy.threshold_divisor),policy.threshold_mode))
	l.events.append([l.events.size()+1,kind,now,hero,tool,uid,material,site,units,int(policy.xp_per_unit),int(policy.threshold_divisor),policy.threshold_mode,gain,xp,rank])
	var candidate=after.duplicate();candidate[KEY]=l
	if inspect(candidate).is_empty():return no("职业候选流水校验失败；未记职业成长。")
	after[KEY]=l
	return {"ok":true,"changed":true,"kind":kind,"gain":gain,"rank":rank,"message":("首次真实工作，取得原%s Lv1资格。"%NAMES[kind]) if s.rank==0 else ("%s +%d本机职业经验，当前Lv%d。"%[NAMES[kind],gain,rank])}
