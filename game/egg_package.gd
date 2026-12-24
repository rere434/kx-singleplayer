extends RefCounted
## Actual paid original native packs and held eggs; no direct silver sale.
const Role=preload("res://game/role_creation.gd")
const Heart=preload("res://game/school_heart_ledger.gd")
const Links=preload("res://game/direct_egg_sources.gd")
const ReviewedLinks=preload("res://game/reviewed_dedicated_egg_links.gd")
const AmountOne=preload("res://game/reviewed_amount1_egg.gd")
const StoneLedger=preload("res://game/pet_stone_ledger.gd")
const SourcePathBatch=preload("res://runtime/source_path_batch.gd")
const DB=preload("res://runtime/content_db.gd")
const Rest=preload("res://game/local_rest.gd")
const OFFICE="2014804"
const DIRECT_KEY="local_spirit_egg_purchases"
const GoldEgg=preload("res://game/city_egg_trade.gd")
const City=preload("res://game/city_egg_source.gd")
const Crystal=preload("res://game/crystal_donor.gd")
var crystal_binding=""
var city_rows={}
const DIRECT_RESERVE=["10200600","10202040","10403000","10403100","10201800","10200800"]
# These three also require an explicit original SynPetEgg mapping at purchase time.
const DIRECT_BRIDGED=["10100110","10200110","10401800"]
const DIRECT_CHOICES=["10200600","10202040","10403000","10403100","10201800","10200800","10100110","10200110","10401800"]
const SPIRIT="res://game/local_spirit_shop.gd"
const NATIVE_CHOICES=["10201600","10301800","10312000","10402500","10402600","10402700"]
const OFFICE_CHOICES=["10402900","10402100","10401700","10101000","10100200","10100700","10200110","10401600","10300400","10201100","10201700","10300510","10401800","10101300","10200300"]
const PACKS={
	"2007985":{"name":"原生蛋宠包（5个）","qty":5,"price":10},
	"2007998":{"name":"原生蛋宠包（10个）","qty":10,"price":10},
	"2014804":{"name":"官职蛋宠包（30个）","qty":30,"price":50}
}
const EGGS={
	"10201600":{"type":"201600","name":"飞天"},"10301800":{"type":"301800","name":"见习死神"},"10312000":{"type":"312000","name":"忍者猫"},"10402500":{"type":"402500","name":"罗汉熊"},"10402600":{"type":"402600","name":"仙人球"},"10402700":{"type":"402700","name":"雪猿"},
	"10402900":{"type":"402900","name":"椰子熊","look":"415"},
	"10402100":{"type":"402100","name":"秘色狐","look":"401"},
	"10401700":{"type":"401700","name":"海贼羊","look":"412"},
	"10101000":{"type":"101000","name":"鲶鱼卫","look":"478"},
	"10100200":{"type":"100200","name":"霸王鳄","look":"408"},
	"10100700":{"type":"100700","name":"魔灯","look":"442"},
	"10200110":{"type":"200110","name":"火云老道","look":"101"},
	"10401600":{"type":"401600","name":"蒙玛","look":"409"},
	"10300400":{"type":"300400","name":"小僵尸","look":"464"},
	"10201100":{"type":"201100","name":"金刚","look":"105"},
	"10201700":{"type":"201700","name":"金角","look":"500","raw_emoney":"3"},
	"10300510":{"type":"300510","name":"小骷髅","look":"437"},
	"10401800":{"type":"401800","name":"酋长","look":"480","raw_emoney":"3"},
	"10101300":{"type":"101300","name":"小龙女","look":"444"},
	"10200300":{"type":"200300","name":"蛇女","look":"117"},
	"10200600":{"type":"200600","name":"炒王","look":"114"},
	"10202040":{"type":"202040","name":"丹童子","look":"495"},
	"10403000":{"type":"403000","name":"小啵猴","look":"501"},
	"10403100":{"type":"403100","name":"蝴蝶宠","look":"468","raw_emoney":"10"},
	"10201800":{"type":"201800","name":"灯神蓝波","look":"448","raw_emoney":"10"},
	"10200800":{"type":"200800","name":"贪官","look":"111","raw_emoney":"5"},
	"10100110":{"type":"100110","name":"海狮","look":"400"}
}
const KEY="local_native_egg_packages"
const SECRET_KEY="local_secret_egg_redemption_v1"
const SECRET_SCHEMA="kx.reviewed-secret-egg/1"
const SECRET_PARCEL="2014870"
const SECRET_EGG="10100200"
const SECRET_TYPE="100200"
const ORIGINAL_CONTROL_PACK="2001214"
# Each reviewed link requires the actual new and old full descriptions to match,
# old original mapped package with qty1, and unique explicit original egg map.
# No candidate for 诸葛亮2014878: its old control package correspondence is absent.
const SECRET_ROUTES={
	"2014870":["2001214","10100200","100200","霸王鳄","3000236","2"],
	"2014876":["2001243","10100300","100300","卜卜","3000265","2"],
	"2014875":["2001244","10101500","101500","海马","3000266","2"],
	"2014861":["2001235","10401700","401700","海贼羊","3000257","2"],
	"2014877":["2001222","10100800","100800","红刀","3000244","3"],
	"2014863":["2001230","10200110","200110","火云老道","3000252","2"],
	"2014862":["2001221","10201100","201100","金刚","3000243","2"],
	"2014872":["2001223","10201700","201700","金角","3000245","3"],
	"2014871":["2001249","10401600","401600","蒙玛","3000271","2"],
	"2014864":["2001225","10101000","101000","鲶鱼卫","3000247","2"]
}
const MAX=100000000
const STOCK_CAP=999999
const VESSEL="res://game/immortal_vessel.gd"
static var cache
static var spirit_source_cache
var root=""
var births
var facts={}
var files={}
var pack_rows={}
var portraits={}
var direct_rows={}
var reviewed_links={}
var reviewed_link_reader
var limited_link_reader
var limited_reviewed={}
var limited_rows={}
var source_defs={}
var type_lookup={}
var secret_binding={}
var secret_bindings={}
var heart_rows={}
func egg_for_type(sid:String)->String:return str(type_lookup.get(sid,""))
func direct_ids()->Array:
	var out=DIRECT_CHOICES.duplicate();var ids=direct_rows.keys();ids.sort()
	for e in ids:
		if not out.has(e):out.append(e)
	# The separate optional catalogue is not added to the old/default menu.
	var local_ids=limited_rows.keys();local_ids.sort()
	for e in local_ids:
		if disabled_reason(e)=="" and not out.has(e):out.append(e)
	return out
func offer_for(e:String)->Dictionary:return direct_rows.get(e,limited_rows.get(e,{}))
func limited_reason(e:String)->String:
	if not limited_reviewed.has(e):return ""
	if not facts.has(e):return "该旗1候选的两表现价、原物品限制、双外观或原头像未全核。"
	return AmountOne.reason(limited_reviewed[e],AmountOne.cfg())
func limited_remaining(e:String,p:Dictionary,ledger_:Dictionary={})->int:
	if not limited_rows.has(e):return STOCK_CAP
	var c=AmountOne.cap(limited_reviewed[e],AmountOne.cfg())
	var d=ledger_ if not ledger_.is_empty() else direct_ledger(p)
	return 0 if d.is_empty() else maxi(0,c-int(d.counts.get(e,0)))
func limited_guard(e:String,p:Dictionary,d:Dictionary)->Dictionary:
	if not limited_rows.has(e):return {}
	var policy=AmountOne.cfg()
	return {"kind":limited_reviewed[e].kind,"lifetime_cap":AmountOne.cap(limited_reviewed[e],policy),"already_bought":int(d.counts.get(e,0)),"left":limited_remaining(e,p,d)}
