extends RefCounted
## Visual is resolved separately for each supported created avatar against explicit source.
const Look=preload("res://game/weapon_look_link.gd")
const Role=preload("res://game/role_creation.gd")
const DB=preload("res://runtime/content_db.gd")
const Reader=preload("res://units/c3_reader.gd")
const ID="420000"
const Custody=preload("res://game/iron_custody_orders.gd")
const School=preload("res://game/school_weapon.gd")
const Sword=preload("res://game/sword_source.gd")
const Train=preload("res://game/sword_training.gd")
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const RECEIPTS="singleplayer_sword_receipts_v1"
const KEY="singleplayer_right_hand"
const Policy=preload("res://game/iron_weapon_policy.gd")
const Mark=preload("res://game/addition_state.gd")
const LOCAL=Policy.LOCAL
var root=""
var record={}
var files=[]
var why=""
var quoted={}
var policy_fingerprint=""
var owner_profile:Dictionary={}
var policy={}
var item_id=ID
var entries:Dictionary={}
var members:Dictionary={}
var grade_members:Dictionary={}
var grade_proof=null
static func candidate_look(p:Dictionary)->int:
	var role=Role.get_role(p)
	if role.get("school_id",0)!=1:return 0
	return 1 if role.avatar=="player_0001" else (3 if role.avatar=="player_0003" else 0)
static func eligible(p:Dictionary)->bool:return candidate_look(p)!=0
static func number(v,low,high)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=low and v<=high
static func issued(p:Dictionary,id:String)->bool:
	var v=p.get(RECEIPTS,{})
	return id==ID or (Sword.item_id(id) and v is Dictionary and (number(v.get(id),1,1) or preload("res://game/premium_weapon_title.gd").issued(p,id)))
static func hand(p:Dictionary)->String:
	if School.eligible(p):return School.hand(p)
	var id=p.get(KEY,"")
	return id if id is String and (id=="" or issued(p,id)) else "invalid"
static func available_item(p:Dictionary,id:String=ID)->bool:
	if School.eligible(p):return School.available(p,id)
	return p.get("inventory") is Dictionary and number(p.inventory.get(id,0),1,999999) and issued(p,id)
static func recognized(p:Dictionary,id:String)->bool:return School.issued(p,id) if School.eligible(p) else (Sword.item_id(id) and issued(p,id))
static func fact_id(f:Dictionary)->String:return str(f.get("item_id",ID))

static func mode(p:Dictionary,facts:Dictionary)->String:
	if School.eligible(p):return School.mode(p,facts)
	if not eligible(p):return "demo"
	var id=fact_id(facts)
	return id if hand(p)==id and available_item(p,id) and facts.get("verified",false) and candidate_look(p)==facts.get("look",0) and number(p.get("level",0),int(facts.get("level",1)),9999) and Train.rank(p,facts.get("local_rules",{}))>=facts.get("required_skill",1) else ""
static func visual_mode(p:Dictionary,facts:Dictionary)->String:
	var result=mode(p,facts)
	if result in ["","demo"]:return result
	if School.eligible(p):return str(facts.get("visual",""))
	if result==ID:return result if candidate_look(p)==1 else "iron/3/"+str(facts.get("visual_id",""))
	return "sword/%d/%s/%s"%[candidate_look(p),result,str(facts.get("visual_id",""))]
# A real named role (and its companion) must not inherit the old display-team sword.
# Never changes the saved right hand or equipment rules; a missing proven mesh
# is not an empty saved slot. The transaction/battle gate still checks that state.
static func actor_visual(p:Dictionary,facts:Dictionary,avatar_id:String)->String:
	if not p.has("created_role"):return "demo"
	var role=Role.get_role(p)
	if role.is_empty() or role.get("avatar","")!=avatar_id or (not eligible(p) and not School.eligible(p)):return ""
	return visual_mode(p,facts)
