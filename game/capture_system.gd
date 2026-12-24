extends RefCounted
## Guide-based capture/cage/deployment loop; only the explicit local training encounter is authorized here.
const Custody=preload("res://game/mature_egg_custody.gd")
const PATH="res://rules/capture_policy.json"
var birth_issuer
var egg_catalog
var cfg:Dictionary={}
var error:=""
var _session:Dictionary={}
var _bound:Dictionary={}
var _rng:=RandomNumberGenerator.new()
var _issued:=0
var _defer_empty:=false
func _init(path:String=PATH):
	var f=FileAccess.open(path,FileAccess.READ)
	var c=JSON.parse_string(f.get_as_text()) if f!=null else null
	if not _config_ok(c):
		error="捕兽配置无效，未改动存档";return
	cfg=c;_rng.randomize()
func _uint(v,max_value:int=100000000)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v)) and int(v)>=0 and int(v)<=max_value
func _config_ok(c)->bool:
	if not c is Dictionary or c.get("schema")!="kx.capture/1" or not c.get("local") is Dictionary or not c.get("guide") is Dictionary:return false
	var l:Dictionary=c.local;var g:Dictionary=c.guide
	if not _uint(g.get("loyalty_min"),100) or not _uint(g.get("deploy_level_lead_max"),200):return false
	for k in ["min_hero_level","fee_silver","base_bp","weaken_bonus_bp","max_weakens","cage_capacity","pet_capacity","field_slots","legacy_loyalty"]:
		if not _uint(l.get(k)):return false
	if l.base_bp>10000 or l.weaken_bonus_bp>10000 or l.max_weakens>50 or l.field_slots!=2 or l.cage_capacity<1 or l.pet_capacity<1 or l.legacy_loyalty>100:return false
	var pet=l.get("pet")
	if not pet is Dictionary or not pet.get("attrs") is Dictionary:return false
	for k in ["name","type_id","avatar"]:
		if not pet.get(k) is String or pet[k].is_empty():return false
	for k in ["level","loyalty","total_stars"]:
		if not _uint(pet.get(k)):return false
	if pet.level<1 or pet.loyalty>100:return false
	for k in ["hp","atk","def","spd"]:
		if not _uint(pet.attrs.get(k)) or pet.attrs[k]<1:return false
	return true
func _r(ok:bool,code:String,text:String,changed:bool=false)->Dictionary:
	return {"ok":ok,"code":code,"message":text,"changed":changed}
func _valid(p:Dictionary)->bool:
	if cfg.is_empty() or not p.get("pets") is Dictionary or (p.has("capture") and not p.capture is Dictionary) or (not p.has("capture") and not _defer_empty):return false
	if not _uint(p.get("gold")) or not _uint(p.get("level")) or p.get("level")<1:return false
	var s:Dictionary=ledger(p)
	if s.get("version")!=1 or not _uint(s.get("serial")) or not s.get("cages") is Dictionary:return false
	for k in s.cages:
		var cage=s.cages[k]
		if not k is String or not cage is Dictionary or not cage.get("pet") is Dictionary or not cage.get("battle_id") is String:return false
		var pet:Dictionary=cage.pet
		if not pet.get("name") is String or not pet.get("type_id") is String or not pet.get("avatar") is String or not pet.get("attrs") is Dictionary:return false
		for stat in ["hp","atk","def","spd"]:
			if not _uint(pet.attrs.get(stat)):return false
		for stat in ["level","loyalty","total_stars"]:
			if not _uint(pet.get(stat)):return false
		if pet.level<1 or pet.loyalty>100:return false
	for id in p.pets:
		var pet=p.pets[id]
		if not pet is Dictionary or not pet.get("deployed") is bool or not _uint(pet.get("level")) or pet.level<1:return false
		if pet.has("loyalty") and not _uint(pet.loyalty,100):return false
	return true
