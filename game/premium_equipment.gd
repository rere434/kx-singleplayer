extends RefCounted
## Exact grade-three goods from section 503 only. Physical item markers and
## player wealth are changed together. Never issue an ordinary NPC order.
const Titles=preload("res://game/premium_weapon_title.gd")
const A=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Depot=preload("res://game/personal_item_depot.gd")
const Rest=preload("res://game/local_rest.gd")
const IDS=["420003","561003","431003","560003","500003","564003","440003","570003","131003","132003","133003","134003","135003","136003","120003","121003","160003","161003","181003","180003","140033","141033","150023","151023","110013","111013"]
const KEY="local_premium_equipment_v1"
const BASE="res://rules/premium_equipment.json"
const LOCAL="user://premium_equipment.local.json"
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func enabled()->bool:
	var b=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not b is Dictionary or b.size()!=2 or b.get("schema")!="kx.premium-equipment/1" or not b.get("enabled") is bool:return false
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>2048:return false
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary or o.size()!=1 or not o.get("enabled") is bool:return false
		return o.enabled
	return b.enabled
static func shelf(m,id:String)->bool:
	var r=m.goods.get(id,{})
	return id in IDS and m.entries.get("503",[])==IDS and r.get("list",[])==[{"cat":"503","flags":16,"old":0}] and r.get("price",0)==98 and r.get("stack",-1)==0 and r.get("unMonopoly")=="0" and r.get("unReqStatus")=="0" and r.get("ucRequiredSex")=="0" and A.wear_cap(r)>0 and r.get("ucGem1")=="0" and r.get("ucGem2")=="0" and r.get("uIDAction")=="0" and r.get("ucUseRule")=="0"
static func facts(m,b,id:String,deep:=false)->Dictionary:
	if b==null or not shelf(m,id) or b.quality_source.source!=m.root:return {}
	var s=b.quality_source;var z=m.goods[id]
	if not s.supports(id) or not s.entry_current(id,deep):return {}
	var r=s.entry(id)
	if r.get("quality_rank")!=3 or r.get("szName",r.get("name",""))!=z.szName or str(r.get("usRequiredLevel",""))!=z.usRequiredLevel or A.wear_cap(r)!=A.wear_cap(z):return {}
	var slot=str(r.get("slot",""))
	if s.weapon_id(id):
		var ws=b.socket_source.weapon_source
		if not Titles.plausible(id) or ws==null or ws.root!=m.root or not ws.item_current(id,deep):return {}
		var x=ws.row(id)
		if x.get("name")!=z.szName or x.get("school")!=int(z.ucRequiredProfession) or x.get("required_skill")!=int(z.uReqWeaponSkillLev) or x.get("quality_rank")!=3 or x.get("class")!=id.left(3) or A.wear_cap(x)!=A.wear_cap(r) or x.get("pct")!=r.get("pct") or x.get("fixed")!=r.get("fixed"):return {}
		slot="right_hand"
	elif s.accessory_has(id):
		var live=b.catalog.items.get(id,{})
		if slot=="" or Gear.slot_for(id)!=slot or str(z.ucRequiredProfession)!="0" or live.get("quality_rank")!=3 or live.get("szName")!=z.szName or z.uReqWeaponSkillLev!="0":return {}
	elif s.armor_id(id):
		var act=b.armor.catalog(id)
		if not b.armor.rows.has(id) or not act.row_current(id,deep) or act.root!=m.root or r.get("reason","?")!="" or str(r.get("school",0))!=z.ucRequiredProfession or slot not in ["robe","belt","boots"] or z.uReqWeaponSkillLev!="0":return {}
	else:return {}
	return {"id":id,"name":z.szName,"slot":slot,"school":int(z.ucRequiredProfession),"req":int(z.usRequiredLevel),"wear":A.wear_cap(r),"grade":3}
static func history(p:Dictionary,w:Dictionary)->Dictionary:
	var owner=Rest.owner(p);var d=p.get(KEY,{"owner":owner,"orders":[]})
	if owner=="" or w.is_empty() or not d is Dictionary or d.size()!=2 or d.get("owner")!=owner or not d.get("orders") is Array or d.orders.size()>4096:return {}
	var ids={};var tickets={};var prior=0
	for e in d.orders:
		if not e is Dictionary or e.size()!=5 or not e.get("id") in IDS or not A.number(e.get("serial"),prior+1,int(w.count)) or not A.number(e.get("uid"),1,999999999) or not A.number(e.get("price"),98,98) or not e.get("ticket") is String or e.ticket.length()!=64 or not e.ticket.is_valid_hex_number() or ids.has(int(e.uid)) or tickets.has(e.ticket):return {}
		ids[int(e.uid)]=true;tickets[e.ticket]=true;prior=int(e.serial)
		if prior==int(w.count) and (w.purchase.get("uid")!=e.ticket or w.purchase.get("id")!=e.id or w.purchase.get("price")!=98):return {}
	if int(w.spent)<98*d.orders.size():return {}
	return d.duplicate(true)
