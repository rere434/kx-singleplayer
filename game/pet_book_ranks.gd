extends RefCounted
## Original health manual growth. No dependency on study/merchant to prevent a cyclic preload.
const Family=preload("res://game/pet_book_rank_families.gd")
const R=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Helper=preload("res://game/native_pet_traits.gd")
const KEY="local_pet_health_tomes_v1"
const BASE="res://rules/pet_book_ranks.json"
const LOCAL="user://pet_book_ranks.local.json"
const SKU="2000017"
const ID="6100083"
const MAT=["2005100","2005101","2005102"]
const PRICES=[48,108,188]
const VALUES=[10,12,15,18,21,24,27,30,35]
const NAMES=["兽诀宝典","高级兽诀宝典","超级兽诀宝典"]
static var last_src
static var facts={}
static func no(t:String)->Dictionary:return {"ok":false,"message":t}
static func hex64(x)->bool:return x is String and x.length()==64 and x==x.to_lower() and x.is_valid_hex_number()
static func settings()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not d is Dictionary or d.size()!=6 or d.get("schema")!="kx.pet-book-ranks/1":return {}
	d.erase("schema")
	var folder=DirAccess.open("user://");if folder==null or folder.is_link(LOCAL.get_file()) or folder.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		var o=JSON.parse_string(f.get_as_text());if not o is Dictionary:return {}
		for k in o:
			if not d.has(k):return {}
			d[k]=o[k]
	if not d.enabled is bool or not R._exact_int(d.max_rank,2,9):return {}
	for k in ["first_base","other_base","other_increment"]:
		if not R._exact_int(d[k],1,1000):return {}
	return d
static func book(t:int)->String:return MAT[0 if t<=3 else (1 if t<=6 else 2)]
static func available_material(d:Dictionary,id:String)->bool:
	return d.get("enabled")==true and (id==MAT[0] or (id==MAT[1] and int(d.max_rank)>=5) or (id==MAT[2] and int(d.max_rank)>=8))