func ledger(p:Dictionary)->Dictionary:
	return p.get("capture",{"version":1,"serial":0,"cages":{}})
func attach_profile(p:Dictionary,initialize:bool=true)->Dictionary:
	_session={};_bound={};_defer_empty=not initialize
	if cfg.is_empty():return _r(false,"config",error)
	var fresh:=not p.has("capture")
	var copy:Dictionary=p.duplicate(true)
	if fresh:copy.capture={"version":1,"serial":0,"cages":{}}
	if not _valid(copy):return _r(false,"save","捕兽档或原角色数据异常，未覆盖。")
	if fresh and initialize:p.capture=copy.capture
	_bound=p
	return _r(true,"attached","已接入本地捕兽档。",fresh and initialize)
func _ok(p:Dictionary)->bool:return is_same(p,_bound) and _valid(p)
func _not_ready()->Dictionary:return _r(false,"profile","角色未接入，或捕兽数据不兼容。")

## Explicit adventure saves earn pets from the world or incubation rather than this demo.
## No marker preserves old/experience behavior. Unknown explicit modes fail closed.
static func training_awards_allowed(p:Dictionary)->bool:
	var r=p.get("created_role",{})
	return r is Dictionary and (not r.has("opening_mode") or r.get("opening_mode")=="experience")
func _training_disabled()->Dictionary:return _r(false,"adventure","普通冒险不通过教学演练发宠；请到南门普通斗法捕捉、竹林安抚，或购蛋孵化。")
func begin_training(p:Dictionary)->Dictionary:
	if not training_awards_allowed(p):return _training_disabled()
	if not _ok(p):return _not_ready()
	if not _session.is_empty() and _session.result=="":return _r(false,"active","请先结束当前演练。")
	if int(p.level)<int(cfg.local.min_hero_level):return _r(false,"level","未达到本地演练等级。")
	_issued+=1
	_session={"ok":true,"mode":"training_capture","battle_id":"cap-%s-%s-%s"%[Time.get_ticks_usec(),get_instance_id(),_issued],"round":1,"actor":"hero1","target":"wild","result":"","weakens":0,"name":cfg.local.pet.name,"type_id":cfg.local.pet.type_id,"avatar":cfg.local.pet.avatar,"label":cfg.local.label}
	return _session.duplicate(true)
func training_state()->Dictionary:return _session.duplicate(true)
func capture_preview(p:Dictionary,snapshot:Dictionary,target_id:String)->Dictionary:
	if not training_awards_allowed(p):return _training_disabled()
	if not _ok(p):return _not_ready()
	if snapshot.get("mode")!="training_capture":return _r(false,"unverified","普通遭遇的捕获资格未获证实，本模式不允许抓取。")
	if _session.is_empty() or snapshot.get("battle_id")!=_session.battle_id or snapshot.get("round")!=_session.round:return _r(false,"stale","不是当前演练回合。")
	if _session.result!="" or _session.actor!="hero1" or snapshot.get("actor")!="hero1":return _r(false,"turn","只能在未结算的人物回合捕捉。")
	if target_id!="wild":return _r(false,"target","所选目标不是本地演练的许可目标；不可捕捉。")
	if int(p.level)<int(cfg.local.min_hero_level):return _r(false,"level","等级不足。")
	if int(p.gold)<int(cfg.local.fee_silver):return _r(false,"fee","银两不足，未计次。")
	var space=cage_room(p);if not space.ok:return _r(false,"cage_full",space.message)
	var r:=_r(true,"eligible","仅此原创演练允许捕捉。")
	r.chance_bp=mini(10000,int(cfg.local.base_bp)+int(_session.weakens)*int(cfg.local.weaken_bonus_bp));r.fee=int(cfg.local.fee_silver);r.type_id=cfg.local.pet.type_id
	return r
