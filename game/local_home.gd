extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## A local property record and functional buildings; never a recovered residential map.
const Role=preload("res://game/role_creation.gd")
const Reader=preload("res://world/source_reader.gd")
const Db=preload("res://runtime/content_db.gd")
const Capture=preload("res://game/capture_system.gd")
const Office=preload("res://game/pet_offices.gd")
const KEY="singleplayer_home"
const CFG="res://rules/local_home.json"
const LOCAL="user://local_home.local.json"
const PERMIT="2013562"
const WOOD="4120000"
const ORE="4112100"
const FAC={"100":"主将精修阁","200":"经验小金库","300":"物品仓库","400":"幻兽仓库"}
const MAT={"4110000":"品质1黄金矿石","4111000":"品质1白银矿石","4112000":"品质1青铜矿石","4112100":"品质1黄铜矿石","4120000":"品质1杉木","4121000":"品质1松木","4122000":"品质1榆木"}
const POT=preload("res://game/grocery_catalog.gd").POTIONS
const STORAGE_SLOTS=[0,20,30,40]
const STORAGE_GOLD=[0,10000000,20000000,30000000]
const PET_SLOTS=[0,10,15,20]
const REFINE_POINTS=[0,10,15,20]
const XP_BALL_TENTHS=[0,5,8,11]
const CAP=999999
const MONEY_CAP=1000000000
var reader=Reader.new()
var codec=Db.new()
var source=""
var why=""
var seals={}
var signature=""
var settings={}
var facilities={}
var upgrades={}
var storage={}
var style=""
var map_hint=""
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.local-home/1":return {}
	var dd=DirAccess.open("user://")
	if not dd or dd.is_link(LOCAL.get_file()) or dd.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not b.has(k) or k=="schema":return {}
			b[k]=o[k]
	if not b.get("enabled") is bool:return {}
	for f in [["registration_level",1,202],["gold_divisor",1,1000000],["build_time_divisor",1,144000],["materials_per_level",1,10000],["material_stack",1,10000],["xp_per_ball",0,100000],["hero_level_cap",1,100000],["day_offset_hours",-12,14]]:
		if not Role._exact_int(b.get(f[0]),f[1],f[2]):return {}
		b[f[0]]=int(b[f[0]])
	return b
static func integer(s:String,lo:int,hi:int)->bool:return s.is_valid_int() and s==str(int(s)) and int(s)>=lo and int(s)<=hi
func no(s:String)->Dictionary:return {"ok":false,"message":s}
func bad(s:String)->bool:why=s;facilities={};upgrades={};storage={};return false
func _text(rel:String,cap:int=16777216)->String:
	var p=reader.locate(rel)
	if p=="" or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>cap:return ""
	var b=FileAccess.get_file_as_bytes(p)
	if b.find(0)>=0:return ""
	seals[rel]=FileAccess.get_sha256(p);return codec._decode(b,codec._utf8_probe(b)).trim_prefix("\uFEFF")
