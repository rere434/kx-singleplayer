extends RefCounted
const S=preload("res://quests/cultivation_story/source.gd")
const Role=preload("res://game/role_creation.gd")
const Owner=preload("res://game/local_rest.gd")
const XP=preload("res://game/experience_progression.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Add=preload("res://game/addition_state.gd")
const Depot=preload("res://game/personal_item_depot.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Resale=preload("res://game/ordinary_resale.gd")
const Cargo=preload("res://game/cargo_movement.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const KEY="native_cultivation_story_v1"
const MAX=999999999
const TITLES=["接取修真之路","复命灵隐道人","领取空聚灵瓶","灵泉实际使用","交满聚灵瓶","已完成两段"]
const N=[S.CITY,S.SAGE,S.SAGE,S.SPRING,S.SAGE]
var source=S.new()
var step=100
var contact_proof={}
var transition={}
func no(s:String)->Dictionary:return {"ok":false,"message":s}
func set_source(s,legacy_step:int)->void:source=s;step=legacy_step;cancel()
func cancel()->void:contact_proof={};transition={}
static func digest(s)->bool:return s is String and s.length()==64 and s.is_valid_hex_number() and s==s.to_lower()
static func integer(n,lo:int,hi:int)->bool:return Role._exact_int(n,lo,hi)
# The next integration includes the common failed-ascension recovery
# central gate. The isolated M96 predecessor has no such module; if it
# nevertheless encounters a new recovery record, refuse it rather than
# interpreting unknown archive fields as an active normal hero.
static func sealed(p:Dictionary)->bool:
	if not p.has("local_rebirth_v1"):return false
	var path="res://game/local_rebirth.gd"
	if not ResourceLoader.exists(path):return true
	var recovery=load(path)
	return recovery==null or recovery.locked(p)

func blank(p:Dictionary)->Dictionary:return {"v":1,"owner":Owner.owner(p),"uid":"","stamp":source.receipt_stamp(),"phase":0,"bag":{},"paid":{}}
static func issue_uid(uid:String,id:String,item:String)->String:return JSON.stringify([uid,id,item,1]).sha256_text()
static func still_bottle_free(p:Dictionary)->bool:
	return p.get("inventory") is Dictionary and integer(p.inventory.get(S.EMPTY,0),0,0) and integer(p.inventory.get(S.FILLED,0),0,0)
func _paid_valid(r,uid:String,id:String)->bool:
	if not r is Dictionary or r.size()!=8 or r.get("id")!=id or r.get("original_xp")!=S.XP[id] or r.get("original_gold")!=S.GOLD or not integer(r.get("xp_divisor"),1,100000) or not integer(r.get("silver_divisor"),1,100000) or not r.get("issued") is Array or r.issued.size()!=2:return false
	var planned=floori(float(S.XP[id])/int(r.xp_divisor));var silver=floori(float(S.GOLD)/int(r.silver_divisor))
	if not integer(r.get("xp"),0,planned) or not integer(r.get("silver"),silver,silver):return false
	for i in 2:
		var item=S.ITEMS[id][i];var d=r.issued[i]
		if not d is Dictionary or d.size()!=3 or d.get("id")!=item or not integer(d.get("count"),1,1) or d.get("uid")!=issue_uid(uid,id,item):return false
	return true
func state(p:Dictionary)->Dictionary:
	if Owner.owner(p)=="" or source.receipt_stamp()=="" or not still_bottle_free(p):return {}
	if not p.has(KEY):return blank(p)
	var d=p[KEY]
	if not d is Dictionary or d.size()!=7 or not integer(d.get("v"),1,1) or d.get("owner")!=Owner.owner(p) or not digest(d.get("uid")) or d.get("stamp")!=source.receipt_stamp() or not integer(d.get("phase"),1,5) or not d.get("bag") is Dictionary or not d.get("paid") is Dictionary:return {}
	var phase=int(d.phase)
	if phase in [3,4]:
		if d.bag.size()!=1 or not integer(d.bag.get(S.EMPTY if phase==3 else S.FILLED),1,1):return {}
	elif not d.bag.is_empty():return {}
	if d.paid.size()!=(0 if phase<2 else (1 if phase<5 else 2)):return {}
	if phase>=2 and not _paid_valid(d.paid.get("6131"),d.uid,"6131"):return {}
	if phase==5 and not _paid_valid(d.paid.get("6132"),d.uid,"6132"):return {}
	return d
## Read-only predecessor authority for later original story contracts.
## Do not convert a no-reward rehearsal, visible map, or source-only row
## into an earned 6131/6132. Both original maps and current identities still
## required; disabled local fallback does not revoke an already paid quest.
func paid_predecessor(p:Dictionary,id:String)->bool:
	if not S.NAMES.has(id) or sealed(p) or Role.opening_mode(p)!="adventure" or not source.fresh(false):return false
	var d=state(p)
	return not d.is_empty() and int(d.phase)>=(2 if id=="6131" else 5) and d.paid.has(id)
func reward_conflict(p:Dictionary,id:String)->String:
	if not p.get("inventory") is Dictionary:return "人物背包无效。"
	var a=Add.inspect(p);var depot=Depot.state(p);var pairs=Pair.inspect(p)
	if a.is_empty() or depot.is_empty() or pairs.is_empty():return "装备星级/实物仓/成对饰品账有误；保留当前待领奖任务。"
	for item in S.ITEMS[id]:
		if not integer(p.inventory.get(item,0),0,0) or a.pieces.has(item) or Resale.wearing_slots_issue(p,item)!="":return "%s（%s）已有同编号实物、佩戴或未核锁；当前模型不能安全区分新第二件。请自行合法处理已有件，再来原NPC领奖；不会吞掉或跳过这份奖励。"%[S.GEAR[item],item]
		for v in depot.slots.values():
			if v.id==item:return S.GEAR[item]+" 已在个人仓保管；先自行合法处理已有件，不自动替换。"
		for v in pairs.pieces.values():
			if v.id==item:return S.GEAR[item]+" 已在成对饰品保管；先自行合法处理已有件。"
		var y=p.get("local_yuanying",{})
		if not y is Dictionary:return "元婴装备记录异常。"
		var dev=y.get("development",{})
		if not dev is Dictionary or not dev.get("slots",{}) is Dictionary:return "元婴装备记录异常。"
		if item in dev.get("slots",{}).values():return S.GEAR[item]+" 已给元婴，不能另造同编号。"
	return ""
func reward_quote(p:Dictionary,id:String)->Dictionary:
	var conflict=reward_conflict(p,id)
	if conflict!="":return no(conflict)
	if not integer(p.get("gold"),0,MAX) or not integer(step,1,1000000):return no("人物银/经验设置无效。")
	var xp=floori(float(S.XP[id])/int(source.policy.hero_xp_divisor));var silver=floori(float(S.GOLD)/int(source.policy.silver_divisor))
	if int(p.gold)>MAX-silver:return no("本机银接近上限，当前不能完整发奖。")
	var offered=XP.hero_preview(p,xp,step,300)
	if not offered.ok:return no(offered.message)
	return {"ok":true,"xp":int(offered.accepted),"silver":silver,"items":S.ITEMS[id].duplicate(),"original_xp":S.XP[id],"original_gold":S.GOLD,"xp_divisor":source.policy.hero_xp_divisor,"silver_divisor":source.policy.silver_divisor}
func status(p:Dictionary)->Dictionary:
	if not source.source_ok or not source.terrain_ok:return no("；".join(source.gaps))
	if sealed(p):return no("当前人物为兵解／失败恢复封存状态；不得领取原任务或本机转场。")
	if Role.opening_mode(p)!="adventure" or Owner.owner(p)=="" or not integer(p.get("level"),1,1000000):return no("仅本人正式冒险人物。")
	var d=state(p)
	if d.is_empty():return no("原任务/人物收据、原地图或随身任务瓶记录不符；保留旧档，不重复奖励或吞物。")
	var phase=int(d.phase)
	var r={"ok":true,"phase":phase,"done":phase==5,"title":TITLES[phase],"id":"6131" if phase<2 else "6132","target":N[phase].duplicate(true) if phase<5 else {},"bag":d.bag.duplicate(true),"paid":d.paid.duplicate(true),"blocked":""}
	if phase==5:return r
	if not integer(p.get("level"),15,300):r.blocked="原任务要求人物15～300级。"
	elif phase<2 and not source.route_ok:r.blocked="；".join(source.gaps)
	if phase in [1,4]:
		r.reward=reward_quote(p,r.id)
		if not r.reward.ok and r.blocked=="":r.blocked=r.reward.message
	return r
static func logical(w:Dictionary)->String:
	var d=str(w.get("known_travel_domain",""))
	return d if S.PHYSICAL.has(d) and w.get("map")==S.PHYSICAL[d] else ""
func normal(w)->bool:
	if not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree() or (w.has_method("market_visitor_domain") and w.market_visitor_domain()!=""):return false
	var v=w.state();var dom=logical(v)
	if not source.checks.has(dom) or v.get("tile_references")!=source.checks[dom].total or v.get("tile_present")!=source.checks[dom].total:return false
	return dom!="" and v.get("source")==source.root and str(v.get("supplement_root","")).replace("\\","/").trim_suffix("/")==source.extra.replace("\\","/").trim_suffix("/") and v.get("external",false) and not v.get("tour",true) and not v.get("engaged",true) and not v.get("jumping",false) and not v.get("sword_flying",false) and v.get("steps_left",1)==0 and not w._merchant_open() and w._loaded_dmap==source.src.fingerprints.get("map/map/"+v.map+".dmap","")
func here(w,n:Dictionary)->bool:
	if not normal(w) or n.is_empty():return false
	var s=w.state();var t=Vector2i(n.cell[0],n.cell[1])
	if logical(s)!=n.map or s.get("poi_domain","")!=n.map or s.get("poi_npc_id","")!=n.id or s.get("poi_cell",[])!=n.cell or not w.is_reachable_cell(t):return false
	var c=s.get("cell",[])
	if not c is Array or c.size()!=2:return false
	var at=Vector2i(int(c[0]),int(c[1]))
	if n.id=="":return at==t and w._feet.distance_to(w._xy(t))<0.5
	return w.can_talk_source_quest(false) and maxi(absi(at.x-t.x),absi(at.y-t.y))<=1 and (at==t or w._can_step(at,t))
func route(p:Dictionary,w)->bool:
	cancel();var q=status(p)
	if not q.ok or q.done or q.blocked!="" or not source.fresh(q.phase<2) or not normal(w) or logical(w.state())!=q.target.map:return false
	var n=q.target;var point=Vector2i(n.cell[0],n.cell[1])
	if n.id!="":return w.navigate_source_quest(n.map,n.id,point)
	if not w.move_to_cell(point,false,false):return false
	w._apply_poi(n.map,point,"灵泉 · 使用原任务空瓶","");return true
func contact(p:Dictionary,w,dom:String,npc:String,point:Vector2i)->bool:
	contact_proof={}
	var q=status(p)
	if not q.ok or q.done or q.blocked!="" or q.phase==3 or not source.fresh(q.phase<2) or not here(w,q.target) or q.target.map!=dom or q.target.id!=npc or q.target.cell!=[point.x,point.y]:return false
	contact_proof={"phase":q.phase,"world":w.get_instance_id(),"profile":p.duplicate(true)}
	return true
func _store(p:Dictionary,expected:int,writer:Callable)->Dictionary:
	if sealed(p):return no("当前原人物封存，未提交原任务。")
	var ledger=state(p).duplicate(true)
	if ledger.is_empty() or int(ledger.phase)!=expected or not writer.is_valid():return no("当前待办理阶段或本机写入器已失效。")
	var c=p.duplicate(true)
	if expected==0:
		ledger.uid=Crypto.new().generate_random_bytes(32).hex_encode()
		if not digest(ledger.uid):return no("无法建立独立原修真任务签发身份。")
	ledger.phase=expected+1;ledger.bag={}
	var receipt={}
	if expected==2:ledger.bag={S.EMPTY:1}
	elif expected==3:ledger.bag={S.FILLED:1}
	if expected in [1,4]:
		var id="6131" if expected==1 else "6132"
		var q=reward_quote(p,id);if not q.ok:return q
		var a=XP.apply_hero(c,floori(float(S.XP[id])/int(q.xp_divisor)),step,300)
		if not a.ok or int(a.accepted)!=q.xp:return no("人物经验实际结算条件变动。")
		c.gold=int(c.gold)+int(q.silver)
		var issued=[]
		for item in S.ITEMS[id]:
			c.inventory[item]=1
			issued.append({"id":item,"count":1,"uid":issue_uid(ledger.uid,id,item)})
		receipt={"id":id,"original_xp":S.XP[id],"original_gold":S.GOLD,"xp_divisor":q.xp_divisor,"silver_divisor":q.silver_divisor,"xp":q.xp,"silver":q.silver,"issued":issued}
		ledger.paid[id]=receipt
	c[KEY]=ledger
	if state(c).is_empty():return no("本次原任务袋与奖账候选未通过。")
	var save=writer.call(c)
	if not save is Dictionary or not save.get("ok",false):return no("保存失败；原任务阶段、聚灵瓶及完整奖励原样保留。")
	p.assign(c);contact_proof={};transition={}
	return {"ok":true,"phase":ledger.phase,"paid":receipt,"message":("真实原奖两饰品各1，本机人物经验+%d、银+%d，已保存。" %[receipt.xp,receipt.silver]) if not receipt.is_empty() else ("已按原任务领取唯一空瓶。" if expected==2 else ("在真实指定灵泉，空瓶变满瓶；尚未发奖励。" if expected==3 else "原修真之路到场受领已保存。"))}
func confirm(p:Dictionary,w,writer:Callable)->Dictionary:
	var q=status(p)
	if not q.ok or q.done or q.blocked!="" or q.phase==3 or not source.fresh(q.phase<2) or not here(w,q.target) or contact_proof.get("phase",-1)!=q.phase or contact_proof.get("world",0)!=w.get_instance_id() or not Compare.same_data(contact_proof.get("profile",{}),p):return no("须按顺序真实走到原NPC按F，再本人确认；原资料／档／地点变化没改动。")
	return _store(p,q.phase,writer)
func use_bottle(p:Dictionary,w,writer:Callable)->Dictionary:
	var q=status(p)
	if not q.ok or q.done or q.blocked!="" or q.phase!=3 or not source.fresh(false) or not here(w,S.SPRING):return no("只真持独立任务袋中的空瓶，在实际原2000灵泉(117,114)站定使用。")
	return _store(p,3,writer)
## Independent confirmed local crossing, never pretends to use R.
func travel_info(p:Dictionary,w)->Dictionary:
	if sealed(p):return no("当前原人物封存，不准本机辅助跨图。")
	var v=w.state();var from=logical(v)
	if not normal(w) or not source.route_ok:return no("须实际原仙隐1000或百灵山2000站定；未核地点/路径。")
	var cargo=Cargo.status(p)
	if not cargo.ok or int(cargo.get("cargo",0))!=0:return no("本机修真行旅必须没有任何采集原料；货车或裸货都不跨。")
	var to=S.B if from==S.C else S.C
	if S.PHYSICAL[to] not in w._available or not w._travel_allowed(S.PHYSICAL[to]):return no("目标实体图当前未正常开放。")
	if source.route_mode=="native":return {"ok":true,"mode":"native","from":from,"to":to,"key":source.native_keys[from]}
	if not source.policy.local_link_enabled or not source.stations.has(from):return no("本机修真行旅未开启。")
	var rec=source.stations[from];var pos:Vector2i=rec.station
	if w._loaded_dmap!=rec.digest or not w.is_reachable_cell(pos):return no("当前地表或安全本机站不可达。")
	var here_=v.get("cell")==[pos.x,pos.y] and v.get("poi_cell")==[pos.x,pos.y] and v.get("poi_domain")==from and v.get("poi_npc_id")==""
	return {"ok":true,"mode":"cross" if here_ and w._feet.distance_to(w._xy(pos))<0.5 else "walk","from":from,"to":to,"station":[pos.x,pos.y]}
func travel_walk(p:Dictionary,w)->bool:
	cancel();var q=travel_info(p,w)
	if not q.ok or not source.fresh(true):return false
	if q.mode=="native":
		w._ensure_poi_dialog()
		if w._poi_dialog._worker!=null:return false
		if not w._poi_dialog._loaded or w._poi_dialog._root!=source.root:
			w._poi_dialog.db.load_local(source.root);w._poi_dialog._root=source.root;w._poi_dialog._loaded=true
		return w.prepare_source_gate(q.from,q.key)
	if q.mode!="walk":return false
	var pos=source.stations[q.from].station
	if not w.move_to_cell(pos,false,false):return false
	w._apply_poi(q.from,pos,"◇ 本机修真行旅（非原R门）","")
	return true
func travel_quote(p:Dictionary,w)->Dictionary:
	transition={};var q=travel_info(p,w)
	if not q.ok or q.mode!="cross" or not source.fresh(true) or not w._travel_persist.is_valid():return no("须实际走到已核本机站，另确认转场；不从列表传送。")
	transition={"q":q.duplicate(true),"profile":p.duplicate(true),"world":w.get_instance_id()}
	return q
func travel_confirm(p:Dictionary,w)->bool:
	var q=travel_info(p,w)
	if not q.ok or q.mode!="cross" or not source.fresh(true) or not w._travel_persist.is_valid() or transition.get("world",0)!=w.get_instance_id() or not Compare.same_data(q,transition.get("q",{})) or not Compare.same_data(p,transition.get("profile",{})):return false
	transition={};contact_proof={}
	var rec=source.stations[q.to];var t=source.checks[q.to];var dest=rec.station
	var record={"map":S.PHYSICAL[q.to],"cell":[dest.x,dest.y],"leader":w._avatar_index,"zoom":1.1,"logical_arrival":q.to}
	return w._install_map(record.map,dest,q.to,t.raw,w._travel_persist.bind(record),source.reader,rec.digest,false)
