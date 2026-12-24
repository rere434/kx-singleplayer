extends RefCounted
## Read-only map/flag/NPC/quest/shop joins. Allow only evidenced ordinary stores or the separate special-repair provider. Never execute source actions.
const Reader=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
const SPECS={"1":["Shop0","杂货商","NPCIco_GroceryIco","可购买各种杂货","杂货店老板",16,"grocery"],"2":["Shop1","武器商","NPCIco_WeaponIco","可购买武器","武器店老板",56,"weapon"],"3":["Shop2","服装商","NPCIco_DressIco","可购买服装","服装店老板",24,"robe"],"5":["Shop4","防具商","NPCIco_DefendIco","可购买防具","防具店老板",16,"armor"],"4":["Shop3","饰品商","NPCIco_JewelryIco","可购买饰品","饰品店老板",17,"jewelry"]}
const RACK_2910=["1000000","1000010","1000020","1001000","1001010","1001020","2010014"]
const SOCKET_ROUTES={"8298":["宝石镶嵌","宝石工匠","镶嵌"],"1668":["装备灵气","同类品质装备","灵宝仙"],"1688":["装备开洞","血脂石","玲珑巧手仙"]}
const ARTISANS={
	"8298":["鲁广智","宝石工匠","material1600","宝石工匠","gem_worker","宝石镶嵌／替换／融合"],
	"1668":["灵宝仙","灵宝仙","material1600","装备灵气开洞","nimbus_smith","装备灵气融合"],
	"1688":["齐大师","玲珑巧手仙","NPCIco_WeaponPunchIco","武器开洞","weapon_holes","主手武器开洞"],
	"1009":["花儿","圣兽魔晶提炼师","material1100","可提炼圣兽魔晶","crystal_refinery","提炼圣兽魔晶"],
	"10706":["童小灵","等级锻造大师","NPCIco_EquipIco","可提升装备等级","level_smith","等级锻造"],
	"10705":["华宝真人","品质改良大师","NPCIco_TraitIco","可提升装备品质","quality_smith","品质改良"],
	"1006":["神工","灰熊神工","material1600","可进行装备追加","addition_smith","装备追加"]}
const TEMPER_ROUTES={"装备精炼":"在千锤百炼大师处可用精炼石进行装备精炼提升装备星级。","装备附灵":"在千锤百炼大师处可用斑斓石、强化斑斓石、血脂石、白碧石、开天宝锥、辟地宝钻进行装备附灵。"}
const SERVICE_KINDS=["blessing_site","temper_site","stone_xp","gem_worker","nimbus_smith","weapon_holes","mender","crystal_refinery","level_smith","quality_smith","addition_smith"]
const WITNESS={"4187":["9588","finishnpcid"],"fish_begin":["3728","beginnpcid"],"fish_finish":["3728","finishnpcid"],"1668":["6747","finishnpcid"],"1688":["9134","intention0"],"1009":["3748","finishnpcid"],"10706":["3828","finishnpcid"],"10705":["6740","finishnpcid"],"1006":["6494","finishnpcid"],"10800":["6741","finishnpcid"],"mender_witness":["6718","intention3"],"1":["3758","finishnpcid"],"2":["3753","finishnpcid"],"3":["3756","finishnpcid"],"5":["3755","finishnpcid"],"4":["3757","finishnpcid"]}
const TABLES=["GameMap.dat","NpcID.dat","MapFlagNPC.ini","Questinfo.dat","shop.dat"]
const DOMAIN="1000"
var reader=Reader.new()
var codec=Codec.new()
var root:=""
var physical:=""
var domains:Array=[]
var installed:=false
var records:Dictionary={}
var issues:Dictionary={}
var clocks:Dictionary={}
var extra_files:Dictionary={}
func _stamp(rel:String,cap:int)->void:
	var path=reader.locate(rel)
	if path=="":return
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()<1 or f.get_length()>cap:return
	extra_files[rel]=[path,f.get_length(),FileAccess.get_modified_time(path),FileAccess.get_sha256(path)];f.close()
