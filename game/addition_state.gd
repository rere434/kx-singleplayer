extends RefCounted
## One explicitly marked physical accessory per current item-ID. Other stack members stay ordinary.
## This deliberately does not pretend the older quantity-only inventory can select two distinct enhanced twins.
const KEY="singleplayer_item_additions_v1"
const PACK="2010030"
const STONE="8003020"
const GRADE_SUPPLY="addition_grade_supply"
const SOUL_BASIC_SUPPLY="attach_basic_stones"
const SOUL_BASIC="8003000"
const DRAGON_SUPPLY="dragon_stock"
const DRAGON_PROTECTION="dragon_protection"
const REFINE_SUPPLY="refine_stones"
const REFINE_STONE="8003070"
const NORMAL_MAX=12
const HIGH_MAX=14
# Version-5670 ordinary transition thresholds; the actual source is checked
# independently before a transaction. A cold save may retain a rank even if
# source is absent, but it must never receive unverifiable effects.
const THRESHOLDS=[20,40,120,360,585,1125,2250,4500,9000,18000,36000,72000]
const DRILL="2001101"
const DRILL2="2001102"
const BLOOD="8003010"
const BLOOD3="2006270"
const BLOOD10="2001686"
const MANA_GEM="8001019"
const SUPPLY="socket_supply"
const GOLD_ORE="1040039"
const REPAIR_SUPPLY="repair_supply"
const Role=preload("res://game/role_creation.gd")
static func initial()->Dictionary:return {"schema":1,"next":1,"pieces":{},"packs":0,"stones":0}
static func number(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func inspect(p:Dictionary)->Dictionary:
	if not p.has(KEY):return initial()
	var a=p[KEY]
	if not a is Dictionary or a.size() not in [5,6,7,8,9,10,11,12] or not number(a.get("schema"),1,1) or not number(a.get("next"),1,1000000000) or not a.get("pieces") is Dictionary or not number(a.get("packs"),0,999999) or not number(a.get("stones"),0,999999) or not p.get("inventory") is Dictionary:return {}
	for k in a:
		if k not in ["schema","next","pieces","packs","stones",SUPPLY,REPAIR_SUPPLY,GRADE_SUPPLY,REFINE_SUPPLY,DRAGON_SUPPLY,DRAGON_PROTECTION,SOUL_BASIC_SUPPLY]:return {}
	if a.has(GRADE_SUPPLY):
		var grade=a[GRADE_SUPPLY]
		if not grade is Dictionary or grade.size()!=2 or not grade.get("packs") is Dictionary or not grade.get("stones") is Dictionary:return {}
		for kind in ["packs","stones"]:
			for k in grade[kind]:
				if not k is String or not k.is_valid_int() or k!=str(int(k)) or int(k)<2 or int(k)>11 or not number(grade[kind][k],1,999999):return {}
		if total_stones(a)>999999:return {}
	if a.has(SUPPLY):
		var supply=a[SUPPLY]
		if not supply is Dictionary or supply.size() not in [2,3] or not number(supply.get("drills"),0,999999) or not number(supply.get("gems"),0,999999):return {}
		for k in supply:
			if k not in ["drills","gems","stock"]:return {}
		if supply.has("stock"):
			if not supply.stock is Dictionary:return {}
			for k in supply.stock:
				if k==DRILL or k==MANA_GEM or not (k in [DRILL2,BLOOD,BLOOD3,BLOOD10] or gem_id(k)) or not number(supply.stock[k],1,999999):return {}
	if a.has(REPAIR_SUPPLY) and not number(a[REPAIR_SUPPLY],0,999999):return {}
	if a.has(REFINE_SUPPLY) and not number(a[REFINE_SUPPLY],0,99):return {}
	if not valid_dragon_material(p,a) or not valid_attach_basic(p,a):return {}
	var used={};var sealed_uids={}
	for id in a.pieces:
		var v=a.pieces[id]
		if not id is String or id.length()!=6 or not id.is_valid_int() or str(int(id))!=id or not v is Dictionary or v.size() not in [3,4,5,6,7,8,9,10,11,12,13] or not number(v.get("uid"),1,int(a.next)-1) or used.has(int(v.uid)) or not number(v.get("rank"),0,HIGH_MAX) or not number(v.get("points"),0,71999) or (v.rank==0 and v.points==0 and not v.has("socket") and not v.has("wear") and not v.has("seal") and not v.has("nimbus") and not v.has("binding") and not v.has("refine") and not v.has("dragon") and not v.has("soul") and not v.has("soul_offer")) or not number(p.inventory.get(id),1,999999):return {}
		if (int(v.rank)>=NORMAL_MAX and int(v.points)!=0) or (int(v.rank)<NORMAL_MAX and int(v.points)>=THRESHOLDS[int(v.rank)]):return {}
		for k in v:
			if k not in ["uid","rank","points","socket","wear","seal","nimbus","binding","refine","dragon","soul","soul_offer","advanced_add"]:return {}
		if v.has("wear") and not number(v.wear,0,100000):return {}
		if v.has("socket"):
			var hole=v.socket
			if not hole is Dictionary or not number(hole.get("holes"),1,2) or not gem_slot(hole.get("gem")):return {}
			var weapon=hole.get("method","")=="weapon_blood"
			if int(hole.holes)==1:
				if hole.size()!=(4 if weapon else 3) or not number(hole.get("spirit"),0 if weapon else 6000,0 if weapon else 6000):return {}
			else:
				if hole.size()!=(5 if weapon else 4) or not number(hole.get("spirit"),0 if weapon else 24000,0 if weapon else 24000) or not gem_slot(hole.get("gem2")):return {}
			for k in hole:
				if k not in ["holes","spirit","gem","gem2","method"] or (k=="method" and not weapon) or (k=="gem2" and int(hole.holes)!=2):return {}
		if int(v.rank)>NORMAL_MAX and not v.has("advanced_add"):return {}
		if v.has("advanced_add") and not advanced_record_valid(v.advanced_add,int(v.rank),int(v.uid),int(a.next)):return {}
		if v.has("soul") and not soul_record_valid(v.soul):return {}
		if v.has("soul_offer") and (not v.has("soul") or not soul_record_valid(v.soul_offer)):return {}
		if v.has("dragon"):
			var d=v.dragon
			if not d is Dictionary or d.size()!=6 or d.get("schema")!=1 or not number(d.get("rank"),1,18) or d.get("id")!=str(5000000+int(d.get("rank",0))) or not d.get("stats") is Array or d.stats.size()!=5 or not number(d.get("battle_power"),1,1000) or not d.get("row_sha") is String or d.row_sha.length()!=64:return {}
			for value in d.stats:
				if not number(value,1,1000000):return {}
			if int(d.rank)>=12:
				var lock=v.get("binding",{})
				if not lock is Dictionary or lock.get("request_at")!=0 or lock.get("release_at")!=0:return {}
		if v.has("refine"):
			var r=v.refine
			if not r is Dictionary or r.size()!=6 or r.get("schema")!=1 or not number(r.get("rank"),1,120) or r.get("stat") not in ["atk","def","hp","mp","spd"] or not number(r.get("column"),1,5) or (r.stat=="atk")!=(int(r.column)==3) or not number(r.get("value"),1,1000000) or not r.get("row_sha") is String or r.row_sha.length()!=64:return {}
		if v.has("binding"):
			var b=v.binding
			if not b is Dictionary or b.size()!=4 or b.get("schema")!=1 or not number(b.get("bound_at"),1,4102444800) or not number(b.get("request_at"),0,4102444800) or not number(b.get("release_at"),0,4102444800):return {}
			if int(b.request_at)==0:
				if int(b.release_at)!=0:return {}
			elif int(b.request_at)<int(b.bound_at) or int(b.release_at)<=int(b.request_at) or int(b.release_at)-int(b.request_at)>2592000:return {}
		if v.has("nimbus"):
			var n=v.nimbus;var holes=int(v.get("socket",{}).get("holes",0))
			if not n is Dictionary or n.size()!=3 or n.get("schema")!=1 or not number(n.get("points"),1,18000) or not number(n.get("opened_mask"),0,3) or v.get("socket",{}).get("method","")=="weapon_blood":return {}
			var stage=2 if int(n.points)>=18000 else (1 if int(n.points)>=6000 else 0)
			if stage!=holes or (int(n.opened_mask)&~((1<<holes)-1))!=0:return {}
		if v.has("seal"):
			if not seal_record_valid(v.seal):return {}
			var uid=v.seal.pet.birth6.uid
			if sealed_uids.has(uid) or pet_uid_present(p,uid):return {}
			sealed_uids[uid]=true
		used[int(v.uid)]=true
	return a
## A sealed pet is a full owned record removed from the usable roster, not a
## species template or a copy. Source row and birth checks live in the smith.
static func advanced_record_valid(x,rank:int,uid:int,next_uid:int)->bool:
	if not x is Dictionary or x.size()!=6 or x.get("schema")!=1 or rank<12 or rank>HIGH_MAX or x.get("stage")!=rank or not number(x.get("failures"),0,1000000) or not number(x.get("issued"),0,4102444800) or not number(x.get("until"),0,4102444800) or not x.get("promotion") is Dictionary:return false
	if int(x.until)!=0:
		if int(x.issued)<1 or int(x.until)<=int(x.issued) or int(x.until)-int(x.issued)>2592000 or int(x.failures)<1:return false
	elif int(x.issued)!=0:return false
	if rank==12:return x.promotion.is_empty() and int(x.failures)>0
	if rank==HIGH_MAX and (int(x.failures)!=0 or int(x.issued)!=0):return false
	var p=x.promotion
	return p.size()==5 and p.get("from_rank")==rank-1 and number(p.get("prior_failures"),0,1000000) and p.get("bond_sha") is String and p.bond_sha.length()==64 and p.get("donor_id") is String and p.donor_id.length()==6 and p.donor_id.is_valid_int() and number(p.get("donor_uid"),1,next_uid-1) and int(p.donor_uid)!=uid
static func soul_record_valid(x)->bool:
	if not x is Dictionary or x.size()!=6 or x.get("schema")!=1 or x.get("material") not in [SOUL_BASIC,"8003003","8003010","8003013","2001101","2001102"] or not number(x.get("double_bp"),1,10000) or not x.get("attrs") is Array or x.attrs.size() not in [1,2] or not x.get("material_sha") is String or x.material_sha.length()!=64 or not x.get("receipt") is String or x.receipt.length()!=64:return false
	var seen={}
	for v in x.attrs:
		if not v is Dictionary or v.size()!=4 or v.get("stat") not in ["hp","mp","atk","def","spd"] or seen.has(v.stat) or not number(v.get("lo"),1,1000000) or not number(v.get("hi"),int(v.lo),1000000) or not number(v.get("value"),int(v.lo),int(v.hi)):return false
		seen[v.stat]=true
	return true
static func seal_record_valid(x)->bool:
	if not x is Dictionary or x.size()!=7 or x.get("schema")!=1 or not x.get("key") is String or x.key.is_empty() or x.key.length()>128 or not x.get("pet") is Dictionary or not number(x.get("stars"),30,150) or x.get("stat") not in ["hp","atk","def","spd"] or not number(x.get("value"),1,1000000) or not x.get("row_sha") is String or x.row_sha.length()!=64:return false
	var p=x.pet;var b=p.get("birth6")
	if not number(p.get("level"),1,100000) or not number(p.get("xp"),0,2100000000) or not number(p.get("loyalty",70),0,100) or not p.get("attrs") is Dictionary:return false
	for stat in ["hp","atk","def","spd"]:
		if not number(p.attrs.get(stat),0 if stat=="def" else 1,100000000):return false
	return p.get("deployed")==false and p.get("field_slot","")=="" and not p.has("relief_deputy") and not p.has("relief_first_echelon") and p.get("type_id") is String and p.type_id.is_valid_int() and p.get("name") is String and b is Dictionary and b.get("type_id")==p.type_id and b.get("uid") is String and not b.uid.is_empty() and b.uid.length()<=160 and b.get("row_sha256") is String and b.row_sha256.length()==64
static func pet_uid_present(p:Dictionary,uid:String)->bool:
	var home=p.get("singleplayer_home",{})
	var cages=p.get("capture",{})
	var school=p.get("local_pet_classroom_v1",{})
	if not school is Dictionary or (p.has("local_pet_classroom_v1") and not school.get("active") is Dictionary):return true
	var barracks=p.get("local_pet_barracks_v1",{})
	if not barracks is Dictionary or (p.has("local_pet_barracks_v1") and not barracks.get("stationed") is Dictionary):return true
	var city=p.get("local_city_pet_keeper_v1",{})
	if not city is Dictionary or (p.has("local_city_pet_keeper_v1") and (city.get("v")!=1 or not city.get("pets") is Dictionary or city.pets.size()>30)):return true
	var groups=[p.get("pets",{}),home.get("pets",{}) if home is Dictionary else {},cages.get("cages",{}) if cages is Dictionary else {},school.get("active",{}),barracks.get("stationed",{}),city.get("pets",{})]
	for group in groups:
		if not group is Dictionary:continue
		for q in group.values():
			if not q is Dictionary:continue
			var pet=q.get("pet",q)
			if pet is Dictionary and pet.get("birth6",{}) is Dictionary and pet.get("birth6",{}).get("uid")==uid:return true
	return false
static func record(p:Dictionary,id:String)->Dictionary:
	return inspect(p).get("pieces",{}).get(id,{})
static func protected_id(p:Dictionary,id:String)->bool:
	if id in [STONE,REFINE_STONE,SOUL_BASIC,"8003003","8003013"] or pack_rank(id)>0 or dragon_rank(id)>0:return true
	if not p.has(KEY):return false
	var a=inspect(p)
	return a.is_empty() or a.pieces.has(id) or id in [PACK,STONE,DRILL,DRILL2,GOLD_ORE,BLOOD,BLOOD3,BLOOD10] or gem_id(id)
static func pack_id(rank:int)->String:return str(2010029+rank) if rank>=1 and rank<=11 else ""
static func pack_rank(id:String)->int:
	if id.length()!=7 or not id.is_valid_int() or str(int(id))!=id:return 0
	var rank=int(id)-2010029
	return rank if rank>=1 and rank<=11 else 0
static func material_quantity(a:Dictionary,kind:String,rank:int)->int:
	if kind not in ["packs","stones"] or rank<1 or rank>11:return 0
	if rank==1:return int(a.get(kind,0))
	return int(a.get(GRADE_SUPPLY,{}).get(kind,{}).get(str(rank),0))
static func material_set(a:Dictionary,kind:String,rank:int,qty:int)->void:
	if rank==1:a[kind]=qty;return
	if not a.has(GRADE_SUPPLY):a[GRADE_SUPPLY]={"packs":{},"stones":{}}
	var grade=a[GRADE_SUPPLY];var key=str(rank)
	if qty==0:grade[kind].erase(key)
	else:grade[kind][key]=qty
	if grade.packs.is_empty() and grade.stones.is_empty():a.erase(GRADE_SUPPLY)
static func total_stones(a:Dictionary)->int:
	var qty=0
	for rank in range(1,12):qty+=material_quantity(a,"stones",rank)
	return qty
static func valid_material(p:Dictionary,a:Dictionary)->bool:
	if a.is_empty() or not p.get("inventory") is Dictionary:return false
	for rank in range(1,12):
		var qty=material_quantity(a,"packs",rank)
		if not number(p.inventory.get(pack_id(rank),0),qty,qty):return false
	var total=total_stones(a)
	return total<=999999 and number(p.inventory.get(STONE,0),total,total)
static func socket_supply(a:Dictionary)->Dictionary:
	return a.get(SUPPLY,{"drills":0,"gems":0})
static func valid_socket_material(p:Dictionary,a:Dictionary)->bool:
	if a.is_empty() or not p.get("inventory") is Dictionary:return false
	var supply=socket_supply(a)
	for id in [DRILL,DRILL2,BLOOD,BLOOD3,BLOOD10]+gem_ids():
		var qty=socket_quantity(supply,id)
		if not number(p.inventory.get(id,0),qty,qty):return false
	return true
static func gem_ids()->Array:
	var out=[]
	for i in range(8001001,8001022):out.append(str(i))
	return out
static func gem_id(id)->bool:
	return id is String and id.length()==7 and id.is_valid_int() and str(int(id))==id and int(id)>=8001001 and int(id)<=8001021
static func gem_slot(id)->bool:return id is String and (id=="" or gem_id(id))
static func gem_name(id:String)->String:
	if not gem_id(id):return ""
	var offset=int(id)-8001001
	return ["初级","中级","高级"][offset%3]+["战斗力","加伤害","减伤害","经验","生命","敏捷","法力"][offset/3]+"宝石"
static func socket_quantity(supply:Dictionary,id:String)->int:
	if id==DRILL:return int(supply.drills)
	if id==MANA_GEM:return int(supply.gems)
	return int(supply.get("stock",{}).get(id,0))
static func supply_set(supply:Dictionary,id:String,n:int)->void:
	if id==DRILL:supply.drills=n
	elif id==MANA_GEM:supply.gems=n
	else:
		if not supply.has("stock"):supply.stock={}
		if n==0:supply.stock.erase(id)
		else:supply.stock[id]=n
		if supply.stock.is_empty():supply.erase("stock")
static func socket_gems(piece:Dictionary)->Array:
	var h=piece.get("socket",{});var ids=[]
	for k in ["gem","gem2"]:
		var id=h.get(k,"")
		if id!="":ids.append(id)
	return ids
static func dragon_rank(id:String)->int:
	return int(id)-5000000 if id.length()==7 and id.is_valid_int() and str(int(id))==id and int(id)>=5000001 and int(id)<=5000018 else 0
static func valid_dragon_material(p:Dictionary,a:Dictionary)->bool:
	var stock=a.get(DRAGON_SUPPLY,{})
	if not stock is Dictionary or not p.get("inventory",{}) is Dictionary:return false
	for key in stock:
		if not key is String or dragon_rank(key)==0 or not number(stock[key],1,9999):return false
	var protected=a.get(DRAGON_PROTECTION,{})
	if not protected is Dictionary:return false
	for id in protected:
		if not id is String or dragon_rank(id)<12 or not protected[id] is Array or protected[id].is_empty() or protected[id].size()>int(stock.get(id,0)):return false
		for r in protected[id]:
			if not r is Dictionary or r.size()!=3 or not number(r.get("issued"),1,4102444800) or not number(r.get("until"),1,4102444800) or not number(r.get("duration"),1,2592000) or int(r.until)-int(r.issued)!=int(r.duration):return false
	for rank in range(1,19):
		var id=str(5000000+rank)
		if not number(p.get("inventory",{}).get(id,0),0,9999) or int(p.get("inventory",{}).get(id,0))!=int(stock.get(id,0)):return false
	return true
static func valid_attach_basic(p:Dictionary,a:Dictionary)->bool:
	var n=a.get(SOUL_BASIC_SUPPLY,0)
	return number(n,0,999999) and p.get("inventory",{}) is Dictionary and number(p.get("inventory",{}).get(SOUL_BASIC,0),int(n),int(n))
static func valid_refine_material(p:Dictionary,a:Dictionary)->bool:
	if a.is_empty() or not p.get("inventory") is Dictionary:return false
	var qty=int(a.get(REFINE_SUPPLY,0))
	return number(p.inventory.get(REFINE_STONE,0),qty,qty)
static func valid_repair_material(p:Dictionary,a:Dictionary)->bool:
	if a.is_empty() or not p.get("inventory") is Dictionary:return false
	var ore=int(a.get(REPAIR_SUPPLY,0))
	return number(p.inventory.get(GOLD_ORE,0),ore,ore)
static func wear_cap(row:Dictionary)->int:
	var raw=str(row.get("uAmountLimit",""))
	if not raw.is_valid_int() or raw!=str(int(raw)) or int(raw)<10 or int(raw)>100000 or int(raw)%10!=0:return 0
	return int(raw)
static func wear_lost(p:Dictionary,id:String)->int:return int(record(p,id).get("wear",0))
static func usable(p:Dictionary,id:String,row:Dictionary)->bool:
	var x=record(p,id)
	return not x.has("wear") or (wear_cap(row)>0 and int(x.wear)<wear_cap(row))
static func pure_wear(p:Dictionary,id:String)->bool:
	var x=record(p,id)
	return x.has("wear") and int(x.get("rank",-1))==0 and int(x.get("points",-1))==0 and not x.has("socket") and not x.has("seal") and not x.has("nimbus") and not x.has("binding") and not x.has("refine") and not x.has("dragon") and not x.has("soul") and not x.has("soul_offer")
static func durability_text(p:Dictionary,id:String,row:Dictionary)->String:
	var cap=wear_cap(row);if cap==0:return ""
	var remaining=maxi(0,cap-wear_lost(p,id))
	return "耐久 %.1f/%.1f%s"%[remaining/10.0,cap/10.0," · 失效，需特修" if remaining==0 else (" · 低耐久，请修理" if remaining*5<=cap else "")]
static func move_issue(p:Dictionary,src:String,dest:String)->String:
	var second=preload("res://game/second_weapon_guard.gd")
	if second.held(p,src) or second.held(p,dest):return "第二武器位正在使用这件装备，不能转移或合成同ID；先解除登记。"
	if not p.has(KEY):return ""
	var a=inspect(p)
	if a.is_empty():return "追加个体账本异常；不消耗装备。"
	if a.pieces.has(dest):return "目标ID已有另一件已标记装备个体；请保留两件，暂不合并。"
	return ""
static func transfer_marker(p:Dictionary,src:String,dest:String)->bool:
	if not p.has(KEY):return true
	var a=inspect(p)
	if a.is_empty() or a.pieces.has(dest):return false
	if a.pieces.has(src):
		var piece=a.pieces[src];a.pieces.erase(src);a.pieces[dest]=piece
	return true
static func display(p:Dictionary,id:String)->String:
	return display_record(record(p,id))
## Display exactly one physical record; callers must not look the sibling up by type ID.
static func display_record(info:Dictionary)->String:
	if info.is_empty():return ""
	var extra=""
	if info.has("wear"):extra+="，磨损%.1f"%(int(info.wear)/10.0)
	if info.has("socket"):
		extra+="，一孔："+(gem_name(info.socket.gem) if info.socket.gem!="" else "空孔")
		if int(info.socket.holes)==2:extra+="，二孔："+(gem_name(info.socket.gem2) if info.socket.gem2!="" else "空孔")
	if info.has("refine"):extra+="，精炼%d星 +%d"%[info.refine.rank,info.refine.value]
	if info.has("dragon"):extra+="，镶嵌%d阶龙魂"%info.dragon.rank
	if info.has("soul"):extra+="，已附灵（%d属性）"%info.soul.attrs.size()
	if info.has("soul_offer"):extra+="，有待选择的已付费附灵"
	if info.has("advanced_add") and int(info.advanced_add.failures)>0:extra+="，高追加祈祷%d次"%info.advanced_add.failures
	if info.has("binding"):
		extra+="，装备绑定：已签订" if int(info.binding.release_at)==0 else "，绑定待解除："+Time.get_datetime_string_from_unix_time(int(info.binding.release_at),true)+" UTC"
	if info.has("nimbus"):extra+="，累计灵气%d/18000"%int(info.nimbus.points)
	if info.has("seal"):extra+="，封印："+str(info.seal.pet.name)+" "+str(info.seal.stars)+"★"
	return "　追加+%d（标记件 #%d%s%s）"%[int(info.rank),int(info.uid),"，未满进度%d"%int(info.points) if info.points>0 else "",extra]
static func bonus(p:Dictionary,id:String,row:Dictionary)->Array:
	return bonus_for_piece(record(p,id),row)
static func bonus_for_piece(x:Dictionary,row:Dictionary)->Array:
	var extra=[0,0,0,0,0,0]
	if x.is_empty():return extra
	if int(x.rank)>0:
		var g=row.get("addition_rows",{}).get(str(int(x.rank)),[])
		if g is Array and g.size()==6:extra=g.duplicate()
	extra[4]+=gem_effects(x,row).mana
	return extra
static func gem_effects(piece:Dictionary,row:Dictionary)->Dictionary:
	var out={"mana":0,"speed":0,"life":0,"damage":0,"reduction":0,"experience":0,"power":0,"parts":[]}
	if piece.get("socket",{}).get("method","")=="weapon_blood":out.power+=int(piece.socket.holes)
	for id in socket_gems(piece):
		var spec=row.get("socket_gems",{}).get(id,{})
		if spec.is_empty() and id==MANA_GEM and row.get("socket_mana",0)==250:spec={"kind":"mana","value":250,"rank":1}
		if spec.get("kind","") not in ["mana","speed","reduction","life","damage","experience","power"]:continue
		out[spec.kind]+=int(spec.value)
		if spec.kind=="reduction":out.parts.append(int(spec.value))
		# Official high-tier bonus is recorded on the wearer. No invented power-to-damage formula.
		if int(spec.rank)==3:out.power+=1
	return out
