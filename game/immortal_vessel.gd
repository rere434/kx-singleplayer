extends RefCounted
## Local original-title immortal currency. All actual issuance comes from the runtime clock
## or genuine field victory. No server/real money, login events, cherry/unknown gifts.
const Reader=preload("res://world/source_reader.gd")
const DB=preload("res://runtime/content_db.gd")
const Guide=preload("res://game/daily_guide.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const XP=preload("res://game/experience_progression.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Potion=preload("res://game/double_experience_potion.gd")
const KEY="local_immortal_vessel"
const PACK_KEY="local_immortal_pack_purchases"
const PACK_PRICE=10
const COOK_KEY="local_immortal_cook_purchases"
const COOK_BUN="2008338"
const COOK_PRICE=12
const COOK_CONSUMER="res://game/cooking.gd"
const GRASS="8000020"
const GRASS_KEY="local_immortal_grass_purchases"
const GRASS_PRICE=12
const GRASS_NAME="幻化幸运草"
const GRASS_CONSUMER="res://game/fusion_grass.gd"
const GRASS_STOCK_CAP=99 # individual units represented by local inventory counter; native rows say unstackable
const PACKS={"2007985":{"name":"原生蛋宠包（5个）","qty":5},"2007998":{"name":"原生蛋宠包（10个）","qty":10}}
const PACK_CONSUMER="res://game/egg_package.gd"
const OFFICE_PACK="2014804"
const OFFICE_PACK_KEY="local_immortal_office_pack_purchases"
const OFFICE_PACK_PRICE=50
const OFFICE_PACK_NAME="官职蛋宠包（30个）"
const OFFICE_PACK_QTY=30
const OFFICE_PACK_SPECIES="椰子熊、秘色狐、海贼羊、鲶鱼卫、霸王鳄、魔灯、火云老道、蒙玛、小僵尸、金刚、金角、小骷髅、酋长、小龙女、蛇女"
const BASE="res://rules/immortal_vessel.json"
const LOCAL="user://immortal_vessel.local.json"
const BOTTLE="2013560"
const CRYSTAL="2013561"
const LARGE="2010015"
const PRICE=3
const POTION_PRICE=12
const VESSEL_LEVEL=130
const DAILY_LIMIT=5
const CAP=1000000000
const NAMES={BOTTLE:"炼妖瓶",CRYSTAL:"妖晶",LARGE:"双倍经验药水"}
const ICONS={BOTTLE:"data/itemminicon/2010175.dds",CRYSTAL:"data/itemminicon/2020094.dds"}
const CURRENCY_ICON="data/interface/pack/immortalpic.dds"
const FIELDS=["uID","szName","strDesc","uIDAction","uAmountLimit","ucPackNumLimit","unMonopoly","uGodBillPrice","uPrice","uEmoneyPrice","ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]
var reader=Reader.new()
var root=""
var settings={}
var files=[]
var sig=""
var why=""
var pot
var catalog={}
var pack_sig=""
var cook_sig=""
var office_pack_sig=""
var grass_sig=""
var grass_stamp={}
static var cache
static func n(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.get("schema")!="kx.immortal-vessel/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not c.has(k) or k=="schema":return {}
			c[k]=o[k]
	for k in ["enabled","focus_only","vessel_enabled","allow_yuan_local"]:
		if not c.get(k) is bool:return {}
	for a in [["minimum_level",35,250],["seconds_per_point",1,3600],["pending_cap",1,144],["crystals_required",1,5],["crystal_chance_pct",0,100],["reward_permille",1,10000]]:
		if not n(c.get(a[0]),a[1],a[2]):return {}
		c[a[0]]=int(c[a[0]])
	return c
func fail(s:String)->bool:why=s;sig="";files=[];return false
func bytes(rel:String,cap:int)->PackedByteArray:
	var p=reader.locate(rel);var b=reader._bytes(rel,cap)
	if b.is_empty() or b.has(0):return PackedByteArray()
	files.append({"p":p,"size":b.size(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)});return b
func prepare(path:String)->bool:
	root=path;reader.open(path);sig="";files=[];catalog={};pack_sig="";cook_sig="";office_pack_sig="";grass_sig="";grass_stamp={};settings=config()
	if settings.is_empty() or not settings.enabled:return fail("本机仙元规则无效或关闭。")
	if bytes("version.dat",64).get_string_from_ascii().strip_edges()!="5670":return fail("原5670版本未核。")
	var codec=DB.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var b=bytes("ini/TodayTaskInfo.ini",1048576)
	var d=Guide.sections(codec._decode(b,codec._utf8_probe(b)),["t14","t15","p17","W1"])
	if d.size()!=4 or d.t14.get("Task_id")!="9694" or not d.t14.get("Tipshow","").contains("游灵仙气") or d.W1.get("Name")!="仙元大作战" or d.p17.get("Level")!="130" or d.t15.get("Task_id")!="9296" or not d.t15.get("Tipshow","").contains("炼妖瓶"):return fail("原仙元与炼妖瓶活动身份不吻合。")
	b=bytes("ini/StrRes.ini",8388608)
	var text=codec._decode(b,codec._utf8_probe(b))
	if not text.contains("110184=仙元："):return fail("原仙元货币文本缺。")
	var art=bytes("ani/ItemMinIcon.Ani",8388608);var control=bytes("ani/Control.Ani",8388608)
	var icons=reader._ani("ani/ItemMinIcon.Ani");var ctr=reader._ani("ani/Control.Ani")
	if art.is_empty() or control.is_empty() or ctr.get("pack_immortalpic")!=CURRENCY_ICON:return fail("原仙元图标映射不符。")
	for id in ICONS:
		if icons.get("item"+id)!=ICONS[id]:return fail("原瓶/妖晶映射不符。")
	var item_path=reader.locate("ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(item_path,FileAccess.READ)
	if f==null or f.get_length()>64*1024*1024:return fail("缺原真实物品。")
	var hd=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix={}
	for k in FIELDS:
		if hd.count(k)!=1:return fail("原物品字段异常。")
		ix[k]=hd.find(k)
	var rows={};var packs_rows={};var bad_packs={};var cook_row={};var cook_invalid=false;var seen_cook=false;var office_row={};var seen_office=false;var office_invalid=false;var grass_row={};var grass_seen=false;var grass_bad=false
	while f.get_position()<f.get_length():
		var ln=f.get_line();var id=ln.get_slice("\t",ix.uID)
		var price=ln.get_slice("\t",ix.uGodBillPrice)
		if price.is_valid_int() and int(price)>0:
			if catalog.has(id) or not id.is_valid_int() or int(price)>CAP:return fail("原仙元价格重号或异常。")
			catalog[id]={"name":ln.get_slice("\t",ix.szName),"price":int(price)}
		if PACKS.has(id):
			var cols_=ln.split("	",true);var pr={}
			if cols_.size()!=hd.size() or packs_rows.has(id):
				bad_packs[id]=true;continue
			for k in ix:pr[k]=cols_[ix[k]]
			var facts=PACKS[id]
			var valid=pr.szName==facts.name and pr.uIDAction=="9200000" and pr.uAmountLimit=="1" and pr.ucPackNumLimit=="99" and pr.unMonopoly=="116" and pr.uGodBillPrice==str(PACK_PRICE) and pr.strDesc.contains("内含%d个原生蛋宠"%facts.qty) and pr.strDesc.contains("罗汉熊、飞天、仙人球、见习死神、雪猿、忍者猫其中一种")
			for k in ["uPrice","uEmoneyPrice","ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:
				valid=valid and pr[k]=="0"
			if valid:packs_rows[id]=pr
			else:bad_packs[id]=true
		if id==OFFICE_PACK:
			var a=ln.split("	",true);var data={}
			if seen_office or a.size()!=hd.size():office_invalid=true
			else:
				seen_office=true
				for k in ix:data[k]=a[ix[k]]
				var valid=data.szName==OFFICE_PACK_NAME and data.uIDAction=="9200000" and data.uAmountLimit=="1" and data.ucPackNumLimit=="99" and data.unMonopoly=="116" and data.uGodBillPrice==str(OFFICE_PACK_PRICE) and data.strDesc.contains("内含30只官职蛋宠") and data.strDesc.contains(OFFICE_PACK_SPECIES+"其中1种") and data.strDesc.contains("右键点击打开") and icons.get("item"+id)=="data/itemminicon/2019362.dds"
				for key in ["uPrice","uEmoneyPrice","ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:valid=valid and data[key]=="0"
				if valid:office_row=data
				else:office_invalid=true
		if id==GRASS:
			var a=ln.split("	",true);var gr={}
			if grass_seen or a.size()!=hd.size():grass_bad=true
			else:
				grass_seen=true
				for k in ix:gr[k]=a[ix[k]]
				var valid=gr.szName==GRASS_NAME and gr.uIDAction=="0" and gr.uAmountLimit=="1" and gr.ucPackNumLimit=="0" and gr.unMonopoly=="36" and gr.uGodBillPrice==str(GRASS_PRICE) and gr.uPrice=="30000" and gr.uEmoneyPrice=="12" and gr.strDesc.contains("幻化幸运草放在背包中") and gr.strDesc.contains("增加幻化的次数") and icons.get("item"+id)=="data/itemminicon/8000020.dds"
				for key in ["ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:valid=valid and gr[key]=="0"
				if valid:grass_row=gr
				else:grass_bad=true
		if id==COOK_BUN:
			var arr=ln.split("	",true);var data={}
			if seen_cook or arr.size()!=hd.size():cook_invalid=true
			else:
				seen_cook=true
				for k in ix:data[k]=arr[ix[k]]
				var valid=data.szName=="厨神包点" and data.uIDAction=="9200000" and data.uAmountLimit=="1" and data.ucPackNumLimit=="99" and data.unMonopoly=="116" and data.uGodBillPrice==str(COOK_PRICE) and data.strDesc.contains("10000点任一菜系的经验") and data.strDesc.contains("右键点击使用") and icons.get("item"+id)=="data/itemminicon/2019222.dds"
				for key in ["uPrice","uEmoneyPrice","ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:valid=valid and data[key]=="0"
				if valid:cook_row=data
				else:cook_invalid=true
		if not NAMES.has(id):continue
		var cols=ln.split("	",true);var r={}
		if rows.has(id) or cols.size()!=hd.size():return fail("原物品重号或异常。")
		for k in ix:r[k]=cols[ix[k]]
		if r.szName!=NAMES[id] or r.uAmountLimit!="1" or r.ucPackNumLimit!=("99" if id==LARGE else "5"):return fail("原物品名称/堆叠异常。")
		if id!=LARGE and (r.unMonopoly!="87" or r.uPrice!="0" or r.uEmoneyPrice!="0" or r.uGodBillPrice!="0"):return fail("瓶/妖晶原限制不符。")
		if id==BOTTLE and (r.uIDAction!="9200000" or not r.strDesc.contains("击败任何幻兽来获得足够妖晶")):return fail("原炼妖瓶右键与收集说明不符。")
		if id==CRYSTAL and (r.uIDAction!="0" or not r.strDesc.contains("除非有炼妖瓶相助")):return fail("原妖晶用途不符。")
		if id==LARGE and r.uGodBillPrice!=str(POTION_PRICE):return fail("原同一大药水仙元价格不符。")
		rows[id]=r
	if rows.size()!=3:return fail("原三项实物未齐。")
	if packs_rows.size()==2 and bad_packs.is_empty():pack_sig=JSON.stringify(packs_rows).sha256_text()
	if not cook_invalid and not cook_row.is_empty():cook_sig=JSON.stringify(cook_row).sha256_text()
	if not office_invalid and not office_row.is_empty():office_pack_sig=JSON.stringify(office_row).sha256_text()
	if not grass_bad and not grass_row.is_empty() and text.contains("161312=该幻兽今日已幻化满5次，再次幻化需消耗一棵幻化草") and text.contains("161323=背包中的幻化幸运草"):
		# The original item table proves its currency price; third comma field's role
		# is unknown. The named actual shop independently proves the original stock.
		var sp=reader.locate("ini/shop.dat");var sb=reader._bytes("ini/shop.dat",8388608)
		if sp!="" and not sb.is_empty() and not sb.has(0):
			var sh=Guide.sections(codec._decode(sb,codec._utf8_probe(sb)),["Shop355"])
			var r=sh.get("Shop355",{})
			if r.get("ID")=="1489" and r.get("Name")=="仙元商店" and r.get("Item11")=="8000020,0,10":
				grass_stamp={"p":sp,"mtime":FileAccess.get_modified_time(sp),"size":sb.size(),"sha":FileAccess.get_sha256(sp)}
				grass_sig=JSON.stringify([grass_row,r.ID,r.Name,r.Item11,"161312/161323"]).sha256_text()

	files.append({"p":item_path,"size":f.get_length(),"mtime":FileAccess.get_modified_time(item_path),"sha":FileAccess.get_sha256(item_path)})
	pot=Potion.new()
	if not pot.prepare(root,LARGE):return fail("现有原大双倍消费者未核。")
	sig=JSON.stringify([d,rows,ICONS,CURRENCY_ICON]).sha256_text();why="原仙元、原瓶/妖晶及原双倍药水价格已核。";return true
func fresh(deep:bool=false)->bool:
	if sig=="" or files.size()!=6 or settings!=config():return false
	for r in files:
		if FileAccess.get_size(r.p)!=r.size or FileAccess.get_modified_time(r.p)!=r.mtime or (deep and FileAccess.get_sha256(r.p)!=r.sha):return false
	return true
static func cached(source:String):
	if cache==null or cache.root!=source or not cache.fresh():
		cache=load("res://game/immortal_vessel.gd").new()
		if not cache.prepare(source):return null
	return cache
static func day(t:int)->int:return floori(float(t+86400/3)/86400.)
func pack_ledger(p:Dictionary,t:int)->Dictionary:
	var who=Rest.owner(p)
	if who=="" or not n(t,1,Rest.MAX_TIME) or not p.get("inventory") is Dictionary:return {}
	var d=p.get(PACK_KEY,{"schema":1,"owner":who,"source":pack_sig,"counts":{"2007985":0,"2007998":0},"last":{}})
	if not d is Dictionary or d.size()!=5 or d.get("schema")!=1 or d.get("owner")!=who or d.get("source")!=pack_sig or not d.get("counts") is Dictionary or d.counts.size()!=2 or not d.get("last") is Dictionary:return {}
	var total=0
	for id in PACKS:
		var amount=d.counts.get(id);var owned=p.inventory.get(id,0)
		if not n(amount,0,CAP/PACK_PRICE) or not n(owned,0,99) or owned>amount:return {}
		total+=int(amount)
	if total>CAP/PACK_PRICE:return {}
	if total==0:
		if not d.last.is_empty() or p.has(PACK_KEY):return {}
	else:
		var r=d.last
		if pack_sig=="" or r.size()!=4 or not PACKS.has(r.get("id","")) or int(d.counts[r.id])<1 or not n(r.get("serial"),total,total) or not n(r.get("time"),1,t) or not r.get("uid") is String or r.uid.length()!=64 or not r.uid.is_valid_hex_number():return {}
	return d.duplicate(true)
static func is_pack(id:String)->bool:return PACKS.has(id) or id==OFFICE_PACK
static func pack_price(id:String)->int:return OFFICE_PACK_PRICE if id==OFFICE_PACK else (PACK_PRICE if PACKS.has(id) else -1)
static func pack_qty(id:String)->int:return OFFICE_PACK_QTY if id==OFFICE_PACK else int(PACKS.get(id,{}).get("qty",0))
func office_pack_ledger(p:Dictionary,t:int)->Dictionary:
	var who=Rest.owner(p)
	if who=="" or not n(t,1,Rest.MAX_TIME) or not p.get("inventory") is Dictionary:return {}
	var d=p.get(OFFICE_PACK_KEY,{"schema":1,"owner":who,"source":office_pack_sig,"count":0,"last":{}})
	if not d is Dictionary or d.size()!=5 or d.get("schema")!=1 or d.get("owner")!=who or d.get("source")!=office_pack_sig or not n(d.get("count"),0,CAP/OFFICE_PACK_PRICE) or not d.get("last") is Dictionary or not n(p.inventory.get(OFFICE_PACK,0),0,99) or int(p.inventory.get(OFFICE_PACK,0))>int(d.count):return {}
	if int(d.count)==0:
		if not d.last.is_empty() or p.has(OFFICE_PACK_KEY):return {}
	else:
		var r=d.last
		if office_pack_sig=="" or r.size()!=3 or not n(r.get("serial"),int(d.count),int(d.count)) or not n(r.get("time"),1,t) or not r.get("uid") is String or r.uid.length()!=64 or not r.uid.is_valid_hex_number():return {}
	return d.duplicate(true)
static func purchased(p:Dictionary,source:String,id:String)->int:
	if not is_pack(id):return -1
	var m=cached(source)
	if m==null or (id!=OFFICE_PACK and m.pack_sig==""):return -1
	var t=Rest.now();var a=m.ledger(p,t)
	if a.is_empty():return -1
	if id==OFFICE_PACK:
		var c=m.office_pack_ledger(p,t)
		return -1 if c.is_empty() else int(c.count)
	var b=m.pack_ledger(p,t)
	return -1 if b.is_empty() else int(b.counts[id])
func pack_ready(p:Dictionary,id:String,growth)->bool:
	if not is_pack(id) or (office_pack_sig=="" if id==OFFICE_PACK else pack_sig=="") or not catalog.has(id) or catalog[id].price!=pack_price(id) or not ResourceLoader.exists(PACK_CONSUMER) or growth==null:return false
	var consumer=load(PACK_CONSUMER)
	if consumer==null or not consumer.get_script_method_list().any(func(r):return r.get("name")=="purchase_ready" and (int(r.get("flags",0)) & METHOD_FLAG_STATIC)!=0):return false
	return consumer.purchase_ready(root,p,growth,id)==true
func cook_ledger(p:Dictionary,t:int)->Dictionary:
	var who=Rest.owner(p)
	if who=="" or not n(t,1,Rest.MAX_TIME) or not p.get("inventory") is Dictionary:return {}
	var d=p.get(COOK_KEY,{"schema":1,"owner":who,"source":cook_sig,"count":0,"last":{}})
	if not d is Dictionary or d.size()!=5 or d.get("schema")!=1 or d.get("owner")!=who or d.get("source")!=cook_sig or not n(d.get("count"),0,CAP/COOK_PRICE) or not d.get("last") is Dictionary:return {}
	var k=p.get("singleplayer_cooking",{})
	if not k is Dictionary:return {}
	var used=k.get("bun_used",0)
	if not n(used,0,int(d.count)) or not n(p.inventory.get(COOK_BUN,0),0,99) or int(used)+int(p.inventory.get(COOK_BUN,0))!=int(d.count):return {}
	if int(d.count)==0:
		if not d.last.is_empty() or p.has(COOK_KEY):return {}
	else:
		var r=d.last
		if cook_sig=="" or r.size()!=3 or not n(r.get("serial"),int(d.count),int(d.count)) or not n(r.get("time"),1,t) or not r.get("uid") is String or r.uid.length()!=64 or not r.uid.is_valid_hex_number():return {}
	return d.duplicate(true)
static func cook_purchased(p:Dictionary,source:String)->int:
	var m=cached(source)
	if m==null or m.cook_sig=="" or m.ledger(p,Rest.now()).is_empty():return -1
	return int(m.cook_ledger(p,Rest.now()).count)
static func cook_recheck(p:Dictionary,source:String)->bool:
	var m=cached(source)
	return m!=null and m.fresh(true) and cook_purchased(p,source)>=0
func cook_ready(p:Dictionary,t:int)->bool:
	if cook_sig=="" or not catalog.has(COOK_BUN) or catalog[COOK_BUN].price!=COOK_PRICE or not ResourceLoader.exists(COOK_CONSUMER):return false
	var a=cook_ledger(p,t)
	if a.is_empty():return false
	var consumer=load(COOK_CONSUMER)
	return consumer!=null and consumer.bun_purchase_ready(root,p,int(a.count))==true
func grass_source_fresh(deep:bool=false)->bool:
	return grass_sig!="" and not grass_stamp.is_empty() and FileAccess.get_size(grass_stamp.p)==grass_stamp.size and FileAccess.get_modified_time(grass_stamp.p)==grass_stamp.mtime and (not deep or FileAccess.get_sha256(grass_stamp.p)==grass_stamp.sha)
func grass_ledger(p:Dictionary,t:int)->Dictionary:
	var who=Rest.owner(p)
	if who=="" or not n(t,1,Rest.MAX_TIME) or not p.get("inventory") is Dictionary:return {}
	var d=p.get(GRASS_KEY,{"schema":1,"owner":who,"source":grass_sig,"count":0,"used":0,"last":{},"last_use":{}})
	if not d is Dictionary or d.size()!=7 or d.get("schema")!=1 or d.get("owner")!=who or d.get("source")!=grass_sig or not n(d.get("count"),0,CAP/GRASS_PRICE) or not n(d.get("used"),0,int(d.count)) or not n(p.inventory.get(GRASS,0),0,GRASS_STOCK_CAP) or int(d.count)-int(d.used)!=int(p.inventory.get(GRASS,0)) or not d.get("last") is Dictionary or not d.get("last_use") is Dictionary:return {}
	if d.count==0:
		if p.has(GRASS_KEY) or not d.last.is_empty() or not d.last_use.is_empty():return {}
	else:
		var r=d.last
		if not grass_source_fresh() or r.size()!=3 or not n(r.get("serial"),int(d.count),int(d.count)) or not n(r.get("time"),1,t) or not r.get("uid") is String or r.uid.length()!=64 or not r.uid.is_valid_hex_number():return {}
	if d.used==0:
		if not d.last_use.is_empty():return {}
	else:
		var u=d.last_use
		if u.size()!=6 or not n(u.get("serial"),int(d.used),int(d.used)) or not n(u.get("time"),1,t) or not n(u.get("quantity"),1,int(d.used)) or not u.get("pet") is String or u.pet=="" or u.pet.length()>128 or not u.get("day") is String or u.day.length()!=10 or not n(u.get("fusion_count"),1,CAP):return {}
	return d.duplicate(true)
static func grass_available(p:Dictionary,source:String)->int:
	if not p.get("inventory") is Dictionary:return -1
	if not p.has(GRASS_KEY) and p.inventory.get(GRASS,0)==0:return 0
	var m=cached(source)
	if m==null or not m.grass_source_fresh() or m.ledger(p,Rest.now()).is_empty():return -1
	return int(p.inventory.get(GRASS,0))
static func spend_grass(p:Dictionary,source:String,quantity:int,pet_uid:String,day_:String,fusion_count:int)->Dictionary:
	var m=cached(source);var now=Rest.now()
	if m==null or not m.fresh(true) or not m.grass_source_fresh(true) or m.ledger(p,now).is_empty() or not n(quantity,1,GRASS_STOCK_CAP) or pet_uid=="" or pet_uid.length()>128 or day_.length()!=10 or not n(fusion_count,1,CAP):return no("真实原草支付记录或原源资料不可核。")
	var d=m.grass_ledger(p,now);var stock=int(p.inventory.get(GRASS,0))
	if d.is_empty() or stock<quantity:return no("原草实物不足。")
	d.used+=quantity;d.last_use={"serial":d.used,"time":now,"quantity":quantity,"pet":pet_uid,"day":day_,"fusion_count":fusion_count}
	return {"ok":true,"record":d,"held":stock-quantity}
func grass_ready(p:Dictionary,t:int)->bool:
	if not grass_source_fresh() or not catalog.has(GRASS) or catalog[GRASS].price!=GRASS_PRICE or not ResourceLoader.exists(GRASS_CONSUMER):return false
	var d=grass_ledger(p,t);var s=load(GRASS_CONSUMER)
	return not d.is_empty() and s!=null and s.purchase_ready(root,p)
func ledger(p:Dictionary,t:int)->Dictionary:
	var who=Rest.owner(p)
	if who=="" or not n(t,1,Rest.MAX_TIME) or sig=="" or not p.get("inventory") is Dictionary:return {}
	var d=p.get(KEY,{"schema":1,"owner":who,"source":sig,"balance":0,"earned":0,"spent":0,"bought":0,"potions":0,"used":0,"buy_day":-1,"buy_count":0,"last":0,"active":{},"last_battle":"","last_claim":{}})
	if not d is Dictionary or d.size()!=15 or d.get("schema")!=1 or d.get("owner")!=who or d.get("source")!=sig or not d.get("active") is Dictionary or not d.get("last_claim") is Dictionary or not d.get("last_battle") is String or d.last_battle.length()>128:return {}
	for k in ["balance","earned","spent","bought","potions","used"]:
		if not n(d.get(k),0,CAP):return {}
	if not n(d.get("buy_day"),-1,50000) or not n(d.get("buy_count"),0,DAILY_LIMIT) or not n(d.get("last"),0,t) or d.buy_day>day(t) or d.balance!=d.earned-d.spent or d.used>d.bought:return {}
	var packs=pack_ledger(p,t);var cook=cook_ledger(p,t);var officers=office_pack_ledger(p,t);var grasses=grass_ledger(p,t)
	if packs.is_empty() or cook.is_empty() or officers.is_empty() or grasses.is_empty() or d.spent!=int(d.bought)*PRICE+int(d.potions)*POTION_PRICE+PACK_PRICE*(int(packs.counts["2007985"])+int(packs.counts["2007998"]))+COOK_PRICE*int(cook.count)+OFFICE_PACK_PRICE*int(officers.count)+GRASS_PRICE*int(grasses.count) or (not grasses.last.is_empty() and int(grasses.last.time)>int(d.last)) or (not officers.last.is_empty() and int(officers.last.time)>int(d.last)) or (not packs.last.is_empty() and int(packs.last.time)>int(d.last)) or (not cook.last.is_empty() and int(cook.last.time)>int(d.last)):return {}
	if not n(p.inventory.get(BOTTLE,0),0,5) or p.inventory.get(BOTTLE,0)!=d.bought-d.used or not n(p.inventory.get(CRYSTAL,0),0,5):return {}
	var a=d.active
	if not a.is_empty():
		if a.size()!=5 or not a.get("uid") is String or a.uid.length()!=64 or not a.uid.is_valid_hex_number() or not n(a.get("required"),1,5) or not n(a.get("crystals"),0,int(a.required)) or not n(a.get("reward_permille"),1,10000) or not n(a.get("opened"),1,int(d.last)) or a.crystals!=p.inventory.get(CRYSTAL,0) or d.bought==d.used:return {}
	elif p.inventory.get(CRYSTAL,0)!=0:return {}
	if d.used==0:
		if not d.last_claim.is_empty():return {}
	else:
		var c=d.last_claim
		if c.size()!=4 or not c.get("uid") is String or c.uid.length()!=64 or not c.uid.is_valid_hex_number() or c.get("target") not in ["hero","yuan"] or not n(c.get("xp"),1,CAP) or not n(c.get("time"),1,int(d.last)) or (not a.is_empty() and a.uid==c.uid):return {}
	return d.duplicate(true)
func eligible(p:Dictionary)->bool:return n(p.get("level"),int(settings.get("minimum_level",250)),250) and Rest.owner(p)!=""
func exchange(p:Dictionary,t:int,quantity:int)->Dictionary:
	if not fresh(true) or not eligible(p) or not n(quantity,1,int(settings.pending_cap)):return no("实际仙气、等级或来源不符。")
	var d=ledger(p,t)
	if d.is_empty() or d.earned+quantity>CAP:return no("仙元账本异常或已满。")
	d.earned+=quantity;d.balance+=quantity;d.last=t
	var c=p.duplicate(true);c[KEY]=d
	return {"ok":true,"profile":c,"amount":quantity,"message":"已兑换实际运行积累的仙元 +%d。"%quantity}
func can_buy(p:Dictionary,t:int,id:String,growth=null)->Dictionary:
	if not fresh() or not eligible(p):return no("原仙元等级或资料未核。")
	var d=ledger(p,t)
	if d.is_empty():return no("仙元账本不合。")
	if id==BOTTLE:
		if not settings.vessel_enabled or int(p.level)<VESSEL_LEVEL:return no("原炼妖瓶要求 Lv130+。")
		if d.buy_count>=DAILY_LIMIT and d.buy_day==day(t):return no("今日5个已兑换。")
		if p.inventory.get(BOTTLE,0)>=5:return no("原瓶堆叠已5个。")
		if d.balance<PRICE:return no("需3仙元。")
	elif is_pack(id):
		if d.balance<pack_price(id):return no("原此包需%d仙元。"%pack_price(id))
		if not n(p.inventory.get(id,0),0,98):return no("原礼包99堆已满。")
		if not pack_ready(p,id,growth):return no("原礼包／实际孵化消费者尚未核证，不卖不可用包。")
	elif id==GRASS:
		if d.balance<GRASS_PRICE or not n(p.inventory.get(GRASS,0),0,GRASS_STOCK_CAP-1):return no("实际原草需12仙元，单机实物库存上限99。")
		if not grass_ready(p,t):return no("原草货架或实际幻化消费者未核。")
	elif id==COOK_BUN:
		if d.balance<COOK_PRICE or not n(p.inventory.get(id,0),0,98):return no("原厨神包点需12仙元，99堆上限。")
		if not cook_ready(p,t):return no("真实八菜系消费者或实物账本未核。")
	elif id==LARGE:
		if not pot.fresh() or not n(p.inventory.get(LARGE,0),0,98):return no("原双倍药水原资料变化或99堆已满。")
		if d.balance<POTION_PRICE:return no("需12仙元。")
	else:return no("未接原实物。")
	return {"ok":true,"record":d,"message":"确认兑换原"+(item_name(id))}
func item_name(id:String)->String:return OFFICE_PACK_NAME if id==OFFICE_PACK else (PACKS[id].name if PACKS.has(id) else (GRASS_NAME if id==GRASS else ("厨神包点" if id==COOK_BUN else NAMES[id])))
func buy(p:Dictionary,t:int,id:String,growth=null)->Dictionary:
	if not fresh(true):return no("原来源或规则变动。")
	var q=can_buy(p,t,id,growth)
	if not q.ok:return q
	var d=q.record;var c=p.duplicate(true);var price=PRICE if id==BOTTLE else (pack_price(id) if is_pack(id) else (GRASS_PRICE if id==GRASS else (COOK_PRICE if id==COOK_BUN else POTION_PRICE)))
	if id==BOTTLE:
		if d.buy_day!=day(t):d.buy_day=day(t);d.buy_count=0
		d.bought+=1;d.buy_count+=1
	elif PACKS.has(id):
		var r=pack_ledger(p,t)
		if r.is_empty():return no("原包购入账本变化。")
		r.counts[id]+=1;var total=int(r.counts["2007985"])+int(r.counts["2007998"])
		if total>CAP/PACK_PRICE:return no("原包累计已满。")
		r.last={"id":id,"serial":total,"time":t,"uid":Crypto.new().generate_random_bytes(32).hex_encode()};c[PACK_KEY]=r
	elif id==OFFICE_PACK:
		var r=office_pack_ledger(p,t)
		if r.is_empty() or int(r.count)>=CAP/OFFICE_PACK_PRICE:return no("官职蛋宠包原账本异常或已满。")
		r.count+=1;r.last={"serial":r.count,"time":t,"uid":Crypto.new().generate_random_bytes(32).hex_encode()};c[OFFICE_PACK_KEY]=r
	elif id==GRASS:
		var a=grass_ledger(p,t)
		if not grass_source_fresh(true) or a.is_empty() or int(a.count)>=CAP/GRASS_PRICE:return no("原草货架、支付账本发生变化。")
		a.count+=1;a.last={"serial":a.count,"time":t,"uid":Crypto.new().generate_random_bytes(32).hex_encode()};c[GRASS_KEY]=a
	elif id==COOK_BUN:
		var r=cook_ledger(p,t)
		if r.is_empty() or int(r.count)>=CAP/COOK_PRICE:return no("厨神包点原账本异常或已满。")
		r.count+=1;r.last={"serial":r.count,"time":t,"uid":Crypto.new().generate_random_bytes(32).hex_encode()};c[COOK_KEY]=r
	else:d.potions+=1
	d.balance-=price;d.spent+=price;d.last=t;c.inventory[id]=int(c.inventory.get(id,0))+1;c[KEY]=d
	return {"ok":true,"profile":c,"message":"已扣%d仙元、取得原%s×1。"%[price,item_name(id)]}
func open_bottle(p:Dictionary,t:int)->Dictionary:
	if not fresh(true) or not settings.vessel_enabled or not eligible(p) or int(p.level)<VESSEL_LEVEL:return no("原130级或本机规则未满足。")
	var d=ledger(p,t)
	if d.is_empty() or not d.active.is_empty() or p.inventory.get(BOTTLE,0)<1:return no("已有一只开启的瓶、无实物或账本异常。")
	d.active={"uid":Crypto.new().generate_random_bytes(32).hex_encode(),"required":int(settings.crystals_required),"crystals":0,"reward_permille":int(settings.reward_permille),"opened":t}
	d.last=t;var c=p.duplicate(true);c[KEY]=d
	return {"ok":true,"profile":c,"message":"开启一只原瓶，需%d妖晶。本机数量设定，不是原服公式。"%d.active.required}
static func stage_win(before:Dictionary,candidate:Dictionary,res:Dictionary,source:String,ordinary:bool,t:int)->int:
	if not ordinary or not before.has(KEY) or res.get("result")!="win" or int(before.get("level",0))<VESSEL_LEVEL:return 0
	var id=str(res.get("battle_id",""))
	if id=="" or id.length()>128 or not before.get("claimed") is Array or not candidate.get("claimed") is Array or id in before.claimed or not id in candidate.claimed or candidate.get("wins")!=before.get("wins",0)+1:return 0
	if not res.get("units") is Array or not res.units.any(func(u):return u is Dictionary and u.get("side")=="enemy"):return 0
	var m=cached(source)
	if m==null or not m.settings.vessel_enabled:return 0
	var d=m.ledger(before,t)
	if d.is_empty() or d.active.is_empty() or d.active.crystals>=d.active.required or d.last_battle==id:return 0
	var roll=(id.sha256_text().left(7).hex_to_int()%100)
	if roll>=m.settings.crystal_chance_pct:return 0
	d.active.crystals+=1;d.last=t;d.last_battle=id
	candidate.inventory[CRYSTAL]=int(d.active.crystals);candidate[KEY]=d
	return 1
func refine(p:Dictionary,t:int,target:String,growth)->Dictionary:
	if not fresh(true) or not eligible(p) or not settings.vessel_enabled or int(p.level)<VESSEL_LEVEL or Breeder.active(p) or growth==null:return no("原级别／本机规则／当前人物模式不符。")
	var d=ledger(p,t)
	if d.is_empty() or d.active.is_empty() or d.active.crystals!=d.active.required or p.inventory.get(BOTTLE,0)<1:return no("本次妖晶尚未齐，或无真实瓶。")
	var step=int(growth.book.values.level_xp);var c=p.duplicate(true);var gain=0
	if target=="hero":
		var need=XP.threshold(p,"hero",int(p.level),step)
		var result=XP.apply_hero(c,mini(CAP,maxi(1,ceili(float(need)*d.active.reward_permille/1000.))),step,250)
		if not result.ok:return result
		gain=result.accepted
	elif target=="yuan":
		var y=Yuan.status(p)
		# Original jade comes from unimplemented high-level仙展奇缘 quest; never grant a fake jade.
		if (not settings.allow_yuan_local and int(p.inventory.get("2013395",0))<1) or not y.ok or not y.get("exists",false) or not Yuan.source_ok(root) or not Yuan.policy().get("enabled",false):return no("须真实元婴；本机选择关闭时还须持有已换成元婴模式的原历练玉佩。")
		var a=y.data
		gain=mini((Yuan.level_cap(p,root)-int(a.level))*int(a.basis)-int(a.xp),maxi(1,ceili(float(a.basis)*d.active.reward_permille/1000.)))
		if gain<1:return no("元婴已满。")
		if not Yuan.apply(c,{"hero":0,"yuan":gain,"bound":true},step,root):return no("独立人物或元婴经验记录未核。")
		if c.level!=p.level or c.xp!=p.xp or not Yuan.status(c).ok:return no("元婴经验未核。")
	else:return no("未知经验对象。")
	if gain<1:return no("目标经验已满，不消耗瓶。")
	c.inventory[BOTTLE]=int(c.inventory[BOTTLE])-1
	if c.inventory[BOTTLE]==0:c.inventory.erase(BOTTLE)
	c.inventory.erase(CRYSTAL);d.used+=1;d.last_claim={"uid":d.active.uid,"xp":gain,"target":target,"time":t};d.active={};d.last=t;c[KEY]=d
	return {"ok":true,"profile":c,"xp":gain,"message":"炼化本次原瓶和妖晶；本机%s经验 +%d，不发未证宝石。"%["人物" if target=="hero" else "元婴",gain]}
