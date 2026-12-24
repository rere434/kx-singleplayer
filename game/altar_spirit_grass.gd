extends RefCounted
## No item is minted. Quote is bound to the original rows, typed currency, exact
## owner/UIDs and saved state. The caller commits this plus the ordinary fusion once.
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Grass=preload("res://game/fusion_grass.gd")
const Rest=preload("res://game/local_rest.gd")
const Key="local_altar_spirit_grass_v1"
const BASE="res://rules/altar_spirit_grass.json"
const LOCAL="user://altar_spirit_grass.local.json"
const PRICE=10
const FILES={"version.dat":1024,"ini/StrRes.ini":4194304,"ini/sdb_tsv/ItemType.tsv":33554432}
const NEED={"161313":["5次","10点灵石","30点功德"],"161314":["30点功德","一棵"],"161316":["5次","10点灵石","30点功德"],"161317":["功德值不足30"],"161318":["灵石不足10"],"161319":["灵石[赠]不足10"],"161325":["5次","一棵幻化草或10点灵石"]}
static var cached={}
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func enabled()->bool:
	var s=JSON.parse_string(FileAccess.get_file_as_string(BASE));var d=DirAccess.open("user://")
	if not s is Dictionary or s.size()!=2 or s.get("schema")!="kx.altar-spirit-grass/1" or not s.get("enabled") is bool or d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return false
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>2048:return false
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary or o.size()>1 or (not o.is_empty() and not o.get("enabled") is bool):return false
		return bool(o.get("enabled",s.enabled))
	return s.enabled
static func source_signature(root_:String)->String:
	if not root_.is_absolute_path():return ""
	var db=DB.new();db.root_path=root_;var files={};var hashes=[]
	for rel in FILES:
		var path=db._safe_file(Array(rel.split("/")))
		var file=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if file==null or file.get_length()<1 or file.get_length()>int(FILES[rel]):return ""
		var sha=FileAccess.get_sha256(path)
		if sha.length()!=64:return ""
		files[rel]=path;hashes.append([rel,sha])
	var sig=JSON.stringify(hashes).sha256_text()
	if cached.get("files")==files and cached.get("sig")==sig:return sig
	if FileAccess.get_file_as_string(files["version.dat"]).strip_edges()!="5670":return ""
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var raw=FileAccess.get_file_as_bytes(files["ini/StrRes.ini"])
	if raw.find(0)>=0:return ""
	var seen={};var start=0;var utf=db._utf8_probe(raw)
	while start<raw.size():
		var end=raw.find(10,start)
		if end<0:end=raw.size()
		if end-start>7 and raw[start+6]==61:
			var id=raw.slice(start,start+6).get_string_from_ascii()
			if NEED.has(id):
				if seen.has(id):return ""
				var line=db._decode(raw.slice(start+7,end),utf)
				for keyword in NEED[id]:
					if not line.contains(keyword):return ""
				seen[id]=true
		start=end+1
	if seen.size()!=NEED.size():return ""
	var f=FileAccess.open(files["ini/sdb_tsv/ItemType.tsv"],FileAccess.READ);var header=f.get_line().trim_prefix("\uFEFF").split("\t")
	for k in ["uID","szName","strDesc"]:
		if header.count(k)!=1:return ""
	var count=0
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if header.find("uID")==0 and not line.begins_with(Grass.REAL+"\t"):continue
		var fields=line.split("\t",true)
		if fields.size()!=header.size() or fields[header.find("uID")]!=Grass.REAL:continue
		count+=1
		if count!=1 or fields[header.find("szName")]!="幻化幸运草" or not fields[header.find("strDesc")].contains("幻化的次数"):return ""
	if count!=1:return ""
	cached={"sig":sig,"files":files};return sig