func _load(name:String)->PackedByteArray:
	var path=reader.locate("ini/"+name)
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()<=0 or f.get_length()>8388608:return PackedByteArray()
	var b=f.get_buffer(f.get_length());f.close()
	if b.find(0)>=0:return PackedByteArray()
	clocks[name]=[path,b.size(),FileAccess.get_modified_time(path),FileAccess.get_sha256(path)]
	return b
func _text(b:PackedByteArray)->String:
	if b.is_empty():return ""
	return codec._decode(b,codec._utf8_probe(b)).trim_prefix("\uFEFF")
func _rows(text:String)->Array:
	var out=[];var cur={}
	for raw in text.split("\n",false):
		var s=raw.strip_edges();if s.is_empty() or s.begins_with(";"):continue
		if s.begins_with("[") and s.ends_with("]"):
			cur={"sect":s.substr(1,s.length()-2),"_clash":false};out.append(cur)
		elif not cur.is_empty():
			var ix=s.find("=");if ix<1:continue
			var k=s.left(ix).strip_edges().to_lower()
			if cur.has(k):cur["_clash"]=true
			else:cur[k]=s.substr(ix+1).strip_edges()
	return out
func _uint(s:String)->bool:return s.is_valid_int() and s.length()<=10 and s==str(int(s)) and int(s)>=0
func _cell(s:String)->Array:
	var a=s.split(",");if a.size()!=2 or not _uint(a[0]) or not _uint(a[1]) or int(a[0])>8191 or int(a[1])>8191:return []
	return [int(a[0]),int(a[1])]
func _map(r:Dictionary)->String:
	var rel=str(r.get("file","")).to_lower().replace("\\","/")
	if r.get("_clash",true) or not rel.begins_with("map/map/") or not rel.ends_with(".dmap") or rel.count("/")!=2:return ""
	var f=rel.get_file().get_basename();return f if reader.valid_stem(f) else ""
func source_map(base:String)->String:
	root=base;reader.open(base);physical="";domains.clear();records.clear();clocks.clear();extra_files.clear();issues.clear();installed=false
	codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var a=_rows(_text(_load(TABLES[0])));var keyed={}
	for r in a:
		if not _uint(r.sect):continue
		if keyed.has(r.sect):keyed[r.sect]=""
		else:keyed[r.sect]=_map(r)
	physical=keyed.get(DOMAIN,"")
	if physical!="":
		for id in keyed:
			if keyed[id]==physical:domains.append(id)
		installed=reader.locate("map/map/"+physical+".dmap")!=""
	return physical
func _one(rows:Array,key:String,value:String)->Dictionary:
	var one={}
	for r in rows:
		if str(r.get(key,""))!=value:continue
		if not one.is_empty() or r.get("_clash",true):return {}
		one=r
	return one
func _quest_rows(b:PackedByteArray)->Array:
	# Isolate only the specific witness sections as bytes; the remainder of each normal text book is not parsed or executed.
	var out=[];if b.is_empty():return out
	var p:=0;var cur=[];var count={}
	var utf=codec._utf8_probe(b)
	while p<b.size():
		var e=b.find(10,p);if e<0:e=b.size()
		var a=p;p=e+1
		if a==0 and b.size()>3 and b[0]==239 and b[1]==187 and b[2]==191:a+=3
		if e<=a:continue
		if b[a]==91:
			var h=b.slice(a,mini(a+38,e)).get_string_from_ascii().strip_edges().to_lower();cur=[]
			for id in WITNESS:
				if h=="[quest_id:"+str(WITNESS[id][0])+"]":cur.append(id);count[id]=int(count.get(id,0))+1
		elif not cur.is_empty():
			var pre=b.slice(a,mini(a+15,e)).get_string_from_ascii().to_lower()
			for id in cur:
				var tag=str(WITNESS[id][1])+"="
				if pre.begins_with(tag) and e-a<=500:
					var v=codec._decode(b.slice(a+tag.length(),e),utf).strip_edges();out.append({"id":id,"v":v})
	for i in range(out.size()-1,-1,-1):
		if int(count.get(out[i].id,0))!=1:out.remove_at(i)
	return out
