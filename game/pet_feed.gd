extends RefCounted
## Exact native crystal and ordinary experience ball; one per-individual shared food limit.
const DB=preload("res://runtime/content_db.gd")
const Care=preload("res://game/pet_care.gd")
const R=preload("res://game/role_creation.gd")
const Leveling=preload("res://game/pet_leveling.gd")
const POLICY="res://rules/pet_feed.json"
const LOCAL="user://pet_feed.local.json"
const ITEM="2020283"
const NAME="1800点圣兽魔晶"
const BALL="8003030"
const BALL_NAME="经验值球"
const ENERGY=1800
const LIMIT=2
const TOTAL=5
const OWNER=20
const LEAD=3
const KEY="pet_feed_daily"
var base=""
var path=""
var sha=""
var cfg={}
var row={}
var ball_row={}
var item_errors={}
var why=""
var pending={}
var serial=0
var values:Dictionary={}
var births
var clock:Callable
var office=preload("res://game/office_transaction_bonus.gd").new()
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func rules(override_path:String=LOCAL)->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not d is Dictionary or d.get("schema")!="kx.pet-feed/1":return {}
	if override_path!="" and FileAccess.file_exists(override_path):
		var f=FileAccess.open(override_path,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","silver","energy_divisor","ball_enabled","ball_silver","ball_xp","ball_min_owner","ball_max_lead"]:return {}
			d[k]=patch[k]
	if d.size()!=9 or not d.get("enabled") is bool or not R._exact_int(d.get("silver"),1,1000000) or not R._exact_int(d.get("energy_divisor"),1,ENERGY):return {}
	if not d.get("ball_enabled") is bool or not R._exact_int(d.get("ball_silver"),1,1000000) or not R._exact_int(d.get("ball_xp"),1,10000) or not R._exact_int(d.get("ball_min_owner"),1,200) or not R._exact_int(d.get("ball_max_lead"),0,10):return {}
	return d
func bad(s:String)->bool:why=s;row={};ball_row={};pending={};return false
func item(id:String)->Dictionary:return row if id==ITEM else ball_row if id==BALL else {}
func setup(root:String,v:Dictionary,ledger=null,day_source:Callable=Callable(),inspect_body_ball:bool=false)->bool:
	base=root;values=v;births=ledger;clock=day_source;cfg=rules();row={};ball_row={};item_errors={};why="";path="";sha="";pending={}
	if cfg.is_empty() or (not cfg.enabled and not inspect_body_ball):return bad("本机幻兽喂食已关闭，或配置非法。")
	var db=DB.new();db.root_path=base;path=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var file=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not file or file.get_length()<1 or file.get_length()>64*1024*1024:return bad("未读到本机原物品明文表。")
	var bytes=file.get_buffer(file.get_length())
	if bytes.size()!=file.get_length() or bytes.has(0):return bad("物品明文表未完成读取。")
	var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(bytes);sha=hash.finish().hex_encode()
	var lines=bytes.get_string_from_utf8().trim_prefix("\uFEFF").split("\n")
	var h=lines[0].trim_suffix("\r").split("\t");var col={}
	var zeros=["ucRequiredProfession","usRequiredLevel","ucRequiredSex","unReqStatus","uIDAction","ucUseRule","uPrice","uEmoneyPrice"]
	for k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit"]+zeros:
		if h.count(k)!=1:return bad("原魔晶表头不兼容："+k)
		col[k]=h.find(k)
	var seen={}
	for i in range(1,lines.size()):
		var s=lines[i].trim_suffix("\r")
		if col.uID==0 and s.get_slice("\t",0) not in [ITEM,BALL]:continue
		if s.length()>32000:return bad("原表行长度超限。")
		var a=s.split("\t")
		if a.size()<=col.uID or a[col.uID] not in [ITEM,BALL]:continue
		var id=a[col.uID];var ball=id==BALL
		if seen.has(id):
			item_errors[id]="原道具ID重复，拒绝该项。"
			continue
		seen[id]=true
		var expected_name=BALL_NAME if ball else NAME
		var description="由神秘能量形成的球体，其中蕴含大量的经验，点击鼠标右键进行使用。" if ball else "能够大幅度提升幻兽修为的宝物，是幻兽最喜欢的食物，蕴含1800点的能量值。"
		if a.size()!=h.size() or a[col.szName]!=expected_name or a[col.strTypeDesc]!=("经验值球" if ball else "物品说明") or a[col.uAmountLimit]!="1" or a[col.strDesc]!=description:
			item_errors[id]="原ID、名称、类型或说明不符。";continue
		for k in zeros:
			var expected="29" if ball and k=="uEmoneyPrice" else ("8000941" if ball and k=="uIDAction" else ("4" if ball and k=="ucUseRule" else "0"))
			if a[col[k]]!=expected:item_errors[id]="原道具价目、动作或限制未核："+k
		if item_errors.has(id):continue
		var rec={"id":id,"name":a[col.szName],"source_description":a[col.strDesc]}
		if ball:
			rec.source_emoney=29;ball_row=rec
		else:
			rec.energy=ENERGY;row=rec
	for id in [ITEM,BALL]:
		if not seen.has(id):item_errors[id]="当前原表缺该道具ID："+id
		if item_errors.has(id):
			if id==ITEM:row={}
			else:ball_row={}
	if inspect_body_ball:
		if ball_row.is_empty():return bad("原普通经验值球8003030不可核验："+str(item_errors.get(BALL,"")))
		return true
	if row.is_empty() and (ball_row.is_empty() or not cfg.ball_enabled):return bad("两个可核原喂食品项均不可用：魔晶 "+str(item_errors.get(ITEM,"已关闭"))+"；经验值球 "+str(item_errors.get(BALL,"已关闭")))
	return true
func icon(id:String=ITEM,original_batch=null)->Dictionary:
	if id==preload("res://game/distilled_crystal.gd").ITEM:
		if original_batch==null or original_batch.src!=base or original_batch.sha=="":return {"texture":null,"note":"普通圣兽魔晶原物品未核"}
	elif item(id).is_empty():return {"texture":null,"note":"原物品未核"}
	var db=DB.new();db.root_path=base
	var rel="data/ItemMinIcon/"+("8003030.dds" if id==BALL else "8003033.dds")
	var ani=db._safe_file(["ani","ItemMinIcon.Ani"]);var f=FileAccess.open(ani,FileAccess.READ) if ani!="" else null
	if not f or f.get_length()>16*1024*1024:return {"texture":null,"note":"缺原图索引"}
	var target="[Item"+id+"]";var active=false;var count=0;var found=[]
	for line in f.get_buffer(f.get_length()).get_string_from_ascii().split("\n"):
		var s=line.strip_edges()
		if s.begins_with("["):
			active=s==target
			if active:count+=1
		elif active and s.begins_with("Frame0="):found.append(s.substr(7).replace("\\","/"))
	if count!=1 or found.size()!=1 or str(found[0]).to_lower()!=rel.to_lower():return {"texture":null,"note":"原道具图映射未核"}
	var full=db._safe_file(rel.split("/"))
	if full.is_empty() or FileAccess.get_size(full)>2097152:return {"texture":null,"note":"缺原道具图 "+rel.get_file()}
	var b=FileAccess.get_file_as_bytes(full)
	if b.size()<128 or b.slice(0,4).get_string_from_ascii()!="DDS " or b.decode_u32(12)>512 or b.decode_u32(16)>512:return {"texture":null,"note":"原道具DDS不支持"}
	var img=Image.new()
	if img.load_dds_from_buffer(b)!=OK or (img.is_compressed() and img.decompress()!=OK):return {"texture":null,"note":"原道具DDS无法解码"}
	return {"texture":ImageTexture.create_from_image(img),"note":"实际原道具图"}
func _date()->String:return str(clock.call()) if clock.is_valid() else Time.get_date_string_from_system(false)
static func valid_day(day)->bool:
	if not day is String or day.length()!=10 or day[4]!="-" or day[7]!="-":return false
	var a=day.split("-")
	if a.size()!=3 or not a[0].is_valid_int() or not a[1].is_valid_int() or not a[2].is_valid_int():return false
	var y=int(a[0]);var m=int(a[1]);var d=int(a[2])
	if y<1970 or y>9999 or m<1 or m>12 or d<1:return false
	var leap=y%4==0 and (y%100!=0 or y%400==0)
	var month=[31,29 if leap else 28,31,30,31,30,31,31,30,31,30,31]
	return d<=month[m-1] and "%04d-%02d-%02d"%[y,m,d]==day
func subject(p:Dictionary,key:String)->Dictionary:
	var who=Care.new().subject(p,key)
	if who.is_empty():return {}
	if who.uid!="":
		if births==null or not births.inspect(who.pet).ok:return {}
	else:
		# Old profiles keep their existing stable own-roster key and never get a fabricated birth.
		who.uid="legacy:"+key
	if not R._exact_int(who.pet.get("xp"),0,1000000000000 if p.has("experience_curve_v1") else 1000000000):return {}
	return who
func daily(who:Dictionary)->Dictionary:
	var day=_date()
	if who.is_empty() or not valid_day(day):return {}
	var empty={"version":1,"uid":who.uid,"day":day,"crystals":0,"total":0}
	if not who.pet.has(KEY):return empty
	var rec=who.pet[KEY]
	if not rec is Dictionary or rec.size()!=5 or not R._exact_int(rec.get("version"),1,1) or rec.get("uid")!=who.uid or not valid_day(rec.get("day")) or not R._exact_int(rec.get("crystals"),0,LIMIT) or not R._exact_int(rec.get("total"),int(rec.crystals),TOTAL):return {}
	if rec.day>day:return {} # moving the local calendar backward cannot reset consumption
	return rec.duplicate(true) if rec.day==day else empty
func xp_per(id:String=ITEM)->int:
	return int(cfg.get("ball_xp",0)) if id==BALL else floori(float(ENERGY)/float(cfg.get("energy_divisor",ENERGY)))
func price(id:String=ITEM)->int:return int(cfg.get("ball_silver",0)) if id==BALL else int(cfg.get("silver",0))
func check(p:Dictionary,key:String,op:String,id:String=ITEM)->Dictionary:
	if why!="" or cfg.is_empty():return no(why if why!="" else "喂食品未核。")
	if not cfg.get("enabled",false):return no("本机幻兽喂食已关闭。")
	if id not in [ITEM,BALL] or item(id).is_empty():return no(str(item_errors.get(id,"原喂食品未核。")))
	var is_ball=id==BALL
	if is_ball and not cfg.ball_enabled:return no("本机经验值球喂食已关闭。")
	if op not in ["buy","feed"]:return no("未知喂食操作。")
	var who=subject(p,key)
	if who.is_empty():return no("只能选本机随身名单中的有效本人宠。")
	if not R._exact_int(p.get("level"),1,100000) or not R._exact_int(p.get("gold"),0,1000000000) or not R._exact_int(p.inventory.get(id,0),0,999999):return no("主人等级、银两或对应喂食品数量无效。")
	var minimum=int(cfg.ball_min_owner) if is_ball else OWNER
	if p.level<minimum:return no(("按本机经验球配置，主人须达到Lv.%d。" if is_ball else "按喂食指南，主人须达到Lv.%d；本机补给也在此时开放。")%minimum)
	var stock=int(p.inventory.get(id,0));var daily_=daily(who)
	if daily_.is_empty():return no("该个体日限记录异常或系统日期倒退，未消费。")
	var growth=Leveling.preview(who.pet,xp_per(id),values,p)
	if not growth.ok or (p.has("experience_curve_v1") and int(growth.earned)<=0):return no("当前本机成长规则或宠属性无效、或已到经验上限。")
	var receipt={}
	if is_ball and op=="feed":
		receipt=office.sphere(base,p,"pet",int(growth.earned),births)
		if not receipt.is_empty():
			var old=int(growth.earned);growth=Leveling.preview(who.pet,old+int(receipt.extra),values,p)
			if not growth.ok:return no("善道本机额外经验不可计算，未消费。")
			receipt.extra=int(growth.earned)-old
	var fee=price(id);var name_=str(item(id).name)
	if op=="buy":
		if int(p.gold)<fee or stock>=999999:return no("银两不足或喂食品存量已满。")
	else:
		if stock<1:return no("背包没有「%s」。"%name_)
		var lead=int(cfg.ball_max_lead) if is_ball else LEAD
		if who.pet.level>int(p.level)+lead:return no(("本机经验球规定喂前幻兽不得高于主人%d级。" if is_ball else "喂食前幻兽等级不得超过主人%d级。")%lead)
		if int(daily_.total)>=TOTAL or (not is_ball and int(daily_.crystals)>=LIMIT):return no("该个体今日已达魔晶/经验食物次数上限。")
	var msg="本机银两%d：补给「%s」×1？"%[fee,name_] if op=="buy" else "%s：本机XP +%d，Lv.%d→%d，余%d/%d，生命 +%d，攻击 +%d；消耗「%s」×1？"%[who.name,growth.earned,who.pet.level,growth.level,growth.xp,growth.need,growth.hp-int(who.pet.attrs.hp),growth.atk-int(who.pet.attrs.atk),name_]
	if not receipt.is_empty():msg+="（善道额外实际经验 +%d）"%int(receipt.extra)
	return {"ok":true,"message":msg,"kind":op,"key":key,"item":id,"who":who,"daily":daily_,"stock":stock,"gold":int(p.gold),"owner":int(p.level),"silver":fee,"growth":growth,"office_return":receipt}
func current()->bool:
	var db=DB.new();db.root_path=base
	return not path.is_empty() and db._safe_file(["ini","sdb_tsv","ItemType.tsv"])==path and FileAccess.get_size(path)<=64*1024*1024 and FileAccess.get_sha256(path)==sha and rules()==cfg
func quote(p:Dictionary,key:String,op:String,id:String=ITEM)->Dictionary:
	pending={}
	if not current():return no("本机原物品或规则已改变，请重新打开。")
	var q=check(p,key,op,id)
	if not q.ok:return q
	serial+=1;pending=q.duplicate(true);pending.token=serial
	return pending.duplicate(true)
func cancel():pending={}
func commit(p:Dictionary,token:int,write:Callable)->Dictionary:
	if pending.is_empty() or pending.get("token")!=token:return no("喂食确认已取消、过期或完成。")
	var q=pending.duplicate(true);pending={}
	if not current():return no("原表或配置变化，未成交。")
	var fresh=check(p,q.key,q.kind,q.item)
	if not fresh.ok:return fresh
	for k in ["who","daily","stock","gold","owner","silver","growth","office_return"]:
		if q[k]!=fresh[k]:return no("个体、主人状态、日限、价格或成长计算已变，请重试。")
	if not write.is_valid():return no("没有实际存档写入接口。")
	var after=p.duplicate(true)
	if q.kind=="buy":
		after.gold=q.gold-q.silver;after.inventory[q.item]=q.stock+1
	else:
		var pet:Dictionary=after.pets[q.key]
		var gain=Leveling.gain(pet,q.growth.earned,values,after)
		if not gain.ok or gain!=q.growth:return no("成长计算冲突，未消费。")
		var state=q.daily.duplicate(true)
		if q.item==ITEM:state.crystals=int(state.crystals)+1
		state.total=int(state.total)+1;pet[KEY]=state
		if q.stock==1:after.inventory.erase(q.item)
		else:after.inventory[q.item]=q.stock-1
	var saved=write.call(after)
	if not saved is Dictionary or saved.get("ok")!=true:return no("保存失败：银两、喂食品、宠等级与日限均未改变。")
	p.gold=after.gold;p.inventory=after.inventory
	if q.kind=="feed":p.pets[q.key]=after.pets[q.key]
	return {"ok":true,"message":"已获得「%s」×1。"%item(q.item).name if q.kind=="buy" else "%s：本机XP +%d，当前Lv.%d；今日喂食合计%d/%d。"%[q.who.name,q.growth.earned,q.growth.level,int(q.daily.total)+1,TOTAL]}