static func eligible(p:Dictionary,m,b,id:String,deep:=false)->Dictionary:
	if not enabled():return no("本机商城实物装备已关闭。")
	var f=facts(m,b,id,deep)
	if f.is_empty():return no("原商城货位、品级、物品字段或穿戴消费者未核；仅列目录。")
	var role=A.Role.get_role(p);var wallet=m.ledger(p);var rec=history(p,wallet);var marks=A.inspect(p);var bank=Depot.state(p);var pair=Pair.inspect(p)
	if role.is_empty() or rec.is_empty() or marks.is_empty() or bank.is_empty() or pair.is_empty() or not p.get("inventory") is Dictionary or not A.number(marks.next,1,999999999) or rec.orders.size()>=4096:return no("人物、装备/仓库或实物订单账异常。")
	if f.school>0 and int(role.school_id)!=f.school:return no("本机仅售本门可穿的原装备，不代签其他门派。")
	if id=="141033" and not preload("res://game/converted_accessory_levels.gd").ring_permitted(id):return no("已关闭5670敏捷戒指的解释，不签新单，已有实物不变。")
	if f.slot=="right_hand":
		var ws=b.socket_source.weapon_source;var svc=ws.actual_service(p);var own=svc.facts_for(id) if svc!=null else {}
		if own.is_empty() or int(own.get("quality_rank",-1))!=3 or A.wear_cap(own)!=f.wear or not Titles.plausible(id) or Titles.state(p).is_empty():return no("此门派的原品级、实战主手资料或独立商城执照未核。")
		var sh=preload("res://game/school_weapon.gd")
		if sh.eligible(p):
			if not sh.settings().get("enabled",false) or svc.policy!=sh.settings() or sh.skill(p,id.left(3),svc.policy)<int(own.required_skill) or not svc.facts.current(deep,own.get("files",[])):return no("当前门派武器熟练、原表或原外形策略不足。")
		else:
			if not svc.proven_member(id,deep) or preload("res://game/sword_training.gd").rank(p,own.local_rules)<int(own.required_skill):return no("蜀山剑术熟练或原剑事实未就绪。")
		var perm=p.get("singleplayer_sword_receipts_v1" if f.school==1 else "singleplayer_school_weapon_receipts_v1",{})
		if not perm is Dictionary or perm.has(id):return no("该ID已有另一来源的武器持有凭据，不合并。")
	if not A.number(p.get("level"),int(f.req),9999):return no("单机柜台只出售当前等级可穿的装备（Lv.%d）。"%int(f.req))
	if not A.number(p.inventory.get(id,0),0,0) or marks.pieces.has(id):return no("同ID背包/标记装备已存在，本机不把两件合成一个UID。")
	for e in pair.pieces.values()+bank.slots.values():
		if e.get("id")==id:return no("同ID实体仍在副槽或仓内；本机不重复签发。")
	for e in rec.orders:
		if int(e.uid)>=int(marks.next):return no("旧实物购买UID与当前序号异常。")
	return {"ok":true,"facts":f,"uid":int(marks.next)}
static func issue(p:Dictionary,m,b,id:String,proof:Dictionary,w:Dictionary)->Dictionary:
	var prior=m.ledger(p);var h=history(p,prior);var t=w.get("purchase",{});var marks=A.inspect(p).duplicate(true)
	if not proof.get("ok",false) or h.is_empty() or marks.is_empty() or t.get("id")!=id or t.get("price")!=98 or int(w.count)!=int(prior.count)+1 or int(w.balance)!=int(prior.balance)-98 or int(w.spent)!=int(prior.spent)+98 or int(marks.next)!=int(proof.uid):return no("购买或实体签名失效。")
	var c=p.duplicate(true);c.inventory[id]=1;var u=int(marks.next);marks.next=u+1;marks.pieces[id]={"uid":u,"rank":0,"points":0,"wear":0};c[A.KEY]=marks;c[m.KEY]=w
	h.orders.append({"id":id,"uid":u,"serial":int(w.count),"price":98,"ticket":t.uid});c[KEY]=h
	if proof.facts.slot=="right_hand" and not Titles.start(c,id,u,t.uid):return no("商城独立持有证签发失败，不扣灵石。")
	if history(c,m.ledger(c)).is_empty() or A.inspect(c).is_empty() or Depot.state(c).is_empty():return no("实物或人物订单写前二次校验失败。")
	return {"ok":true,"profile":c}