func checked_appearance(base:String,p:Dictionary)->Dictionary:
	if not p.has("created_role"):return {"modes":{"player_0001":"demo","player_0003":"demo"},"ok":true,"message":""}
	var facts={};var state=_gate(true,"empty","")
	if School.eligible(p):
		var service=School.new()
		if School.hand(p)!="":service.load_catalog(base,p)
		state=service.equipped_state(p)
		if state.ok and state.code=="equipped":facts=service.facts_for(School.hand(p))
		var modes={}
		for id in Role.AVATARS:modes[id]=actor_visual(p,facts,id)
		return {"modes":modes,"ok":state.ok,"message":"" if state.ok else state.message}
	if p.has(KEY) and p.get(KEY)!="":
		# Only a known successfully worn item can generate model facts.
		if hand(p) not in ["","invalid"] and eligible(p):load_source(base,candidate_look(p),hand(p))
		state=equipped_state(p)
		if state.ok and state.code=="equipped":facts=record.duplicate(true)
	var modes={}
	for id in Role.AVATARS:modes[id]=actor_visual(p,facts,id)
	return {"modes":modes,"ok":state.ok,"message":"" if state.ok else state.message}
static func attack(a:int,p:Dictionary,facts:Dictionary,addition=null)->int:
	var active=mode(p,facts)
	if active in ["","demo"] or not Mark.usable(p,active,facts):return a
	var extra=addition.extra(p,active,"atk") if addition!=null else [0,0]
	return Policy.attack(a,int(facts.pct)+int(extra[0]),int(facts.flat)+int(extra[1]),facts.local_rules)
func fault(s:String)->bool:record={};files.clear();quoted={};owner_profile={};why=s;return false
func load_source(base:String,look:int=1,item:String=ID,cat:Dictionary={},proof=null)->bool:
	root=base;why="";record={};files=[];quoted={};owner_profile={};policy={};policy_fingerprint="";item_id=item
	if base=="":return fault("未选择原资料。")
	var cfg=Policy.load_settings()
	if not cfg.ok:return fault(cfg.message)
	policy=cfg.settings;policy_fingerprint=cfg.signature
	var db=DB.new();db.root_path=base;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if look not in [1,3]:return fault("仅核对已建蜀山角色的原体形。")
	if item!=ID:
		var reviewed=Sword.review(base,look,item,Sword.catalog(base) if cat.is_empty() else cat,proof)
		if not reviewed.ok:return fault(reviewed.message)
		record=reviewed.record;record.local_rules=policy.duplicate(true);files=reviewed.files
		return current(true) or fault("原剑资料在读取时发生改变。")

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
	var found=0;var durability={}
	for k in ["uAmountLimit","ucGem1","ucGem2"]:
		if header.count(k)==1:col[k]=header.find(k)
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32000:return fault("物品行超长。")
		if ln.get_slice("\t",col.uID)!=ID:continue
		var row=ln.split("\t");found+=1
		if row.size()!=header.size():return fault("铁剑条目不完整。")
		for k in must:
			if row[col[k]]!=must[k]:return fault("铁剑字段版本不同，未强用旧值："+k)
		for k in ["uAmountLimit","ucGem1","ucGem2"]:
			if col.has(k):durability[k]=row[col[k]]
	if found!=1:return fault("铁剑条目非唯一。")
	var mesh=Reader.layout(files[3][0]);var body=Reader.layout(files[5][0]);var idle=Reader.layout(files[6][0]);var atk=Reader.layout(files[7][0]);var slot=body.get("names",PackedStringArray()).find("v_r_weapon")
	if mesh.get("body",{}).is_empty() or slot<0:return fault("兵器实体或原右手挂点不可读。")
	var own=mesh.names.find("v_body");var bind=Reader.block_for(mesh,"v_body",own,0) if own>=0 else {}
	if bind.is_empty() or Reader.block_for(idle,"v_r_weapon",slot,bind.nb).is_empty() or Reader.block_for(atk,"v_r_weapon",slot,bind.nb).is_empty():return fault("待机/攻击的右手骨骼与来源不符。")
	var tex=Image.new();var bytes=FileAccess.get_file_as_bytes(files[4][0]);if bytes.size()<128 or bytes.slice(0,4).get_string_from_ascii()!="DDS " or bytes.decode_u32(12)>4096 or bytes.decode_u32(16)>4096 or tex.load_dds_from_buffer(bytes)!=OK:return fault("铁剑原贴图缺失或错误。")
	record={"item_id":ID,"verified":true,"look":look,"visual_id":visual,"name":must.szName,"price":int(must.uPrice),"level":int(must.usRequiredLevel),"required_skill":int(must.uReqWeaponSkillLev),"pct":int(must.unAttrPercentAdd_2),"flat":int(must.unAttrValueAdd_2),"local_rules":policy.duplicate(true)};record.merge(durability,true);return true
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
func load_catalog(base:String,look:int,proof=null,p:Dictionary={})->bool:
	entries={};members={};grade_members={};grade_proof=proof;root=base
	var cat=Sword.catalog(base)
	var ids:Array=cat.get("ids",[ID])
	for id in ids:
		var svc=get_script().new()
		var ok=svc.load_source(base,look,id,cat)
		var info:Dictionary=cat.get("rows",{}).get(id,{"name":"铁剑","item_id":ID,"price":31,"level":1,"required_skill":1,"pct":2,"flat":6}).duplicate(true)
		info["ready"]=ok;info["reason"]=svc.why
		entries[id]=info;members[id]=svc
	if grade_proof==null or grade_proof.root!=base or not grade_proof.current():
		grade_proof=load("res://game/weapon_grade_source.gd").new()
		if cat.get("ok",false):grade_proof.load_local(base,cat.rows)
	if grade_proof.current():
		for id in grade_proof.all_rows():
			if not Sword.item_id(id) or Sword.sword(id):continue
			# Lazy proof: absent explicit target mesh is not equivalent to its white predecessor.
			if issued(p,id):
				var g=grade_member(id,look,cat)
				if g!=null and g.current(false):
					var info=g.record.duplicate(true);info.ready=true;info.reason="";entries[id]=info;members[id]=g
	select_item(hand(p) if members.has(hand(p)) else ID)
	return not record.is_empty()
