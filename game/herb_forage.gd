extends "res://game/wild_drill.gd"
## Original herb domains and species are distinct from ordinary practice areas.
## Collection quantities, silver fee and respawn ledger are offline choices, never server drops.
const Alchemy=preload("res://game/alchemy.gd")
const ROLE=preload("res://game/role_creation.gd")
const HARVEST="user://herb_forage.local.json"
const HARVEST_POLICY="res://rules/herb_forage.json"
const KEY="singleplayer_herb_forage"
const HERB_MONSTER="201300"
var gather_rules:Dictionary={}
var alchemy=Alchemy.new()
var material:String=""
var native_site:=false
var spot:String=""
var authorized={}
var settled=false
var office=preload("res://game/office_transaction_bonus.gd").new()
var output_cache={}
var output_cache_at=-1000
var output_cache_profile=0
static func config()->Dictionary:
	var data=JSON.parse_string(FileAccess.get_file_as_string(HARVEST_POLICY))
	if not data is Dictionary or data.get("schema")!="kx.herb-forage/1":return {}
	var ud=DirAccess.open("user://")
	if ud==null or ud.is_link(HARVEST.get_file()) or ud.dir_exists(HARVEST.get_file()):return {}
	if FileAccess.file_exists(HARVEST):
		var f=FileAccess.open(HARVEST,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if k not in ["enabled","allow_practice","fee","cooldown_seconds","daily_limit"]:return {}
			data[k]=v[k]
	for k in ["enabled","allow_practice"]:
		if not data.get(k) is bool:return {}
	for rec in [["fee",1,1000000],["cooldown_seconds",30,86400],["daily_limit",1,32]]:
		if not ROLE._exact_int(data.get(rec[0]),rec[1],rec[2]):return {}
		data[rec[0]]=int(data[rec[0]])
	return data
func _source_herb_sites(w,here:Vector2i)->Array:
	var place_file=Reader.new();place_file.open(root_path)
	var loc=place_file.locate("ini/MapDestination.ini")
	if not sites.domain_map.size() or loc=="" or FileAccess.get_size(loc)>8388608:return []
	var dfile=place_file.locate("ini/MapDesType.ini")
	if dfile=="" or FileAccess.get_size(dfile)>8388608:return []
	var c=preload("res://runtime/content_db.gd").new()
	c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var b=FileAccess.get_file_as_bytes(dfile)
	var dt=c._decode(b,c._utf8_probe(b))
	var exact=0
	for line in dt.split("\n",false):
		if line.strip_edges().begins_with("12="):exact+=1 if line.strip_edges()=="12=练级点" else 100
	if exact!=1:return []
	var domain=bound_domain
	if domain=="":
		var count=0
		for n in sites.domain_map:
			if sites.domain_map[n]==map_id:domain=n;count+=1
		if count!=1:return []
	if sites.domain_map.get(domain)!=map_id:return []
	b=FileAccess.get_file_as_bytes(loc)
	var out=[];var seen={}
	for s in sites._sections(c._decode(b,c._utf8_probe(b))):
		if s.invalid or s.name!="草药区" or s.get("mapid","")!=domain or s.get("type","")!="12" or s.get("npcid","")!="0" or s.get("mark","") not in ["草药区","草药区。"]:continue
		var pp=str(s.get("pos","")).split(",")
		if pp.size()!=2 or not pp[0].is_valid_int() or not pp[1].is_valid_int():continue
		var pt=Vector2i(int(pp[0]),int(pp[1]))
		if pt.x<0 or pt.y<0 or pt.x>=8192 or pt.y>=8192:continue
		if seen.has(pt):seen[pt]=false;continue
		seen[pt]=true
	for pt in seen:
		if seen[pt]:out.append({"name":"原草药区","cell":pt,"domain":domain,"reachable":w.is_reachable_cell(pt)})
	out.sort_custom(func(a,b):return a.cell.distance_squared_to(here)<b.cell.distance_squared_to(here))
	return out
func _practice_point(w)->Vector2i:
	var state=w.state();var start=Vector2i(state.spawn[0],state.spawn[1])
	if not w.is_reachable_cell(start):return Vector2i(-1,-1)
	var q=[start];var seen={start:0};var cells=[];var pos=0
	while pos<q.size():
		var pt:Vector2i=q[pos];pos+=1
		if seen[pt]>=3 and [pt.x,pt.y]!=state.get("portal",[]) and [pt.x,pt.y]!=state.get("quest_cell",[]):cells.append(pt)
		if seen[pt]>=8:continue
		for d in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			var v=pt+d
			if not seen.has(v) and w.is_reachable_cell(v):seen[v]=seen[pt]+1;q.append(v)
	if cells.size()<Alchemy.LEGACY_HERBS.size():return Vector2i(-1,-1)
	var used=[]
	for i in Alchemy.LEGACY_HERBS.size():used.append(cells[i*int(cells.size()/Alchemy.LEGACY_HERBS.size())])
	if material in Alchemy.LEGACY_HERBS:return used[Alchemy.LEGACY_HERBS.find(material)]
	var extras=Alchemy.HERBS.keys().filter(func(k):return k not in Alchemy.LEGACY_HERBS)
	var free=cells.filter(func(c):return c not in used)
	var index=extras.find(material)
	return free[index] if index>=0 and index<free.size() else Vector2i(-1,-1)
func begin_harvest(src:String,extra:String,w,profile:Dictionary,ingredient:String)->bool:
	map_id=w.state().map;root_path=src;extra_path=extra;bound_domain=w.state().get("known_travel_domain","");serial=int(profile.get("wins",0))
	material=ingredient;gather_rules=config()
	if gather_rules.is_empty() or not gather_rules.enabled or not Alchemy.HERBS.has(material):return stop("采药外勤已关闭、规则无效，或非已校验药材。")
	var verify=alchemy.load_local(src)
	if not verify.ok:return stop(str(verify.message))
	var gate=alchemy.herb_gate(profile,ingredient)
	if not gate.ok:return stop(gate.message)
	policy={"local_walk_steps":5,"candidate_limit":96}
	var r=Reader.new();r.open(src,extra)
	if not r.valid_stem(map_id) or map_id not in r.ids() or not w.state().external or w.state().tour:return stop("采药仅在资源完整的正式地图开放。")
	probe=Audit.new();probe.begin(r,map_id)
	if probe.phase=="failed":return stop(probe.why)
	sites.scan(src)
	var pos=w.state().cell
	var options=_source_herb_sites(w,Vector2i(pos[0],pos[1]))
	if not options.is_empty():
		for p in options:
			if p.reachable:
				native_site=true;site=p
				spot="native/"+str(p.domain)+"/%d,%d"%[p.cell.x,p.cell.y];break
		if not native_site:return stop("原草药区存在，但尚无可达坐标；不替换成其他原区。")
	else:
		if not gather_rules.allow_practice:return stop("此图没有可证原草药区；单机补足已关闭。")
		var pt=_practice_point(w)
		if pt.x<0:return stop("本机采药练习缺该原料独立可达采点；可在丹房委托。")
		site={"name":"本机外勤采点","cell":pt,"domain":""}
		spot="practice/"+map_id+"/"+material
	phase="terrain";return true
func _exact_herb_monster()->bool:
	var path=pool._codec._safe_file(["ini","monstertype.ini"])
	if path=="" or FileAccess.get_size(path)>8388608:return false
	var b=FileAccess.get_file_as_bytes(path);var text=pool._codec._decode(b,pool._codec._utf8_probe(b))
	var count=0
	for line in text.split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()>0 and a[0]=="10081":count+=1 if a.size()>=3 and a[1]=="草药怪" and a[2]==HERB_MONSTER else 100
	return count==1
func step():
	if phase in ["terrain","index"]:
		super.step()
		if native_site and phase=="models":
			if not pool.source_types.has(HERB_MONSTER) or str(pool.source_types[HERB_MONSTER].name)!="草药怪" or not _exact_herb_monster():
				stop("原草药怪键不一致，拒绝替身。");return
			var look=pool.source_types[HERB_MONSTER].look
			if not pool.local_groups.has(look) or not pool.local_groups[look].reasons.is_empty() or not HERB_MONSTER in pool.local_groups[look].eligible or not pool.enqueue(look):
				stop("此原草药区缺草药怪真实模型/动作，未开战。");return
			order=[{"look":look,"id":HERB_MONSTER}]
		return
	if phase!="models":return
	if not native_site:super.step();return
	if pool.phase=="verify":pool.step(5);return
	if not pool.rows.has(HERB_MONSTER):stop("草药怪贴图或动作不齐；不拿他种怪冒充。");return
	ids=[HERB_MONSTER,HERB_MONSTER];looks=[order[0].look];phase="ready"
func sealed_source()->bool:
	if not alchemy.ready(true) or config()!=gather_rules or not sites.unchanged(root_path) or not probe.unchanged():return false
	var r=Reader.new();r.open(root_path,extra_path)
	for k in verified_tables:
		var p=r.locate("ini/"+k)
		if p=="" or FileAccess.get_sha256(p)!=verified_tables[k]:return false
	for look in looks:
		if not pool.source_current(look):return false
	return true
func current(src:String,extra:String,id:String)->bool:
	if phase!="ready" or src!=root_path or extra!=extra_path or id!=map_id or not sealed_source():return stop("原地图、原方、怪物资料或本机采药规则已改变。")
	return true
func _no(msg:String)->Dictionary:return {"ok":false,"message":msg}
func _office_output(p:Dictionary,force:bool)->Dictionary:
	# This panel checks readiness per frame; expensive native file hashes and
	# individual journal projection are refreshed at most twice a second for
	# display. Actual authorization and settlement always revalidate.
	var stamp=hash(p);var tick=Time.get_ticks_msec()
	if not force and not output_cache.is_empty() and stamp==output_cache_profile and tick-output_cache_at<500:return output_cache
	output_cache=office.forage(root_path,p,material,alchemy);output_cache_profile=stamp;output_cache_at=tick
	return output_cache
func check_harvest(p:Dictionary,now:int=-1,force:bool=false)->Dictionary:
	if now<0:now=int(Time.get_unix_time_from_system())
	if gather_rules.is_empty() or not gather_rules.enabled or spot.is_empty() or not alchemy.valid(p) or ROLE.get_role(p).is_empty() or not Alchemy.HERBS.has(material):return _no("正式人物、采药规则或背包状态不齐。")
	var gate=alchemy.herb_gate(p,material,false)
	if not gate.ok:return gate
	if int(p.gold)<gather_rules.fee:return _no("胜后支付%d两；请先准备银两。"%gather_rules.fee)
	var output=_office_output(p,force)
	if int(p.inventory.get(output.id,0))>=99:return _no("本次实际取得药材已达99份外勤上限。")
	var ledger=p.get(KEY,{"version":1,"sites":{},"recent":[],"last_receipt":""})
	if not ledger is Dictionary or ledger.size()!=4 or not ROLE._exact_int(ledger.get("version"),1,1) or not ledger.get("sites") is Dictionary or not ledger.get("recent") is Array or ledger.sites.size()>4096 or ledger.recent.size()>32 or not ledger.get("last_receipt") is String or ledger.last_receipt.length()>160:return _no("采药记录格式有误，未变更存档。")
	var recent=[]
	for t in ledger.recent:
		if not ROLE._exact_int(t,1,4102444800) or int(t)>now:return _no("本机时间早于采药记录；等待时间正常，不重置用量。")
		if int(t)>now-86400:recent.append(int(t))
	if recent.size()>=gather_rules.daily_limit:return _no("最近24小时的外勤已达%d次上限。"%gather_rules.daily_limit)
	var stamps={}
	var held=0
	for k in ledger.sites:
		var t=ledger.sites[k]
		if not k is String or k.length()>160 or not ROLE._exact_int(t,1,4102444800) or int(t)>now:return _no("采点记录或系统时间异常。")
		if now-int(t)<86400:stamps[k]=int(t)
		if k==spot:held=int(t)
	if held>0 and now-held<gather_rules.cooldown_seconds:return _no("此采点尚需 %d 秒恢复。"%(gather_rules.cooldown_seconds-(now-held)))
	return {"ok":true,"ledger":{"version":1,"sites":stamps,"recent":recent,"last_receipt":ledger.last_receipt},"message":"胜后%d两，取%s（%s）×1。%s"%[gather_rules.fee,Alchemy.HERBS[output.id],output.id,output.get("note","")],"output":output}
func authorize(p:Dictionary)->bool:
	var r=check_harvest(p,-1,true)
	if not r.ok:why=r.message;return false
	authorized={"role":ROLE.get_role(p).duplicate(true),"spot":spot,"material":material,"output":r.output}
	return true
func make_battle(book,profile:Dictionary,sim,seed_:int,src:String,extra:String,id:String,entry_environment:Dictionary={})->Dictionary:
	if authorized.is_empty() or authorized.role!=ROLE.get_role(profile) or authorized.spot!=spot or authorized.material!=material:return _no("请在选定采点亲自确认。")
	var r=super.make_battle(book,profile,sim,seed_,src,extra,id,entry_environment)
	if r.ok:
		authorized.battle_id=sim.snapshot().battle_id
		r.label="采药外勤 · "+site.name
	return r
func stage_harvest(p:Dictionary,snap:Dictionary)->Dictionary:
	if settled or phase!="consumed" or authorized.is_empty() or authorized.role!=ROLE.get_role(p) or snap.get("result")!="win" or authorized.get("battle_id","")=="" or snap.get("battle_id")!=authorized.battle_id or not sealed_source():return _no("未完成此场外勤，已结算或源资料已更换。")
	var clock=int(Time.get_unix_time_from_system())
	var r=check_harvest(p,clock,true)
	if not r.ok:return r
	if r.ledger.last_receipt==snap.battle_id:return _no("此场采药已领取。")
	if r.output!=authorized.output:return _no("百草任职、品质配置或原方已变，本次不扣银或发材料。")
	var after=p.duplicate(true)
	var obtained=str(r.output.id)
	after.gold=int(after.gold)-gather_rules.fee;after.inventory[obtained]=int(after.inventory.get(obtained,0))+1
	var ledger=r.ledger;ledger.sites[spot]=clock;ledger.recent.append(clock);ledger.last_receipt=snap.battle_id;after[KEY]=ledger
	return {"ok":true,"profile":after,"message":"已获%s×1，付%d两；采点冷却%d秒。"%[Alchemy.HERBS[obtained],gather_rules.fee,gather_rules.cooldown_seconds]}