static func history(p:Dictionary, wallet:Dictionary)->Dictionary:
	if wallet.is_empty():return {}
	if not p.has(Key) and wallet.purchase.get("kind")=="altar_grass_fee":return {}
	var h=p.get(Key,{"v":1,"owner":wallet.owner,"entries":[]})
	if not h is Dictionary or h.size()!=3 or h.get("v")!=1 or h.get("owner")!=wallet.owner or not h.get("entries") is Array or h.entries.size()>8192 or h.entries.size()*PRICE>int(wallet.spent):return {}
	var last=0;var used={};var ordinals={};var receipts={}
	for e in h.entries:
		if not e is Dictionary or e.size()!=9 or e.get("currency")!="spirit" or e.get("cost")!=PRICE or not e.get("main") is String or e.main=="" or e.main in used or not e.get("aux") is Array or e.aux.is_empty() or e.aux.size()>16:return {}
		if not e.get("source") is String or e.source.length()!=64 or not e.source.is_valid_hex_number() or not e.get("receipt") is String or e.receipt.length()!=64 or not e.receipt.is_valid_hex_number() or e.receipt in receipts:return {}
		if not Role._exact_int(e.get("serial"),last+1,int(wallet.count)) or not e.get("day") is String or e.day.length()!=10 or not Role._exact_int(e.get("ordinal"),6,1000000000):return {}
		var key=JSON.stringify([e.main,e.day]);var ordinal=int(e.ordinal)
		if ordinal<=int(ordinals.get(key,0)):return {}
		ordinals[key]=ordinal
		for uid in e.aux:
			if not uid is String or uid=="" or uid==e.main or uid in used:return {}
			used[uid]=true
		last=int(e.serial);receipts[e.receipt]=true
	if not h.entries.is_empty() and last==int(wallet.count):
		var receipt=wallet.purchase
		if receipt.get("kind")!="altar_grass_fee" or receipt.get("uid")!=h.entries[-1].receipt:return {}
	return {"data":h.duplicate(true),"consumed":used}
static func quote(p:Dictionary,main:String,r:Dictionary,births)->Dictionary:
	if r.get("code")!="grass" or r.get("mode")!="guide" or r.get("grass_cost")!=1 or r.get("grass_available")!=0 or int(r.get("daily_used",0))<5 or int(r.get("total_stars",0))<5 or p.get("pet_individual_schema")!=births.SCHEMA or Role.opening_mode(p)!="adventure":return no("仅限合格主副宠本日第六次起、需一棵且无草时。")
	if not enabled():return no("祭坛灵石代草已关闭或本机配置错误。")
	if r.get("day")!=Time.get_date_string_from_system(false):return no("日期变化，重新选择。")
	var stock=Grass.count(p,births.root_path)
	if not stock.ok or not stock.verified_real or stock.total!=0:return no("现有草或库存收据未能核对。")
	var wallet=load("res://game/local_spirit_shop.gd").ledger(p)
	if wallet.is_empty() or int(wallet.balance)<PRICE or int(wallet.last)>Rest.now() or int(wallet.count)>=1000000000:return no("普通灵石余额不足10或账目无效，不会动用赠灵石、仙元或功德。")
	var h=history(p,wallet)
	if h.is_empty() or h.data.entries.size()>=8192:return no("之前的祭坛凭据无效或已达到本机审计容量。")
	var uid_list=[];var fingerprints=[]
	for key in [main]+r.aux_ids:
		var pet=p.pets.get(key,{})
		if not Role._exact_int(pet.get("level"),30 if key==main else 20,1000000):return no("主宠需30级，副宠需20级。")
		var b=births.inspect(pet)
		if not b.get("ok",false) or b.uid in h.consumed or b.uid in uid_list or Custody.conflict(p,key,b.uid,"roster",key)!="":return no("主副宠来源、保管和此前消耗记录不能确认。")
		uid_list.append(b.uid);fingerprints.append(b.rule_fingerprint)
	var source=source_signature(births.root_path)
	if source=="":return no("本机5670原祭坛说明或原草物品行缺失、变更或不唯一。")
	return {"ok":true,"currency":"spirit","cost":PRICE,"owner":wallet.owner,"before":int(wallet.balance),"after":int(wallet.balance)-PRICE,"wallet_count":int(wallet.count),"main":uid_list.pop_front(),"aux":uid_list,"proofs":fingerprints,"source":source,"day":r.day,"ordinal":int(r.daily_used)+1}
static func stage(p:Dictionary,q:Dictionary,review:Dictionary)->Dictionary:
	if not q.get("ok",false) or q!=review:return no("确认条件、个体或普通灵石余额已变，请重新确认。")
	var shop=load("res://game/local_spirit_shop.gd")
	var h=history(p,shop.ledger(p))
	if h.is_empty():return no("祭坛旧收据无效。")
	var charge=shop.debit_verified(p,Grass.REAL,PRICE,Rest.now())
	if not charge.ok:return charge
	var pay=charge.record;pay.purchase.kind="altar_grass_fee"
	var e={"main":q.main,"aux":q.aux.duplicate(),"source":q.source,"day":q.day,"ordinal":q.ordinal,"currency":"spirit","cost":PRICE,"serial":int(pay.count),"receipt":pay.purchase.uid}
	h.data.entries.append(e)
	var probe=p.duplicate(false);probe[Key]=h.data;probe[shop.KEY]=pay
	if history(probe,shop.ledger(probe)).is_empty():return no("祭坛及灵石联合收据无效，未执行。")
	return {"ok":true,"record":h.data,"wallet":pay}
