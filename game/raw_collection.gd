extends RefCounted
## Raw materials, tools and products are source-backed. Job duration compression,
## batch quantities, node respawn and local processing are explicitly offline.
const Role=preload("res://game/role_creation.gd")
const Reader=preload("res://world/source_reader.gd")
const Db=preload("res://runtime/content_db.gd")
const Refine=preload("res://game/mineral_refining.gd")
const Production=preload("res://game/production_tools.gd")
const Profession=preload("res://game/harvest_profession.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const KEY="singleplayer_raw_collection"
const CFG="res://rules/raw_collection.json"
const LOCAL="user://raw_collection.local.json"
const NAMES={"100":"金矿","110":"银矿","120":"青铜矿","121":"黄铜矿","200":"杉木","210":"松木","220":"榆木"}
const PRODUCT_NAMES={"100":"品质1黄金矿石","110":"品质1白银矿石","120":"品质1青铜矿石","121":"品质1黄铜矿石","200":"品质1杉木","210":"品质1松木","220":"品质1榆木"}
const TOOLS={"811010":"铁镐","812010":"铁斧","840010":"简易运输车"}
const PERMIT="2013562"
const CAPACITY=10000 # official base white Lv1 cart
const CAP=999999
var source=""
var reason=""
var signature=""
var raw={}
var items={}
var tools={}
var pet_types={}
var cooldown=0
var zone=""
var domain=""
var reader=Reader.new()
var codec=Db.new()
var settings={}
var seals={}
var production=Production.new()
var production_ready=false
var profession=Profession.new()
var profession_ready=false
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.raw-collection/1":return {}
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
	for k in ["enabled","allow_local_sites"]:
		if not b.get(k) is bool:return {}
	for f in [["price_divisor",1,10000],["work_scale",1,100],["batch_units",1,10000],["respawn_seconds",1,86400],["process_seconds",1,3600],["permit_units",1,10000],["permit_level",1,200]]:
		if not Role._exact_int(b.get(f[0]),f[1],f[2]):return {}
		b[f[0]]=int(b[f[0]])
	return b
static func integer(s:String,lo:int,hi:int)->bool:return s.is_valid_int() and s==str(int(s)) and int(s)>=lo and int(s)<=hi
func no(s:String)->Dictionary:return {"ok":false,"message":s}
func bad(s:String)->bool:reason=s;raw={};tools={};items={};return false
func _source_text(path:String,max_bytes:int=16777216)->String:
	var f=reader.locate(path)
	if f=="" or FileAccess.get_size(f)<1 or FileAccess.get_size(f)>max_bytes:return ""
	var a=FileAccess.get_file_as_bytes(f)
	if a.find(0)>=0:return ""
	seals[path]=FileAccess.get_sha256(f)
	return codec._decode(a,codec._utf8_probe(a)).trim_prefix("\uFEFF")
func prepare(root:String,inspect_only:bool=false)->bool:
	production=Production.new();production_ready=false;profession=Profession.new();profession_ready=false
	source=root;reader.open(root);codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));settings=config();seals.clear();raw={};tools={};items={};pet_types={};zone="";domain="";signature=""
	if settings.is_empty() or (not settings.enabled and not inspect_only):return bad("采集规则未启用或调参有错。")
	var t=_source_text("ini/RawMaterialsInfo.dat")
	for line in t.split("\n",false):
		var a=line.strip_edges().split("\t",false)
		if a.size()!=9 or not NAMES.has(a[0]):continue
		var id=a[0]
		if raw.has(id) or a[1]!=NAMES[id] or not integer(a[2],1,10000000) or not integer(a[3],1,1000) or not integer(a[6],1,999999) or a[8] not in ["1","2"] or (a[5]!="0"):return bad("原资源行重复或异常："+id)
		var kind=1 if int(id)<200 else 2
		if int(a[8])!=kind or a[4]!=("mine_refresh" if kind==1 else "tree_refresh") or a[7]!=("矿石" if kind==1 else "木材"):return bad("原资源类别不相符："+id)
		raw[id]={"id":id,"name":a[1],"hp":int(a[2]),"stars":int(a[3]),"look":int(a[6]),"kind":kind,"product":"","marker":"material"+a[6]}
	if raw.size()!=NAMES.size():return bad("七类原采集资源资料不齐。")
	var in_cd=false;cooldown=0
	for line in _source_text("ini/CollectCfg.ini").split("\n",false):
		var s=line.strip_edges()
		if s.begins_with("["):in_cd=s=="[CoolDown]"
		elif in_cd and s.begins_with("Member1="):
			var v=s.get_slice("=",1)
			if cooldown!=0 or not integer(v,100,60000):return bad("原单人采集间隔无效。")
			cooldown=int(v)
	if cooldown==0:return bad("缺原单人采集间隔。")
	for line in _source_text("ini/CollectionEudemon.dat").split("\n",false):
		var a=line.strip_edges().split("\t",false)
		if a.size()!=2 or a[0] not in ["1","2"]:continue
		if pet_types.has(a[0]) or not integer(a[1],100000,999999):return bad("原采集宠关联不明确。")
		pet_types[a[0]]=a[1]
	if pet_types.size()!=2:return bad("原采集宠关联缺失。")
	# Explicit domain name + unique physical map, not a guessed filename.
	var zones=[]
	for line in _source_text("ini/map.dat").split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()>=2 and a[1]=="采集区" and integer(a[0],1,99999999):zones.append(a[0])
	if zones.size()!=1:return bad("原采集区图域不唯一。")
	domain=zones[0];var maps=preload("res://game/wild_drill_sites.gd").new()._sections(_source_text("ini/GameMap.dat"))
	var count=0
	for s in maps:
		if s.name==domain:
			if s.invalid:return bad("原采集区域记录异常。")
			var rel=str(s.get("file","")).replace("\\","/").to_lower()
			if rel.begins_with("map/map/") and rel.ends_with(".dmap") and rel.count("/")==2 and reader.valid_stem(rel.get_file().get_basename()):zone=rel.get_file().get_basename();count+=1
	if count!=1:return bad("原采集域与实体文件没有唯一关系。")
	var fpath=reader.locate("ini/sdb_tsv/ItemType.tsv")
	if fpath=="" or FileAccess.get_size(fpath)>67108864:return bad("缺可读原物品表。")
	var f=FileAccess.open(fpath,FileAccess.READ)
	if not f:return bad("原物品表无法读。")
	seals["ini/sdb_tsv/ItemType.tsv"]=FileAccess.get_sha256(fpath)
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var c={}
	for k in ["uID","szName","usRequiredLevel","uPrice","unAttrValueAdd_5","uAmountLimit"]:
		if h.count(k)!=1:return bad("原物品表列缺失或重复。")
		c[k]=h.find(k)
	var product_ids={}
	for k in PRODUCT_NAMES:product_ids[PRODUCT_NAMES[k]]=k
	var seen={};var all_ids={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>16384:return bad("物品行过长。")
		var a=line.split("\t")
		if a.size()!=h.size():continue
		var id=a[c.uID];var label=a[c.szName];all_ids[id]=int(all_ids.get(id,0))+1
		var wanted=TOOLS.has(id) or id==PERMIT or product_ids.has(label)
		if not wanted:continue
		if seen.has(id) or not integer(id,1,99999999) or not integer(a[c.uPrice],0,1000000000) or not integer(a[c.usRequiredLevel],0,200) or not integer(a[c.unAttrValueAdd_5],0,10000000):return bad("采集物品记录有重复或无效字段。")
		seen[id]=true
		var r={"id":id,"name":label,"price":int(a[c.uPrice]),"req":int(a[c.usRequiredLevel]),"effect":int(a[c.unAttrValueAdd_5])}
		if TOOLS.has(id):
			if TOOLS[id]!=label or (id!="840010" and r.effect<1):return bad("铁镐、铁斧或运输车数据不吻合。")
			tools[id]=r
		elif id==PERMIT:
			if label!="闲庭小居建造令":return bad("原建造令名称不符。")
			items[id]=r
		else:
			var k=product_ids[label]
			if raw[k].product!="":return bad("成品同名多ID，拒绝任选。")
			raw[k].product=id;items[id]=r
	f.close()
	if tools.size()!=3 or items.size()!=8:return bad("原工具或七种成品/令牌不齐。")
	for k in seen:
		if all_ids.get(k,0)!=1:return bad("原物品ID重复："+k)
	for k in raw:
		if raw[k].product=="":return bad("缺对应原成品。")
	var st=seals.keys();st.sort();var sha=[]
	for k in st:sha.append(k+":"+seals[k])
	signature="|".join(sha).sha256_text()
	# Extra native variants are separately signed; existing base materials
	# keep their original source signature and old slot compatibility.
	production_ready=production.prepare(root)
	profession_ready=profession.prepare(root,signature)
	reason="七原资源、三原工具、七原成品和建造令已核对。"
	return true
func fresh()->bool:
	if config()!=settings or signature=="":return false
	for k in seals:
		var f=reader.locate(k)
		if f=="" or FileAccess.get_sha256(f)!=seals[k]:return false
	return true
func ledger(p:Dictionary)->Dictionary:
	if Role.get_role(p).is_empty() or not p.get("inventory") is Dictionary or not Role._exact_int(p.get("gold"),0,1000000000) or not Role._exact_int(p.get("level"),1,100000):return {}
	var d=p.get(KEY,{"schema":1,"source":signature,"cargo":{},"until":{},"last":0,"permit":false})
	if not d is Dictionary or d.size()!=6 or not Role._exact_int(d.get("schema"),1,1) or d.get("source")!=signature or not d.get("cargo") is Dictionary or not d.get("until") is Dictionary or not d.get("permit") is bool or not Role._exact_int(d.get("last"),0,4102444800):return {}
	var amount=0
	for k in d.cargo:
		if not raw.has(k) or not Role._exact_int(d.cargo[k],1,25000):return {}
		amount+=int(d.cargo[k])
	if amount>capacity(p) or d.until.size()>16384 or not tool_account(p):return {}
	for k in d.until:
		if not k is String or k.length()>150 or not Role._exact_int(d.until[k],0,4102444800):return {}
	for k in tools:
		if not Role._exact_int(p.inventory.get(k,0),0,1):return {}
	for k in items:
		if not Role._exact_int(p.inventory.get(k,0),0,1 if k==PERMIT else CAP):return {}
	if amount>1 and capacity(p)<=1:return {}
	return d.duplicate(true)
func tool_account(p:Dictionary)->bool:
	if production_ready:return not production.state(p).is_empty()
	if p.has(Production.KEY):return false
	for k in Production.FAMILIES:
		var id=Production.hold(p,k)
		if id not in ["",Production.BASE_IDS[k]]:return false
	return true
func tool_for(k:String,p:Dictionary={})->String:
	var kind="811" if raw.get(k,{}).get("kind",0)==1 else "812"
	var held=Production.hold(p,kind)
	return held if production_ready and production.rows.has(held) else Production.BASE_IDS[kind]
func tool_info(id:String)->Dictionary:
	return production.rows[id] if production_ready and production.rows.has(id) else tools.get(id,{})
func profession_snapshot(p:Dictionary)->Dictionary:
	return {"source":profession.sig,"policy":profession.policy.duplicate(true),"receipt":p.get(Profession.KEY,{}).duplicate(true)}
func profession_display(p:Dictionary)->String:
	if profession.policy.is_empty() or profession.policy!=Profession.config():return "采集职业参数无效/已变；请重开工作窗口。"
	if not profession_ready:return "原双采集职业资料未齐；兼容工作不记假职业。"
	var d=profession.inspect(p)
	if d.is_empty():return "原职业来源或成长账未核；未给予新等级。"
	var text=[]
	for c in ["4001","3001"]:
		var s=profession.status(p,c,d)
		var name=Profession.NAMES[c]
		if int(s.rank)==0:text.append(name+" 未取资格（原人物Lv30，首次实际工作）")
		elif int(s.rank)==10:text.append(name+" Lv10；本机累计%d"%int(s.xp))
		else:text.append("%s Lv%d · 职业经验%d/%d（下档人物Lv%d）"%[name,int(s.rank),int(s.xp),int(s.next),int(s.hero)])
		if int(s.effective)<int(s.rank):text[-1]+="；现在有效Lv%d"%int(s.effective)
	var budget=profession.record_budget(d.stats,d.ledger.events.size(),int(settings.batch_units))
	text.append("成长流水 %d/%d（余%d；已达10级后只采材料，不新增流水）"%[budget.used,Profession.MAX_EVENTS,budget.remaining])
	if profession.policy.enabled:
		if budget.insufficient:text.append("警告：按单次最大批量及现XP，双职业至Lv10至少仍需%d条，现容量不足。可调整本机XP/阈值；人物仍需到120级，少量采集可能需更多条。不追补旧经验。"%budget.needed)
		if budget.near:text.append("流水接近或已满：未满级严格模式无法再记新成长，兼容模式可继续只采材料；不会清除旧记录。")
	return ("严格职业门槛" if profession.policy.strict_tool_level else "本机兼容旧工具")+"　"+("成长已关闭" if not profession.policy.enabled else "新工作记职业") +"\n"+"\n".join(text)
func profession_tool(p:Dictionary,kind:String,req:int)->Dictionary:
	var c=Profession.family_prof(kind)
	if c=="":return {"ok":true,"notice":""}
	if profession_ready and not profession.fresh(false):return no("原职业资料发生变化，请重开工具窗口。")
	return profession.upgrade_notice(p,c,req)
func profession_uid(p:Dictionary,tool:String)->String:
	var f=Production.family(tool)
	var rec=p.get(Production.KEY,{}).get("families",{}).get(f,{})
	if rec.has("uid"):return str(rec.uid)
	return "legacy_"+tool if tool in ["811010","812010"] else ""
func upgrade_quote(p:Dictionary,kind:String,op:String)->Dictionary:
	var s=ledger(p)
	if s.is_empty() or not production_ready:return no("原生产工具升级谱/保管未核定。")
	var q=production.quote(p,kind,op,int(settings.price_divisor),cargo_total(s))
	if not q.ok or kind=="840":return q
	var check=profession_tool(p,kind,int(q.target_tool.req))
	if not check.ok:return no(check.message+"　严格选项不会让唯一工具不可逆升到暂不能使用的等级。")
	q.profession=check
	return q
func upgrade(p:Dictionary,q:Dictionary,now:int)->Dictionary:
	var s=ledger(p)
	if s.is_empty() or not production_ready or not fresh():return no("原采集源或实际货物变更，未升级。")
	var current=upgrade_quote(p,str(q.get("kind","")),str(q.get("op","")))
	if not current.ok or not Compare.same_data(q,current):return no("职业条件、旧工具、费用或档已变，未升级。")
	if q.get("kind")!="840" and profession_ready and not profession.fresh():return no("职业原资料已变，旧工具保留。")
	var offer=q.duplicate(true);offer.erase("profession")
	return production.apply(p,offer,cargo_total(s),now)
func fee(k:String)->int:return ceili(float(tools[k].price)/settings.price_divisor) if tools.has(k) else -1
func cargo_total(state:Dictionary)->int:
	var n=0
	for a in state.get("cargo",{}).values():n+=int(a)
	return n
func capacity(p:Dictionary)->int:
	var id=Production.hold(p,"840")
	if production_ready and production.rows.has(id):return int(production.rows[id].capacity)
	return CAPACITY if id=="840010" else 1
func duration(k:String,p:Dictionary={})->float:
	return ceili(float(raw[k].hp)/(tool_info(tool_for(k,p)).effect*settings.work_scale))*float(cooldown)/1000.
func buy(p:Dictionary,k:String)->Dictionary:
	var st=ledger(p)
	if st.is_empty() or not fresh() or not tools.has(k) or Production.hold(p,Production.family(k))!="":return no("该族工具已拥有或资料已变。")
	var cost=fee(k)
	if p.level<tools[k].req or p.gold<cost:return no("人物等级或银两不足。")
	var n=p.duplicate(true);n.gold-=cost;n.inventory[k]=1;n[KEY]=st
	if production_ready and not production.note_purchase(p,n,k,cost,int(settings.price_divisor),int(Time.get_unix_time_from_system())):return no("原工具唯一UID购买收据未通过，未支付。")
	return {"ok":true,"profile":n,"message":"已购 "+tools[k].name+"，扣本机银%d。"%cost}
func eligibility(p:Dictionary,k:String,site:String,now:int)->Dictionary:
	var st=ledger(p)
	if st.is_empty() or not raw.has(k) or site.is_empty() or now<int(st.get("last",0)):return no("资料、存档或本机时间不正确。")
	var tool=tool_for(k,p)
	# Existing one-tool local practice preserves its old basic hero floor in
	# compatibility mode. The actual profession requirement is checked by the
	# explicit strict option, never inferred from hero level.
	if p.inventory.get(tool,0)!=1 or p.level<tool_info(tool).req:return no("请先持有对应原铁镐/铁斧（旧兼容工作最低条件）。")
	var gate=profession.work_rule(p,Profession.MATERIAL[k],int(tool_info(tool).req),false)
	if not gate.ok:return no(gate.message)
	if int(st.until.get(site,0))>now:return no("此本机资源点仍在恢复。")
	var free=capacity(p)-cargo_total(st)
	if free<1:return no("原料装载已满。先运到加工点。")
	return {"ok":true,"units":mini(free,settings.batch_units)}
func gather(p:Dictionary,k:String,site:String,now:int)->Dictionary:
	var st=ledger(p);var e=eligibility(p,k,site,now)
	if not e.ok:return e
	if not fresh() or (p.has(Production.KEY) and (not production_ready or not production.fresh())):return no("原资源/工具/调参在工作期间变化；不发物。")
	if profession_ready and not profession.fresh():return no("工作期间原双职业来源或调参已改变，未发本次工作物料。")
	var n=p.duplicate(true)
	# Retain only still-effective cooldowns; elapsed old records cannot grant a second receipt.
	for x in st.until.keys():
		if int(st.until[x])<=now:st.until.erase(x)
	st.cargo[k]=int(st.cargo.get(k,0))+e.units;st.until[site]=now+settings.respawn_seconds;st.last=now;n[KEY]=st
	var info="原双职业资料未齐；此次本机兼容工作不记假职业。"
	if profession_ready:
		var id=tool_for(k,p)
		var record=profession.stage(p,n,k,site,e.units,now,id,profession_uid(p,id))
		if not record.ok and profession.policy.strict_tool_level:return no(record.message+" 未发本次工作物料。")
		info=str(record.message)
	return {"ok":true,"profile":n,"message":"已装入 %s %d单位原料；去另一处加工。%s"%[raw[k].name,e.units,(" "+info if info!="" else "")]}
func process_cargo(p:Dictionary,now:int,kind:int=0)->Dictionary:
	var st=ledger(p)
	if kind not in [0,1,2] or st.is_empty() or st.cargo.is_empty() or now<int(st.last) or not fresh() or (p.has(Production.KEY) and (not production_ready or not production.fresh())):return no("未装原料、时间异常或来源已变。")
	# Existing practice processor keeps the whole-cart mode. The two original
	# city specialists process only their own source family; no transfer of the
	# other cargo and no refining credit for anything left in the vehicle.
	var materials={}
	for k in st.cargo:
		if kind==0 or int(raw[k].kind)==kind:materials[k]=st.cargo[k]
	if materials.is_empty():return no("没有这位加工师负责的原料；原车载不变。")
	var n=p.duplicate(true)
	for k in materials:
		var id=raw[k].product;var total=int(n.inventory.get(id,0))+int(materials[k])
		if total>CAP:return no("该成品背包计数超限，原料保留。")
		n.inventory[id]=total
	var refined=Refine.record(p,n,materials,source)
	if not refined.ok:return no(refined.get("message","提纯原矿账未核，原料保留。"))
	for k in materials:st.cargo.erase(k)
	st.last=now;n[KEY]=st
	if ledger(n).is_empty():return no("加工候选车载账未核，保留原料。")
	return {"ok":true,"profile":n,"message":"加工完成：实际原品质1物料已写入背包，"+("车载清空。" if st.cargo.is_empty() else "其它原料仍留在车载。")}
func exchange(p:Dictionary,now:int)->Dictionary:
	var st=ledger(p)
	if st.is_empty() or now<int(st.last) or not fresh():return no("资料或存档已变。")
	if st.permit or p.inventory.get(PERMIT,0)!=0:return no("本机首份建造令已换。")
	if p.level<settings.permit_level:return no("人物未达到本机配置的建造令开放等级。")
	var ore=raw["121"].product;var wood=raw["200"].product;var count=int(settings.permit_units)
	if p.inventory.get(ore,0)<count or p.inventory.get(wood,0)<count:return no("需要 %d 品质1黄铜矿石和 %d 品质1杉木。"%[count,count])
	var n=p.duplicate(true)
	for k in [ore,wood]:
		n.inventory[k]-=count
		if n.inventory[k]==0:n.inventory.erase(k)
	n.inventory[PERMIT]=1;st.permit=true;st.last=now;n[KEY]=st
	return {"ok":true,"profile":n,"message":"已兑换原闲庭小居建造令。可到地图→本机房屋管理登记；原住宅内部仍待核验，本次不扣令。"}