func grade_member(id:String,look:int=0,cat:Dictionary={}):
	if Sword.sword(id) or not Sword.item_id(id) or grade_proof==null or not grade_proof.current() or not grade_proof.has(id):return null
	if grade_members.has(id):return grade_members[id]
	var k=look if look!=0 else int(record.get("look",0));if k not in [1,3]:return null
	var svc=get_script().new();var ok=svc.load_source(root,k,id,cat,grade_proof)
	if not ok:return null
	grade_members[id]=svc
	return svc
func proven_member(id:String,deep:=false)->bool:
	var svc=members.get(id)
	if svc==null:svc=grade_member(id)
	return svc!=null and svc.current(deep)
func select_item(id:String)->bool:
	quoted={};owner_profile={}
	if not members.has(id):return false
	var s=members[id]
	item_id=id;root=s.root;record=s.record;files=s.files;why=s.why;policy=s.policy;policy_fingerprint=s.policy_fingerprint
	return true
func facts_for(id:String)->Dictionary:
	if not members.is_empty():
		var s=members.get(id)
		if s==null:s=grade_member(id)
		return s.record if s!=null and s.current(false) else {}
	return record if id==item_id and current(false) else {}
func equipped_state(p:Dictionary,deep:bool=true)->Dictionary:
	if not p.has(KEY) or (p[KEY] is String and p[KEY]==""):return _gate(true,"empty","未佩戴剑。")
	var id=hand(p)
	if id=="invalid":return _gate(false,"unknown_slot","存档的右手物品无法识别，不会自动清除。")
	if not eligible(p):return _gate(false,"role","存档记有剑，但不是当前可校验的蜀山人物。")
	if not available_item(p,id):return _gate(false,"inventory","存档记有剑，但背包没有有效的这件物品。")
	if not members.is_empty():
		var s=members.get(id)
		if s==null:s=grade_member(id)
		if s==null:return _gate(false,"source","保存的剑缺原品质/外形证据。")
		return s.equipped_state(p,deep)
	if record.is_empty() or item_id!=id:return _gate(false,"source","存档记有剑，但原资料或规则不可用："+why)
	if record.look!=candidate_look(p):return _gate(false,"look","核对的是其他体形，不可入战。")
	if not current(deep):return _gate(false,"stale","存档记有剑，但原资料或规则已变化，请重新读取。")
	if not number(p.get("level",0),int(record.level),9999):return _gate(false,"level","保存的剑等级要求未满足。")
	if Train.rank(p,record.local_rules)<int(record.required_skill):return _gate(false,"training","保存的剑当前熟练度条件不符。")
	return _gate(true,"equipped","已核实："+str(record.name)+"可用于这场战斗。")