func load_facts(base:String)->void:
	if source_map(base)=="":return
	_stamp("map/map/"+physical+".dmap",268435456)
	_stamp("ini/sdb_tsv/ItemType.tsv",134217728)
	_stamp("ini/EquipmentName.ini",2097152)
	var n=_rows(_text(_load("NpcID.dat")));var flags=_rows(_text(_load("MapFlagNPC.ini")));var shops=_rows(_text(_load("shop.dat")));var quests=_quest_rows(_load("Questinfo.dat"))
	var destinations=_rows(_text(_load("MapDestination.ini")))
	var nshops={};for r in shops:nshops[r.sect]=int(nshops.get(r.sect,0))+1
	for id in SPECS:
		var sp:Array=SPECS[id];var nick=_one(n,"sect",id);var flag=_one(flags,"sect",id);var sh=_one(shops,"id",id);var pos=_cell(str(flag.get("pos","")))
		if nick.is_empty() or str(nick.get("nickname","")).strip_edges()=="" or pos.is_empty() or flag.get("mapid")!=DOMAIN or flag.get("ani")!=sp[2] or flag.get("tips")!=sp[3]:
			issues[id]="缺同ID的原NPC名、地图、原格或商店用途";continue
		var endpoint="[%s %s %s %d %d]"%[sp[4],id,DOMAIN,pos[0],pos[1]];var bindings=[]
		for q in quests:
			if q.id==id:bindings.append(q.v)
		if bindings!=[endpoint]:issues[id]="原任务对象和地图路标未闭合";continue
		var count_:int=sp[5]
		if sh.get("sect")!=sp[0] or nshops.get(sp[0],0)!=1 or sh.get("name")!=sp[1] or sh.get("type")!="1" or sh.get("itemamount")!=str(count_):
			issues[id]="同ID普通货架的名称、类别或数量不一致";continue
		var ids={};var ok=true
		for i in count_:
			var sku=str(sh.get("item"+str(i),""))
			if not _uint(sku) or sku=="0" or ids.has(sku):ok=false;break
			ids[sku]=true
		if not ok:issues[id]="货物行为空、重复或不是物品号";continue
		records[id]={"id":id,"nickname":nick.nickname,"domain":DOMAIN,"physical":physical,"cell":pos,"role":sp[4],"shop":sp[0],"kind":sp[6],"stock_count":count_,"quest":WITNESS[id][0],"label":sp[1]}
	# MapDestination is the navigation landing, MapFlagNPC the nearby map-icon anchor. Do not
	# invent a quest/model coordinate or silently turn five other map skins into 1000.
	var rid="2910";var nr=_one(n,"sect",rid);var nf=_one(flags,"sect",rid);var r_sh=_one(shops,"id",rid);var nav=_one(destinations,"sect","装备修理")
	var nc=_cell(str(nav.get("pos","")));var fc=_cell(str(nf.get("pos","")));var r_note=str(nav.get("mark",""))
	var exact=r_sh.get("sect")=="Shop5" and nshops.get("Shop5",0)==1 and r_sh.get("type")=="1" and r_sh.get("name")=="锻造区修理" and r_sh.get("itemamount")=="7"
	for i in RACK_2910.size():
		exact=exact and r_sh.get("item"+str(i))==RACK_2910[i]
	for key in r_sh:
		if str(key).begins_with("item") and key!="itemamount" and key not in ["item0","item1","item2","item3","item4","item5","item6"]:exact=false
	if exact and nr.get("nickname")=="鲁师傅" and nf.get("mapid")==DOMAIN and nf.get("ani")=="material1600" and nf.get("tips")=="可进行装备修理" and nav.get("mapid")==DOMAIN and nav.get("type")=="25" and nav.get("npcid")==rid and r_note.contains("修理耐久降低的装备") and nc.size()==2 and fc.size()==2 and maxi(absi(nc[0]-fc[0]),absi(nc[1]-fc[1]))<=12:
		records[rid]={"id":rid,"nickname":nr.nickname,"domain":DOMAIN,"physical":physical,"cell":nc,"map_pin":fc,"role":"锻造区修理","shop":"Shop5","kind":"forge_depot","stock_count":7,"quest":"","label":"买药／普通修理"}
	else:issues[rid]="鲁师傅的原导航、地图图标、七个货位或原名未相符。"
	# Two independent action records share an NPC. They are not a sales rack, quest or icon anchor.
	var ts=temper_record(n,destinations)
	if ts.is_empty():issues["11964"]="千锤百炼的两项导航、域、落点或原NPC名未闭合。"
	else:records["11964"]=ts
	var bs=blessing_record(n,flags,destinations)
	if bs.is_empty():issues["1693"]="赐福圣使图标、每日1小时原导航或通宝仙身份不符。"
	else:records["1693"]=bs
	# Native city shop, separate from the identically named alternate city seller 4863.
	var en=_one(n,"sect","4860");var ef=_one(flags,"sect","4860");var es=_one(shops,"id","4860");var ed=_one(destinations,"sect","金币购买幻兽")
	var ec=_cell(str(ed.get("pos","")));var ep=_cell(str(ef.get("pos","")))
	var ek=es.get("sect")=="Shop31" and nshops.get("Shop31",0)==1 and es.get("type")=="1" and es.get("itemamount")=="3" and es.get("name")=="商半仙·王老五"
	for i in preload("res://game/city_egg_source.gd").STOCK.size():ek=ek and es.get("item"+str(i))==preload("res://game/city_egg_source.gd").STOCK[i]
	for k in es:
		if str(k).begins_with("item") and k not in ["itemamount","item0","item1","item2"]:ek=false
	if ek and en.get("nickname")=="商半仙" and ef.get("mapid")==DOMAIN and ef.get("ani")=="material1600" and ef.get("tips")=="可用金币购买幻兽" and ed.get("mapid")==DOMAIN and ed.get("npcid")=="4860" and ed.get("type")=="26" and ed.get("mark")=="在商半仙·王老五处可以用金币购买蛋宠" and ec.size()==2 and ep.size()==2 and maxi(absi(ec[0]-ep[0]),absi(ec[1]-ep[1]))<=5:
		records["4860"]={"id":"4860","nickname":es.name,"domain":DOMAIN,"physical":physical,"cell":ec,"map_pin":ep,"role":en.nickname,"shop":"Shop31","kind":"city_eggs","stock_count":3,"quest":"","label":"金币购买幻兽"}
	else:issues["4860"]="金币蛋柜台未通过原图标、导航、人物及同号三件货位交叉核实。"
	_xp_official(n,flags,destinations,quests)
	var fish=_one(shops,"id","2912");var fish_npc=_one(n,"sect","2912");var fb=[];var ff=[]
	for witness in quests:
		if witness.id=="fish_begin":fb.append(witness.v)
		elif witness.id=="fish_finish":ff.append(witness.v)
	var fstock=preload("res://game/city_fish_source.gd").STOCK
	var okfish=fish.get("sect")=="Shop33" and nshops.get("Shop33",0)==1 and fish.get("type")=="1" and fish.get("name")=="鱼商·于掌柜" and fish.get("itemamount")=="3"
	for i in fstock.size():okfish=okfish and fish.get("item"+str(i))==fstock[i]
	for k in fish:
		if str(k).begins_with("item") and k not in ["itemamount","item0","item1","item2"]:okfish=false
	if okfish and fish_npc.get("nickname")=="于掌柜" and fb==["[鱼商 2912 1000 327 304]"] and ff==["[鱼商·于掌柜 2912 1000 327 304]"]:
		records["2912"]={"id":"2912","nickname":fish_npc.nickname,"domain":DOMAIN,"physical":physical,"cell":[327,304],"role":"鱼商","shop":"Shop33","kind":"fish_goods","stock_count":3,"quest":"3728","label":"选购鱼货","ground_basis":"quest_endpoints_only"}
	else:issues["2912"]="原商人与三货位、原任务明文的两个坐标没有完整对上。"
	# Not a shop. The native action is an attested quest destination, read as data only.
	var tag="10800";var m=_one(n,"sect",tag);var mf=_one(flags,"sect",tag);var cell=_cell(str(mf.get("pos","")))
	if m.get("nickname","")=="补天仙" and mf.get("mapid","")==DOMAIN and mf.get("ani","")=="NPCIco_RepairIco" and mf.get("tips","")=="可进行特殊修理" and cell.size()==2:
		var expected="与[npc 神匠补天仙 %s %s %d %d]对话[chk_quest 6718 0 4 1]"%[tag,DOMAIN,cell[0],cell[1]];var endpoint="[神匠补天仙 %s %s %d %d]"%[tag,DOMAIN,cell[0],cell[1]];var found=[];var ends=[]
		for q in quests:
			if q.id==tag:ends.append(q.v)
			elif q.id=="mender_witness":found.append(q.v)
		if found==[expected] and ends==[endpoint]:
			records[tag]={"id":tag,"nickname":m.nickname,"domain":DOMAIN,"physical":physical,"cell":cell,"role":"神匠","kind":"mender","quest":"6741","other_source_quest":"6718","label":"零耐久特殊修理"}
	if not records.has(tag):issues[tag]="特修神匠身份、原格、用途或任务同格目标未闭合。"
	for id in ARTISANS:
		var a=ARTISANS[id];var npc=_one(n,"sect",id);var flag=_one(flags,"sect",id);var pos=_cell(str(flag.get("pos","")))
		if npc.get("nickname")!=a[0] or flag.get("mapid")!=DOMAIN or flag.get("ani")!=a[2] or flag.get("tips")!=a[3] or pos.size()!=2:
			issues[id]="锻造专职身份、原格或功能标记缺失";continue
		var expected="[%s %s %s %d %d]"%[a[1],id,DOMAIN,pos[0],pos[1]];var ends=[]
		if id=="1688":expected="将礼物送到[npc %s %s %s %04d %04d][chk_quest 9134 0 7 1]手中。"%[a[1],id,DOMAIN,pos[0],pos[1]]
		var approach=[]
		if SOCKET_ROUTES.has(id):
			var route=SOCKET_ROUTES[id];var endpoint=_one(destinations,"sect",route[0]);approach=_cell(str(endpoint.get("pos","")))
			var note=str(endpoint.get("mark",""));var near=approach.size()==2 and maxi(absi(approach[0]-pos[0]),absi(approach[1]-pos[1]))<=5
			if not near or endpoint.get("npcid")!=id or endpoint.get("mapid")!=DOMAIN or endpoint.get("type")!="25" or not (note.contains(route[1]) and note.contains(route[2]) and note.contains("镶嵌" if id=="8298" else "开洞")):
				issues[id]="原导航用途、附近落点或NPC号未与实际原格闭合";continue
		for q in quests:
			if q.id==id:ends.append(q.v)
		if id!="8298" and ends!=[expected]:issues[id]="锻造师原任务终点不唯一或与原格不一致";continue
		records[id]={"id":id,"nickname":npc.nickname,"domain":DOMAIN,"physical":physical,"cell":pos,"role":a[1],"kind":a[4],"quest":WITNESS[id][0] if WITNESS.has(id) else "","label":a[5]}
		if not approach.is_empty():records[id]["approach"]=approach
