extends RefCounted
## Visual is resolved separately for each supported created avatar against explicit source.
const Look=preload("res://game/weapon_look_link.gd")
const Role=preload("res://game/role_creation.gd")
const DB=preload("res://runtime/content_db.gd")
const Reader=preload("res://units/c3_reader.gd")
const ID="420000"
const KEY="singleplayer_right_hand"
const Policy=preload("res://game/iron_weapon_policy.gd")
const LOCAL=Policy.LOCAL
var root=""
var record={}
var files=[]
var why=""
var quoted={}
var policy_fingerprint=""
var owner_profile:Dictionary={}
var policy={}
static func candidate_look(p:Dictionary)->int:
	var role=Role.get_role(p)
	if role.get("school_id",0)!=1:return 0
	return 1 if role.avatar=="player_0001" else (3 if role.avatar=="player_0003" else 0)
static func eligible(p:Dictionary)->bool:return candidate_look(p)!=0
static func number(v,low,high)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=low and v<=high
static func hand(p:Dictionary)->String:return str(p.get(KEY,"")) if p.get(KEY,"") in ["",ID] else "invalid"
static func available_item(p:Dictionary)->bool:return p.get("inventory") is Dictionary and number(p.inventory.get(ID,0),1,999999)
static func mode(p:Dictionary,facts:Dictionary)->String:
	if not eligible(p):return "demo"
	return ID if hand(p)==ID and available_item(p) and facts.get("verified",false) and candidate_look(p)==facts.get("look",0) and number(p.get("level",0),int(facts.get("level",1)),9999) and facts.get("local_rules",{}).get("initial_sword_skill",0)>=facts.get("required_skill",1) else ""
static func visual_mode(p:Dictionary,facts:Dictionary)->String:
	var result=mode(p,facts)
	if result!=ID or candidate_look(p)==1:return result
	return "iron/3/"+str(facts.get("visual_id",""))
# A real named role (and its companion) must not inherit the old display-team sword.
# Never changes the saved right hand or equipment rules; a missing proven mesh
# is not an empty saved slot. The transaction/battle gate still checks that state.
static func actor_visual(p:Dictionary,facts:Dictionary,avatar_id:String)->String:
	if not p.has("created_role"):return "demo"
	var role=Role.get_role(p)
	if role.is_empty() or role.get("avatar","")!=avatar_id or not eligible(p):return ""
	return visual_mode(p,facts)
func checked_appearance(base:String,p:Dictionary)->Dictionary:
	if not p.has("created_role"):return {"modes":{"player_0001":"demo","player_0003":"demo"},"ok":true,"message":""}
	var facts={};var state=_gate(true,"empty","")
	if p.has(KEY) and p.get(KEY)!="":
		# Only a known successfully worn item can generate model facts.
		if p.get(KEY)==ID and eligible(p):load_source(base,candidate_look(p))
		state=equipped_state(p)
		if state.ok and state.code=="equipped":facts=record.duplicate(true)
	var modes={}
	for id in Role.AVATARS:modes[id]=actor_visual(p,facts,id)
	return {"modes":modes,"ok":state.ok,"message":"" if state.ok else state.message}
static func attack(a:int,p:Dictionary,facts:Dictionary)->int:
	if mode(p,facts)!=ID:return a
	return Policy.attack(a,int(facts.pct),int(facts.flat),facts.local_rules)
