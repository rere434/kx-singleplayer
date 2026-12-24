extends RefCounted
## One verified egg; one local incubator. No server exchange, online rewards or re-rolling.
const Cap=preload("res://game/capture_system.gd")
const Role=preload("res://game/role_creation.gd")
const Acq=preload("res://game/pet_acquisition.gd")
const Index=preload("res://game/egg_catalog.gd")
const Packs=preload("res://game/egg_package.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Codec=preload("res://runtime/content_db.gd")
const KEY="egg_hatch"
const Custody=preload("res://game/mature_egg_custody.gd")
const SPEC="100110"
const EGG="10100110"
const NAME="海狮"
const LOOK="monster_400"
const POLICY="res://rules/hatch_policy.json"
const OVER="user://egg_hatch.local.json"
const MAX_TIME=4102444800
var cfg={}
var breeder_cfg:Dictionary={}
var profile:Dictionary={}
var ledger
var writer:Callable
var clock:Callable
var evidence={}
var error=""
var index
var native
var native_only=false
var selected=SPEC
var selection_reason=""
var panel_loading=false
var panel_root=""
var panel_default=false
var deferred_ui=false

static func no(s:String,code:String="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
static func uint(v,hi:int,lo:int=0)->bool:return Role._exact_int(v,lo,hi)
static func valid_cfg(d)->bool:
	if not d is Dictionary or d.size()<7 or d.size()>9 or d.get("schema")!="kx.egg-hatch/1" or not d.get("enabled") is bool or not uint(d.get("price_silver"),1000000,1) or not uint(d.get("seconds"),86400*30,1) or not uint(d.get("first_level"),20,1) or not uint(d.get("loyalty"),100,20):return false
	for k in d:
		if k not in ["schema","enabled","price_silver","seconds","first_level","loyalty","base","allowed_species","admission"]:return false
	if d.get("admission","allowlist") not in ["auto_verified","allowlist"]:return false
	var supported=d.get("allowed_species",[SPEC]);if not supported is Array or supported.size()>128:return false
	var seen=[]
	for sid in supported:
		if not Index.digits(sid,8) or sid in seen or str(int(sid))!=sid:return false
		seen.append(sid)
	var b=d.get("base")
	if not b is Dictionary or b.size()!=5:return false
	for k in ["hp","mp","atk","def","agi"]:
		if not uint(b.get(k),400 if k=="mp" else 5000,1):return false
	return true
static func overlay_cfg(base,patch)->Dictionary:
	if not valid_cfg(base) or not patch is Dictionary:return {}
	var d=base.duplicate(true)
	for k in patch:
		if k not in ["enabled","price_silver","seconds","first_level","loyalty","base","allowed_species","admission"]:return {}
		d[k]=patch[k]
	# Older explicit overrides must keep their restrictive meaning after upgrading.
	if patch.has("allowed_species") and not patch.has("admission"):d.admission="allowlist"
	return d if valid_cfg(d) else {}
static func rules()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(POLICY));var patch={}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		patch=JSON.parse_string(f.get_as_text())
	return overlay_cfg(d,patch)
static func auto_policy(d:Dictionary)->bool:return not d.is_empty() and d.get("enabled",false) and d.get("admission","allowlist")=="auto_verified"
static func allowed_ids(d:Dictionary)->Array:return d.get("allowed_species",[SPEC]).duplicate() if not d.is_empty() and d.get("enabled",false) else []
static func apply_index_policy(i,d:Dictionary)->void:i.set_admission(allowed_ids(d),auto_policy(d))
func setup(root:String,p:Dictionary,births,sink:Callable,local_clock:Callable=Callable(),shared_index=null,ui_deferred:bool=false)->bool:
	panel_loading=false;panel_root=root;deferred_ui=ui_deferred;panel_default=false;breeder_cfg=Breeder.rules()
	profile=p;ledger=births;native=null;native_only=false;writer=sink;clock=local_clock;cfg=rules();evidence={};index=null;selected="";error="";selection_reason=""
	if not writer.is_valid() or not valid_save(p) or Role.get_role(p).is_empty():error="只支持已正式建角、可原子保存的有效本地存档。";return false
	if ledger==null or ledger.root_path!=root or ledger.version!="5670" or p.get("pet_individual_schema")!=ledger.SCHEMA:error="缺少可信物种/六维来源；不购买伪造蛋。";return false
	index=shared_index if shared_index!=null else Index.new()
	if p.has(Packs.KEY) or p.has(Packs.DIRECT_KEY) or p.has(Packs.Heart.KEY):native=Packs.source(root,ledger)
	panel_default=ui_deferred and job().is_empty()
	var allowed=allowed_ids(cfg)
	if ui_deferred and index.panel_pending():return _start_panel_index()
	if index.root_path!=root or index.ledger!=ledger or index.phase in ["new","error"] or (ui_deferred and index.phase!="ready"):
		if ui_deferred:return _start_panel_index()
		if not index.begin(root,ledger,allowed,true,auto_policy(cfg)):
			error=index.error
			return _fallback_held()
	else:apply_index_policy(index,cfg)
	var j=job();selected=str(j.pet.type_id) if not j.is_empty() else ""
	if selected=="":
		var first=_first_choice(ui_deferred);selected=str(first.get("type_id",""))
	if selected!="":select_species(selected,ui_deferred)
	else:selection_reason="暂无通过当前源证据及购蛋策略的物种。"
	return true
func _start_panel_index()->bool:
	native_only=false;evidence={};error="";selection_reason="正在核对本机原表及原动作…"
	panel_loading=index.panel_start(panel_root,ledger,allowed_ids(cfg),auto_policy(cfg),_panel_preferred())
	if not panel_loading:error="后台资料核对无法启动，请重新检查。"
	return panel_loading
func owned_rows()->Array:
	return native.held(profile) if native!=null else []
func choice_detail(sid:String)->Dictionary:
	if native!=null:
		var j=job();var e=native.egg_for_type(sid)
		if e!="" and (int(profile.get("inventory",{}).get(e,0))>0 or (not j.is_empty() and j.pet.type_id==sid and j.has("held"))):
			return native.facts.get(e,{}).duplicate(true)
	return index.detail(sid) if index!=null else {}
func _first_choice(defer:bool)->Dictionary:
	var held=owned_rows()
	return held[0] if not held.is_empty() else ({} if native_only else (index.first_candidate() if defer else index.first_usable()))
# A real held original native egg does not need unrelated silver-purchase
# workshop tables or any model. A missing body still blocks battle admission.
func _fallback_held()->bool:
	if native==null or native.ledger(profile).is_empty():return false
	var j=job()
	if not j.is_empty():
		if not j.has("held"):return false
		selected=str(j.pet.type_id)
	else:
		var rows=owned_rows()
		if rows.is_empty():return false
		selected=str(rows[0].type_id)
	native_only=true;error=""
	return select_species(selected,true)
func _panel_preferred()->String:
	var j=job()
	return str(j.pet.type_id) if not j.is_empty() else selected
func rescan_panel()->bool:
	if index==null or ledger==null or panel_loading:return false
	cfg=rules()
	if native!=null:native=Packs.source(panel_root,ledger,true)
	return _start_panel_index()
func poll_panel()->bool:
	if not panel_loading or index.panel_waiting():return false
	var current=rules()
	var outcome=index.panel_poll(panel_root,ledger,allowed_ids(current),auto_policy(current),_panel_preferred())
	if outcome=="pending":return false
	cfg=current;panel_loading=false
	if outcome=="stale":
		_start_panel_index();return not panel_loading
	if outcome!="ready":
		error=index.error if outcome=="error" else "原资料核对未完成。"
		evidence={};_fallback_held();return true
	var preferred=_panel_preferred()
	selected=preferred if preferred!="" and (not panel_default or not job().is_empty()) else str(_first_choice(true).get("type_id",""))
	if selected!="":select_species(selected,true)
	else:selection_reason="暂无通过当前源证据及购蛋策略的物种。"
	return true
func refresh_panel_selection()->void:
	if panel_loading or index==null:return
	if panel_default and job().is_empty():
		selected=str(_first_choice(true).get("type_id",""))
	if selected!="":select_species(selected,true)
	else:evidence={};selection_reason="暂无通过当前源证据及购蛋策略的物种。"
func select_species(sid:String,defer_model:bool=false)->bool:
	evidence={};selected=sid;selection_reason=""
	if index==null or panel_loading:return false
	var j=job()
	if not j.is_empty() and j.pet.type_id!=sid:selection_reason="已有另一枚孵化中的蛋。";return false
	var r=choice_detail(sid)
	if r.get("held_native",false):
		evidence={"species":sid,"item":r.egg,"name":r.name,"avatar":r.avatar,"skill":"","skill_mode":"none","sha256":r.fingerprint,"allowed":true,"held_native":true};selection_reason=r.reason;return true
	if native_only:selection_reason="独立原持蛋可用；缺普通购蛋源表，不接受新的银两购买。";return false
	if not defer_model:r=index.ensure(sid)
	if defer_model and r.get("state","")=="pending_model":
		index.verify(sid);index.pool.prioritize(str(r.look))
	if r.is_empty():selection_reason="该物种没有可靠蛋物品连接。";return false
	selection_reason=r.reason
	if r.state not in ["ready","not_allowed"]:return false
	evidence={"species":sid,"item":r.egg,"name":r.name,"avatar":r.avatar,"skill":r.skill,"skill_mode":r.skill_mode,"sha256":r.fingerprint,"allowed":r.state=="ready"};return true
func rescan()->bool:
	# Adding missing files can be recognized without a new checkout; changed species
	# source rows still have to match the ledger loaded by the normal resource scan.
	if index==null or ledger==null:return false
	cfg=rules()
	var allowed=allowed_ids(cfg)
	var root=index.root_path
	if native!=null:native=Packs.source(root,ledger,true)
	native_only=false
	if not index.begin(root,ledger,allowed,true,auto_policy(cfg)):
		error=index.error;evidence={}
		return _fallback_held()
	error=""
	var j=job()
	if not j.is_empty():selected=str(j.pet.type_id)
	elif selected=="":
		var first=_first_choice(false);selected=str(first.get("type_id",""))
	if selected=="":evidence={};selection_reason="暂无通过当前源证据及购蛋策略的物种。";return false
	return select_species(selected)
func now()->int:
	var t=clock.call() if clock.is_valid() else floori(Time.get_unix_time_from_system())
	return int(t) if uint(t,MAX_TIME,1) else 0
static func valid_save(p:Dictionary)->bool:
	if not p.get("pets") is Dictionary or not uint(p.get("gold"),100000000):return false
	if not p.has(KEY):return true
	var d=p[KEY]
	if not d is Dictionary or d.size()!=3 or d.get("version")!=1 or not uint(d.get("serial"),100000000) or not d.get("job") is Dictionary:return false
	var j=d.job
	if j.is_empty():return true
	if j.size() not in [6,7] or not uint(d.serial,100000000,1) or j.get("id")!="hatched_"+str(int(d.serial)) or not uint(j.get("started"),MAX_TIME,1) or not uint(j.get("due"),MAX_TIME,1) or int(j.due)<=int(j.started) or int(j.due)-int(j.started)>86400*30 or not uint(j.get("paid"),1000000,0) or not j.get("fingerprint") is String or str(j.fingerprint).length()!=64 or not j.get("pet") is Dictionary or p.pets.has(j.id):return false
	if not valid_pet(j.pet,j.id):return false
	if j.has("held"):
		var acq=j.pet.birth6.acquired;var known=Packs.egg_for(str(j.pet.type_id))
		if j.size()!=7 or j.paid!=0 or j.held!=true or acq.get("native_held")!=true:return false
		if str(acq.egg_item_id)==Packs.Crystal.EGG:
			var proof=Packs.Crystal.witness(p,acq.egg_item_id,int(d.serial))
			return str(j.pet.type_id)==Packs.Crystal.SPEC and proof.length()==64 and acq.get("ordinary_crystal_receipt")==proof
		var box=Packs.GoldEgg.box_for_egg(str(acq.egg_item_id))
		if box!="":
			var coin=Packs.GoldEgg.hatch_witness(p,acq.egg_item_id,int(d.serial))
			return Packs.City.ROUTES[box][0]==str(j.pet.type_id) and coin.length()==64 and coin==acq.get("city_coin_receipt")
		if known!="":return known==acq.egg_item_id
		# Shape-only cold test for dynamic types. Claim still rechecks all
		# original fields and current local item/receipt/birth binding via receipt_valid.
		var owned=p.get(Packs.KEY);var direct=p.get(Packs.DIRECT_KEY)
		if not owned is Dictionary or not owned.get("receipts") is Dictionary or not direct is Dictionary or not direct.get("receipts") is Dictionary:return false
		var receipt=owned.receipts.get(str(int(d.serial)),{})
		return receipt is Dictionary and receipt.get("uid")==j.pet.birth6.uid and receipt.get("egg")==acq.egg_item_id and receipt.get("binding")==acq.egg_binding and direct.receipts.values().any(func(r):return r is Dictionary and r.get("id")==acq.egg_item_id)
	return j.size()==6 and j.paid>=1 and not j.pet.birth6.acquired.has("native_held")
static func valid_pet(p:Dictionary,id:String)->bool:
	if not p.get("name") is String or str(p.name).is_empty() or not Index.digits(p.get("type_id"),8) or not p.get("avatar") is String or not str(p.avatar).begins_with("monster_") or not Index.digits(str(p.avatar).trim_prefix("monster_"),4) or p.get("origin")!="local_egg_hatch" or not uint(p.get("level"),20,1) or not uint(p.get("loyalty"),100,20) or p.get("deployed")!=false or p.get("total_stars")!=0 or p.get("xp")!=0 or not uint(p.get("contract_mp"),500,1) or not p.get("attrs") is Dictionary or p.attrs.size()!=4:return false
	for k in ["hp","atk","def","spd"]:
		if not uint(p.attrs.get(k),1000000,1):return false
	var b=p.get("birth6")
	if not b is Dictionary or not b.get("acquired") is Dictionary:return false
	var a=b.acquired
	return a.get("route")=="local_egg_hatch" and Index.digits(a.get("egg_item_id"),9) and a.get("type_id")==p.type_id and a.get("avatar")==p.avatar and a.get("receipt")=="egg:"+id and b.get("type_id")==p.type_id and ((a.has("egg_binding") and a.egg_binding is String and a.egg_binding.length()==64) or (not a.has("egg_binding") and p.type_id==SPEC and a.egg_item_id==EGG and p.avatar==LOOK))
func state()->Dictionary:
	if not valid_save(profile):return {}
	return profile.get(KEY,{"version":1,"serial":0,"job":{}})
func quote()->Dictionary:
	var d=state()
	if panel_loading:return no("本机资料核对中；未购买。","loading")
	if d.is_empty() or not error.is_empty() or evidence.is_empty():return no(error if error!="" else (selection_reason if selection_reason!="" else "存档或实际物种资料不兼容。"),"source")
	var t=now();if t==0:return no("本机时钟异常；未消耗。","clock")
	if not d.job.is_empty():return no("孵化槽已有一枚蛋。","busy")
	if cfg.is_empty() or not cfg.enabled:return no("本机购蛋规则已禁用或无效。","config")
	var held=bool(evidence.get("held_native",false))
	if not held and (not evidence.get("allowed",false) or not index.permitted(selected) or index.detail(selected).get("state","")!="ready"):return no("当前物种不符合本机购蛋策略或可用研习路径。","allow")
	var adjusted=Breeder.duration(profile,int(cfg.seconds),breeder_cfg)
	if not adjusted.ok:return no(adjusted.message,"config")
	if next_serial(profile)<1 or t+int(adjusted.seconds)>MAX_TIME:return no("孵化序号或时间超限。")
	if held:
		if native==null or native.ledger(profile).is_empty() or int(profile.inventory.get(evidence.item,0))<1:return no("持蛋来源或数量未核。","source")
		var cap=Cap.new();var copy=profile.duplicate(true)
		if not cap.attach_profile(copy).ok:return no("档案异常；未消耗蛋。","full")
		var room_=cap.carry_room(copy)
		if not room_.ok:return no(str(room_.message)+" 未消耗蛋。","full")
		return {"ok":true,"message":"确认孵化消耗实物蛋一枚，不再扣银。","price":0,"seconds":int(adjusted.seconds),"species":selected,"binding":evidence.sha256,"payment":"held_egg","count":int(profile.inventory[evidence.item]),"serial":next_serial(profile)-1}
	if int(profile.gold)<int(cfg.price_silver):return no("银两不足。","gold")
	return {"ok":true,"message":"确认购蛋后进入本地孵化槽。","price":int(cfg.price_silver),"seconds":int(adjusted.seconds),"species":selected,"binding":evidence.sha256}
func job()->Dictionary:
	return state().get("job",{}).duplicate(true)
func remaining()->int:
	var j=job();var t=now()
	# Clock rollback never yields negative time/early claim; real time is deliberately local.
	return maxi(0,int(j.due)-t) if not j.is_empty() and t>0 else -1
func can_claim()->Dictionary:
	if panel_loading:return no("本机原件正在核对，已购蛋会保留。","loading")
	var j=job()
	if j.is_empty():return no("没有待领取的蛋。","empty")
	if not error.is_empty() or ledger==null or index==null or not ledger.inspect(j.pet).ok:return no("原物种或六维资料已变，保留原蛋与出生记录。","source")
	if j.has("held"):
		if native==null or not native.receipt_valid(profile,j):return no("持蛋出生凭据不一致，保留原蛋。","source")
	else:
		var binding=index.detail(j.pet.type_id)
		if binding.is_empty() or binding.state not in ["ready","not_allowed"] or j.fingerprint!=binding.fingerprint or j.pet.avatar!=binding.avatar or j.pet.name!=binding.name or j.pet.birth6.acquired.egg_item_id!=binding.egg:return no("蛋身份/原外观/动作资料已变，保留原蛋。","source")
		if j.pet.birth6.acquired.has("egg_binding") and j.pet.birth6.acquired.egg_binding!=binding.fingerprint:return no("蛋的保存绑定与当前源资料不一致。","source")
	if now()<int(j.due):return no("仍在孵化。","wait")
	var c=Cap.new();var p=profile.duplicate(true)
	if not c.attach_profile(p).ok:return no("幻兽档异常，未领取。","save")
	var room_=c.carry_room(p)
	if not room_.ok:return no(Custody.full_message(Custody.occupied(p),int(room_.limit)) if room_.get("full",false) else str(room_.message)+" 原蛋留格。","full")
	return {"ok":true,"message":"孵化完成，可领取真实个体。"}
func commit(p:Dictionary)->bool:
	if not writer.is_valid() or not valid_save(p):return false
	var r=writer.call(p.duplicate(true))
	if not r is Dictionary or r.get("ok")!=true:return false
	profile.clear();profile.merge(p,true);return true
func _refresh_after_reject()->void:
	if deferred_ui:rescan_panel()
	else:rescan()
func buy(expected_price:int,expected_seconds:int,expected_species:String="",expected_binding:String="",expected_payment:String="",expected_count:int=-1,expected_serial:int=-1)->Dictionary:
	var latest_breeder=Breeder.rules()
	if latest_breeder!=breeder_cfg:
		breeder_cfg=latest_breeder
		if Breeder.eligible(profile) and profile.has(Breeder.KEY):return no("保育员时长规则已变化，请重新核对新报价。","config")
	if panel_loading:return no("核对中，请等待。","loading")
	if rules()!=cfg:
		_refresh_after_reject()
		return no("本机购蛋规则已改变，请重新核对。","config")
	var q=quote()
	if not q.ok:return q
	if q.price!=expected_price or q.seconds!=expected_seconds or (not expected_species.is_empty() and q.species!=expected_species) or (not expected_binding.is_empty() and q.binding!=expected_binding):return no("报价变化，请重新确认。")
	var held=q.get("payment","")=="held_egg"
	if held and (expected_payment!="held_egg" or expected_count!=q.count or expected_serial!=q.serial or expected_binding!=q.binding or expected_species!=q.species or not native.fresh(true)):
		return no("持蛋数量、序号或原资料变化，请重新确认。","source")
	if not held and expected_payment=="held_egg":return no("原持蛋确认已失效。")
	if not held and (not index.source_current(selected) or (evidence.skill_mode=="lesson" and index.lessons._policy()!=index.lessons.cfg)):
		_refresh_after_reject();return no("原蛋、物种、模型动作或研习资料已改变，请重新核对。","source")
	# The checked source generation is the same one that produced this exact binding.
	# Policy and source rechecks occur before any silver, serial or birth is committed.
	var p=profile.duplicate(true);var d=state().duplicate(true)
	var n=next_serial(profile);if n<1:return no("跨孵化所的个体序号无效，未消费。")
	var id="hatched_"+str(n)
	if p.pets.has(id):return no("个体编号已经存在。")
	var fact={"name":evidence.name,"type_id":selected,"avatar":evidence.avatar,"fingerprint":evidence.sha256,"egg":evidence.item}
	var pet=newborn(p,id,fact,ledger,cfg,held)
	if pet.is_empty():return no("未能产生可信出生记录。")
	var t=now();if t==0 or t+q.seconds>MAX_TIME:return no("时钟异常。")
	d.serial=n;d.job={"id":id,"started":t,"due":t+q.seconds,"paid":q.price,"fingerprint":evidence.sha256,"pet":pet}
	if held:
		if not native.start(p,evidence.item,n,pet.birth6.uid,evidence.sha256):return no("持蛋消费账本不合；未消耗。")
		d.job.held=true
	p[KEY]=d;p.gold=int(p.gold)-q.price
	if not commit(p):return no("保存失败，未扣银、未消耗持蛋或开始孵化。","disk")
	panel_default=false
	return {"ok":true,"code":"bought","message":str(pet.name)+"蛋已开始孵化；离线时间也计入。"}
# Old in-flight slots keep their original serial; new serials must not collide with
# siblings in a concurrently running family incubator.
static func next_serial(p:Dictionary)->int:
	var old=p.get(KEY,{});var family=p.get("family_incubator_v1",{})
	if not old is Dictionary or not family is Dictionary:return -1
	if not uint(old.get("serial",0),100000000) or not uint(family.get("top",0),100000000):return -1
	return maxi(int(old.get("serial",0)),int(family.get("top",0)))+1 if maxi(int(old.get("serial",0)),int(family.get("top",0)))<100000000 else -1
static func newborn(p:Dictionary,id:String,fact:Dictionary,ledger,cfg:Dictionary,held:bool)->Dictionary:
	var pet={"name":fact.name,"type_id":str(fact.type_id),"avatar":fact.avatar,"origin":"local_egg_hatch","level":int(cfg.first_level),"loyalty":int(cfg.loyalty),"total_stars":0,"xp":0,"deployed":false}
	var role=Role.get_role(p);var digest=JSON.stringify([role.name,role.school_id,role.leader,id,str(fact.type_id),str(fact.fingerprint)]).sha256_text()
	if held:
		# This real shop nonce differs even when someone creates the same name in another slot.
		digest=JSON.stringify([digest,Packs.payment_nonce(p,str(fact.egg))]).sha256_text()
	var rng=RandomNumberGenerator.new();rng.seed=digest.left(15).hex_to_int()
	if not ledger.assign_new(pet,id,rng,"egg-"+digest):return {}
	pet.birth6.acquired={"route":"local_egg_hatch","egg_item_id":str(fact.egg),"type_id":str(fact.type_id),"avatar":fact.avatar,"receipt":"egg:"+id,"egg_binding":str(fact.fingerprint)}
	if held:
		pet.birth6.acquired.native_held=true
		var crystal=Packs.Crystal.next_uid(p,str(fact.egg))
		if crystal!="":pet.birth6.acquired.ordinary_crystal_receipt=crystal
		var city=Packs.GoldEgg.nonce(p,str(fact.egg))
		if Packs.GoldEgg.box_for_egg(str(fact.egg))!="":
			if city.length()!=64:return {}
			pet.birth6.acquired.city_coin_receipt=city
		var earned=Packs.secret_nonce(p,str(fact.egg))
		if earned!="":pet.birth6.acquired.secret_parcel_receipt=earned
		else:
			var heart=Packs.heart_nonce(p,str(fact.egg))
			if heart!="":pet.birth6.acquired.school_heart_receipt=heart
	var b=pet.birth6.born
	pet.attrs={"hp":int(cfg.base.hp)+int(b.hp),"atk":int(cfg.base.atk)+int(b.atk),"def":int(cfg.base.def)+int(b.def),"spd":int(cfg.base.agi)+int(b.agi)}
	pet.contract_mp=mini(500,int(cfg.base.mp)+int(b.mp))
	return pet
func claim()->Dictionary:
	if panel_loading:return no("核对中，保留成蛋。","loading")
	var pending=job()
	if not pending.is_empty() and index!=null and rules()!=cfg:
		selected=str(pending.pet.type_id);_refresh_after_reject()
		if deferred_ui:return no("本机策略已改变；核对后仍可领取原成蛋。","source")
	var v=can_claim()
	if not pending.is_empty() and pending.has("held"):
		if native==null or not native.fresh(true):return no("原持蛋资料发生变化，保留成蛋，请重新检查。","source")
	elif not pending.is_empty() and index!=null and (v.get("code","")=="source" or (v.ok and not index.source_current(str(pending.pet.type_id)))):
		selected=str(pending.pet.type_id);_refresh_after_reject()
		if deferred_ui:return no("原件有变化；核对后重试，保留原成蛋。","source")
		v=can_claim()
		if v.ok and not index.source_current(str(pending.pet.type_id)):return no("当前原件在核验期间改变；成蛋保留。","source")
	if not v.ok:return v
	var clash=Custody.conflict(profile,str(pending.id),str(pending.pet.birth6.uid),"single")
	if clash!="":return no(clash,"custody")
	var p=profile.duplicate(true);var d=p[KEY];var j=d.job;var id=j.id
	p.pets[id]=j.pet.duplicate(true);d.job={}
	# Append a true acquisition only inside the same candidate write; never as a wild sighting.
	preload("res://game/pet_journal.gd").released(p,id,ledger)
	if not commit(p):return no("保存失败，保留完成孵化的蛋。","disk")
	return {"ok":true,"code":"claimed","pet_id":id,"message":str(j.pet.name)+"已领取到随身幻兽名单，还未出征。"}