func attempt(p:Dictionary,snapshot:Dictionary,target_id:String,roll:int=-1)->Dictionary:
	var v:=capture_preview(p,snapshot,target_id)
	if not v.ok:return v
	if roll< -1 or roll>=10000:return _r(false,"roll","测试注入的随机数越界，未扣费。")
	var sample:=_rng.randi_range(0,9999) if roll== -1 else roll
	p.gold=int(p.gold)-int(v.fee)
	_session.round+=1
	if sample>=int(v.chance_bp):
		var miss:=_r(true,"miss","幻兽挣脱了，可再尝试。",int(v.fee)>0)
		miss.success=false;miss.chance_bp=v.chance_bp;miss.spent=v.fee;return miss
	if not p.has("capture"):p.capture=ledger(p)
	var n:int=int(p.capture.serial)
	var id:=""
	while true:
		n+=1;id="captured_%d"%n
		if not p.capture.cages.has(id) and not p.pets.has(id):break
	var sample_pet:Dictionary=cfg.local.pet.duplicate(true)
	if birth_issuer!=null:birth_issuer.issue(p,sample_pet,id,"training",_session.battle_id)
	p.capture.cages[id]={"pet":sample_pet,"battle_id":_session.battle_id}
	p.capture.serial=n;_session.result="caught"
	var yes:=_r(true,"caught","捕捉成功，"+str(sample_pet.name)+"已入牢笼；使用牢笼后才加入幻兽名单。",true)
	yes.success=true;yes.cage_id=id;yes.chance_bp=v.chance_bp;yes.spent=v.fee
	return yes
func training_turn(p:Dictionary,action:String,roll:int=-1)->Dictionary:
	if not training_awards_allowed(p):return _training_disabled()
	if not _ok(p):return _not_ready()
	if _session.is_empty() or _session.result!="":return _r(false,"ended","演练未开启或已结束。")
	match action:
		"capture":return attempt(p,_session.duplicate(true),"wild",roll)
		"weaken":
			if _session.weakens>=cfg.local.max_weakens:return _r(false,"limit","演练目标已充分疲惫。")
			_session.weakens+=1;_session.round+=1
			return _r(true,"weakened","放缓它的动作，本地演练成功率提高。")
		"leave":
			_session.result="leave";return _r(true,"left","已退出演练，未得到新幻兽。")
	return _r(false,"action","未知的演练动作。")
func cages(p:Dictionary)->Array:
	var out:Array=[]
	if _ok(p):
		var rows=ledger(p).cages
		for id in rows:
			var a:Dictionary=rows[id].pet.duplicate(true);a.id=id;out.append(a)
	return out
func carry_view(p:Dictionary)->Dictionary:
	if cfg.is_empty():return {"ok":false,"message":"随身容量配置无效。"}
	return preload("res://game/pet_roster_space.gd").inspect(p,int(cfg.local.pet_capacity))
func cage_space(p:Dictionary)->Dictionary:return preload("res://game/capture_cage_space.gd").inspect(p,int(cfg.local.cage_capacity))
func cage_room(p:Dictionary)->Dictionary:return preload("res://game/capture_cage_space.gd").room(p,int(cfg.local.cage_capacity))
func carry_room(p:Dictionary)->Dictionary:
	if cfg.is_empty():return {"ok":false,"message":"随身容量配置无效。"}
	return preload("res://game/pet_roster_space.gd").room(p,int(cfg.local.pet_capacity))