func fault(s:String)->bool:record={};files.clear();quoted={};owner_profile={};why=s;return false
func load_source(base:String,look:int=1)->bool:
	root=base;why="";record={};files=[];quoted={};owner_profile={};policy={};policy_fingerprint=""
	if base=="":return fault("未选择原资料。")
	var cfg=Policy.load_settings()
	if not cfg.ok:return fault(cfg.message)
	policy=cfg.settings;policy_fingerprint=cfg.signature
	var db=DB.new();db.root_path=base;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if look not in [1,3]:return fault("仅核对已建蜀山角色的原体形。")
	var link=Look.look_up(Look.file_map(db),ID,look)
	if not link.ok:return fault(link.message)
	var visual:String=link.id
	if look==1 and visual!=ID:return fault("体形1的已有来源约定不同，拒绝使用旧版参数。")
	var prefix="c3/%04d/420/"%look
	var wanted=["ini/shop.dat","ini/weaponadjustbylook.ini","ini/sdb_tsv/ItemType.tsv","c3/weapon/"+visual+".c3","c3/weapon/"+visual+".dds","c3/body/100%d000100.c3"%look,prefix+"100.c3",prefix+"401.c3"]
	if look==3:wanted.append_array(["ini/RoleCreateSel.dat","ini/RoleDIYLook.dat"])
	for rel in wanted:
		var path=db._safe_file(Array(rel.split("/")))
		var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if not f or f.get_length()==0 or f.get_length()>[2097152,1048576,67108864,8388608,8388608,8388608,8388608,8388608,1048576,1048576][files.size()]:return fault("未找到可核实的原文件："+rel)
		files.append([path,FileAccess.get_modified_time(path),f.get_length(),FileAccess.get_sha256(path),rel])
	var s=db._decode(FileAccess.get_file_as_bytes(files[0][0]),false).replace("\r","")
	if s.count("\n[Shop1]\n")!=1:return fault("武器店段缺失或重复。")
	var store=s.split("\n[Shop1]\n")[1].split("\n[")[0].split("\n")
	for k in ["ID=2","Name=武器商","Type=1","ItemAmount=56","Item7=420000"]:
		var matches=0
		for line in store:
			if line.begins_with(k.split("=")[0]+"="):matches+=1
		if matches!=1 or store.count(k)!=1:return fault("原武器商货位或身份不符。")
	if Look.look_up(Look.file_map(db),ID,look).get("id","")!=visual:return fault("来源外观已发生变化。")
	if look==3:
		var sel=db._decode(FileAccess.get_file_as_bytes(files[8][0]),false)
		var shape=db._decode(FileAccess.get_file_as_bytes(files[9][0]),false)
		if not Look.section_value(sel,"[0]","1","3") or not Look.section_value(shape,"[@3]","sex","1"):return fault("人物原选角或体形字段不符，未使用此挂接。")
	var f=FileAccess.open(files[2][0],FileAccess.READ);var header=f.get_line().strip_edges().trim_prefix("\uFEFF").split("\t");var col={}
	var must={"uID":ID,"szName":"铁剑","strTypeDesc":"剑","ucRequiredProfession":"1","usRequiredLevel":"1","ucRequiredSex":"0","uReqWeaponSkillLev":"1","uPrice":"31","unAttrPercentAdd_2":"2","unAttrValueAdd_2":"6"}
	for k in ["uIDAction","unReqStatus","unMonopoly","uEmoneyPrice","uGodBillPrice","unArenaTLPrice","uIntegralPrice","unMedalPrice","unContributionPrice","unExploitPrice"]:must[k]="0"
	for k in must:
		if header.count(k)!=1:return fault("武器物品列缺失或重复："+k)
		col[k]=header.find(k)
	var found=0
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32000:return fault("物品行超长。")
		if ln.get_slice("\t",col.uID)!=ID:continue
		var row=ln.split("\t");found+=1
		if row.size()!=header.size():return fault("铁剑条目不完整。")
		for k in must:
			if row[col[k]]!=must[k]:return fault("铁剑字段版本不同，未强用旧值："+k)
	if found!=1:return fault("铁剑条目非唯一。")
	var mesh=Reader.layout(files[3][0]);var body=Reader.layout(files[5][0]);var idle=Reader.layout(files[6][0]);var atk=Reader.layout(files[7][0]);var slot=body.get("names",PackedStringArray()).find("v_r_weapon")
	if mesh.get("body",{}).is_empty() or slot<0:return fault("兵器实体或原右手挂点不可读。")
	var own=mesh.names.find("v_body");var bind=Reader.block_for(mesh,"v_body",own,0) if own>=0 else {}
	if bind.is_empty() or Reader.block_for(idle,"v_r_weapon",slot,bind.nb).is_empty() or Reader.block_for(atk,"v_r_weapon",slot,bind.nb).is_empty():return fault("待机/攻击的右手骨骼与来源不符。")
	var tex=Image.new();var bytes=FileAccess.get_file_as_bytes(files[4][0]);if bytes.size()<128 or bytes.slice(0,4).get_string_from_ascii()!="DDS " or bytes.decode_u32(12)>4096 or bytes.decode_u32(16)>4096 or tex.load_dds_from_buffer(bytes)!=OK:return fault("铁剑原贴图缺失或错误。")
	record={"verified":true,"look":look,"visual_id":visual,"name":must.szName,"price":int(must.uPrice),"level":int(must.usRequiredLevel),"required_skill":int(must.uReqWeaponSkillLev),"pct":int(must.unAttrPercentAdd_2),"flat":int(must.unAttrValueAdd_2),"local_rules":policy.duplicate(true)};return true
func current(deep:=false)->bool:
	if record.is_empty() or root=="":return false
	if Policy.signature()!=policy_fingerprint:return false
	var db=DB.new();db.root_path=root
	for x in files:
		var p=db._safe_file(Array(str(x[4]).split("/")))
		if p=="" or p!=x[0] or FileAccess.get_modified_time(p)!=x[1]:return false
		var f=FileAccess.open(p,FileAccess.READ)
		if not f or f.get_length()!=x[2] or (deep and FileAccess.get_sha256(p)!=x[3]):return false
	return true
func blocked(s:String)->Dictionary:return {"ok":false,"message":s}
func _gate(ok:bool,code:String,message:String)->Dictionary:
	return {"ok":ok,"code":code,"message":message}