func _can_clear(p:Dictionary)->bool:return eligible(p) and hand(p) not in ["","invalid"]
func check(p:Dictionary,op:String,active_ok:Variant=null)->Dictionary:
	if op=="wear" and preload("res://game/second_weapon_guard.gd").held(p,item_id):return blocked("先解除第二武器位，不能同一件占两槽。")
	if not eligible(p) or not p.get("inventory") is Dictionary or not number(p.get("gold"),0,1000000000) or not number(p.inventory.get(item_id,0),0,999999) or hand(p)=="invalid":return blocked("需已创建的蜀山人物及有效本机背包。")
	if not record.is_empty() and record.look!=candidate_look(p):return blocked("核对的是其他体形。")
	if not current():return blocked("原武器或商店证据失效，未改档。"+why)
	if op=="buy":
		if int(record.get("quality_rank",0))>0 or record.get("advanced",false):return blocked("此原武器只能改良或等级锻造取得，非货架售品。")
		if Custody.reserved(p,item_id):return blocked("此唯一剑在个人物仓，或物仓身份无法核对；请先取回。")
		if int(p.inventory.get(item_id,0))>0:return blocked("当前已持有；每种剑限购一把。")
		if item_id==ID and not Custody.can_issue(p):return blocked("现有铁剑实物、签发或保护记录待核，未收费或重发。")
		if item_id!=ID:
			if not p.get(RECEIPTS,{}) is Dictionary:return blocked("右手购买记录异常。")
			if not number(p.get("level",0),record.level,9999) or Train.rank(p,record.local_rules)<record.required_skill:return blocked("需 Lv.%d、剑熟练%d 才能购买。"%[record.level,record.required_skill])
			if hand(p)!="" and not (equipped_state(p).ok if active_ok==null else active_ok):return blocked("先恢复或确认卸下失效的已佩剑。")
		elif hand(p)!="":return blocked("当前已持有；请先卸下右手。")
		if p.gold<record.price:return blocked("银两不足，普通斗法可赚取。")
	elif op=="wear":
		if not Mark.usable(p,item_id,record):return blocked("武器耐久为零或来源未核，需先修复。")
		if not available_item(p,item_id) or hand(p)==item_id or not number(p.get("level",0),record.level,9999) or Train.rank(p,record.local_rules)<record.required_skill:return blocked("持有、等级、剑术熟练或当前佩戴条件不符。")
		if hand(p)!="" and not (equipped_state(p).ok if active_ok==null else active_ok):return blocked("旧右手记录失效，先恢复或确认清槽，不覆盖。")
	elif op=="remove":
		if hand(p)!=item_id:return blocked("未佩戴所选剑。")
	else:return blocked("未知操作。")
	return {"ok":true,"message":"可操作"}