func _xp_official(n:Array,flags:Array,destinations:Array,quests:Array)->void:
	var npc=_one(n,"sect","4187");var flag=_one(flags,"sect","4187");var arrivals=[]
	for d in destinations:
		if d.get("mapid")==DOMAIN and d.get("npcid")=="4187":arrivals.append(d)
	var ends=[]
	for q in quests:
		if q.id=="4187":ends.append(q.v)
	if arrivals.size()!=1 or npc.get("nickname")!="易灵君" or flag.get("mapid")!=DOMAIN or flag.get("ani")!="material1600" or flag.get("tips")!="可用血脂石换经验" or _cell(str(flag.get("pos","")))!=[277,218] or ends!=["[仙官·易灵君 4187 1000 277 218]"]:return
	var d=arrivals[0]
	if d.get("_clash",true) or d.sect!="血脂石兑换经验" or d.get("type")!="31" or _cell(str(d.get("pos","")))!=[280,218] or not str(d.get("mark","")).contains("每天只有一次") or not str(d.get("mark","")).contains("人物或宠物"):return
	records["4187"]={"id":"4187","nickname":"易灵君","domain":DOMAIN,"physical":physical,"cell":[277,218],"approach":[280,218],"role":"仙官","kind":"stone_xp","quest":"9588","label":"易气大法"}