static func stage_id(t:int)->String:return "6%d00083"%t
static func source(s,deep:=false)->Dictionary:
	if s==null or not s.current(deep) or not s.facts.has(SKU) or s.facts[SKU].skill!=ID:return {}
	if is_same(s,last_src) and not facts.is_empty():return facts
	var ids=[];var states=[];var needed={}
	for t in range(1,10):
		var id=stage_id(t);ids.append(id);states.append(id+"01");needed[id]=true
	var ma=s.subset(3,"idType",ids,["uLevel","idBookItem","uSort","strUsrOrPet","dwCostMp","nUsingType","uBatTypeLimit","usUpSucRate"])
	var st=s.subset(5,"dwSkillID",states,["strStatusName","strStatusDesc"])
	var items=s.subset(2,"uID",MAT,["szName","uEmoneyPrice","uAmountLimit","ucPackNumLimit","strDesc"])
	var h=Helper.new();h.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var expl=h.sections(FileAccess.get_file_as_bytes(s.marks[4].path),needed)
	var shelves={};var forbid={};var material_rows={};var sec="";var ranks={}
	for raw in FileAccess.get_file_as_bytes(s.marks[1].path).get_string_from_ascii().split("\n",false):
		var line=raw.strip_edges()
		if line.begins_with("["):sec=line;continue
		var x=line.replace("\t"," ").split(" ",false)
		if sec=="[Item]" and x.size()>=2 and x[0] in MAT and x[1]=="305":
			var flag="3" # All three on 305; the separate 101 row differs for the super tome.
			if Array(x)!=[x[0],"305",flag,"0","null"] or shelves.has(x[0]):return {}
			shelves[x[0]]=true
		if sec=="[EmoneyAwardForbid]" and x.size()==1 and x[0] in MAT:forbid[x[0]]=int(forbid.get(x[0],0))+1
	if forbid.size()!=1 or forbid.get(MAT[2])!=1:return {}
	for raw in FileAccess.get_file_as_bytes(s.marks[6].path).get_string_from_ascii().split("\n",false):
		var line=raw.strip_edges()
		if line.begins_with("["):sec=line;continue
		if sec!="[PetSkillUpBook]" or line.is_empty() or line.begins_with(";"):continue
		var x=line.replace("\t"," ").split(" ",false)
		if x.size()!=2 or not x[0].is_valid_int():return {}
		var t=int(x[0]);if t<1 or t>8 or ranks.has(t) or x[1]!=book(t):return {}
		ranks[t]=x[1]
	if ranks.size()!=8 or shelves.size()!=3:return {}
	for j in 3:
		var id=MAT[j];var item=items.get(id,{})
		var range_text=["1至3","4至6","7至8"][j]
		if item.get("szName")!=NAMES[j] or item.get("uEmoneyPrice")!=str(PRICES[j]) or item.get("ucPackNumLimit")!="99" or item.get("uAmountLimit")!="1" or not str(item.get("strDesc","")).contains(range_text+"级的幻兽技能提升1级") or (j==2 and not str(item.strDesc).contains("不可使用灵石赠购买")):return {}
		material_rows[id]={"id":id,"price":PRICES[j],"name":NAMES[j],"source_sig":(id+"|"+item.szName+"|"+item.strDesc+"|"+item.uEmoneyPrice).sha256_text()}
	var levels={}
	for t in range(1,10):
		var id=stage_id(t);var pct=VALUES[t-1];var r=ma.get(id,{});var txt=expl.get(id,{});var status=st.get(id+"01",{})
		if r.get("uLevel")!="1" or r.get("idBookItem")!=(SKU if t==1 else "0") or r.get("uSort")!="1001" or r.get("dwCostMp")!="0" or r.get("strUsrOrPet")!="E" or r.get("nUsingType")!="2" or r.get("uBatTypeLimit")!="1" or txt.get("Name")!="%d级强化生命"%t or txt.get("Explain1")!="使幻兽自身生命上限提高%d%%。"%pct: return {}
		if status.get("strStatusName")!="强化生命" or not str(status.get("strStatusDesc","")).ends_with("自身HP上限提高%d%%"%pct) or not str(r.get("usUpSucRate","")).is_valid_int():return {}
		if t==1 and r.usUpSucRate!="200":return {} # corroborates the observed +20.0 percentage points in the 2013 failure screenshot, NOT the initial rate
		levels[t]={"id":id,"value":pct,"raw_rate":int(r.usUpSucRate),"signature":(id+"|"+txt.Explain1+"|"+status.strStatusDesc+"|"+r.usUpSucRate).sha256_text()}
	last_src=s;facts={"materials":material_rows,"stages":levels,"bands":ranks};return facts