func disabled_reason(e:String)->String:
	var mode=Links.policy()
	if mode=="":return "本机购蛋准入参数无效；原持蛋保留。"
	if mode=="disabled":return "本机已关闭新的灵石购蛋；原持蛋保留。"
	if mode=="reviewed_only" and e not in DIRECT_CHOICES:return "本机仅允许此前人工核验的九项，未开放自动购蛋。"
	return limited_reason(e)
static func n(v,lo:int=0,hi:int=MAX)->bool:return Role._exact_int(v,lo,hi)
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func digest(b:PackedByteArray)->String:
	var h=HashingContext.new();h.start(HashingContext.HASH_SHA256)
	if not b.is_empty():h.update(b)
	return h.finish().hex_encode()
var last_strict_scans=0
var last_strict_entries=0
var last_prepare_scans=0
func read(batch,rel:String,cap:int)->PackedByteArray:
	var path=batch.safe_file(Array(rel.split("/")))
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	var b=PackedByteArray()
	if f!=null:
		if f.get_length()<=cap:b=f.get_buffer(f.get_length())
		f.close()
	files[rel]={"path":path,"size":b.size(),"sha":digest(b),"mtime":FileAccess.get_modified_time(path) if path!="" else 0}
	last_prepare_scans=batch.scans
	return b
func fresh(deep:bool=false)->bool:
	# New snapshot for *each* deep confirmation. No directory inventory can
	# survive from prior UI/quote/transaction; every expected SHA still checked.
	var batch=SourcePathBatch.new(root)
	last_strict_scans=0;last_strict_entries=0
	for k in files:
		var r=files[k]
		if r.path=="" or deep:
			var resolved=batch.safe_file(Array(k.split("/")))
			last_strict_scans=batch.scans;last_strict_entries=batch.entries
			if resolved!=r.path:return false
		if r.path=="":continue
		if not FileAccess.file_exists(r.path) or FileAccess.get_size(r.path)!=r.size or FileAccess.get_modified_time(r.path)!=r.mtime or (deep and FileAccess.get_sha256(r.path)!=r.sha):return false
	return (reviewed_link_reader==null or reviewed_link_reader.current(deep)) and (limited_link_reader==null or limited_link_reader.current(deep))
static func source(path:String,ledger,deep:bool=false):
	if cache==null or cache.root!=path or cache.births!=ledger or not cache.fresh(deep):
		cache=load("res://game/egg_package.gd").new();cache.prepare(path,ledger)
	return cache
static func egg_for(sid:String)->String:
	for id in EGGS:
		if EGGS[id].type==sid:return id
	return ""
static func is_pack(id:String)->bool:return id==Crystal.BOX or PACKS.has(id) or City.ROUTES.has(id) or Heart.BOXES.has(id)
static func pack_info(id:String)->Dictionary:
	if id==Crystal.BOX:return {"name":"水晶儿蛋宠礼包","qty":1,"price":27}
	if Heart.BOXES.has(id):return {"name":Heart.BOXES[id].name+"蛋宠礼包","qty":1,"price":0}
	return {"name":City.ROUTES[id][2]+"蛋宠礼包","qty":1,"price":50000} if City.ROUTES.has(id) else PACKS.get(id,{})
static func choices(id:String)->Array:
	if id==Crystal.BOX:return [Crystal.EGG]
	if City.ROUTES.has(id):return [City.ROUTES[id][1]]
	if Heart.BOXES.has(id):return [Heart.BOXES[id].egg]
	return OFFICE_CHOICES.duplicate() if id==OFFICE else (NATIVE_CHOICES.duplicate() if PACKS.has(id) else [])
static func expected_look(sid:String)->String:
	var e=egg_for(sid)
	return str(EGGS[e].get("look",Role.NATIVE.get(sid,""))) if e!="" else ""
# Previously paid stock has priority; use this actual earned receipt only after it.
static func secret_nonce(p:Dictionary,egg:String)->String:
	if not SECRET_ROUTES.values().any(func(v):return v[1]==egg):return ""
	var earned=p.get(SECRET_KEY,{})
	var held=p.get(KEY,{})
	var direct=p.get(DIRECT_KEY,{})
	if not earned is Dictionary or not earned.get("receipts",{}) is Dictionary or not held is Dictionary or not held.get("started",{}) is Dictionary or not held.get("opened",{}) is Dictionary or not direct is Dictionary or not direct.get("receipts",{}) is Dictionary:return ""
	var paid=0
	for id in held.get("opened",{}):
		if PACKS.has(id) and held.opened[id] is Dictionary:paid+=int(held.opened[id].get(egg,0))*int(PACKS[id].qty)
	for r in direct.get("receipts",{}).values():
		if r is Dictionary and r.get("id")==egg:paid+=1
	var used=0;var available=[]
	for nonce in earned.get("receipts",{}):
		var q=earned.receipts[nonce]
		if not q is Dictionary:return ""
		if q.get("egg")!=egg:continue
		if int(q.get("hatch_serial",0))>0:used+=1
		else:available.append(str(nonce))
	var heart=Heart.inspect(p)
	if heart.is_empty() or paid>int(held.get("started",{}).get(egg,0))-used-int(heart.started_by_egg.get(egg,0)):return ""
	available.sort()
	return "" if available.is_empty() else available[0]
# Heart-box supply has lowest priority after ordinary paid and expedition
# sources. Do not take a new heart receipt while any older source is unused.
static func heart_nonce(p:Dictionary,egg:String)->String:
	var d=Heart.inspect(p);var q=Heart.held_receipt(p,egg)
	if d.is_empty() or q.is_empty():return ""
	var owned=p.get(KEY,{});var direct=p.get(DIRECT_KEY,{});var secret=p.get(SECRET_KEY,{})
	if not owned is Dictionary or not direct is Dictionary or not secret is Dictionary or not owned.get("opened",{}) is Dictionary or not owned.get("started",{}) is Dictionary or not direct.get("receipts",{}) is Dictionary or not secret.get("receipts",{}) is Dictionary:return ""
	var before=0
	for id in owned.get("opened",{}):
		if not owned.opened[id] is Dictionary:return ""
		if PACKS.has(id) or City.ROUTES.has(id):before+=int(owned.opened[id].get(egg,0))*int(pack_info(id).qty)
	for rec in direct.get("receipts",{}).values():
		if rec is Dictionary and rec.get("id")==egg:before+=1
	for rec in secret.get("receipts",{}).values():
		if rec is Dictionary and rec.get("egg")==egg:before+=1
	return q.uid if int(owned.get("started",{}).get(egg,0))-int(d.started_by_egg.get(egg,0))>=before else ""
static func payment_nonce(p:Dictionary,egg:String)->String:
	var crystal=Crystal.next_uid(p,egg);if crystal!="":return crystal
	var city=GoldEgg.nonce(p,egg);if city!="":return city
	var reward=secret_nonce(p,egg)
	if reward!="":return reward
	var heart=heart_nonce(p,egg)
	return heart if heart!="" else paid_nonce(p,egg)
static func paid_nonce(p:Dictionary,egg:String)->String:
	if egg in DIRECT_CHOICES or p.get(DIRECT_KEY,{}).get("receipts",{}).values().any(func(r):return r is Dictionary and r.get("id")==egg):
		var pack_key="local_immortal_office_pack_purchases" if egg in OFFICE_CHOICES else "local_immortal_pack_purchases"
		var issued_by_pack=0
		for pack in p.get(KEY,{}).get("opened",{}):
			if PACKS.has(pack):issued_by_pack+=int(p[KEY].opened[pack].get(egg,0))*int(PACKS[pack].qty)
		# In a mixed inventory, use already-recorded pack supply first.
		# The nonce is an identity salt, never the ledger proof of stock.
		if issued_by_pack>int(p.get(KEY,{}).get("started",{}).get(egg,0)):
			return str(p.get(pack_key,{}).get("last",{}).get("uid",""))
		var found="";var highest=0
		for serial in p.get(DIRECT_KEY,{}).get("receipts",{}):
			var r=p[DIRECT_KEY].receipts[serial]
			if r.get("id")==egg and int(serial)>highest:highest=int(serial);found=str(r.get("uid",""))
		return found
	var key="local_immortal_office_pack_purchases" if egg in OFFICE_CHOICES else "local_immortal_pack_purchases"
	return str(p.get(key,{}).get("last",{}).get("uid",""))