func blessing_record(names:Array,flags:Array,nav:Array)->Dictionary:
	var nick=_one(names,"sect","1693");var flag=_one(flags,"sect","1693");var route=_one(nav,"sect","神祝双倍经验")
	if nick.get("nickname")!="通宝仙" or flag.get("mapid")!=DOMAIN or flag.get("ani")!="material1600" or flag.get("tips")!="可领取神之祝福奖励" or _cell(str(flag.get("pos","")))!=[303,260]:return {}
	if route.get("npcid")!="1693" or route.get("type")!="31" or route.get("mapid")!=DOMAIN or _cell(str(route.get("pos","")))!=[306,260] or route.get("mark")!="享受神之祝福的玩家每天可以在赐福圣使处免费领取一小时的双倍经验时间。":return {}
	return {"id":"1693","nickname":nick.nickname,"role":"赐福圣使","domain":DOMAIN,"physical":physical,"kind":"blessing_site","cell":[306,260],"map_pin":[303,260],"quest":"","label":"神祝双倍经验"}
func temper_record(names:Array,nav:Array)->Dictionary:
	var nick=_one(names,"sect","11964")
	if nick.get("nickname")!="仙器灵光仙":return {}
	for sect in TEMPER_ROUTES:
		var r=_one(nav,"sect",sect)
		if r.get("npcid")!="11964" or r.get("mapid")!=DOMAIN or r.get("type")!="25" or _cell(str(r.get("pos","")))!=[231,274] or r.get("mark")!=TEMPER_ROUTES[sect]:return {}
	return {"id":"11964","nickname":nick.nickname,"domain":DOMAIN,"physical":physical,"cell":[231,274],"role":"千锤百炼大师","kind":"temper_site","quest":"","label":"装备精炼／装备附灵","ground_basis":"two_exact_destinations"}