static func wallet(p:Dictionary,s)->Dictionary:
	var src=source(s);var owner=Rest.owner(p)
	if src.is_empty() or owner=="" or not p.get("inventory") is Dictionary:return {}
	var d=p.get(KEY,{"v":1,"owner":owner,"bought":{},"used":[]})
	if not d is Dictionary or d.size()!=4 or d.get("v")!=1 or d.get("owner")!=owner or not d.get("bought") is Dictionary or d.bought.size()>4096 or not d.get("used") is Array or d.used.size()>d.bought.size():return {}
	var serials={};var count={};var used={};var progress={};var extras={};var study=p.get("local_pet_book_stock_v1",{})
	if not study is Dictionary:return {}
	var learning=study.get("tickets",{});if not learning is Dictionary:return {}
	var saved=preload("res://game/pet_book_archive.gd").index(p,learning);if saved.is_empty():return {}
	var incarnation={}
	for id in d.bought:
		var r=d.bought[id]
		if not hex64(id) or not r is Dictionary or r.size()!=3 or r.get("sku") not in MAT or not R._exact_int(r.get("serial"),1,1000000000) or serials.has(int(r.serial)) or r.get("signature")!=src.materials[r.sku].source_sig:return {}
		serials[int(r.serial)]=true;count[r.sku]=int(count.get(r.sku,0))+1
	for row in d.used:
		if not row is Dictionary or (row.size()!=11 if not row.has("book") else (row.size()!=12 or row.book not in Family.KEYS)) or not hex64(row.get("coupon")) or used.has(row.coupon) or not d.bought.has(row.coupon) or not hex64(row.get("learn")) or not row.get("uid") is String or row.uid.is_empty():return {}
		var old=learning.get(row.learn,{});var key=row.uid;var sku=row.get("book",SKU);var add=sku!=SKU
		var stages=src.stages if not add else Family.sources(s).get(sku,{})
		if not old is Dictionary or old.get("book")!=sku or old.get("recipient")!=key or old.get("sig")!=s.facts[sku].sig:return {}
		var per=extras.get(sku,{}) if add else progress;var pr=incarnation.get(row.learn,{"rank":1,"fails":0});var tier=int(pr.rank)
		if (tier!=1 if add else tier>=9) or not stages.has(tier+1) or d.bought[row.coupon].sku!=book(tier) or row.get("rank")!=tier or row.get("failures")!=pr.fails or row.get("stage_sig")!=stages[tier].signature or not R._exact_int(row.get("base"),1,1000) or not R._exact_int(row.get("step"),1,1000):return {}
		var chance=mini(1000,int(row.base)+int(pr.fails)*int(row.step))
		var roll=draw(row.coupon,row.learn,tier,int(pr.fails));if row.get("chance")!=chance or row.get("draw")!=roll or not row.get("won") is bool or row.won!=(roll<chance) or (not add and tier==1 and row.step!=200):return {}
		incarnation[row.learn]={"rank":tier+1 if row.won else tier,"fails":0 if row.won else int(pr.fails)+1}
		if not saved.by.has(row.learn):per[key]=incarnation[row.learn]
		if add:extras[sku]=per
		count[book(tier)]=int(count[book(tier)])-1;used[row.coupon]=true
	for archived in saved.by:
		var last=incarnation.get(archived,{"rank":1,"fails":0})
		if last.rank!=1 or last.fails!=saved.by[archived].previous_fails:return {}
	for id in MAT:
		if not R._exact_int(p.inventory.get(id,0),0,99) or int(p.inventory.get(id,0))!=int(count.get(id,0)):return {}
	return {"record":d.duplicate(true),"used":used,"progress":progress,"families":extras}
static func draw(item:String,learn:String,t:int,f:int)->int:
	# Local stable draw for this already-paid, individual use. Viewing/cancel/reload cannot reroll the same item.
	return ("%s|%s|%d|%d|kx-local-pet-skill-1"%[item,learn,t,f]).sha256_text().substr(0,8).hex_to_int()%1000
static func register(p:Dictionary,c:Dictionary,id:String,s)->bool:
	var src=source(s,true);var a=wallet(p,s);var rec=c.get("local_spirit_shop",{}).get("purchase",{})
	if a.is_empty() or src.is_empty() or not available_material(settings(),id) or not src.materials.has(id) or rec.get("id")!=id or rec.get("price")!=src.materials[id].price or not hex64(rec.get("uid")) or a.record.bought.has(rec.uid):return false
	a.record.bought[rec.uid]={"sku":id,"serial":int(rec.serial),"signature":src.materials[id].source_sig};c[KEY]=a.record
	return not wallet(c,s).is_empty()
static func progress(a:Dictionary,uid:String,sku:String)->Dictionary:
	return (a.progress if sku==SKU else a.families.get(sku,{})).get(uid,{"rank":1,"fails":0})
static func rank_effect(p:Dictionary,uid:String,s,sku:String=SKU)->Dictionary:
	if not p.has(KEY):return {}
	var a=wallet(p,s);if a.is_empty():return {}
	var t=int(progress(a,uid,sku).rank);var family=source(s).stages if sku==SKU else Family.sources(s).get(sku,{})
	return family.get(t,{}) if t>1 else {}