func portrait(egg:String)->Texture2D:
	var rel=str(portraits.get(egg,""));if rel=="":return null
	var db=DB.new();db.root_path=root
	var raw=Role._read(db,rel,1024*1024);var img=Image.new()
	if raw.is_empty() or digest(raw)!=files[rel].sha or img.load_dds_from_buffer(raw)!=OK or (img.is_compressed() and img.decompress()!=OK) or not img.get_used_rect().has_area():return null
	return ImageTexture.create_from_image(img)
func prepare(path:String,ledger)->bool:
	root=path;births=ledger;crystal_binding="";city_rows={};facts={};files={};pack_rows={};portraits={};direct_rows={};reviewed_links={};reviewed_link_reader=null;limited_reviewed={};limited_rows={};limited_link_reader=null;source_defs=EGGS.duplicate(true);type_lookup={};secret_binding={};secret_bindings={};heart_rows={}
	if births==null or births.root_path!=root or births.version!="5670":return false
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var batch=SourcePathBatch.new(root);last_prepare_scans=0
	if read(batch,"version.dat",128).get_string_from_ascii().strip_edges()!="5670":return false
	for e in source_defs:type_lookup[source_defs[e].type]=e
	var br=read(batch,"ini/SynPetEgg.ini",1024*1024);var bu=read(batch,"ini/BuyEggType.ini",1024*1024)
	var syn_text=db._decode(br,db._utf8_probe(br)) if not br.has(0) else ""
	var buy_text=db._decode(bu,db._utf8_probe(bu)) if not bu.has(0) else ""
	var checked=Links.parse(syn_text,buy_text)
	var listing=checked.listing;var explicit=checked.bridge
	# Exactly one reviewed parcel route, not a rule about numeric egg IDs.
	if listing.get(Crystal.EGG)==[Crystal.NAME,Crystal.EGG,"27"]:
		source_defs[Crystal.EGG]={"name":Crystal.NAME,"type":Crystal.SPEC,"raw_emoney":"27"};type_lookup[Crystal.SPEC]=Crystal.EGG
	# BuyEggType value zero is NOT a free spirit-store listing. Use the independent exact
	# 50000-coin and native package route only; do not loosen Links.parse() for other eggs.
	var city_defs=City.definitions(db._decode(br,db._utf8_probe(br)) if not br.has(0) else "",db._decode(bu,db._utf8_probe(bu)) if not bu.has(0) else "")
	for e in city_defs:
		var z=city_defs[e]
		if source_defs.has(e) or type_lookup.has(z.type):continue
		source_defs[e]=z.duplicate(true);type_lookup[z.type]=e
	for e in explicit:
		var r=explicit[e];var sid=str(r[0])
		if source_defs.has(e) or type_lookup.has(sid) or PACKS.has(e):continue
		source_defs[e]={"name":listing[e][0],"type":sid,"raw_emoney":listing[e][2]};type_lookup[sid]=e
	# A missing original workshop pair is not a general licence to infer it.
	var price_peer=read(batch,"ini/PetBuyPriceInfo.dat",2*1024*1024)
	var trade_text=db._decode(price_peer,db._utf8_probe(price_peer)) if not price_peer.has(0) else ""
	reviewed_link_reader=ReviewedLinks.new()
	var candidates=reviewed_link_reader.prepare(births,syn_text,buy_text,trade_text)
	for e in candidates:
		var z=candidates[e]
		if source_defs.has(e):
			if source_defs[e].type!=z.type or source_defs[e].name!=z.name or not explicit.has(e):continue
		elif type_lookup.has(z.type) or PACKS.has(e):continue
		else:
			source_defs[e]={"name":z.name,"type":z.type,"raw_emoney":listing[e][2]};type_lookup[z.type]=e
		reviewed_links[e]=z
	# The separate amount=1 review remains a source classification even when
	# the player has disabled new local offers. Paid eggs survive policy changes.
	limited_link_reader=AmountOne.new()
	var optional=limited_link_reader.identities(births,syn_text,buy_text,trade_text)
	var mount_groups={}
	if not optional.is_empty():
		var mount_raw=read(batch,"ini/MountScale.ini",2*1024*1024)
		if not mount_raw.has(0):mount_groups=AmountOne.riding_groups(mount_raw.get_string_from_ascii())
	for e in optional:
		var z=optional[e]
		if source_defs.has(e):
			if source_defs[e].type!=z.type or source_defs[e].name!=z.name or not explicit.has(e):continue
		elif type_lookup.has(z.type) or PACKS.has(e):continue
		else:
			source_defs[e]={"name":z.name,"type":z.type,"raw_emoney":listing[e][2]};type_lookup[z.type]=e
		z.hold=AmountOne.source_reason(z,mount_groups)
		limited_reviewed[e]=z
	var b=read(batch,"ini/sdb_tsv/ItemType.tsv",24*1024*1024)
	if b.is_empty() or b.has(0):return false
	var lines=b.get_string_from_utf8().split("\n",false)
	var fields=lines[0].trim_suffix("\r").trim_prefix("\ufeff").split("\t",true);var ix={}
	for k in ["uID","szName","strTypeDesc","strDesc","uIDAction","uAmountLimit","ucPackNumLimit","unMonopoly","uGodBillPrice","uPrice","uEmoneyPrice","ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:
		if fields.count(k)!=1:return false
		ix[k]=fields.find(k)
	if ix.uID!=0:return false
	var rows={};var bad={};var reward_ids={}
	for box in City.ROUTES:reward_ids[box]=true
	for box in Heart.BOXES:reward_ids[box]=true
	reward_ids[Crystal.BOX]=true;var crystal_egg_count=0
	for id in SECRET_ROUTES:
		reward_ids[id]=true;reward_ids[SECRET_ROUTES[id][0]]=true
	for ln in lines:
		var id=ln.get_slice("\t",0)
		if ln.get_slice("\t",ix.szName)=="水晶儿蛋":crystal_egg_count+=1
		if not source_defs.has(id) and not PACKS.has(id) and not reward_ids.has(id):continue
		var a=ln.trim_suffix("\r").split("\t",true)
		if rows.has(id) or a.size()!=fields.size():bad[id]=true;continue
		var r={};for k in ix:r[k]=a[ix[k]]
		if City.ROUTES.has(id):
			for tag in ["uIntegralPrice","unArenaTLPrice","unMedalPrice","unContributionPrice","unExploitPrice"]:
				if fields.count(tag)==1:r[tag]=a[fields.find(tag)]
		if limited_reviewed.has(id):
			for tag in ["uIntegralPrice","unArenaTLPrice","unMedalPrice","unContributionPrice","unExploitPrice","ucOnSale"]:
				r[tag]=a[fields.find(tag)] if fields.count(tag)==1 else "missing"
		rows[id]=r
	for id in PACKS:
		if bad.has(id) or not rows.has(id):continue
		var r=rows[id]
		var guide=r.strDesc.contains("内含30只官职蛋宠") and r.strDesc.contains("椰子熊、秘色狐、海贼羊、鲶鱼卫、霸王鳄、魔灯、火云老道、蒙玛、小僵尸、金刚、金角、小骷髅、酋长、小龙女、蛇女其中1种") if id==OFFICE else r.strDesc.contains("内含%d个原生蛋宠"%PACKS[id].qty) and r.strDesc.contains("罗汉熊、飞天、仙人球、见习死神、雪猿、忍者猫其中一种")
		var ok=r.szName==PACKS[id].name and r.strTypeDesc=="物品说明" and guide and r.strDesc.contains("右键") and r.uIDAction=="9200000" and r.uGodBillPrice==str(PACKS[id].price) and r.uAmountLimit=="1" and r.ucPackNumLimit=="99" and r.unMonopoly=="116"
		for k in ["uPrice","uEmoneyPrice","ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:ok=ok and r[k]=="0"
		if ok:pack_rows[id]=r
	var types=read(batch,"ini/EudemonType.ini",8*1024*1024);var offset=0;var found={};var dup={}
	while offset<types.size():
		var end=types.find(10,offset);if end<0:end=types.size()
		var first=types.find(9,offset)
		if first>=offset and first<end:
			var sid=types.slice(offset,first).get_string_from_ascii()
			if type_lookup.has(sid):
				if found.has(sid):dup[sid]=true
				found[sid]={"sha":digest(types.slice(offset,end)),"row":db._decode(types.slice(offset,end),false).trim_suffix("\r").split("\t",true)}
		offset=end+1
	var faces=read(batch,"ani/EudemonFace.ani",8*1024*1024).get_string_from_ascii()
	for id in source_defs:
		if bad.has(id) or not rows.has(id):continue
		var r=rows[id];var f=source_defs[id];var sid=f.type;var look=expected_look(sid);var initial=births.rows.get(sid,{})
		# One reviewed additional original flag=1, not a global relaxation
		# or an inferred per-account purchase rule.
		var princess=id=="10413500" and sid=="413500" and f.name=="蒙玛公主" and explicit.get(id)==["413500","6","150","10413500"] and listing.get(id)==["蒙玛公主","10413500","2"]
		var ok=r.szName==f.name+"蛋" and r.strTypeDesc=="宠物蛋" and r.strDesc=="无" and r.uIDAction=="0" and r.uGodBillPrice=="0" and r.uPrice==str(f.get("raw_silver","0")) and r.uEmoneyPrice==str(f.get("raw_emoney","2")) and r.ucPackNumLimit=="0" and r.unMonopoly=="16" and r.uAmountLimit==("1" if sid=="312000" or princess or limited_reviewed.has(id) else "0")
		for k in ["ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:ok=ok and r[k]=="0"
		if limited_reviewed.has(id):
			for k in ["uIntegralPrice","unArenaTLPrice","unMedalPrice","unContributionPrice","unExploitPrice","ucOnSale"]:ok=ok and r[k]=="0"
		if not ok or initial.is_empty() or dup.has(sid) or not found.has(sid):continue
		if not EGGS.has(id) and initial.local_bounds.get("hp",[0,0])[1]<=0:continue
		var raw=found[sid];var t=raw.row
		if not EGGS.has(id) and t.size()>=81 and Links.digits(t[79],4) and t[79]==t[80]:look=t[79]
		if princess and look!="589":continue
		if reviewed_links.has(id) and reviewed_links[id].look!=look:continue
		if limited_reviewed.has(id):
			var option=limited_reviewed[id]
			if option.look!=look or t.size()!=86 or t[84]!=option.mount:continue
		if look=="" or raw.sha!=initial.base_fingerprint or initial.name!=f.name or t.size()<81 or t[1]!=f.name or t[79]!=look or t[80]!=look:continue
		var rel=face_path(faces,look);if rel=="":continue
		var face=read(batch,rel,1024*1024);var img=Image.new()
		if face.size()<128 or face.slice(0,4).get_string_from_ascii()!="DDS " or face.decode_u32(12)>512 or face.decode_u32(16)>512 or img.load_dds_from_buffer(face)!=OK or (img.is_compressed() and img.decompress()!=OK) or not img.get_used_rect().has_area():continue
		portraits[id]=rel
		facts[id]={"type_id":sid,"name":f.name,"look":look,"avatar":"monster_"+look,"egg":id,"state":"held_native","bridge":true,"held_native":true,"reason":"实物持蛋；原头像及原种六维已核。原身体/七动作未齐前只作储备。","skill":"","skill_mode":"none","raw_silver":r.uPrice,"raw_emoney":r.uEmoneyPrice,"fingerprint":JSON.stringify([r,raw.sha,initial.fingerprint,look,digest(face)]).sha256_text()}
		if limited_reviewed.has(id):
			var option=limited_reviewed[id]
			facts[id].reviewed_amount1_kind=option.kind
			facts[id].reviewed_reserve_only=option.mount!="0"
			if option.mount!="0":facts[id].reason="原坐骑线索个体，仅支持储备培养；原骑乘/特殊出征另待真实规则，不能借普通模型。"
	# The original dedicated incubator buy list is distinct from EmoneyShop.dat.
	# Do not admit a price from the generic item table alone, nor fabricate a row.
	for e in listing:
		var fact=facts.get(e,{});var row=listing[e]
		if fact.is_empty() or row.is_empty() or row[0]!=fact.name or row[2]!=fact.raw_emoney:continue
		var evidence=[row,fact.fingerprint]
		if limited_reviewed.has(e):
			var option=limited_reviewed[e]
			# Do not let a future explicit workshop pair silently authorize a
			# formerly separate optional restricted route; keep its receipt stable.
			if option.hold=="":
				evidence.append(AmountOne.evidence(e,option))
				limited_rows[e]={"price":int(row[2]),"binding":JSON.stringify(evidence).sha256_text()}
			continue
		# Legacy explicit and six manually reviewed bindings remain identical.
		# A reviewed alias is only accepted when the same current files still
		# independently support the reviewed identity and the identical real item.
		var reviewed=[]
		if reviewed_links.has(e):
			reviewed=evidence.duplicate()
			reviewed.append(ReviewedLinks.evidence(e,reviewed_links[e]))
		if e not in DIRECT_RESERVE:
			if explicit.has(e) and explicit[e][0]==fact.type_id:evidence.append(explicit[e])
			elif not reviewed.is_empty():evidence=reviewed
			else:continue
		var entry={"price":int(row[2]),"binding":JSON.stringify(evidence).sha256_text()}
		if not reviewed.is_empty() and reviewed!=evidence:entry.aliases=[JSON.stringify(reviewed).sha256_text()]
		direct_rows[e]=entry
	# Exact reviewed old control package and new same-description original route.
	var raw_mapping=read(batch,"ini/PackageMapping.ini",1048576)
	var mapping={};var repeated={}
	if not raw_mapping.is_empty() and not raw_mapping.has(0):
		for l in raw_mapping.get_string_from_ascii().split("\n",false):
			var a=l.strip_edges().replace("\t"," ").split(" ",false)
			if a.is_empty():continue
			if mapping.has(a[0]):repeated[a[0]]=true
			mapping[a[0]]=a
		# Fail if another original mapped package with the same whole name/description
		# and unit count appeared. A unique reviewed candidate is not name-only.
		city_rows=City.source_rows(mapping,repeated,rows,bad,facts)
		for box in Heart.BOXES:
			var q=Heart.BOXES[box];var r=rows.get(box,{});var f=facts.get(q.egg,{})
			if bad.has(box) or repeated.has(box) or not mapping.has(box) or Array(mapping[box])!=[box,"1",q.species] or f.get("type_id")!=q.species or f.get("name")!=q.name or not explicit.has(q.egg) or explicit[q.egg][0]!=q.species:continue
			if r.get("szName")!=q.name+"蛋宠礼包" or r.get("strTypeDesc")!=r.szName or r.get("uIDAction")!=q.action or not str(r.get("strDesc","")).contains("打开后获得一只"+q.name+"幻兽蛋") or not str(r.get("strDesc","")).contains("孵化器") or r.get("uAmountLimit")!="1" or r.get("uEmoneyPrice")!=str(q.minimum):continue
			var ok=true
			for k in ["uGodBillPrice","uPrice","ucPackNumLimit","unMonopoly","ucUseRule","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus"]:ok=ok and r.get(k)=="0"
			if ok:heart_rows[box]={"id":box,"egg":q.egg,"species":q.species,"binding":JSON.stringify([box,Array(mapping[box]),r,Array(explicit[q.egg]),f.fingerprint],"",true).sha256_text()}

		crystal_binding=Crystal.make_binding(mapping,repeated,bad,rows,facts,listing,trade_text,crystal_egg_count,syn_text)
		if crystal_binding=="":facts.erase(Crystal.EGG);portraits.erase(Crystal.EGG)
		direct_rows.erase(Crystal.EGG) # never charge a second 27 for the held parcel's egg.
		var mapped_names={};var mapped_duplicates={}
		for ln in lines:
			var id=ln.get_slice("\t",0)
			if not mapping.has(id):continue
			var a=ln.trim_suffix("\r").split("\t",true)
			if a.size()!=fields.size() or mapped_names.has(id):mapped_duplicates[id]=true;continue
			mapped_names[id]=[a[ix.szName],a[ix.strDesc]]
		for parcel in SECRET_ROUTES:
			var proof=SECRET_ROUTES[parcel];var old_id=proof[0];var egg=proof[1];var sid=proof[2];var name_=proof[3]
			if not facts.has(egg) or not explicit.has(egg) or str(explicit[egg][0])!=sid or bad.has(parcel) or bad.has(old_id) or not rows.has(parcel) or not rows.has(old_id) or repeated.has(old_id) or mapping.get(old_id)!=PackedStringArray([old_id,"1",sid]) or mapping.has(parcel):continue
			var r=rows[parcel];var old=rows[old_id];var fact=facts[egg]
			var controls=[]
			for mid in mapped_names:
				if not mapped_duplicates.has(mid) and not repeated.has(mid) and mapping[mid].size()==3 and mapping[mid][1]=="1" and mapped_names[mid]==[r.szName,r.strDesc]:controls.append(mid)
			if controls!=[old_id]:continue
			var desc="打开后获得一只"+name_+"幻兽蛋。"
			var ok=r.szName==name_+"蛋宠礼包" and r.strTypeDesc=="物品说明" and r.strDesc==old.strDesc and r.strDesc.contains(desc) and (r.strDesc.contains("右键使用后进入孵化器。") or r.strDesc.contains("右键点击使用后进入孵化器。")) and r.uIDAction=="9200000" and r.uAmountLimit=="1" and r.ucPackNumLimit=="99" and r.unMonopoly=="0" and old.szName==r.szName and old.uIDAction==proof[4] and old.uAmountLimit=="1" and old.uEmoneyPrice==proof[5] and fact.type_id==sid and fact.name==name_
			for k in ["uGodBillPrice","uPrice","uEmoneyPrice","ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:ok=ok and r[k]=="0"
			if not ok:continue
			secret_bindings[parcel]={"parcel":parcel,"egg":egg,"type":sid,"proof":JSON.stringify([r,old,digest(raw_mapping),explicit[egg],fact.fingerprint],"",true).sha256_text(),"basis":"reviewed_same_description_control_pack_and_explicit_egg_type; no original parcel foreign key"}
	secret_binding=secret_bindings.get(SECRET_PARCEL,{})
	return not facts.is_empty() and (not pack_rows.is_empty() or not direct_rows.is_empty() or not city_rows.is_empty())
static func face_path(text:String,look:String)->String:
	var active=false;var rel="";var seen=false
	for line in text.split("\n",false):
		var t=line.strip_edges().to_lower()
		if t.begins_with("["):
			active=t=="[face"+look+"]"
			if active and seen:return ""
			if active:seen=true
			continue
		if active and t.begins_with("frame0="):
			if rel!="":return ""
			rel=t.trim_prefix("frame0=").replace("\\","/")
	if rel.get_base_dir()!="data/eudemonface" or not rel.get_basename().get_file().is_valid_int() or rel.get_extension()!="dds":return ""
	return rel
func bought(p:Dictionary,id:String)->int:
	if not ResourceLoader.exists(VESSEL):return -1
	return load(VESSEL).purchased(p,root,id)
func secret_supply(p:Dictionary,started_receipts:Dictionary)->Dictionary:
	var owner=Rest.owner(p);var secret=p.get("local_pet_expedition_v1",{});var raw=p.get(SECRET_KEY,{"schema":SECRET_SCHEMA,"owner":owner,"receipts":{}})
	if owner=="" or not secret is Dictionary or not raw is Dictionary or raw.size()!=3 or raw.get("schema")!=SECRET_SCHEMA or raw.get("owner")!=owner or not raw.get("receipts") is Dictionary or raw.receipts.size()>100000:return {}
	var history=secret.get("parcel_history",{});var all_opened=history.get("opened",{}) if history is Dictionary else null
	if not all_opened is Dictionary:return {}
	var stone=StoneLedger.validate(p,secret,owner)
	if stone.is_empty():return {}
	var opened={};var total=0
	# Shared real reward account has independent egg and stone consumers.
	# Crystal receipts never become held-egg supply, but must validate
	# independently and match all actual consumed source parcels.
	if not all_opened.is_empty():
		if secret.get("schema")!="kx.local-pet-expedition/1" or secret.get("owner")!=owner or not secret.get("parcels") is Dictionary or not history.get("received") is Dictionary:return {}
	for parcel in all_opened:
		var count=all_opened[parcel]
		if not n(count,1,MAX) or not n(history.received.get(parcel),int(count),MAX) or not n(secret.parcels.get(parcel,0),0,MAX) or int(history.received[parcel])-int(count)!=int(secret.parcels.get(parcel,0)):return {}
		if SECRET_ROUTES.has(parcel):
			opened[parcel]=count;total+=int(count)
		elif not StoneLedger.CRYSTALS.has(parcel) or int(stone.opened.get(parcel,0))!=int(count):return {}
	for parcel in stone.opened:
		if int(all_opened.get(parcel,0))!=int(stone.opened[parcel]):return {}
	if total!=raw.receipts.size():return {}
	if raw.receipts.is_empty():
		return {} if p.has(SECRET_KEY) else {"record":raw,"count":0,"started":0,"counts":{},"started_by_egg":{}}
	if secret.get("schema")!="kx.local-pet-expedition/1" or secret.get("owner")!=owner or not secret.get("parcels") is Dictionary or not history.get("received") is Dictionary:return {}
	var seen={};var used=0;var parcel_counts={};var egg_counts={};var egg_started={}
	for nonce in raw.receipts:
		var q=raw.receipts[nonce]
		if not nonce is String or nonce.length()!=64 or not nonce.is_valid_hex_number() or not q is Dictionary or q.size()!=6 or not secret_bindings.has(q.get("parcel")) or not n(q.get("time"),1,Rest.MAX_TIME) or not n(q.get("hatch_serial")) or not q.get("hatch_uid") is String:return {}
		var bind_=secret_bindings[q.parcel]
		if q.get("egg")!=bind_.egg or q.get("proof")!=bind_.proof:return {}
		parcel_counts[q.parcel]=int(parcel_counts.get(q.parcel,0))+1
		egg_counts[q.egg]=int(egg_counts.get(q.egg,0))+1
		var serial=int(q.hatch_serial)
		if serial==0:
			if q.hatch_uid!="":return {}
		else:
			var sr=started_receipts.get(str(serial),{})
			if not sr is Dictionary or q.hatch_uid.length()!=68 or not q.hatch_uid.begins_with("egg-") or not q.hatch_uid.substr(4).is_valid_hex_number() or seen.has(serial) or sr.get("egg")!=q.egg or sr.get("uid")!=q.hatch_uid:return {}
			seen[serial]=true;used+=1;egg_started[q.egg]=int(egg_started.get(q.egg,0))+1
	if parcel_counts.size()!=opened.size():return {}
	for parcel in opened:
		if int(parcel_counts.get(parcel,0))!=int(opened[parcel]):return {}
	return {"record":raw.duplicate(true),"count":raw.receipts.size(),"started":used,"counts":egg_counts,"started_by_egg":egg_started}
func ledger(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p)
	if owner=="" or not p.get("inventory") is Dictionary:return {}
	var d=p.get(KEY,{"schema":1,"owner":owner,"opened":{},"started":{},"serial":0,"receipts":{}})
	if not d is Dictionary or d.size()!=6 or d.get("schema")!=1 or d.get("owner")!=owner or not d.get("opened") is Dictionary or not d.get("started") is Dictionary or not n(d.get("serial")) or not d.get("receipts") is Dictionary or d.receipts.size()>100000:return {}
	var total=0;var earned={}
	for id in d.opened:
		if (not PACKS.has(id) and not City.ROUTES.has(id) and id!=Crystal.BOX) or not d.opened[id] is Dictionary or d.opened[id].is_empty():return {}
		for e in d.opened[id]:
			var count=d.opened[id][e]
			if e not in choices(id) or not n(count,1):return {}
			total+=int(count);earned[e]=int(earned.get(e,0))+int(count)*int(pack_info(id).qty)
	if total!=int(d.serial):return {}
	for id in PACKS:
		var q=bought(p,id)
		var opened=0;for c in d.opened.get(id,{}).values():opened+=int(c)
		if q<0:
			var key="local_immortal_office_pack_purchases" if id==OFFICE else "local_immortal_pack_purchases"
			if not p.has(key) and opened==0 and p.inventory.get(id,0)==0:q=0
			else:return {}
		if opened>q or not n(p.inventory.get(id,0),0,99) or int(p.inventory.get(id,0))!=q-opened:return {}
	var coins=GoldEgg.ledger(p,city_rows);if coins.is_empty():return {}
	for box in City.ROUTES:
		var already=0;for cnt in d.opened.get(box,{}).values():already+=int(cnt)
		var left=int(coins.counts.get(box,0))-already
		if left<0 or not n(p.inventory.get(box,0),0,1) or int(p.inventory.get(box,0))!=left:return {}
	if p.has(Crystal.KEY) or p.inventory.has(Crystal.BOX) or d.opened.has(Crystal.BOX):
		var wc=load(SPIRIT).ledger(p);var crystal=Crystal.account(p,crystal_binding,wc)
		if crystal.is_empty() or not n(p.inventory.get(Crystal.BOX,0),0,1) or int(p.inventory.get(Crystal.BOX,0))!=crystal.receipts.size()-int(d.opened.get(Crystal.BOX,{}).get(Crystal.EGG,0)):return {}
	var bought_direct=direct_ledger(p)
	if bought_direct.is_empty():return {}
	for e in bought_direct.counts:earned[e]=int(earned.get(e,0))+int(bought_direct.counts[e])
	var reward=secret_supply(p,d.receipts)
	if reward.is_empty():return {}
	var paid_before=earned.duplicate(true)
	for e in reward.counts:earned[e]=int(earned.get(e,0))+int(reward.counts[e])
	var hearts=Heart.inspect(p,heart_rows,d.receipts)
	if hearts.is_empty():return {}
	for rec in reward.record.receipts.values():
		if int(rec.hatch_serial)>0 and hearts.serials.has(str(int(rec.hatch_serial))):return {}
	for e in hearts.counts:earned[e]=int(earned.get(e,0))+int(hearts.counts[e])
	var used={};var seen_uid={}
	for serial in d.receipts:
		var r=d.receipts[serial]
		if not serial is String or not serial.is_valid_int() or str(int(serial))!=serial or not n(int(serial),1) or not r is Dictionary or r.size()!=3 or not source_defs.has(r.get("egg","")) or not r.get("uid") is String or r.uid.length()!=68 or not r.uid.begins_with("egg-") or not r.uid.substr(4).is_valid_hex_number() or not r.get("binding") is String or r.binding.length()!=64 or not r.binding.is_valid_hex_number():return {}
		if seen_uid.has(r.uid):return {}
		seen_uid[r.uid]=true;used[r.egg]=int(used.get(r.egg,0))+1
	# JSON persists whole integers as numeric variants. Validate integer meaning,
	# not Dictionary variant equality (int vs float), on cold restart.
	if used.size()!=d.started.size():return {}
	for e in reward.counts.keys()+hearts.counts.keys():
		var paid_started=int(d.started.get(e,0))-int(reward.started_by_egg.get(e,0))-int(hearts.started_by_egg.get(e,0))
		if paid_started<0 or paid_started>int(paid_before.get(e,0)):return {}
	for e in used:
		if not n(d.started.get(e),int(used[e]),int(used[e])):return {}
	for e in d.started:
		if not source_defs.has(e) or not n(d.started[e],1,int(earned.get(e,0))):return {}
	for e in source_defs:
		var held=int(earned.get(e,0))-int(d.started.get(e,0))
		if not n(p.inventory.get(e,0),0,STOCK_CAP) or held!=int(p.inventory.get(e,0)):return {}
	return d.duplicate(true)
static func purchase_ready(path:String,p:Dictionary,growth,id:String)->bool:
	if growth==null or not PACKS.has(id):return false
	var cfg=load("res://game/egg_hatch.gd").rules()
	if cfg.is_empty() or not cfg.enabled:return false
	var s=source(path,growth.initials)
	if not s.pack_rows.has(id) or s.facts.is_empty() or s.bought(p,id)<0:return false
	var d=s.ledger(p);if d.is_empty() or int(p.inventory.get(id,0))>=99:return false
	for e in choices(id):
		if s.facts.has(e) and int(p.inventory.get(e,0))+PACKS[id].qty<=STOCK_CAP:return true
	return false
func quote(p:Dictionary,id:String,egg:String)->Dictionary:
	if Heart.BOXES.has(id):
		if not heart_rows.has(id) or not facts.has(egg) or heart_rows[id].egg!=egg or ledger(p).is_empty():return no("师门实物蛋礼包或当前来源不足；原物保留。")
		var q=Heart.next_box(p,id)
		if q.is_empty() or int(p.inventory.get(egg,0))>=STOCK_CAP:return no("未有此真实兑换包，或蛋库存已满。")
		return {"ok":true,"pack":id,"egg":egg,"qty":1,"uid":q.uid,"index":q.index,"binding":heart_rows[id].binding,"message":"开启已兑原%s礼包→1颗原蛋；不会再扣蛋宠之心或其他币。"%facts[egg].name}
	if id==Crystal.BOX and (not Crystal.enabled() or crystal_binding==""):return no("该原种到蛋需单项多源复核，不改既有实物。")
	if (not pack_rows.has(id) and not city_rows.has(id) and id!=Crystal.BOX) or not facts.has(egg) or egg not in choices(id):return no("该原礼包或原蛋资料未核，不消耗。")
	var d=ledger(p);if d.is_empty() or int(p.inventory.get(id,0))<1:return no("未持有该已付款原礼包，或实物账异常。")
	var qty=int(pack_info(id).qty)
	if int(p.inventory.get(egg,0))+qty>STOCK_CAP or int(d.serial)>=MAX:return no("蛋库存或礼包序号已满。")
	return {"ok":true,"pack":id,"egg":egg,"qty":qty,"serial":int(d.serial),"binding":facts[egg].fingerprint,"message":"确认开启一包，获得%s蛋×%d。"%[facts[egg].name,qty]}
func opened(p:Dictionary,q:Dictionary)->Dictionary:
	if not fresh(true):return no("原资料发生变化，请重新打开。")
	var current=quote(p,str(q.get("pack","")),str(q.get("egg","")))
	if not current.ok:return current
	if Heart.BOXES.has(current.pack):
		for k in ["qty","uid","index","binding"]:
			if q.get(k)!=current[k]:return no("师门兑换礼包确认已过期或已使用。")
		var c=p.duplicate(true);var heart=Heart.inspect(c);var d=heart.record.duplicate(true)
		d.trades[current.index].opened=true;c[Heart.KEY]=d
		take(c,current.pack);c.inventory[current.egg]=int(c.inventory.get(current.egg,0))+1
		if ledger(c).is_empty():return no("真实心包来源、蛋或其他购买/奖励余额不守恒。")
		return {"ok":true,"profile":c,"message":"已拆真实兑换礼包为原%s蛋1颗，到孵化所领取；不扣第二次币。"%facts[current.egg].name}
	for k in ["qty","serial","binding"]:
		if q.get(k)!=current[k]:return no("礼包确认已使用或过期。")
	var c=p.duplicate(true);var d=ledger(c);var id=current.pack;var e=current.egg
	take(c,id);c.inventory[e]=int(c.inventory.get(e,0))+int(current.qty)
	if not d.opened.has(id):d.opened[id]={}
	d.opened[id][e]=int(d.opened[id].get(e,0))+1;d.serial=int(d.serial)+1;c[KEY]=d
	if ledger(c).is_empty():return no("礼包数量校验失败。")
	return {"ok":true,"profile":c,"message":"已开启原礼包，取得%s蛋×%d；到孵化所逐颗领取。"%[facts[e].name,current.qty]}
static func take(p:Dictionary,id:String)->void:
	var left=int(p.inventory[id])-1
	if left==0:p.inventory.erase(id)
	else:p.inventory[id]=left
func start(p:Dictionary,e:String,serial:int,uid:String,binding:String)->bool:
	var d=ledger(p)
	if e==Crystal.EGG and not Crystal.enabled():return false
	if d.is_empty() or not facts.has(e) or int(p.inventory.get(e,0))<1 or not n(serial,1) or d.receipts.has(str(serial)) or d.receipts.size()>=100000 or binding!=facts[e].fingerprint:return false
	var reward=secret_nonce(p,e)
	if reward!="":
		var rd=secret_supply(p,d.receipts)
		if rd.is_empty() or not rd.record.receipts.has(reward):return false
		var rec=rd.record.receipts[reward]
		if int(rec.hatch_serial)!=0 or rec.hatch_uid!="":return false
		rec.hatch_serial=serial;rec.hatch_uid=uid;p[SECRET_KEY]=rd.record
	else:
		var nonce=heart_nonce(p,e)
		if nonce!="" and not Heart.stage_hatch(p,e,serial,uid,nonce):return false
	take(p,e);d.started[e]=int(d.started.get(e,0))+1;d.receipts[str(serial)]={"egg":e,"uid":uid,"binding":binding};p[KEY]=d
	return not ledger(p).is_empty()
func held(p:Dictionary)->Array:
	if (not p.has(KEY) and not p.has(DIRECT_KEY) and not p.has(SECRET_KEY) and not p.has(Heart.KEY)) or ledger(p).is_empty():return []
	var out=[]
	for e in facts:
		if int(p.inventory.get(e,0))>0:out.append(facts[e].duplicate(true))
	return out
func receipt_valid(p:Dictionary,j:Dictionary)->bool:
	var d=ledger(p);if d.is_empty():return false
	var serial=str(j.id).trim_prefix("hatched_")
	var a=j.pet.birth6.acquired;var r=d.receipts.get(serial,{})
	var f=facts.get(str(a.get("egg_item_id","")),{})
	var expected=""
	for nonce in p.get(SECRET_KEY,{}).get("receipts",{}):
		var rec=p[SECRET_KEY].receipts[nonce]
		if int(rec.hatch_serial)==int(serial):expected=nonce
	if str(a.get("secret_parcel_receipt",""))!=expected or str(a.get("school_heart_receipt",""))!=Heart.claimed_nonce(p,int(serial)):return false
	var egg=str(a.get("egg_item_id",""));var city=GoldEgg.hatch_witness(p,egg,int(serial))
	if (GoldEgg.box_for_egg(egg)!="" and city.length()!=64) or str(a.get("city_coin_receipt",""))!=city:return false
	var crystal=Crystal.witness(p,egg,int(serial))
	if (egg==Crystal.EGG and crystal.length()!=64) or str(a.get("ordinary_crystal_receipt",""))!=crystal:return false
	return not f.is_empty() and j.pet.name==f.name and j.pet.avatar==f.avatar and j.pet.type_id==f.type_id and j.fingerprint==f.fingerprint and r=={"egg":a.get("egg_item_id"),"uid":j.pet.birth6.uid,"binding":a.get("egg_binding")} and f.fingerprint==a.get("egg_binding")


# Direct dedicated original BuyEggType route. One paid real item per wallet
# receipt, no fee inferred from another shop or repeat spending on hatch.
func wallet_ready(deep:bool=false)->bool:
	var api=load(SPIRIT)
	if spirit_source_cache==null or spirit_source_cache.root!=root or not spirit_source_cache.fresh():
		spirit_source_cache=api.new()
		if not spirit_source_cache.prepare(root,false):return false
	return spirit_source_cache.fresh(deep)
func direct_ledger(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p)
	if owner=="":return {}
	var state=p.get(DIRECT_KEY,{"schema":1,"owner":owner,"receipts":{},"spent":0})
	if not state is Dictionary or state.size()!=4 or state.get("schema")!=1 or state.get("owner")!=owner or not state.get("receipts") is Dictionary or state.receipts.size()>100000 or not n(state.get("spent"),0,1000000000):return {}
	# Having no dedicated receipts does not need the unrelated local spirit
	# system to be enabled; a malformed, explicitly stored ledger is rejected.
	if state.receipts.is_empty():
		if state.spent!=0 or p.has(DIRECT_KEY):return {}
		return {"record":state.duplicate(true),"counts":{}}
	var w=load(SPIRIT).ledger(p)
	if w.is_empty() or int(w.count)<state.receipts.size():return {}
	var counts={};var total=0;var nonce={}
	for serial in state.receipts:
		var r=state.receipts[serial]
		if not serial is String or not serial.is_valid_int() or str(int(serial))!=serial or not n(int(serial),1,int(w.count)) or not r is Dictionary or r.size()!=5 or offer_for(str(r.get("id",""))).is_empty() or not n(r.get("time"),1,int(w.last)) or not r.get("uid") is String or r.uid.length()!=64 or not r.uid.is_valid_hex_number() or nonce.has(r.uid):return {}
		var fact=offer_for(r.id)
		if not n(r.get("price"),fact.price,fact.price) or (r.get("binding")!=fact.binding and not fact.get("aliases",[]).has(r.get("binding"))):return {}
		if int(serial)==int(w.count):
			var last=w.purchase
			if last.get("id")!=r.id or last.get("price")!=r.price or last.get("time")!=r.time or last.get("uid")!=r.uid:return {}
		total+=int(r.price);counts[r.id]=int(counts.get(r.id,0))+1;nonce[r.uid]=true
	if total!=int(state.spent) or total>int(w.spent):return {}
	return {"record":state.duplicate(true),"counts":counts}
func quote_direct(p:Dictionary,e:String)->Dictionary:
	var stopped=disabled_reason(e);if stopped!="":return no(stopped)
	if offer_for(e).is_empty() or not facts.has(e):return no("原购蛋目录、物种或头像未核。")
	var cfg=load("res://game/egg_hatch.gd").rules()
	if cfg.is_empty() or not cfg.enabled or not wallet_ready():return no("本机孵化或真实已赚灵石体系未就绪。")
	var own=ledger(p);var d=direct_ledger(p);var w=load(SPIRIT).ledger(p);var r=offer_for(e)
	if own.is_empty() or d.is_empty() or w.is_empty():return no("原实物或已赚灵石账本不一致，未消费。")
	if Rest.now()<int(w.last) or int(w.balance)<r.price or int(w.count)>=1000000000 or int(p.inventory.get(e,0))>=STOCK_CAP or d.record.receipts.size()>=100000:return no("真实灵石不足、库存已满或时间不符。")
	var q={"ok":true,"egg":e,"price":r.price,"binding":r.binding,"serial":int(w.count),"stock":int(p.inventory.get(e,0)),"message":"确认用已赚灵石%d购%s蛋×1，再持蛋孵化；无银两费用。"%[r.price,facts[e].name]}
	if limited_rows.has(e):
		var guard=limited_guard(e,p,d)
		if guard.left<1:return no("本机保守补完：此人物已购本种 %d 枚，达到终身额度 %d；不是原服限购断言。"%[guard.already_bought,guard.lifetime_cap])
		q.optional_guard=guard
		q.message+=" 本机补完（非原已证限购）：本种终身可购余%d枚。"%guard.left
		if guard.kind=="riding":q.message+=" 此坐骑线索个体仅储备，暂不支持骑乘/特殊出征。"
	return q
func purchase_direct(p:Dictionary,q:Dictionary)->Dictionary:
	if q.has("count"):return no("批量确认不能拆为单枚提交。")
	if not fresh(true) or not wallet_ready(true):return no("原购蛋或钱包源发生变化；未扣灵石。")
	var current=quote_direct(p,str(q.get("egg","")))
	if not current.ok:return current
	for k in ["price","binding","serial","stock"]:
		if q.get(k)!=current[k]:return no("原灵石购蛋确认已过期。")
	if q.get("optional_guard",{})!=current.get("optional_guard",{}):return no("本机补完额度或策略已变，重新确认。")
	return _stage_direct_units(p,current,1)

const BATCH_POLICY="res://rules/dedicated_egg_batch.json"
const BATCH_OVERRIDE="user://dedicated_egg_batch.local.json"
const BATCH_CAP=30 # local technical bound, not a claimed source-game limit
static func batch_limit(path:String=BATCH_OVERRIDE)->int:
	var base=JSON.parse_string(FileAccess.get_file_as_string(BATCH_POLICY))
	if not base is Dictionary or base.size()!=2 or base.get("schema")!="kx.dedicated-egg-batch/1" or not n(base.get("max_count"),1,BATCH_CAP):return 0
	if not FileAccess.file_exists(path):return int(base.max_count)
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>1024:return 0
	var v=JSON.parse_string(f.get_as_text())
	if not v is Dictionary or v.size()!=1 or not n(v.get("max_count"),1,BATCH_CAP):return 0
	return int(v.max_count)
# The historical quantity form exposes 2/5/10/all. "All" here means all
# affordable, admitted units within the local per-transaction + stock bounds.
func available_direct_batch(p:Dictionary,e:String)->int:
	var cap=batch_limit()
	if cap<1:return 0
	var q=quote_direct(p,e)
	if not q.ok:return 0
	var w=load(SPIRIT).ledger(p);var d=direct_ledger(p)
	return maxi(0,mini(limited_remaining(e,p,d),mini(mini(cap,int(int(w.balance)/int(q.price))),mini(STOCK_CAP-int(q.stock),mini(1000000000-int(w.count),100000-d.record.receipts.size())))))
func quote_direct_batch(p:Dictionary,e:String,amount)->Dictionary:
	var cap=batch_limit()
	if cap==0:return no("本机批量参数无效；可按原单价购买一枚。")
	if not n(amount,2,cap):return no("批量数量须为2至%d的整数，未扣灵石。"%cap)
	var q=quote_direct(p,e)
	if not q.ok:return q
	var w=load(SPIRIT).ledger(p);var d=direct_ledger(p);var count=int(amount);var total=int(q.price)*count
	if count>limited_remaining(e,p,d):return no("超过本机此人物本种的剩余终身补完额度；整笔未扣灵石。")
	if int(w.balance)<total:return no("整批需要%d灵石，实际持有%d；不会只买一部分。"%[total,int(w.balance)])
	if int(q.stock)+count>STOCK_CAP or int(w.count)+count>1000000000 or d.record.receipts.size()+count>100000:return no("整批超出库存或收据容量；没有购买任何蛋。")
	q.merge({"count":count,"total":total,"limit":cap,"owner":str(w.owner),"balance":int(w.balance),"offer_mode":Links.policy()})
	q.message="确认用实得灵石购买%s蛋：%d枚 × %d = %d灵石；扣后余%d，每枚单独记账。"%[facts[e].name,count,int(q.price),total,int(w.balance)-total]
	if q.has("optional_guard"):
		q.message+=" 本机补完，非原已证限购；购买后终身额度余%d枚。"%(int(q.optional_guard.left)-count)
		if q.optional_guard.kind=="riding":q.message+=" 仅储备，骑乘/特殊出征仍锁。"
	return q
func purchase_direct_batch(p:Dictionary,q:Dictionary)->Dictionary:
	if not fresh(true) or not wallet_ready(true):return no("原购蛋或钱包源已变化，整批未购买。")
	var current=quote_direct_batch(p,str(q.get("egg","")),q.get("count"))
	if not current.ok:return current
	for k in ["price","binding","serial","stock","owner","count","total","limit","balance","offer_mode"]:
		if q.get(k)!=current[k]:return no("整批确认已过期，请重新核对。")
	if q.get("optional_guard",{})!=current.get("optional_guard",{}):return no("本机补完额度或策略已变，重新确认。")
	return _stage_direct_units(p,current,int(current.count))
# Stages *one* completed profile. Neither the originals nor the live save are
# mutated here. Each unit goes through the shared earned-wallet receipt code.
func _stage_direct_units(p:Dictionary,current:Dictionary,count:int)->Dictionary:
	var wallet=load(SPIRIT);var d=direct_ledger(p).record;var c=p.duplicate(true)
	var initial=d.receipts.size();var spent=int(d.spent);var t=Rest.now()
	for i in count:
		var tx=wallet.debit_verified(c,current.egg,int(current.price),t)
		if not tx.ok:return tx
		c[wallet.KEY]=tx.record
		var r=tx.record.purchase;var serial=str(int(r.serial))
		if d.receipts.has(serial):return no("原购蛋收据序号重复；整笔未提交。")
		d.receipts[serial]={"id":r.id,"price":r.price,"time":r.time,"uid":r.uid,"binding":current.binding}
		d.spent=int(d.spent)+int(r.price)
	c[DIRECT_KEY]=d;c.inventory[current.egg]=int(current.stock)+count
	if d.receipts.size()!=initial+count or int(d.spent)!=spent+int(current.price)*count or ledger(c).is_empty():return no("候选原灵石购蛋账本不一致，整笔未提交。")
	return {"ok":true,"profile":c,"message":"已扣实际已赚灵石%d，取得原%s蛋×%d。持蛋孵化不再收费。"%[int(current.price)*count,facts[current.egg].name,count]}
