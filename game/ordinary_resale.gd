extends RefCounted
## Optional ordinary vendor sale; existing accepted source/catalog/price and same-profile transaction gate.
const Db=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const BASE="res://rules/ordinary_resale.json"
const LOCAL="user://ordinary_resale.local.json"
const SHOPS={"res://game/jewelry_shop.gd":["饰品商","jewelry"],"res://game/grocery_shop.gd":["杂货商","grocery"],"res://game/armor_shop.gd":["防具商","armor"],"res://game/robe_shop.gd":["服装商","robe"]}
const ZERO=["unMonopoly","uRecoverWorth","ucOnSale","ucGem1","ucGem2","ucChangeMap","ucTypeMask","unAddBat","unReqStatus","uIDAction","uReqWeaponSkillLev","uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uEmoneyPrice","uIntegralPrice","unExploitPrice"]
const CAP=1000000000
const LIMIT=9999
var root=""
var shop
var kind=""
var allowed={}
var sources=[]
var policy={}
var loaded_policy={}
var config_stamps={}
var serial=0
var pending={}
var bound={}
var error=""
static func valid_int(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func no(s:String,c:String="invalid")->Dictionary:return {"ok":false,"code":c,"message":s}
static func read_policy()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.get("schema")!="kx.local-ordinary-resale/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text());if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","return_percent"]:return {}
			c[k]=o[k]
	if not c.get("enabled") is bool or not valid_int(c.get("return_percent"),1,99):return {}
	return c
static func cfg_stamp(path:String)->String:
	if not FileAccess.file_exists(path):return "absent"
	var f=FileAccess.open(path,FileAccess.READ);if f==null or f.get_length()>32768:return "invalid"
	return FileAccess.get_sha256(path)
func fail(s:String)->Dictionary:
	error=s;allowed={};sources=[];return no(s,"source")
