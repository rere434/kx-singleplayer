extends RefCounted
## Original 5670 mall catalog, local earned-only currency, no account or payments.
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Reader=preload("res://world/source_reader.gd")
const DB=preload("res://runtime/content_db.gd")
const State=preload("res://game/addition_state.gd")
const Socket=preload("res://game/socket_smith.gd")
const ProofBatch=preload("res://game/spirit_shop_proof_batch.gd")
const Quality=preload("res://game/quality_smith.gd")
const Add=preload("res://game/addition_smith.gd")
const Potion=preload("res://game/double_experience_potion.gd")
const Crystal=preload("res://game/crystal_donor.gd")
var crystal_births
var crystal_eggs
const Premium=preload("res://game/premium_equipment.gd")
var equipment_book
const Purse=preload("res://game/golden_purse.gd")
const KEY="local_spirit_shop"
const BASE="res://rules/local_spirit_shop.json"
const LOCAL="user://local_spirit_shop.local.json"
const MAX=1000000000
const FILES=["version.dat","ini/EmoneyShop.dat","ini/sdb_tsv/ItemType.tsv"]
const CAT_FIELDS=["uID","szName","strDesc","uEmoneyPrice","uAmountLimit","ucPackNumLimit","unMonopoly","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus"]
var root=""
var reader=Reader.new()
var policy={}
var categories={}
var goods={}
var entries={}
var source_files=[]
var socket=Socket.new()
var quality
var addition
var potion=Potion.new()
var blessing=preload("res://game/online_practice.gd").new()
var refine=null
var heaven_source=null
var golden_source=null
const REFINE_SCRIPT="res://game/equipment_refine_smith.gd"
const REFINE_SOURCE="res://game/equipment_refine_source.gd"
const PetRank=preload("res://game/pet_book_ranks.gd")
var pet_rank_source={}
var pet_book_source=null
const PetBook=preload("res://game/pet_book_study.gd")
var why=""
var serial=0
var bound={}
var pending={}
static var cached_earn
static func n(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func config_result()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.get("schema")!="kx.local-spirit-shop/1":return no("内置灵石规则文件格式不符。")
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return no("本机灵石参数路径不可读、为链接或不是文件。")
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return no("本机灵石参数无法读取或超过4096字节。")
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return no("本机灵石参数不是有效JSON对象。")
		for k in patch:
			if not p.has(k) or k=="schema":return no("本机灵石参数含未支持字段："+str(k).left(36))
			p[k]=patch[k]
	if not p.enabled is bool:return no("enabled必须为true或false。")
	for limits in [["field_min_level",1,130],["chance_pct",0,100],["award",1,100000],["daily_cap",1,1000000],["unstacked_local_cap",1,999]]:
		if not n(p.get(limits[0]),limits[1],limits[2]):return no("%s 必须为 %d–%d 的整数。"%[limits[0],limits[1],limits[2]])
		p[limits[0]]=int(p[limits[0]])
	if p.award>p.daily_cap:return no("award（每次灵石）不能大于daily_cap（每日上限）。")
	return {"ok":true,"values":p,"message":""}
static func config()->Dictionary:
	var result=config_result()
	return result.get("values",{}) if result.ok else {}
static func digit(s:String,lo:int,hi:int)->bool:return s.is_valid_int() and str(int(s))==s and n(int(s),lo,hi)
func fail(msg:String)->bool:
	why=msg;categories={};goods={};entries={};source_files=[];return false
func prepare(path:String,consumers:bool=true,book=null)->bool:
	root=path;reader.open(path);equipment_book=book;crystal_eggs=null;var checked=config_result();policy=checked.get("values",{});categories={};goods={};entries={};source_files=[];cancel()
	if not checked.ok:return fail(str(checked.message))
	if not policy.enabled:return fail("本机灵石商城配置 enabled=false，已关闭（已有存档余额不改）。")
	if not path.is_absolute_path():return fail("缺本机原资源。")
	for j in FILES.size():
		var f=resolve_source(FILES[j]);var fd=FileAccess.open(f,FileAccess.READ) if f!="" else null
		if fd==null or fd.get_length()<1 or fd.get_length()>[64,2097152,64*1024*1024][j]:return fail("缺原表 "+FILES[j])
		source_files.append({"path":f,"size":fd.get_length(),"mtime":FileAccess.get_modified_time(f),"sha":FileAccess.get_sha256(f)})
	if FileAccess.get_file_as_string(source_files[0].path).strip_edges()!="5670":return fail("仅已核5670商城数据。")
	var raw=FileAccess.get_file_as_bytes(source_files[1].path)
	if raw.has(0):return fail("商城分类表存在非法字节。")
	var codec=DB.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var section="";var sections={};var seen={}
	for rawline in codec._decode(raw,codec._utf8_probe(raw)).split("\n",false):
		var ln=rawline.strip_edges()
		if ln=="" or ln.begins_with(";"):continue
		if ln in ["[Sort]","[Item]","[CoatGiftBag]","[EmoneyAwardForbid]"]:
			if sections.has(ln):return fail("商城重复区段。")
			sections[ln]=true;section=ln;continue
		var a=ln.replace("\t"," ").split(" ",false)
		if section=="[Sort]":
			if a.size()!=3 or not digit(a[0],100,999999) or not a[1].begins_with("Shop_") or categories.has(a[0]):return fail("商城分类行无效。")
			categories[a[0]]={"control":a[1],"name":a[2].trim_prefix("\"").trim_suffix("\"")}
		elif section=="[Item]":
			if a.size()<5 or not digit(a[0],1,999999999) or not categories.has(a[1]) or not digit(a[2],0,255) or not digit(a[3],0,MAX):return fail("商城商品行无效："+str(a.slice(0,5)))
			var key=a[1]+"/"+a[0]
			if seen.has(key):return fail("商城商品同类重复。")
			seen[key]=true
			if not goods.has(a[0]):goods[a[0]]={"id":a[0],"list":[]}
			goods[a[0]].list.append({"cat":a[1],"flags":int(a[2]),"old":int(a[3])})
			if not entries.has(a[1]):entries[a[1]]=[]
			entries[a[1]].append(a[0])
		elif section=="[CoatGiftBag]":continue # separate package contents, no original action invoked
		elif section=="[EmoneyAwardForbid]":
			if a.size()!=1 or not digit(a[0],1,999999999):return fail("原灵石赠禁购行不符。")
			if goods.has(a[0]):goods[a[0]].gift_forbidden=true
		else:return fail("商城未知区段。")
	if not sections.has("[Sort]") or not sections.has("[Item]") or goods.is_empty() or goods.size()>10000:return fail("商城目录不完整。")
	var f=FileAccess.open(source_files[2].path,FileAccess.READ);var hd=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix={}
	for k in CAT_FIELDS:
		if hd.count(k)!=1:return fail("缺原商城物品列 "+k)
		ix[k]=hd.find(k)
	var found={}
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32000:return fail("物品表行超限。")
		var id=ln.get_slice("\t",ix.uID)
		if not goods.has(id):continue
		var a=ln.split("\t",true)
		if a.size()!=hd.size() or found.has(id):return fail("重复或残缺商城物品。")
		var r={}
		for k in ix:r[k]=a[ix[k]]
		found[id]=true
		if id in Premium.IDS:
			for k in ["ucGem1","ucGem2","uIDAction","ucUseRule","uReqWeaponSkillLev"]:
				if hd.count(k)==1:r[k]=a[hd.find(k)]
		if id==Purse.ID:
			for k in ["ucUseRule","uIDAction","uPrice"]:
				if hd.count(k)==1:r[k]=a[hd.find(k)]
		for k in CAT_FIELDS.slice(3):
			if not digit(r[k],0,MAX):return fail("商城原物品数值错误。")
		goods[id].merge(r,true)
		goods[id].price=int(r.uEmoneyPrice)
		goods[id].stack=int(r.ucPackNumLimit)
		goods[id].route=""
		goods[id].reason="对应原用途尚未接入本机；仅陈列，不扣灵石。"
	if found.size()!=goods.size():return fail("商城有货位缺物品表行；未开放交易。")
	if not consumers:
		why="已核原商城目录。";return true
	var pet_book_policy=PetBook.settings();pet_book_source=PetBook.source(root) if pet_book_policy.get("enabled",false) else null
	var rank_cfg=PetRank.settings();pet_rank_source=PetRank.source(pet_book_source) if rank_cfg.get("enabled",false) else {}
	var purse_cfg=Purse.config();var premium_enabled=Premium.enabled()
	var proof_batch=ProofBatch.new(root)
	var prior=book.socket_source if book!=null else null
	var use_prior=proof_batch.socket_reusable(prior)
	var socket_loaded=socket.setup(root,prior if use_prior else null)
	var socket_ready=socket_loaded and socket.policy.get("enabled",false) and socket.facts.current()
	var material_ready={}
	quality=book.quality_source if book!=null else null
	addition=book.addition_source if book!=null else null
	potion.prepare(root,Potion.LARGE_ID)
	blessing.prepare(root)
	refine=null
	# Optional simultaneous M48 equipment seat integration. Never advertise a
	# stone as playable until its actual source/consumer and stock marker exist.
	var state_script=load("res://game/addition_state.gd")
	var constants=state_script.get_script_constant_map()
	if book!=null and ResourceLoader.exists(REFINE_SCRIPT) and ResourceLoader.exists(REFINE_SOURCE) and constants.get("REFINE_SUPPLY")=="refine_stones" and constants.get("REFINE_STONE")=="8003070":
		var service=load(REFINE_SCRIPT)
		if service.config().get("enabled",false) and service.ensure_source(book,root,true):refine=book.refine_source
	heaven_source=null
	var heaven_rules=load("res://game/heaven_ascension_record.gd");var heaven_policy=heaven_rules.settings()
	if not heaven_policy.is_empty() and heaven_policy.enabled and heaven_policy.allow_local and heaven_rules.permits(heaven_policy,"source_spirit") and goods.has("2001994") and goods["2001994"].price==980:
		var h=load("res://game/heaven_token_source.gd").new()
		if h.prepare(root):heaven_source=h
	golden_source=null
	var golden_rules=load("res://game/golden_progress_record.gd");var golden_policy=golden_rules.settings()
	if not golden_policy.is_empty() and golden_policy.enabled and golden_policy.allow_local and "source_spirit" in golden_rules.payment_modes(golden_policy,31) and goods.has("2002352") and goods["2002352"].price==980:
		var g=load("res://game/golden_token_source.gd").new()
		if g.prepare(root) and g.first_shelf:golden_source=g
	for id in goods:
		var r=goods[id]
		if id in Premium.IDS:
			if premium_enabled:
				var original=Premium.facts(self,book,id)
				if not original.is_empty():r.route="premium_gear";r.gear_facts=original;r.reason=""
			continue
		if r.price<1 or int(r.uAmountLimit)!=1 or int(r.usRequiredLevel)!=0 or int(r.ucRequiredSex)!=0 or int(r.ucRequiredProfession)!=0 or int(r.unReqStatus)!=0:continue
		if id=="2001994" and r.price==980 and heaven_source!=null:r.route="heaven_token"
		elif id=="2002352" and r.price==980 and golden_source!=null:r.route="golden_token"
		elif not pet_rank_source.is_empty() and PetRank.available_material(rank_cfg,id) and r.price==pet_rank_source.materials[id].price:r.route="pet_rank"
		elif pet_book_source!=null and pet_book_source.facts.has(id) and PetBook.action_enabled(id) and r.price==pet_book_source.facts[id].price:r.route="pet_book"
		elif id==Crystal.BOX and Crystal.enabled() and Crystal.shelf(self):r.route="crystal_review"
		elif id==Purse.ID and purse_cfg.get("allow_earned_spirit",false) and Purse.exact(self):r.route="purse"
		elif id==Potion.LARGE_ID and potion.signature!="":r.route="potion"
		elif blessing.rows.has(id) and blessing.rows[id].price==r.price:r.route="blessing"
		elif id=="8003070" and r.price==54 and r.stack==99 and refine!=null:r.route="refine"
		elif id in [State.PACK,State.pack_id(8)] and addition_grade(r)>0 and addition!=null and addition.materials.has(id) and proof_batch.addition_current(addition) and Add.config().get("enabled",false):r.route="addition"
		elif id=="8003013" and quality!=null and not quality.edges.is_empty() and proof_batch.quality_current(quality) and Quality.read_policy().get("enabled",false):r.route="quality"
		elif socket_ready and not socket.facts.materials.get(id,{}).is_empty():
			# Only real materials need a consumer check. Existing material_current
			# uses the same child source per type; reuse the same result within
			# this synchronous page admission, not between transactions.
			var kind=str(socket.facts.materials[id].get("kind",""))
			var family="life" if kind=="life" else ("weapon" if kind=="damage" or id in [State.BLOOD,State.BLOOD3,State.BLOOD10] else "base")
			if not material_ready.has(family):material_ready[family]=socket.facts.material_current(id)
			if material_ready[family]:r.route="socket"
		if r.route!="":r.reason=""
	why="原商城目录已核；可用原商品仅开放已有真实消费者者。"
	return true
# Only the two reviewed grades have an earned-spirit route. Grade 8's
# itemrow and consumer proof must both match; do not grant generic +1 stock.
func addition_grade(row:Dictionary)->int:
	var id=str(row.get("id",""));var tier=State.pack_rank(id)
	if tier==1:return 1
	if tier!=8 or row.get("price")!=5400 or row.get("szName")!="+8补天石礼包" or row.get("strDesc")!="使用后获得+8补天石。" or row.get("unMonopoly")!="96":return 0
	var stock=row.get("list",[])
	if not stock is Array or stock.size()!=1 or stock[0].get("cat")!="501" or stock[0].get("flags")!=16:return 0
	var tier8=addition.material_tiers.get("8",{}) if addition!=null else {}
	return 8 if tier8.get("pack")==id and tier8.get("points")==9000 else 0
func resolve_source(rel:String)->String:
	var db=DB.new();db.root_path=reader.root
	return db._safe_file(Array(rel.split("/")))
func consumer_paths_current(files:Array)->bool:
	# Potion and blessing keep their original absolute source stamp sets.
	# A newly installed legitimate plaintext overlay must invalidate the OLD
	# stamp even when its path's bytes/mtime didn't change.
	var base=reader.root.trim_suffix("/")
	for old in files:
		var p=str(old).replace("\\","/")
		if not p.begins_with(base+"/"):return false
		var parts=Array(p.substr(base.length()+1).split("/"))
		if str(parts[0]).to_lower()=="ini_明文":parts[0]="ini"
		if resolve_source("/".join(PackedStringArray(parts)))!=p:return false
	return true
func fresh(deep:bool=false)->bool:
	if policy.is_empty() or policy!=config() or source_files.size()!=FILES.size():return false
	for j in source_files.size():
		var old=source_files[j];var path=resolve_source(FILES[j])
		if path!=old.path:return false
		var fd=FileAccess.open(path,FileAccess.READ)
		if fd==null or fd.get_length()!=old.size or FileAccess.get_modified_time(old.path)!=old.mtime or (deep and FileAccess.get_sha256(old.path)!=old.sha):return false
	return true
static func ledger(p:Dictionary)->Dictionary:
	var o=Rest.owner(p)
	if o=="":return {}
	if not p.has(KEY):return {"schema":1,"owner":o,"balance":0,"earned":0,"spent":0,"day":0,"daily":0,"last":0,"last_win":"","count":0,"purchase":{}}
	var a=p[KEY]
	if not a is Dictionary or a.size()!=11 or a.get("schema")!=1 or a.get("owner")!=o or not a.get("last_win") is String or a.last_win.length()>128 or not a.get("purchase") is Dictionary:return {}
	for k in ["balance","earned","spent","daily","count"]:
		if not n(a.get(k),0,MAX):return {}
	if not n(a.get("last"),0,Rest.MAX_TIME) or not n(a.get("day"),0,50000) or a.balance!=a.earned-a.spent or a.daily>a.earned:return {}
	if a.count==0:
		if not a.purchase.is_empty():return {}
	else:
		var r=a.purchase
		if (r.size()!=5 if not r.has("kind") else (r.size()!=6 or r.kind not in ["appearance_portrait","pet_class_fee","depot_expand_local","altar_grass_fee"])) or (r.get("kind")=="altar_grass_fee" and (r.get("id")!="8000020" or r.get("price")!=10)) or (r.get("kind")=="depot_expand_local" and (str(r.get("id","")) not in ["1","2","3","4","5"] or not n(r.get("price"),1,1000000))) or (r.get("kind")=="pet_class_fee" and (str(r.get("id","")) not in ["1","2","3","4","5"] or r.get("price")!=10)) or r.get("serial")!=a.count or not n(r.get("price"),1,a.spent) or not digit(str(r.get("id","")),1,999999999) or not n(r.get("time"),1,a.last) or not r.get("uid") is String or r.uid.length()!=64 or not r.uid.is_valid_hex_number():return {}
	return a.duplicate(true)
## Pure wallet candidate. Callers must first prove an exact original item's
## consumer, authoritative price and fresh source. No item is issued here.
static func debit_verified(p:Dictionary,id:String,price:int,t:int)->Dictionary:
	var a=ledger(p)
	if a.is_empty() or not digit(id,1,999999999) or not n(price,1,MAX) or not n(t,1,Rest.MAX_TIME) or t<int(a.last) or int(a.balance)<price or int(a.count)>=MAX:return no("人物、已赚灵石余额、时间或购买凭据不符。")
	a.balance=int(a.balance)-price;a.spent=int(a.spent)+price;a.count=int(a.count)+1;a.last=t
	a.purchase={"id":id,"price":price,"serial":a.count,"time":t,"uid":Crypto.new().generate_random_bytes(32).hex_encode()}
	return {"ok":true,"record":a}
static func stage_win(before:Dictionary,candidate:Dictionary,snap:Dictionary,root_:String,ordinary:bool,now_:int=-1)->int:
	if not ordinary or snap.get("result")!="win" or before.get("level",0)<1:return 0
	var id=str(snap.get("battle_id",""));var p=config()
	if id=="" or id.length()>128 or p.is_empty() or not p.enabled or before.level<p.field_min_level or not before.get("claimed") is Array or not candidate.get("claimed") is Array or id in before.claimed or not id in candidate.claimed or candidate.get("wins",0)!=before.get("wins",0)+1:return 0
	if cached_earn==null or cached_earn.root!=root_ or not cached_earn.fresh():
		cached_earn=load("res://game/local_spirit_shop.gd").new()
		if not cached_earn.prepare(root_,false):return 0
	var d=ledger(before)
	var t=Rest.now() if now_==-1 else now_
	if d.is_empty() or not n(t,1,Rest.MAX_TIME-1) or t<d.last or d.last_win==id:return 0
	var day=int(t/86400);var issued=int(d.daily) if d.day==day else 0
	# Fixed per actual battle receipt: retrying failed disk writes cannot reroll results.
	var roll=(id.sha256_text().left(7).hex_to_int()%100)
	if roll>=p.chance_pct:return 0
	var qty=mini(p.award,mini(p.daily_cap-issued,MAX-int(d.earned)))
	if qty<1:return 0
	d.balance+=qty;d.earned+=qty;d.day=day;d.daily=issued+qty;d.last=t;d.last_win=id
	candidate[KEY]=d;return qty
func cancel()->void:bound={};pending={}
func inventory_candidate(p:Dictionary,id:String,deep:bool=false)->Dictionary:
	var r=goods.get(id,{})
	if r.get("route")=="premium_gear":return Premium.eligible(p,self,equipment_book,id,deep)
	if id==Crystal.BOX:
		if r.get("route","")!="crystal_review":return no("原普通水晶儿实物桥未开放。")
		if crystal_births==null or crystal_births.root_path!=root:
			crystal_births=load("res://game/pet_birth_stats.gd").new();crystal_births.open(root)
		crystal_eggs=load("res://game/egg_package.gd").source(root,crystal_births,deep)
		return Crystal.can_buy(p,self,crystal_eggs,deep)
	if id==Purse.ID:return Purse.can_buy(p,self) if r.get("route","")=="purse" else no(Purse.note(Purse.config()))
	if r.get("route","")=="heaven_token":
		if id!="2001994" or r.price!=980 or heaven_source==null:return no("原天仙令消费者未核。")
		return heaven_source.preview(p,"source_spirit",deep)
	if r.get("route","")=="golden_token":
		if id!="2002352" or r.price!=980 or golden_source==null:return no("原金仙令消费者未核。")
		return golden_source.preview(p,"source_spirit",deep)
	if r.get("route","")=="" or not p.get("inventory") is Dictionary:return no("尚无本机实际用途。")
	var qty=p.inventory.get(id,0);var cap=r.stack if r.stack>0 else policy.unstacked_local_cap
	if not n(qty,0,cap-1):return no("本机库存已满或无法核验。")
	var c=p.duplicate(true)
	var a=State.inspect(c)
	match r.route:
		"pet_rank":
			if not PetRank.available_material(PetRank.settings(),id) or PetRank.source(pet_book_source,deep).is_empty() or PetRank.wallet(p,pet_book_source).is_empty():return no("宝典未开放、无对应材料或库存已不一致。")
		"pet_book":
			if not PetBook.action_enabled(id) or not PetBook.settings().get("enabled",false) or pet_book_source==null or not pet_book_source.current(deep) or not pet_book_source.facts.has(id) or PetBook.wallet(p).is_empty():return no("原书用途或本人购书账本不符。")
		"socket":
			if not State.valid_socket_material(c,a) or not socket.facts.current(deep) or not socket.facts.material_current(id,deep) or socket.policy!=Socket.settings() or not socket.policy.enabled:return no("实物材料链不一致或已禁用。")
			var sup=State.socket_supply(a).duplicate(true);State.supply_set(sup,id,int(qty)+1);a[State.SUPPLY]=sup;c[State.KEY]=a
		"addition":
			var grade=addition_grade(r)
			if grade<1 or addition==null or not addition.tier_current(grade,deep) or not Add.config().get("enabled",false) or not State.valid_material(c,a):return no("原追加分级实物来源、用途或库存不一致。")
			State.material_set(a,"packs",grade,int(qty)+1);c[State.KEY]=a
		"quality":
			if quality==null or not quality.current(deep) or not Quality.read_policy().get("enabled",false):return no("原品质材料链不成立。")
		"refine":
			var state_script=load("res://game/addition_state.gd")
			var constants=state_script.get_script_constant_map()
			if refine==null or not refine.current(deep) or not ResourceLoader.exists(REFINE_SCRIPT) or not load(REFINE_SCRIPT).config().get("enabled",false) or constants.get("REFINE_SUPPLY")!="refine_stones" or constants.get("REFINE_STONE")!=id or not state_script.valid_refine_material(c,a) or not State.valid_material(c,a) or not State.valid_socket_material(c,a) or not State.valid_repair_material(c,a):return no("精炼材料源或真实库存凭据不成立。")
			a["refine_stones"]=int(qty)+1;c[State.KEY]=a
		"blessing":
			if not blessing.fresh(deep) or (deep and not consumer_paths_current(blessing.files.map(func(f):return f.path))) or not blessing.rows.has(id):return no("原祝福在线练功消费者无效。")
		"potion":
			if not potion.fresh() or (deep and not consumer_paths_current(potion.stamps.keys())):return no("原大瓶双倍经验药水未核。")
		_:return no("不支持的本机材料渠道。")
	c.inventory[id]=int(qty)+1
	if r.route=="socket" and not State.valid_socket_material(c,State.inspect(c)):return no("候选开孔材料收据异常。")
	if r.route=="addition" and not State.valid_material(c,State.inspect(c)):return no("候选追加材料收据异常。")
	if r.route=="refine" and not load("res://game/addition_state.gd").valid_refine_material(c,State.inspect(c)):return no("候选精炼材料收据异常。")
	return {"ok":true,"profile":c}
func quote(p:Dictionary,id:String)->Dictionary:
	cancel()
	if not fresh():return no("原目录或本机规则已变化。")
	var a=ledger(p);var r=goods.get(id,{})
	if a.is_empty() or Rest.now()<a.last:return no("人物、灵石收据或本机时钟不符。")
	if r.get("route","")=="" or a.balance<r.price or a.count>=MAX:return no("尚未开放、余额不足或购买账本已满。")
	var c=inventory_candidate(p,id)
	if not c.ok:return c
	serial+=1;bound=p;pending={"serial":serial,"snap":p.duplicate(true),"id":id,"price":r.price}
	if goods[id].route=="premium_gear":pending.gear=c.facts;pending.equipment_uid=c.uid
	if id==Purse.ID:pending.divisor=c.divisor
	if id==Crystal.BOX:pending.crystal_binding=c.binding
	return {"ok":true,"token":serial,"id":id,"price":r.price,"name":r.szName}
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.serial!=token or p!=pending.snap or not writer.is_valid():
		cancel();return no("购买确认已失效。")
	var q=pending.duplicate(true);cancel()
	if not fresh(true):return no("原目录或规则已变；不扣灵石。")
	var a=ledger(p);var t=Rest.now()
	if a.is_empty() or t<a.last or a.balance<q.price or a.count>=MAX or goods.get(q.id,{}).get("price")!=q.price:return no("原确认、时钟或余额已变化。")
	if goods.get(q.id,{}).get("route","")=="heaven_token":
		if q.id!="2001994" or q.price!=980 or heaven_source==null:return no("原天仙令确认不符。")
		var h=heaven_source.buy(p,"source_spirit",t)
		if not h.ok:return h
		var receipt=writer.call(h.profile.duplicate(true))
		if not receipt is Dictionary or not receipt.get("ok",false):return no("保存失败；实物、原980灵石与唯一天仙令收据未扣。")
		p.clear();p.merge(h.profile,true)
		return {"ok":true,"message":h.message}
	if goods.get(q.id,{}).get("route","")=="golden_token":
		if q.id!="2002352" or q.price!=980 or golden_source==null:return no("原金仙令确认不符。")
		var g=golden_source.buy(p,"source_spirit",t)
		if not g.ok:return g
		var receipt=writer.call(g.profile.duplicate(true))
		if not receipt is Dictionary or not receipt.get("ok",false):return no("保存失败；真实原980灵石与唯一金仙令未扣。")
		p.clear();p.merge(g.profile,true)
		return {"ok":true,"message":g.message}
	var r=inventory_candidate(p,q.id,true)
	if not r.ok:return r
	var debit=debit_verified(p,q.id,int(q.price),t)
	if not debit.ok:return debit
	var c:Dictionary
	if q.has("gear"):
		if goods[q.id].route!="premium_gear" or r.get("facts")!=q.gear or r.get("uid")!=q.equipment_uid:return no("实物参数/下一个UID发生变化，未扣款。")
		var piece=Premium.issue(p,self,equipment_book,q.id,r,debit.record)
		if not piece.ok:return piece
		c=piece.profile
	elif q.id==Crystal.BOX:
		if q.get("crystal_binding")!=r.binding:return no("水晶儿原来源变更，未扣灵石。")
		var parcel=Crystal.issue(p,self,crystal_eggs,debit.record)
		if not parcel.ok:return parcel
		c=parcel.profile
	elif q.id==Purse.ID:
		var issued=Purse.issue(p,self,debit.record,int(q.get("divisor",0)))
		if not issued.ok:return issued
		c=issued.profile
	else:
		c=r.profile;c[KEY]=debit.record
	if goods[q.id].route=="pet_rank" and not PetRank.register(p,c,q.id,pet_book_source):return no("宝典实物收据失效，未扣灵石。")
	if goods[q.id].route=="pet_book" and not PetBook.register_after_debit(p,c,q.id,pet_book_source):return no("原书收据与实物不符，未扣灵石。")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("保存失败；灵石、实物和材料账本未变。")
	p.clear();p.merge(c,true)
	return {"ok":true,"message":"已用本机灵石%d购入%s×1。"%[q.price,goods[q.id].szName]}