func release_preview(p:Dictionary,id:String)->Dictionary:
	if not _ok(p):return _not_ready()
	if not ledger(p).cages.has(id):return _r(false,"no_cage","此牢笼不存在或已经取出。")
	var room_=carry_room(p)
	if not room_.ok:return _r(false,"party_full" if room_.get("full",false) else "space",Custody.full_message(Custody.occupied(p),int(room_.limit),true) if room_.get("full",false) else str(room_.message)+" 本笼保留。")
	var c:Dictionary=p.capture.cages[id].pet;var uid=""
	if c.get("origin")=="local_school_park":
		var Park=load("res://game/school_park_state.gd")
		if Park==null or not Park.owns(p,c,id):return _r(false,"custody","后山原生宠日票/UID/入笼纪录未核；不改其出生或释放。")
	if c.has("birth6"):
		var born=c.birth6
		if not born is Dictionary or not born.get("uid") is String or born.uid.strip_edges()=="" or born.uid.length()>160:return _r(false,"custody","原个体记录不完整，原笼保留，不重造 UID。")
		uid=born.uid
	var why=Custody.conflict(p,id,uid,"cage",id)
	if why!="":return _r(false,"collision",why+" 本笼保留。")
	return _r(true,"can_release","可从笼中放入储备名册。")
func release_cage(p:Dictionary,id:String)->Dictionary:
	var v=release_preview(p,id)
	if not v.ok:return v
	var pet:Dictionary=p.capture.cages[id].pet.duplicate(true)
	pet.deployed=false;pet.xp=0
	var b=pet.get("birth6");var a=b.get("acquired") if b is Dictionary else null
	var born_wild=pet.get("origin")=="ordinary_local" and a is Dictionary and a.get("route")=="ordinary_local" and a.get("receipt")==p.capture.cages[id].battle_id and a.get("type_id")==pet.get("type_id")
	if pet.get("origin")!="local_school_park" and not born_wild and (pet.get("origin")!="bamboo_field_contract" or not a is Dictionary or a.get("route")!="bamboo_field_contract"):
		if pet.get("origin","")!="local_taming_contract" or pet.get("taming_contract","")!=str(pet.get("type_id","")):pet.origin="local_capture_training"
	p.pets[id]=pet;p.capture.cages.erase(id)
	if birth_issuer!=null:preload("res://game/pet_journal.gd").released(p,id,birth_issuer.ledger)
	var r:=_r(true,"released","已从笼中取出"+pet.name+"，当前未出征。",true);r.pet_id=id
	return r

func roster(p:Dictionary)->Array:
	var rows:Array=[]
	if not _ok(p):return rows
	for key in p.pets:
		var row:Dictionary=p.pets[key].duplicate(true);row.id=str(key);row.loyalty=int(row.get("loyalty",cfg.local.legacy_loyalty));rows.append(row)
	return rows
static func formation(p:Dictionary)->Dictionary:
	# Stable seat keys for presentation. Old M1 pet1/pet2 keep their seats.
	var occupied:Dictionary={};var reserve:Array=[]
	var pets=p.get("pets",{})
	if not pets is Dictionary:return {}
	for id in pets:
		var raw=pets[id]
		if not raw is Dictionary or raw.get("deployed",false)!=true:continue
		var row:Dictionary=raw.duplicate(true);row.id=str(id)
		var proposed:String=str(raw.get("field_slot",id if id in ["pet1","pet2"] else ""))
		if proposed in ["pet1","pet2"] and not occupied.has(proposed):row.field_slot=proposed;occupied[proposed]=row
		else:reserve.append(row)
	reserve.sort_custom(func(a,b):return str(a.id)<str(b.id))
	for k in ["pet1","pet2"]:
		if not occupied.has(k) and not reserve.is_empty():
			var row:Dictionary=reserve.pop_front();row.field_slot=k;occupied[k]=row
	return occupied
func field_party(p:Dictionary)->Array:
	if not _ok(p):return []
	var rows:Array=[];var seats:=formation(p)
	for k in ["pet1","pet2"]:
		if seats.has(k):rows.append(seats[k])
	return rows