func training_offer(p:Dictionary)->Dictionary:
	var tuning=Train.policy()
	if tuning.is_empty():return blocked("单机练剑规则不可读。")
	var old=hand(p);var f=facts_for(old)
	if old in ["","invalid"] or f.is_empty() or not equipped_state(p).ok:return blocked("请先装备本机确证的剑。")
	var rank=Train.rank(p,f.local_rules)
	if rank<1 or rank>=Scope.MAX_WEAPON_RANK:return blocked("当前练剑档异常、未具入门熟练或已达此柜台范围。")
	var next_id=""
	for id in entries:
		var e=entries[id]
		if int(e.get("quality_rank",0))==0 and e.required_skill==rank+1 and e.get("ready",false) and not facts_for(id).is_empty() and number(p.get("level",0),e.level,9999):next_id=id;break
	if next_id=="" and grade_proof!=null and grade_proof.current():
		for id in grade_proof.advanced_rows:
			var candidate=grade_proof.advanced_rows[id]
			if candidate.class=="420" and candidate.quality_rank==0 and candidate.required_skill==rank+1 and number(p.get("level",0),candidate.level,9999) and not facts_for(id).is_empty():next_id=id;break
	if next_id=="":return blocked("下一阶剑尚缺原映射/部件或人物等级未足，练剑暂不收费。")
	var wins=p.get("wins",0);var prev=0 if not p.has(Train.KEY) else int(p[Train.KEY].wins_used)
	var needed=int(tuning.new_ordinary_wins_per_rank);var cost=int(tuning.silver_per_current_rank)*rank
	if not number(wins,prev+needed,1000000000):return blocked("单机练剑：还需%d场新增普通胜场。"%maxi(0,prev+needed-int(wins)))
	if not number(p.get("gold"),cost,1000000000):return blocked("单机练剑需%d两。"%cost)
	return {"ok":true,"message":"单机练剑：消耗%d两及%d个未用普通胜场凭据，熟练%d→%d。非原作练度公式。"%[cost,needed,rank,rank+1],"cost":cost,"rank":rank+1,"used":prev+needed,"target":next_id,"policy":tuning}
func quote(p:Dictionary,op:String)->Dictionary:
	quoted={};owner_profile={}
	if op=="train":
		var t=training_offer(p)
		if t.ok:owner_profile=p;quoted={"op":op,"snapshot":p.duplicate(true),"offer":t}
		return t
	if op=="clear_invalid":
		var v=equipped_state(p)
		if not _can_clear(p) or v.ok:return blocked("不需要或不能用此方式清理该槽位。")
		owner_profile=p;quoted={"op":op,"snapshot":p.duplicate(true),"gate":v.code}
		return {"ok":true,"message":"只清除本机右手记录；不改背包或银两。"}
	var r=check(p,op)
	if r.ok:owner_profile=p;quoted={"op":op,"snapshot":p.duplicate(true),"id":item_id}
	return r
func commit(p:Dictionary,write:Callable)->Dictionary:
	var q=quoted;quoted={}
	if q.is_empty() or not is_same(p,owner_profile):return blocked("确认单已失效。")
	owner_profile={}
	if p!=q.snapshot or not write.is_valid():return blocked("资料、余额、背包或槽位已改变。")
	var after=p.duplicate(true);var message=""
	if q.op=="clear_invalid":
		var v=equipped_state(p)
		if not _can_clear(p) or v.ok or v.code!=q.gate:return blocked("装备状况已变化，请重新核对。")
		after[KEY]="";message="已清除本机右手记录；未补发、扣除或变卖物品。"
	elif q.op=="train":
		var next=training_offer(p)
		if not next.ok or next!=q.offer or not proven_member(next.target,true):return blocked("练剑条件或原资料已变化，未收费。")
		after.gold-=next.cost;after[Train.KEY]={"rank":next.rank,"wins_used":next.used};message="单机剑熟练提升至%d。"%next.rank
	else:
		var valid=check(p,q.op)
		if not valid.ok:return valid
		if item_id!=q.id or not current(true):return blocked("原武器资料已改变。")
		if q.op=="buy":
			after.gold-=int(record.price);after.inventory[item_id]=1
			if item_id==ID:
				if not Custody.stamp_paid(p,after,int(record.price)):return blocked("铁剑付款与唯一实物未能一同核验，未改档。")
			else:
				var receipts=after.get(RECEIPTS,{}).duplicate(true);receipts[item_id]=1;after[RECEIPTS]=receipts
			message="已购"+str(record.name)+"，尚未佩戴。"
		elif q.op=="wear":after[KEY]=item_id;message=str(record.name)+"已挂入主角右手；旧剑仍在背包。"
		else:after[KEY]="";message="已卸下"+str(record.name)+"，仍在背包。"
	var saved=write.call(after)
	if not saved is Dictionary or saved.get("ok",false)!=true:return blocked("保存失败；银两、物品和佩戴未改变。")
	p.assign(after);return {"ok":true,"message":message}