func current(deep:=false,kind:String="shop")->bool:
	var needed=TABLES.duplicate()
	if kind in ["fish_goods","temper_site"]:needed.erase("MapFlagNPC.ini") # Two exact original quest endpoints, not a map flag or navigation marker.
	if kind in SERVICE_KINDS:needed.erase("shop.dat") # no sale; never require or invent matching merchandise
	if kind in ["blessing_site","temper_site","gem_worker","forge_depot","city_eggs"]:needed.erase("Questinfo.dat") # NpcID, MapFlagNPC and MapDestination; never borrow another NPC's quest.
	if kind in ["blessing_site","temper_site","nimbus_smith","weapon_holes","gem_worker","forge_depot","city_eggs","stone_xp"]:needed.append("MapDestination.ini")
	for key in needed:
		if not clocks.has(key):return false
	var now=Reader.new();now.open(root)
	var files:Dictionary={}
	for rel in extra_files:
		if kind=="fish_goods" and rel=="ini/EquipmentName.ini":continue
		if kind not in SERVICE_KINDS or rel=="map/map/"+physical+".dmap" or (kind=="stone_xp" and rel=="ini/sdb_tsv/ItemType.tsv"):files[rel]=extra_files[rel]
	for key in needed:files["ini/"+key]=clocks[key]
	for n in files:
		var c=files[n];var p=now.locate(n)
		if p.is_empty() or p!=c[0] or FileAccess.get_modified_time(p)!=c[2]:return false
		var f=FileAccess.open(p,FileAccess.READ);if f==null or f.get_length()!=c[1]:return false
		f.close()
		if deep and FileAccess.get_sha256(p)!=c[3]:return false
	return true