func deploy_preview(p:Dictionary,id:String)->Dictionary:
	if not _ok(p):return _not_ready()
	if not p.pets.has(id):return _r(false,"no_pet","此幻兽不在名单。")
	var pet:Dictionary=p.pets[id]
	if pet.deployed:return _r(false,"already_deployed","此幻兽已经出征。")
	if pet.get("origin")=="original_quest_6133" and (egg_catalog==null or load("res://game/cultivation_fox_reward.gd").combat_pet(p,pet,egg_catalog.ledger).is_empty()):return _r(false,"source","本人原6133实领狐的个体/原主体/动作未核，保留原宠，不借其他身体。")
	if pet.get("origin")=="local_ascension_monkey" and (egg_catalog==null or preload("res://game/ascension_monkey_reward.gd").combat_pet(p,pet,egg_catalog.ledger).is_empty()):return _r(false,"source","当前本机真实飞升领取、孙悟空出生或个人源不符；原宠保留，不借身体。")
	if pet.get("origin")=="local_egg_hatch":
		if egg_catalog!=null and egg_catalog.ledger!=null:
			var packs=load("res://game/egg_package.gd").source(egg_catalog.root_path,egg_catalog.ledger)
			var fact=packs.facts.get(packs.egg_for_type(str(pet.type_id)),{})
			if fact.get("reviewed_reserve_only",false):return _r(false,"riding_reserve","本机已核坐骑储备；原骑乘/特殊出征机制未齐，不作普通战宠。")
		if egg_catalog==null or egg_catalog.combat_pet(pet).is_empty():return _r(false,"source","新生宠的原物种、绑定或原动作暂无法核验；保留个体，可重新扫描本机资源。")
	if int(pet.level)-int(p.level)>int(cfg.guide.deploy_level_lead_max):return _r(false,"level","幻兽等级高过主人超过%d级，不能出征。"%int(cfg.guide.deploy_level_lead_max))
	if int(pet.get("loyalty",cfg.local.legacy_loyalty))<int(cfg.guide.loyalty_min):return _r(false,"loyalty","忠诚不足%d，不能出征。"%int(cfg.guide.loyalty_min))
	if field_party(p).size()>=int(cfg.local.field_slots):return _r(false,"slots","单机出征位已满，先召回一只。")
	return _r(true,"can_deploy","可出征。")
func deploy(p:Dictionary,id:String)->Dictionary:
	var r:=deploy_preview(p,id)
	if not r.ok:return r
	var occupied:=formation(p)
	p.pets[id].field_slot="pet2" if occupied.has("pet1") else "pet1"
	p.pets[id].deployed=true;p.pets[id].erase("relief_deputy");p.pets[id].erase("relief_first_echelon")
	return _r(true,"deployed","已出征："+str(p.pets[id].get("name",id)),true)
func recall(p:Dictionary,id:String)->Dictionary:
	if not _ok(p):return _not_ready()
	if not p.pets.has(id) or not p.pets[id].deployed:return _r(false,"not_deployed","此幻兽没有出征。")
	p.pets[id].deployed=false;p.pets[id].erase("field_slot")
	return _r(true,"recalled","已召回："+str(p.pets[id].get("name",id)),true)

# Persist a candidate before publishing the changed profile. Retry after a write failure keeps
# the same session, roll and receipt. Use the original bound profile in standalone/legacy harnesses.
func transact(p:Dictionary,op:String,args:Array,writer:Callable)->Dictionary:
	if not _ok(p):return _not_ready()
	if not op in ["training_turn","release_cage","deploy","recall"]:return _r(false,"action","不支持的捕兽操作。")
	if not writer.is_valid():return callv(op,[p]+args)
	var candidate=p.duplicate(true);var prior=_session.duplicate(true);var rand_before=_rng.state
	_bound=candidate;var r:Dictionary=callv(op,[candidate]+args);_bound=p
	if not r.get("changed",false):return r
	var written=writer.call(candidate)
	if not written is Dictionary or not written.get("ok",false):
		_session=prior;_rng.state=rand_before
		return _r(false,"disk","保存失败，牢笼、幻兽、银两及本回合均未变；可以重试。")
	p.clear();p.merge(candidate,true);r.persisted=true
	return r