func equipped_state(p:Dictionary,deep:bool=true)->Dictionary:
	# An empty slot does not depend on weapon-specific tables. Never conflate a
	# saved-but-inactive weapon with an intentional empty slot on entry to combat.
	if not p.has(KEY) or (p[KEY] is String and p[KEY]==""):return _gate(true,"empty","未佩戴铁剑。")
	if not (p[KEY] is String) or p[KEY]!=ID:return _gate(false,"unknown_slot","存档的右手物品无法识别，不会自动清除。")
	if not eligible(p):return _gate(false,"role","存档记有铁剑，但不是当前可校验的蜀山人物。")
	if not available_item(p):return _gate(false,"inventory","存档记有铁剑，但背包没有有效的这件物品。")
	if record.is_empty():return _gate(false,"source","存档记有铁剑，但原资料或规则不可用："+why)
	if record.look!=candidate_look(p):return _gate(false,"look","核对的是其他体形，不可入战。")
	if not current(deep):return _gate(false,"stale","存档记有铁剑，但原资料或规则已变化，请重新读取。")
	if not number(p.get("level",0),int(record.level),9999):return _gate(false,"level","存档记有铁剑，但人物等级不符合条件。")
	if int(record.local_rules.initial_sword_skill)<int(record.required_skill):return _gate(false,"training","存档记有铁剑，但当前本机入门剑术条件不符。")
	return _gate(true,"equipped","已核实：铁剑可用于这场战斗。")
func _can_clear(p:Dictionary)->bool:
	# Clear only this known local slot, never a foreign role/future unknown ID;
	# no repair of inventory (including invalid or missing items) or other fields.
	return eligible(p) and hand(p)==ID
func check(p:Dictionary,op:String)->Dictionary:
	if not eligible(p) or not p.get("inventory") is Dictionary or not number(p.get("gold"),0,1000000000) or not number(p.inventory.get(ID,0),0,999999) or hand(p)=="invalid":return blocked("需已创建的蜀山人物及有效本机背包。")
	if not record.is_empty() and record.look!=candidate_look(p):return blocked("核对的是其他体形。")
	if not current():return blocked("原武器或商店证据失效，未改档。"+why)
	if op=="buy":
		if available_item(p) or hand(p)!="":return blocked("当前已持有；本机每人限购一把。")
		if p.gold<record.price:return blocked("银两不足，普通斗法可赚取。")
	elif op=="wear":
		if not available_item(p) or hand(p)!="" or not number(p.get("level",0),record.level,9999) or record.local_rules.initial_sword_skill<record.required_skill:return blocked("持有、等级、入门剑术或当前槽位条件不符。")
	elif op=="remove":
		if hand(p)!=ID:return blocked("没有已佩戴的铁剑。")
	else:return blocked("未知操作。")
	return {"ok":true,"message":"可操作"}
func quote(p:Dictionary,op:String)->Dictionary:
	quoted={};owner_profile={}
	if op=="clear_invalid":
		var v=equipped_state(p)
		if not _can_clear(p) or v.ok:return blocked("不需要或不能用此方式清理该槽位。")
		owner_profile=p;quoted={"op":op,"snapshot":p.duplicate(true),"gate":v.code}
		return {"ok":true,"message":"只清除本机右手记录；不改背包或银两。"}
	var r=check(p,op)
	if r.ok:owner_profile=p;quoted={"op":op,"gold":int(p.gold),"count":int(p.inventory.get(ID,0)),"hand":hand(p)}
	return r
func commit(p:Dictionary,write:Callable)->Dictionary:
	var q=quoted;quoted={}
	if q.is_empty() or not is_same(p,owner_profile):return blocked("确认单已失效。")
	owner_profile={}
	if q.op=="clear_invalid":
		var v=equipped_state(p)
		if not _can_clear(p) or v.ok or v.code!=q.gate or p!=q.snapshot or not write.is_valid():return blocked("装备状况已变化，请重新核对。")
		var next=p.duplicate(true);next[KEY]=""
		var result=write.call(next)
		if not result is Dictionary or result.get("ok",false)!=true:return blocked("保存失败；右手记录未变。")
		p[KEY]="";return {"ok":true,"message":"已清除本机右手记录；未补发、扣除或变卖物品。"}
	var valid=check(p,q.op)
	if not valid.ok:return valid
	if not current(true) or not write.is_valid() or p.gold!=q.gold or int(p.inventory.get(ID,0))!=q.count or hand(p)!=q.hand:return blocked("资料、余额、背包或槽位已改变。")
	var after=p.duplicate(true)
	if q.op=="buy":after.gold-=int(record.price);after.inventory[ID]=1
	else:after[KEY]=ID if q.op=="wear" else ""
	var saved=write.call(after)
	if not saved is Dictionary or saved.get("ok",false)!=true:return blocked("保存失败；银两、物品和佩戴未改变。")
	p.gold=after.gold;p.inventory=after.inventory
	if after.has(KEY):p[KEY]=after[KEY]
	return {"ok":true,"message":{"buy":"已购铁剑，尚未佩戴。","wear":"铁剑已挂入主角右手。","remove":"已卸下铁剑，仍在背包。"}[q.op]}