func setup(path:String,vendor)->Dictionary:
	root=path;shop=vendor;kind="";allowed={};sources=[];config_stamps={};error="";cancel();policy=read_policy()
	if policy.is_empty() or not policy.enabled:return fail("本机回收已关闭或定价无效。")
	if path.is_empty() or not path.is_absolute_path() or shop==null or not shop.loaded:return fail("缺少已核普通商家/源目录。")
	var code=shop.get_script().resource_path
	if not SHOPS.has(code) or shop.store_name!=SHOPS[code][0]:return fail("本店不属于已核普通回收商。")
	kind=SHOPS[code][1]
	loaded_policy=shop.policy.duplicate(true)
	var db=Db.new();db.root_path=path
	var rels=[["version.dat"],["ini","shop.dat"],["ini","sdb_tsv","ItemType.tsv"]]
	if kind!="grocery":rels.append(["ini","EquipmentName.ini"])
	var lim=[128,2097152,33554432,2097152]
	for i in rels.size():
		var fpath=db._safe_file(rels[i]);var f=FileAccess.open(fpath,FileAccess.READ) if fpath!="" else null
		if f==null or f.get_length()<1 or f.get_length()>lim[i]:return fail("回收源表缺失或异常："+"/".join(rels[i]))
		sources.append([fpath,f.get_length(),FileAccess.get_modified_time(fpath),FileAccess.get_sha256(fpath),rels[i]])
	if FileAccess.get_file_as_string(sources[0][0]).strip_edges()!="5670":return fail("该客户端版的普通回收来源尚未核对。")
	for fname in [LOCAL,BASE,"user://"+kind+"_shop.local.json","res://rules/"+("grocery" if kind=="grocery" else "jewelry")+"_shop_policy.json","user://equipment_forge.local.json","res://rules/equipment_forge_policy.json"]:
		config_stamps[fname]=cfg_stamp(fname)
	# Recheck exact merchant section/stock after capture of its source fingerprint.
	var shop_tag={"grocery":["Shop0","1"],"robe":["Shop2","3"],"jewelry":["Shop3","4"],"armor":["Shop4","5"]}[kind]
	var raw=FileAccess.get_file_as_bytes(sources[1][0]);var begin=raw.get_string_from_ascii().find("["+shop_tag[0]+"]")
	if begin<0:return fail("没有对应原商店货架。")
	var ascii=raw.get_string_from_ascii();var end=ascii.find("\n[",begin)
	if (begin>0 and ascii.unicode_at(begin-1)!=10) or ascii.find("["+shop_tag[0]+"]",begin+1)>=0:return fail("货架段重复。")
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var section={}
	for line in db._decode(raw.slice(begin,end if end>begin else raw.size()),false).split("\n"):
		var l=line.strip_edges();if l.is_empty() or l.begins_with("["):continue
		var at=l.find("=")
		if at<=0 or section.has(l.left(at)):return fail("普通货架键重复或异常。")
		section[l.left(at)]=l.substr(at+1)
	if section.get("ID")!=shop_tag[1] or section.get("Type")!="1" or section.get("Name")!=shop.store_name or section.get("ItemAmount")!=str(shop.ids.size()):return fail("原商店身份或货架数量不符。")
	for i in shop.ids.size():
		if section.get("Item"+str(i))!=shop.ids[i]:return fail("当前原货位已变，请重开店。")
	var file=FileAccess.open(sources[2][0],FileAccess.READ)
	var h=file.get_line().strip_edges().trim_prefix("\uFEFF").split("\t");var col={}
	for k in ZERO+["uID","szName","uPrice","ucUseRule","ucRequiredProfession","ucRequiredSex","usRequiredLevel"]:
		if h.count(k)!=1:return fail("物品表缺必要列或重名："+k)
		col[k]=h.find(k)
	var checked={};var duplicates={}
	while file.get_position()<file.get_length():
		var line=file.get_line();var id=line.get_slice("\t",col.uID)
		if not id in shop.ids or not shop.items.has(id) or shop.items[id].reason!="":continue
		if checked.has(id) or duplicates.has(id):checked.erase(id);duplicates[id]=true;continue
		var f=line.split("\t")
		if f.size()!=h.size():duplicates[id]=true;continue
		var item=shop.items[id];var valid=f[col.szName]==item.name and f[col.uPrice]==str(int(item.uPrice)) and f[col.usRequiredLevel]==str(int(item.usRequiredLevel))
		for k in ZERO:valid=valid and f[col[k]]=="0"
		valid=valid and f[col.ucUseRule]==("2" if kind=="grocery" else "0")
		if kind=="robe":valid=valid and f[col.ucRequiredProfession]==str(item.school) and f[col.ucRequiredSex]==str(item.sex)
		else:valid=valid and f[col.ucRequiredProfession]=="0" and f[col.ucRequiredSex]=="0"
		var buy=shop.price(id)
		if not valid or not valid_int(buy,1,1000000):duplicates[id]=true;continue
		checked[id]={"id":id,"name":item.name,"base":int(item.uPrice),"buy":int(buy),"level":int(item.usRequiredLevel)}
	allowed=checked
	if allowed.is_empty() or not current(true):return fail("没有可核实、当前普通货架的回收物品。")
	return {"ok":true,"count":allowed.size(),"message":"可回收当前普通货架的合格旧物。"}