func split(line:String)->PackedStringArray:return line.strip_edges().replace("\t"," ").split(" ",false)
func prepare(root:String)->bool:
	source=root;reader.open(root);codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));settings=config();seals={};facilities={};upgrades={};storage={};signature="";style=""
	if settings.is_empty() or not settings.enabled:return bad("本机房屋调参无效或关闭。")
	for l in _text("ini/HomeBuildingStyle.ini").split("\n",false):
		var a=split(l)
		if a.size()==2 and a[0]=="1":
			if style!="" or a[1]!="闲人居":return bad("原首宅风格有冲突。")
			style=a[1]
	if style=="":return bad("缺原首宅名称。")
	var types={}
	for l in _text("ini/HomeBuildingType.ini").split("\n",false):
		var a=split(l)
		if a.size()<4 or not FAC.has(a[0]):continue
		if a[1]!=FAC[a[0]] or a[2]!=a[0] or not integer(a[3],1,3):return bad("功能建筑原型不匹配。")
		var key=a[0]+"/"+a[3]
		if types.has(key):return bad("原功能建筑等级重复。")
		types[key]=true
	var effects={}
	for l in _text("ini/HomeBuildingEffect.ini").split("\n",false):
		var i=l.find(" ")
		if i<0:continue
		var id=l.left(i).strip_edges();var desc=l.substr(i+1).strip_edges()
		if not integer(id,10001,40003):continue
		var key=str(int(id)/100)+"/"+str(int(id)%100)
		if not types.has(key) or effects.has(key) or desc.is_empty():return bad("原建筑功能描述重复或不匹配。")
		effects[key]=desc
	for l in _text("ini/HomeBuildingReq.ini").split("\n",false):
		var a=split(l)
		if a.size()!=15 or not FAC.has(a[0]):continue
		if not integer(a[1],1,3) or not integer(a[2],1,1000000000) or not integer(a[8],1,100000000):return bad("建筑源需求数值无效。")
		var key=a[0]+"/"+a[1]
		if not types.has(key) or not effects.has(key) or facilities.has(key):return bad("原功能建筑/效果/需求未唯一对应。")
		facilities[key]={"id":a[0],"level":int(a[1]),"name":FAC[a[0]],"raw_cost":int(a[2]),"raw_time":int(a[8]),"description":effects[key]}
	if facilities.size()!=12 or types.size()!=12 or effects.size()!=12:return bad("原四种建筑的三级记录不齐。")
	for line in _text("ini/HomeUpgradeReq.ini").split("\n",false):
		var a=split(line)
		if a.size()!=6 or not integer(a[0],1,3) or upgrades.has(a[0]) or not integer(a[1],0,1000000000) or a[2]!="0":return bad("房屋升级原表不完整/有代币要求。")
		var need={}
		for num in a.slice(3):
			if num=="0":continue
			if not integer(num,1001,4003):return bad("房屋升级原建筑引用异常。")
			var id=str(int(num)/10);var lv=int(num)%10
			if not facilities.has(id+"/"+str(lv)) or need.has(id):return bad("房屋升级原建筑数据不能关联。")
			need[id]=lv
		upgrades[a[0]]={"gold":int(a[1]),"need":need}
	# Original upgrade photo independently confirms exactly the level 2 row.
	if upgrades.size()!=3 or upgrades["1"]!={"gold":0,"need":{}} or upgrades["2"]!={"gold":600000,"need":{"200":1,"100":1}}:return bad("本机升级2级原证据与官网图不吻合。")
	var file=reader.locate("ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(file,FileAccess.READ) if file!="" else null
	if not f or f.get_length()>67108864:return bad("缺本机原物品定义。")
	seals["ini/sdb_tsv/ItemType.tsv"]=FileAccess.get_sha256(file)
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var col={}
	for k in ["uID","szName"]:
		if h.count(k)!=1:return bad("原物品表缺列。")
		col[k]=h.find(k)
	var seen={};var permit=false
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>16384:return bad("物品行超长。")
		var a=line.split("\t")
		if a.size()!=h.size():continue
		var id=a[col.uID]
		if not MAT.has(id) and not POT.has(id) and id!=PERMIT:continue
		if seen.has(id):return bad("仓库物品ID重复。")
		seen[id]=true
		if id==PERMIT:
			if a[col.szName]!="闲庭小居建造令":return bad("原首宅令牌名不符。")
			permit=true;continue
		var label=MAT[id] if MAT.has(id) else POT[id][0]
		if a[col.szName]!=label:return bad("源物品名与已核类型不符："+id)
		storage[id]={"name":label,"stack":int(settings.material_stack) if MAT.has(id) else int(POT[id][3])}
	f.close()
	if not permit or storage.size()!=13:return bad("建造令或安全仓库的原物品记录不足。")
	# Only a known registry hint: not evidence of an actual first house interior.
	for line in _text("ini/map.dat").split("\n",false):
		var a=split(line)
		if a.size()>=2 and a[0]=="1004" and a[1]=="平民住房豪宅":map_hint="1004 平民住房豪宅"
	for row in preload("res://game/wild_drill_sites.gd").new()._sections(_text("ini/GameMap.dat")):
		if row.name=="1004" and not row.invalid and map_hint!="":
			map_hint+=" → "+str(row.get("file",""))
	# Canonical fact signature (not a digest of unrelated ItemType rows). Config changes
	# do not invalidate escrow. Source mutation during actions is still checked separately.
	var stable=[]
	var keys=facilities.keys();keys.sort()
	for k in keys:stable.append(k+"|"+JSON.stringify(facilities[k]))
	keys=upgrades.keys();keys.sort()
	for k in keys:stable.append(k+"|"+JSON.stringify(upgrades[k], "", true))
	keys=storage.keys();keys.sort()
	for k in keys:stable.append(k+"|"+storage[k].name)
	signature=(";".join(stable)+"|"+style+"|"+PERMIT).sha256_text()
	why="12原功能建筑及3级房屋表已核。只开放本机登记管理。";return true
func fresh()->bool:
	if config()!=settings or signature=="":return false
	for k in seals:
		var path=reader.locate(k)
		if path=="" or FileAccess.get_sha256(path)!=seals[k]:return false
	return true
func owner(p:Dictionary)->String:
	var r=Role.get_role(p)
	return "" if r.is_empty() else "%s|%d|%s|%s"%[r.name,r.school_id,r.avatar,r.starter_type]
func ledger(p:Dictionary)->Dictionary:
	var own=owner(p)
	if own=="" or not p.get("inventory") is Dictionary or not Role._exact_int(p.get("gold"),0,MONEY_CAP) or not Role._exact_int(p.get("level"),1,100000):return {}
	var d=p.get(KEY,{"schema":1,"source":signature,"owner":own,"level":0,"name":"","buildings":{},"pending":{},"bank":0,"items":{},"claims":{},"refine":{},"pets":{},"last":0})
	if not d is Dictionary or d.size()!=13 or not Role._exact_int(d.get("schema"),1,1) or d.get("source")!=signature or d.get("owner")!=own or not Role._exact_int(d.get("level"),0,3) or not d.get("name") is String or not d.get("buildings") is Dictionary or not d.get("pending") is Dictionary or not Role._exact_int(d.get("bank"),0,MONEY_CAP) or not d.get("items") is Dictionary or not d.get("claims") is Dictionary or not d.get("refine") is Dictionary or not d.get("pets") is Dictionary or not Role._exact_int(d.get("last"),0,4102444800):return {}
	if d.level==0 and (d.name!="" or not d.buildings.is_empty() or not d.pending.is_empty() or d.bank!=0 or not d.items.is_empty() or not d.claims.is_empty() or not d.refine.is_empty() or not d.pets.is_empty()):return {}
	if d.level>0 and not Role.text_ok(d.name):return {}
	for k in d.buildings:
		if not FAC.has(k) or not Role._exact_int(d.buildings[k],1,int(d.level)) or not facilities.has(k+"/"+str(int(d.buildings[k]))):return {}
	var j=d.pending
	if not j.is_empty():
		if j.size()!=5 or not FAC.has(j.get("id")) or not Role._exact_int(j.get("target"),1,int(d.level)) or int(j.target)!=int(d.buildings.get(j.id,0))+1 or not facilities.has(j.id+"/"+str(int(j.target))) or not Role._exact_int(j.get("start"),0,4102444800) or not Role._exact_int(j.get("end"),int(j.start)+1,4102444800) or not Role._exact_int(j.get("fee"),0,MONEY_CAP):return {}
	for k in d.items:
		if not storage.has(k) or not Role._exact_int(d.items[k],1,CAP):return {}
	if (not d.items.is_empty() or d.bank>0) and int(d.buildings.get("300",0))<1:return {}
	for k in d.claims:
		if k not in ["100","200"] or not Role._exact_int(d.claims[k],0,100000):return {}
	for k in d.refine:
		if not k is String or k.is_empty() or k.length()>160 or not Role._exact_int(d.refine[k],1,MONEY_CAP):return {}
	for k in storage:
		if not Role._exact_int(p.inventory.get(k,0),0,CAP):return {}
	if not Role._exact_int(p.inventory.get(PERMIT,0),0,1):return {}
	# Escrow must never have two locations for the same full individual.
	if not d.pets.is_empty():
		if not p.get("pets") is Dictionary or not p.get("capture",{}).get("cages",{}) is Dictionary or int(d.buildings.get("400",0))<1 or d.pets.size()>PET_SLOTS[int(d.buildings["400"])]:return {}
		for k in d.pets:
			var q=d.pets[k]
			if not k is String or k.is_empty() or p.pets.has(k) or p.get("capture",{}).get("cages",{}).has(k) or not q is Dictionary or q.get("deployed")!=false or not q.get("birth6") is Dictionary or not q.birth6.get("uid") is String:return {}
	return d.duplicate(true)
func _current(p:Dictionary,now:int)->Dictionary:
	var d=ledger(p)
	return d if not d.is_empty() and now>=int(d.last) and fresh() else {}
func _save(p:Dictionary,d:Dictionary,now:int,msg:String)->Dictionary:
	d.last=now;p[KEY]=d;return {"ok":true,"profile":p,"message":msg}
func register(p:Dictionary,now:int)->Dictionary:
	var d=_current(p,now)
	if d.is_empty() or d.level!=0 or p.level<settings.registration_level or p.inventory.get(PERMIT,0)!=1:return no("已有本机首宅、等级不足、缺原建造令或来源已变。")
	var n=p.duplicate(true);n.inventory.erase(PERMIT);d.level=1;d.name="闲庭小居"
	return _save(n,d,now,"已登记本机首宅并扣一枚真实建造令。原住宅内部未开放。")
func building_quote(p:Dictionary,id:String,now:int)->Dictionary:
	var d=ledger(p)
	if d.is_empty() or d.level<1 or now<int(d.last) or not FAC.has(id):return no("须先登记本机房屋。")
	var target=int(d.buildings.get(id,0))+1
	if not facilities.has(id+"/"+str(target)):return no("源版本只提供三级功能建筑。")
	var f=facilities[id+"/"+str(target)];var cost=ceili(float(f.raw_cost)/settings.gold_divisor);var seconds=maxi(1,ceili(float(f.raw_time)/settings.build_time_divisor));var mats=int(settings.materials_per_level)*target
	var allowed=target<=int(d.level) and d.pending.is_empty() and p.gold>=cost and int(p.inventory.get(WOOD,0))>=mats and int(p.inventory.get(ORE,0))>=mats
	return {"ok":allowed,"id":id,"target":target,"cost":cost,"seconds":seconds,"mats":mats,"raw_cost":f.raw_cost,"raw_time":f.raw_time,"message":"须房屋%d级、银%d，杉木/黄铜各%d，且无另一施工。"%[target,cost,mats]}
func start_build(p:Dictionary,id:String,now:int)->Dictionary:
	var d=_current(p,now);var f=building_quote(p,id,now)
	if d.is_empty() or not f.ok:return no(f.message)
	var n=p.duplicate(true);n.gold-=f.cost
	for k in [WOOD,ORE]:
		n.inventory[k]-=f.mats
		if n.inventory[k]==0:n.inventory.erase(k)
	d.pending={"id":id,"target":f.target,"start":now,"end":now+f.seconds,"fee":f.cost}
	return _save(n,d,now,"已付银及原建材，施工订单持久化。")
func finish_build(p:Dictionary,now:int)->Dictionary:
	var d=_current(p,now)
	if d.is_empty() or d.pending.is_empty() or now<int(d.pending.end):return no("尚未完成施工或来源/时间已变化。")
	var j=d.pending.duplicate();d.pending={};d.buildings[j.id]=j.target
	return _save(p.duplicate(true),d,now,"本机 "+FAC[j.id]+" 已达%d级；非原住宅模型。"%j.target)
func house_quote(p:Dictionary)->Dictionary:
	var d=ledger(p)
	if d.is_empty() or d.level<1:return no("先登记本机首宅。")
	var target=int(d.level)+1
	if not upgrades.has(str(target)):return no("此源仅有3级住宅升级表。")
	var r=upgrades[str(target)];var cost=ceili(float(r.gold)/settings.gold_divisor);var ok=p.gold>=cost and d.pending.is_empty()
	var needs=[]
	for k in r.need:
		needs.append(FAC[k]+str(r.need[k])+"级")
		if int(d.buildings.get(k,0))<int(r.need[k]):ok=false
	return {"ok":ok,"target":target,"cost":cost,"original_gold":r.gold,"need":r.need,"message":"升%d级：原金币%d → 本机银%d；需%s。"%[target,r.gold,cost,"、".join(needs)]}
func upgrade_home(p:Dictionary,now:int)->Dictionary:
	var d=_current(p,now);var r=house_quote(p)
	if d.is_empty() or not r.ok:return no(r.message)
	var n=p.duplicate(true);n.gold-=r.cost;d.level=r.target
	return _save(n,d,now,"按原前置建筑与金币折算升级本机住宅记录。")
func warehouse_slots(d:Dictionary)->int:
	var slots=0
	for k in d.get("items",{}):slots+=ceili(float(d.items[k])/int(storage[k].stack))
	return slots
func gold_capacity(d:Dictionary)->int:return ceili(float(STORAGE_GOLD[int(d.get("buildings",{}).get("300",0))])/settings.gold_divisor)
func transfer_item(p:Dictionary,id:String,qty:int,inward:bool,now:int)->Dictionary:
	var d=_current(p,now)
	if d.is_empty() or int(d.buildings.get("300",0))<1 or not storage.has(id) or qty<1 or qty>CAP:return no("无已建物品仓库或非已核安全堆叠物品；不能存装备、工具、蛋、令牌。")
	var n=p.duplicate(true)
	var inv=int(n.inventory.get(id,0));var bank=int(d.items.get(id,0));var diff=qty if inward else -qty
	if inv-diff<0 or inv-diff>CAP or bank+diff<0 or bank+diff>CAP:return no("背包/仓库实际数量不足或上限。")
	if inv-diff==0:n.inventory.erase(id)
	else:n.inventory[id]=inv-diff
	if bank+diff==0:d.items.erase(id)
	else:d.items[id]=bank+diff
	if inward and warehouse_slots(d)>STORAGE_SLOTS[int(d.buildings["300"])]:return no("原等级对应的本机仓格容量不足。")
	return _save(n,d,now,("存入" if inward else "取出")+storage[id].name+" ×"+str(qty))
func transfer_gold(p:Dictionary,qty:int,inward:bool,now:int)->Dictionary:
	var d=_current(p,now)
	if d.is_empty() or int(d.buildings.get("300",0))<1 or qty<1 or qty>MONEY_CAP:return no("无已建物品仓库或银量无效。")
	var diff=qty if inward else -qty;var n=p.duplicate(true)
	if n.gold-diff<0 or n.gold-diff>MONEY_CAP or d.bank+diff<0 or (inward and d.bank+diff>gold_capacity(d)):return no("人物/仓库余额或原等级容量不足。")
	n.gold-=diff;d.bank+=diff
	return _save(n,d,now,("存入" if inward else "取出")+str(qty)+" 本机银。")
func day(now:int)->int:return int(floor(float(now+int(settings.day_offset_hours)*3600)/86400.))
func claim_xp(p:Dictionary,now:int,level_xp:int)->Dictionary:
	var d=_current(p,now)
	if d.is_empty() or int(d.buildings.get("200",0))<1 or int(d.claims.get("200",-1))>=day(now) or not Role._exact_int(level_xp,1,100000000) or not Role._exact_int(p.get("xp"),0,XPProgress.threshold(p,"hero",int(p.level),level_xp)-1) or p.level>=settings.hero_level_cap:return no("无已建经验库、今日领过、人物已达本机上限或经验字段未核。")
	var gain=int(XP_BALL_TENTHS[int(d.buildings["200"])]*int(settings.xp_per_ball)/10.)
	if gain<=0:return no("未配置经验球本机折算。")
	var n=p.duplicate(true);var total=int(n.xp)+gain
	if n.has(XPProgress.KEY):
		var acc=XPProgress.apply_hero(n,gain,level_xp,int(settings.hero_level_cap))
		if not acc.ok or acc.accepted<=0:return no("人物源曲线经验未核或到达上限；未领取。")
		gain=acc.accepted
	else:n.level=mini(int(settings.hero_level_cap),int(n.level)+int(total/level_xp));n.xp=total%level_xp if n.level<settings.hero_level_cap else 0
	d.claims["200"]=day(now)
	return _save(n,d,now,"经验库已领原球份额；本机折算人物经验 +%d。"%gain)
func claim_refine(p:Dictionary,now:int,birth)->Dictionary:
	var d=_current(p,now)
	if d.is_empty() or int(d.buildings.get("100",0))<1 or int(d.claims.get("100",-1))>=day(now) or birth==null:return no("精修阁未建、已领或原个体依据缺失。")
	var party=Capture.formation(p);var lead=party.get("pet1",{})
	if lead.is_empty():return no("没有真实当前主将。")
	var verified=birth.inspect(lead)
	if not verified.get("ok",false):return no("主将原出生记录未核，拒绝领修为。")
	var uid=verified.uid;var points=REFINE_POINTS[int(d.buildings["100"])]
	if int(d.refine.get(uid,0))+points>MONEY_CAP:return no("独立修为记录已达上限。")
	d.refine[uid]=int(d.refine.get(uid,0))+points;d.claims["100"]=day(now)
	return _save(p.duplicate(true),d,now,"主将 "+str(lead.name)+" 待领取原修为 +%d（到本人内丹修为窗口一并领取，不直接改面板）。"%points)
# Custody protection is identity-based, not a claim about historical server storage.
# A matching appointment left in the house by older builds can safely be withdrawn.
static func office_move_reason(p:Dictionary,id:String,inward:bool)->String:
	if not p.has(Office.KEY):return ""
	var records=Office.records(p);var roster=p.get("pets");var home=p.get(KEY,{})
	var stored=home.get("pets",{}) if home is Dictionary else null
	if records.is_empty() or not roster is Dictionary or not stored is Dictionary:return "官职或名册记录不完整，暂不移动幻兽；原记录保留。"
	var keys={}
	for r in records.roles.values():
		var k=r.key;var source_count=int(roster.has(k))+int(stored.has(k))
		if keys.has(k) or source_count!=1:return "官职所指个体缺失或重复，暂不移动幻兽；原记录保留。"
		keys[k]=true
		var q=roster.get(k,stored.get(k))
		if not q is Dictionary or q.get("type_id")!=r.type or not q.get("birth6") is Dictionary or q.birth6.get("uid")!=r.uid:return "官职与个体 UID 或物种不符，暂不移动幻兽；原记录保留。"
	if inward and keys.has(id):return "该幻兽正在任职，请先到幻兽官职手动卸任，再存入仓库。"
	return ""
func pet_transfer(p:Dictionary,id:String,inward:bool,now:int,birth)->Dictionary:
	var d=_current(p,now)
	if d.is_empty() or int(d.buildings.get("400",0))<1 or birth==null or not p.get("pets") is Dictionary or not p.get("capture",{}).get("cages",{}) is Dictionary:return no("无已完成的幻兽仓库或原个体目录。")
	var n=p.duplicate(true);var cages=n.get("capture",{}).get("cages",{})
	var src=n.pets if inward else d.pets;var dst=d.pets if inward else n.pets
	if not src.has(id) or dst.has(id) or cages.has(id):return no("个体不在相应位置或重复编号。")
	var q=src[id]
	if not q is Dictionary or q.get("deployed")!=false or q.has("relief_deputy") or q.has("relief_first_echelon") or q.has("field_slot") or q.get("origin","")=="local_native_starter" or id in ["feed1","pet1","pet2","starter"]:return no("保护开局原生、示范宠、所有主将/出阵/候补位；仅收存经核实的独立储备个体。")
	var held=office_move_reason(p,id,inward)
	if held!="":return no(held)
	var checked=birth.inspect(q)
	if not checked.get("ok",false):return no("缺该个体原出生依据。")
	var uid=str(checked.uid);var seen=0
	var public_issue=preload("res://game/mature_egg_custody.gd").city_conflict(p,id,uid)
	if public_issue!="":return no(public_issue)
	var school=n.get("local_pet_classroom_v1",{})
	if not school is Dictionary or (n.has("local_pet_classroom_v1") and not school.get("active") is Dictionary):return no("课堂托管记录异常，不转移幻兽。")
	var barracks=n.get("local_pet_barracks_v1",{})
	if not barracks is Dictionary or (n.has("local_pet_barracks_v1") and not barracks.get("stationed") is Dictionary):return no("兵营驻扎记录异常，不转移幻兽。")
	for entry in [[n.pets,false],[d.pets,false],[cages,true],[school.get("active",{}),true],[barracks.get("stationed",{}),true]]:
		var bank=entry[0]
		for k in bank:
			var pet=bank[k]
			if entry[1]:pet=pet.get("pet",{}) if pet is Dictionary else {}
			if pet is Dictionary and pet.get("birth6") is Dictionary and pet.birth6.get("uid")==uid:seen+=1
	if seen!=1:return no("发现个体UID冲突，拒绝转移。")
	if inward and (d.pets.size()>=PET_SLOTS[int(d.buildings["400"])] or n.pets.size()<=1):return no("原级别宠仓容量已满或人物最后一只幻兽。")
	var cap=Capture.new()
	if not inward:
		var room_=cap.carry_room(n)
		if not room_.ok:return no(str(room_.message)+" 原宠留在房屋。")
	dst[id]=q.duplicate(true);src.erase(id)
	return _save(n,d,now,("存入" if inward else "取出")+"完整个体 "+str(q.name)+"；出生、等级、技能及所有个体字段保持。")
