extends RefCounted
## 5670 genuine blessing gate and independent local foreground training.
const Role=preload("res://game/role_creation.gd")
const Reader=preload("res://world/source_reader.gd")
const DB=preload("res://runtime/content_db.gd")
const Rest=preload("res://game/local_rest.gd")
const XP=preload("res://game/experience_progression.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Pet=preload("res://game/pet_leveling.gd")
const KEY="local_online_practice"
const CFG="res://rules/online_practice.json"
const LOCAL="user://online_practice.local.json"
const CLAIM=100
const FACTS={"2001100":["神之祝福",30,828,"8000664","神之祝福"],"2001143":["月之祝福",7,198,"3000183","任务物品"],"2001142":["星之祝福",3,85,"3000182","任务物品"]}
const FIELDS=["uID","szName","strTypeDesc","strDesc","uIDAction","uAmountLimit","ucPackNumLimit","unMonopoly","ucUseRule","uPrice","uEmoneyPrice","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus"]
const UI="data/interface/expreceive/expreceivebg.dds"
const NORMAL="data/interface/statusicon/onlinepranormalico.dds"
const GREY="data/interface/statusicon/onlinepragreyico.dds"
const BEAMS=["data/interface/statusicon/onlineprabeam1ico.dds","data/interface/statusicon/onlineprabeam2ico.dds","data/interface/statusicon/onlineprabeam3ico.dds"]
var source=""
var reader=Reader.new()
var cfg={}
var rows={}
var files=[]
var why=""
var training_map=""
static func n(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func rules()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not c is Dictionary or c.get("schema")!="kx.online-practice/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var z=JSON.parse_string(f.get_as_text())
		if not z is Dictionary:return {}
		for k in z:
			if not c.has(k) or k=="schema":return {}
			c[k]=z[k]
	for k in ["enabled","focus_only"]:
		if not c.get(k) is bool:return {}
	for lim in [["minute_seconds",1,600],["points_per_minute",1,100],["point_cap",100,1000],["hero_permille",1,1000],["pet_permille",0,1000],["yuan_permille",0,1000],["day_seconds",1,86400]]:
		if not n(c.get(lim[0]),lim[1],lim[2]):return {}
		c[lim[0]]=int(c[lim[0]])
	return c
func fail(s:String)->bool:why=s;rows={};files=[];return false
func source_bytes(rel:String,cap:int)->PackedByteArray:
	var path=reader.locate(rel);var b=reader._bytes(rel,cap)
	if b.is_empty() or b.has(0):return PackedByteArray()
	files.append({"path":path,"len":b.size(),"mtime":FileAccess.get_modified_time(path),"sha":FileAccess.get_sha256(path)})
	return b
func prepare(root:String,inspect_only:bool=false)->bool:
	source=root;reader.open(root);rows={};files=[];cfg=rules();training_map=""
	if cfg.is_empty() or (not cfg.enabled and not inspect_only):return fail("本机在线练功规则无效或关闭。")
	var version=source_bytes("version.dat",128)
	if version.get_string_from_ascii().strip_edges()!="5670":return fail("仅已核5670。")
	var b=source_bytes("ini/StrRes.ini",8388608);var maps=source_bytes("ini/GameMap.dat",8388608);var art=source_bytes("ani/Control.Ani",8388608);var icon=source_bytes("ani/ItemMinIcon.Ani",8388608)
	if b.is_empty() or maps.is_empty() or art.is_empty() or icon.is_empty():return fail("缺原祝福/练功图标或地图语义。")
	var codec=DB.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var text=codec._decode(b,codec._utf8_probe(b))
	var strings={};var wanted=["210073","210089","210091","210130","210131"]
	for ln in text.split("\n",false):
		var k=ln.get_slice("=",0)
		if k not in wanted:continue
		if strings.has(k):return fail("原练功文字重号。")
		strings[k]=ln.strip_edges()
	if strings.size()!=wanted.size() or not strings["210130"].contains("神之祝福在线练功状态") or not strings["210130"].contains("满100个练功点") or not strings["210131"].contains("练功场") or not strings["210089"].contains("经验值球"):return fail("原祝福领取语义不匹配。")
	var current=""
	for ln in maps.get_string_from_ascii().split("\n",false):
		var line=ln.strip_edges()
		if line.begins_with("["):current=line
		elif current=="[602]" and line.to_lower().begins_with("file="):
			if training_map!="":return fail("原练功地图重号。")
			training_map=line.get_slice("=",1).get_file().get_basename().to_lower()
	if training_map!="training01":return fail("原602练功场排除条件未核。")
	var a=reader._ani("ani/Control.Ani");var icons=reader._ani("ani/ItemMinIcon.Ani")
	if a.get("expreceive_expreceivebg")!=UI or a.get("status_onlinepranormalico")!=NORMAL or a.get("status_onlinepragreyico")!=GREY or a.get("status_onlineprabeamico")!=BEAMS[0]:return fail("原在线练功界面映射不符。")
	var path=reader.locate("ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>64*1024*1024:return fail("缺原祝福物品表。")
	var hd=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix={}
	for k in FIELDS:
		if hd.count(k)!=1:return fail("缺原祝福列。")
		ix[k]=hd.find(k)
	while f.get_position()<f.get_length():
		var line=f.get_line();var id=line.get_slice("\t",ix.uID)
		if not FACTS.has(id):continue
		var cols=line.split("\t",true);var r={}
		if cols.size()!=hd.size() or rows.has(id):return fail("原祝福行重复/损坏。")
		for k in ix:r[k]=cols[ix[k]]
		var facts=FACTS[id]
		if r.szName!=facts[0] or r.strTypeDesc!=facts[4] or r.uIDAction!=facts[3] or r.uEmoneyPrice!=str(facts[2]) or r.uAmountLimit!="1" or r.ucPackNumLimit!="0" or r.unMonopoly!="112" or r.ucUseRule!="4" or not r.strDesc.contains("%d天内"%facts[1]) or not r.strDesc.contains("在线练功获得额外经验"):return fail("原祝福身份、期限或用途不符。")
		for k in ["uPrice","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus"]:
			if r[k]!="0":return fail("原祝福门槛未核。")
		if icons.get("item"+id)!="data/itemminicon/2001100.dds":return fail("原祝福图标映射不符。")
		rows[id]={"name":facts[0],"days":facts[1],"price":facts[2],"hero_battle20_daily1h":r.strDesc.contains("每天1小时双倍经验") and r.strDesc.contains("战斗经验增加20%"),"sig":JSON.stringify([r,strings,training_map,UI,NORMAL,GREY,BEAMS]).sha256_text()}
	if rows.size()!=FACTS.size():return fail("原三种祝福不齐。")
	files.append({"path":path,"len":f.get_length(),"mtime":FileAccess.get_modified_time(path),"sha":FileAccess.get_sha256(path)})
	why="三种原祝福、在线练功领取、原练功场排除条件已核。";return true
func fresh(deep:bool=false)->bool:
	if rows.size()!=3 or cfg!=rules():return false
	for r in files:
		var f=FileAccess.open(r.path,FileAccess.READ)
		if not f or f.get_length()!=r.len or FileAccess.get_modified_time(r.path)!=r.mtime or (deep and FileAccess.get_sha256(r.path)!=r.sha):return false
	return true
func inspect(p:Dictionary,t:int)->Dictionary:
	var owner=Rest.owner(p)
	if owner=="" or rows.is_empty() or not n(t,1,Rest.MAX_TIME):return no("正式人物、原祝福或时间未核。")
	if not p.has(KEY):return {"ok":true,"exists":false,"active":false,"points":0,"remain":0}
	var r=p[KEY]
	if not r is Dictionary or r.size()!=12 or r.get("schema")!=1 or r.get("owner")!=owner or not FACTS.has(r.get("id","")) or rows[r.id].sig!=r.get("source") or not r.get("uid") is String or r.uid.length()!=64 or not r.uid.is_valid_hex_number():return no("祝福状态身份或原行不匹配。")
	for k in ["start","end","last"]:
		if not n(r.get(k),1,Rest.MAX_TIME):return no("祝福时间非法。")
	if r.end<=r.start or r.end-r.start>30*86400 or r.last<r.start or t<r.last:return no("本机时钟回拨或祝福时限非法。")
	for k in ["points","issued","claimed"]:
		if not n(r.get(k),0,1000000000):return no("练功点账本异常。")
	if r.points!=r.issued-r.claimed*CLAIM or r.points<0 or r.points>1000:return no("练功点总账不守恒。")
	if not r.get("last_target") is String or r.last_target.length()>200:return no("练功目标收据非法。")
	return {"ok":true,"exists":true,"record":r.duplicate(true),"active":t<r.end,"remain":maxi(0,int(r.end)-t),"points":int(r.points)}
func activate(p:Dictionary,id:String,t:int)->Dictionary:
	if not fresh(true) or not rows.has(id) or not p.get("inventory") is Dictionary or not n(p.inventory.get(id),1,999999):return no("缺此原祝福实物或原表失效。")
	var a=inspect(p,t)
	if not a.ok:return a
	if a.active:return no("现祝福仍有效；原叠时未核，不消耗第二个。")
	var old=a.get("record",{})
	var d=p.duplicate(true);d.inventory[id]-=1
	if d.inventory[id]==0:d.inventory.erase(id)
	d[KEY]={"schema":1,"owner":Rest.owner(p),"id":id,"source":rows[id].sig,"uid":Crypto.new().generate_random_bytes(32).hex_encode(),"start":t,"end":t+int(rows[id].days)*int(cfg.day_seconds),"last":t,"points":a.points,"issued":int(old.get("issued",0)),"claimed":int(old.get("claimed",0)),"last_target":str(old.get("last_target",""))}
	return {"ok":true,"profile":d,"message":"原%s已消耗，已启用本机已接的祝福权益；其余原网络特权仍未开放。"%rows[id].name}
func credit_minute(p:Dictionary,t:int)->Dictionary:
	if not fresh():return no("原练功资料或规则变化。")
	var a=inspect(p,t)
	if not a.ok or not a.active:return no("当前无有效原祝福。")
	var qty=mini(cfg.points_per_minute,mini(cfg.point_cap-a.points,1000000000-int(a.record.issued)))
	if qty<1:return no("练功点已满。")
	var d=p.duplicate(true);var r=a.record;r.points+=qty;r.issued+=qty;r.last=t;d[KEY]=r
	return {"ok":true,"profile":d,"amount":qty}
func amount_for(threshold:int,permille:int)->int:
	if threshold<=0 or permille<=0:return 0
	return maxi(1,mini(1000000000,ceili(float(threshold)*permille/1000.)))
func claim(p:Dictionary,target:String,t:int,growth)->Dictionary:
	if not fresh(true):return no("原练功或本机规则已变化。")
	var s=inspect(p,t)
	if not s.ok or s.points<CLAIM or growth==null:return no("至少100个已赚取练功点，当前未足。")
	var v=growth.book.values;var step=int(v.level_xp);var c=p.duplicate(true);var earned=0
	if target=="hero":
		if Breeder.active(p):
			var b=Breeder.state(p);var need=XP.threshold(p,"breeder",int(b.level),step)
			var reward=Breeder.divert(p,amount_for(need,cfg.hero_permille),step,true)
			if not reward.ok or not reward.get("diverted",false):return no("当前保育员修行不可领。")
			c[Breeder.KEY]=reward.state;earned=int(reward.xp)
		else:
			var reward=XP.apply_hero(c,amount_for(XP.threshold(p,"hero",int(p.level),step),cfg.hero_permille),step,250)
			if not reward.ok:return reward
			earned=int(reward.accepted)
	elif target=="yuan":
		var ys=Yuan.status(p)
		if not ys.ok or not ys.get("exists",false) or not Yuan.source_ok(source) or not Yuan.policy().get("enabled",false) or Breeder.active(p):return no("须已凝结当前原元婴，且不处在独立保育模式。")
		var r=ys.data;earned=mini((Yuan.level_cap(p,source)-int(r.level))*int(r.basis)-int(r.xp),amount_for(int(r.basis),cfg.yuan_permille))
		if earned<1:return no("元婴已满或本机奖励关闭。")
		if not Yuan.apply(c,{"hero":0,"yuan":earned,"bound":true},step,source):return no("独立人物或元婴经验记录未核。")
		if c.level!=p.level or c.xp!=p.xp or not Yuan.status(c).ok:return no("元婴或人物经验记录冲突。")
	elif target.begins_with("pet:"):
		var key=target.trim_prefix("pet:")
		if not p.get("pets") is Dictionary or not p.pets.has(key):return no("幻兽个体不存在。")
		var pet=p.pets[key]
		if not pet is Dictionary or not pet.get("deployed",false) or not growth.initials.inspect(pet).ok or not growth.adventure_pet_xp_status(p,pet).get("eligible",false):return no("仅已核实本人出阵、等级未受限制的原幻兽可选。")
		var qty=amount_for(XP.threshold(p,"pet",int(pet.level),int(v.pet_level_xp)),cfg.pet_permille)
		if qty<1:return no("本机宠经验关闭。")
		var reward=Pet.gain(c.pets[key],qty,v,p)
		if not reward.ok:return no("幻兽原等级记录不符。")
		earned=int(reward.earned)
	else:return no("未知经验领取目标。")
	if earned<1:return no("该目标经验已满或无法领取。")
	var r=s.record;r.points-=CLAIM;r.claimed+=1;r.last=t;r.last_target=target;c[KEY]=r
	return {"ok":true,"profile":c,"earned":earned,"message":"已领取一次本机在线练功经验 +%d（扣100点）。"%earned}