func current(deep:bool=false)->bool:
	if sources.is_empty() or policy.is_empty() or not policy.enabled or not shop.loaded or shop.policy!=loaded_policy:return false
	var db=Db.new();db.root_path=root
	for s in sources:
		var p=db._safe_file(s[4]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if p!=s[0] or f==null or f.get_length()!=s[1] or FileAccess.get_modified_time(p)!=s[2] or (deep and FileAccess.get_sha256(p)!=s[3]):return false
	for fname in config_stamps:
		if cfg_stamp(fname)!=config_stamps[fname]:return false
	return read_policy()==policy
func forge_floor(id:String)->int:
	# Conservative lower-bound for acquisition: even an adjacent unavailable smithing edge
	# may LOWER resale, never raise it. When the forge policy is unknown/off, assume zero fee.
	var direct=allowed.get(id,{})
	if direct.is_empty():return 0
	var lowest=int(shop.price(id))
	if kind not in ["jewelry","armor","robe"]:return lowest
	var smith_policy={}
	if ResourceLoader.exists("res://game/equipment_forge.gd"):
		var script=load("res://game/equipment_forge.gd")
		if script!=null:smith_policy=script.read_policy()
	var cur=id;var suffix_fee=0
	while cur.length()==6 and cur.ends_with("0"):
		var prev=str(int(cur)-10)
		if not shop.items.has(prev) or not shop.items.has(cur) or prev.left(3)!=cur.left(3):break
		# Include all buyable predecessors even when they themselves cannot be resold.
		var a=shop.items[prev];var b=shop.items[cur]
		if a.reason!="" or b.reason!="" or not valid_int(shop.price(prev),1,1000000) or int(a.usRequiredLevel)>=int(b.usRequiredLevel) or int(b.usRequiredLevel)>=70 or int(a.uPrice)>=int(b.uPrice):break
		var fee=0
		if not smith_policy.is_empty() and smith_policy.get("enabled",false):
			fee=int(smith_policy.fee_overrides.get(prev,maxi(1,ceili(float(int(b.uPrice)-int(a.uPrice))*float(smith_policy.fee_percent)/100.0))))
		suffix_fee+=fee
		lowest=mini(lowest,int(shop.price(prev))+suffix_fee)
		cur=prev
	return lowest
func unit_price(id:String)->int:
	if not allowed.has(id) or shop.price(id)!=allowed[id].buy:return 0
	# Round DOWN: even a one-coin legitimate purchase cannot be a profitable resale.
	return (forge_floor(id)*int(policy.return_percent))/100
static func wearing_issue(p:Dictionary,id:String)->String:
	var state=preload("res://game/addition_state.gd")
	if state.protected_id(p,id) and not state.pure_wear(p,id):return "该ID有追加标记个体或材料；不把它作为普通装备回收。"
	return wearing_slots_issue(p,id)
static func wearing_slots_issue(p:Dictionary,id:String)->String:
	if preload("res://game/second_weapon_guard.gd").held(p,id):return "该武器已登记在第二武器位，先解除登记。"
	for k in ["equipped","singleplayer_right_hand"]:
		var v=p.get(k,"")
		if not v is String:return "佩戴记录异常。"
		if v==id:return "该ID当前已佩戴；请先卸下整组同ID装备。"
	for k in ["equipment_slots","armor_worn_v1"]:
		var slots=p.get(k,{})
		if not slots is Dictionary:return "佩戴记录异常。"
		for v in slots.values():
			if not v is String:return "佩戴记录异常。"
			if v==id:return "该ID当前已佩戴；请先卸下整组同ID装备。"
	# No binding/locking gameplay is loaded in this version. Protect future/unknown lock records
	# without trying to infer their serialization or granting an unbinding action.
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var rec=p[k]
			if (rec is Dictionary or rec is Array) and rec.is_empty():continue
			return "本机存在未核实的绑定或锁定记录，暂不回收。"
	return ""
func preview(p:Dictionary,id:String,qty)->Dictionary:
	if not allowed.has(id):return no(error if error!="" else "只回收本店已核原普通货位，任务／限制／其他类别不可卖。","restricted")
	if not current():return no("来源或买卖/锻造政策已经改变；重新开店核价。","source")
	if Role.get_role(p).is_empty() or not p.get("inventory") is Dictionary or not valid_int(p.get("gold"),0,CAP):return no("须正式本机角色、有效背包与余额。","profile")
	var why=wearing_issue(p,id)
	if why!="":return no(why,"locked")
	if kind=="robe":
		var detail=shop.armor.role_issue(p,id)
		if detail!="":return no(detail,"role")
	var amount=p.inventory.get(id,0)
	if not valid_int(amount,1,999999) or not valid_int(qty,1,mini(LIMIT,int(amount)) if valid_int(amount,1,999999) else 0):return no("数量异常、库存不足或单次超过9999件。","quantity")
	var unit=unit_price(id)
	if unit<1:return no("按当前配置单位回收价不足1银，不收。","worth")
	var total=int(qty)*unit
	var state=preload("res://game/addition_state.gd");var marked={};var description=""
	if state.pure_wear(p,id):
		if kind not in ["jewelry","armor","robe"]:return no("仅已核饰品与普通防具纯耐久标记可折价回收。","restricted")
		var rec=state.record(p,id);var max_=state.wear_cap(shop.items[id]);var remaining=maxi(0,max_-int(rec.wear))
		var used_price=(unit*remaining)/max_ if max_>0 else 0
		if used_price<1:return no("当前纯耐久标记件折价不足1银；不会自动销毁，也不替你卖其它副本。","worth")
		total=used_price+(int(qty)-1)*unit
		marked={"uid":int(rec.uid),"wear":int(rec.wear),"price":used_price}
		description="；先出售标记磨损件#%d（%d银），其余%d件普通副本按%d银。"%[rec.uid,used_price,int(qty)-1,unit]
	if total<1 or total>CAP-int(p.gold):return no("到账将超本机余额上限，未报价。","overflow")
	return {"ok":true,"id":id,"qty":int(qty),"before":int(amount),"unit":unit,"total":total,"buy":allowed[id].buy,"cost_floor":forge_floor(id),"gold":int(p.gold),"wear_mark":marked,"message":("卖出「%s」×%d　共收 %d 银。"%[allowed[id].name,int(qty),total])+description if not marked.is_empty() else ("卖出「%s」×%d　%d 银/件，共收 %d 银。"%[allowed[id].name,int(qty),unit,total])}
func quote(p:Dictionary,id:String,qty)->Dictionary:
	cancel();var r=preview(p,id,qty)
	if not r.ok:return r
	serial+=1;pending=r.duplicate(true);pending.token=serial;bound=p
	return pending.duplicate(true)
func cancel()->void:pending={};bound={}
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or token!=int(pending.token) or not is_same(bound,p) or not writer.is_valid():return no("没有本次有效回收确认。","stale")
	var q=pending.duplicate(true);cancel()
	if not current(true):return no("来源或买卖/锻造政策已变；回收未入账。","source")
	var fresh=preview(p,q.id,q.qty);var original=q.duplicate(true);original.erase("token")
	if not fresh.ok:return fresh
	if fresh!=original:return no("背包、余额或报价已变，重新选择确认。","changed")
	var candidate=p.duplicate(true);candidate.gold=int(candidate.gold)+q.total
	if not q.get("wear_mark",{}).is_empty():
		var state=preload("res://game/addition_state.gd");var ledger=state.inspect(candidate)
		if ledger.is_empty() or not state.pure_wear(candidate,q.id) or int(ledger.pieces[q.id].uid)!=int(q.wear_mark.uid):return no("标记件不一致，未回收。","changed")
		ledger.pieces.erase(q.id)
	if q.qty==q.before:candidate.inventory.erase(q.id)
	else:candidate.inventory[q.id]=q.before-q.qty
	var s=writer.call(candidate.duplicate(true))
	if not s is Dictionary or s.get("ok")!=true:return no("写入失败：银两、库存及装备均未改变。","disk")
	p.clear();p.merge(candidate,true)
	return {"ok":true,"code":"sold","id":q.id,"qty":q.qty,"total":q.total,"message":"已回收「%s」×%d，收入%d单机银两，余额%d。"%[allowed[q.id].name,q.qty,q.total,int(p.gold)]}
