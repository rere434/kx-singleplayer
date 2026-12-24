extends RefCounted
const Src=preload("res://game/durability_source.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Role=preload("res://game/role_creation.gd")
const Mineral=preload("res://game/mineral_refining.gd")
const Iron=preload("res://game/iron_weapon.gd")
const BASE="res://rules/durability_policy.json"
const LOCAL="user://equipment_durability.local.json"
var facts=Src.new()
var mineral=Mineral.new()
var policy={}
var pending={}
var bound:Dictionary={}
var serial=0
static func settings()->Dictionary:
	var a=JSON.parse_string(FileAccess.get_file_as_string(BASE));if not a is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>4096:return {}
		var b=JSON.parse_string(f.get_as_text());if not b is Dictionary:return {}
		for k in b:
			if k not in a:return {}
			a[k]=b[k]
	if not a.get("repair_enabled") is bool or not State.number(a.get("wear_per_victory_raw"),0,2000) or not State.number(a.get("silver_per_point"),1,1000) or not State.number(a.get("ore_silver"),1,1000000) or not State.number(a.get("special_silver"),1,1000000):return {}
	return a
static func no(msg:String,code:String="invalid")->Dictionary:return {"ok":false,"message":msg,"code":code}
## Called inside a single existing ordinary victory receipt transaction. No writes or rewards here.
## Wear does not affect the just-completed battle; it applies to the next battle. Loss and escape are not charged.
static func settled(p:Dictionary,b,res:Dictionary)->String:
	var cfg=settings();var role=Role.get_role(p)
	if cfg.is_empty() or int(cfg.wear_per_victory_raw)==0 or not cfg.repair_enabled or role.is_empty() or res.get("result")!="win" or not res.get("units") is Array:return ""
	# No implied wear on a training/demo companion or an independently substituted participant.
	if res.get("yuanying") is Dictionary and res.yuanying.get("active","hero")!="hero":return ""
	var proven=false
	for u in res.units:
		if u is Dictionary and u.get("id")=="hero1" and u.get("side")=="ally" and u.get("source_type")!="yuan" and u.get("source_appearance")==role.avatar and u.get("name")==role.name:proven=true;break
	if not proven:return ""
	var source=b.wear_source;var worn=[]
	for slot in Gear.SLOTS:
		var id=Gear.worn(p,slot)
		if id!="" and Gear.owned(p,id) and b.catalog.items.has(id):worn.append(id)
	for slot in b.armor.LABEL:
		var id=b.armor.worn(p,slot)
		if id!="" and Gear.owned(p,id):worn.append(id)
	var hand=Iron.hand(p)
	var opt=preload("res://game/weapon_exchange.gd");var eff=opt.wear_hand(p,res)
	if hand not in ["","invalid"] and Iron.mode(p,b.iron_weapon_facts)==hand and source.weapon_id(eff):worn.append(eff)
	if worn.is_empty() and preload("res://game/paired_reserve.gd").active(p).is_empty():return ""
	if not source.current(true):return " · 耐久原谱暂缺，本次不扣耐久。"
	var a=State.inspect(p).duplicate(true)
	if a.is_empty():return " · 旧个体账本无法核验，本次不扣耐久。"
	var reports=[];var warnings=[];var step=int(cfg.wear_per_victory_raw)
	for id in worn:
		if not source.item_current(id,true):continue
		var cap=int(source.row(id).max)
		var old=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0})
		var lost=int(old.get("wear",0))
		if lost>=cap:continue
		if not a.pieces.has(id):
			if a.next>=1000000000:continue
			a.next=int(a.next)+1
		old.wear=mini(cap,lost+step);a.pieces[id]=old
		reports.append(source.row(id).name+" "+str((cap-int(old.wear))/10.0)+"/"+str(cap/10.0))
		if cap-int(old.wear)<=cap/5:
			warnings.append(str(source.row(id).name)+("耐久0，下一战该件属性失效，先找特修。" if int(old.wear)==cap else "低耐久，请普通修理。"))
	reports.append_array(preload("res://game/paired_reserve.gd").settle(p,b,step))
	if reports.is_empty():return ""
	p[State.KEY]=a
	# A previously unmarked registered copy earns its actual physical UID only when this legitimate victory
	# writes real wear. It must not be silently matched/renumbered after an unrelated change of inventory.
	if eff!=hand and p.has(opt.W.KEY) and int(p[opt.W.KEY].uid)==0 and a.pieces.has(eff):
		var now=opt.W.piece(p,eff)
		if not now.is_empty() and now.item==p[opt.W.KEY].item and now.owner==p[opt.W.KEY].owner and int(now.uid)==int(a.pieces[eff].uid):p[opt.W.KEY]=now
	return " · 耐久："+", ".join(reports)+("；"+" ".join(warnings) if not warnings.is_empty() else "")
func setup(path:String)->bool:
	policy=settings();cancel();var ok=facts.load_local(path)
	mineral.setup(path) # Optional source must not disable existing repair.
	return ok
func cancel():pending={};bound={}
func mineral_choices(p:Dictionary,id:String)->Array:
	var grade_terms=facts.special_grade(id,false)
	return mineral.repair_candidates(p,int(grade_terms.grade)) if not grade_terms.is_empty() else []
func preview(p:Dictionary,op:String,id:String="",deep:=false,ore_id:String="")->Dictionary:
	if not facts.current() or policy.is_empty() or policy!=settings() or not policy.repair_enabled:return no("修理原表或本机策略未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000):return no("需要正式人物及有效银两。","profile")
	var a=State.inspect(p)
	if not State.valid_repair_material(p,a):return no("品质10金矿凭据或标记账本异常。","stock")
	var cost=0;var piece={};var msg="";var ore_count=0;var grade_terms={};var local_ore={}
	if ore_id!="" and op!="special":return no("仅零耐久特修可选择相应矿石。","ore")
	if op=="buy":
		cost=int(policy.ore_silver)
		if int(a.get(State.REPAIR_SUPPLY,0))>=999999 or int(p.gold)<cost:return no("银两不足或金矿库存已满。","funds")
		msg="采购一块品质10的金矿，扣%d单机银两，非原灵石价。"%cost
	elif op in ["normal","special"]:
		if not facts.has(id) or not State.number(p.inventory.get(id),1,999999) or not a.pieces.has(id):return no("需背包实际持有的已磨损标记饰品、防具或武器。","item")
		var role_issue=facts.role_issue(p,id)
		if role_issue!="":return no(role_issue,"role")
		if facts.weapon_id(id) and (not Iron.available_item(p,id) or int(Role.get_role(p).school_id)!=int(facts.weapon_source.row(id).school)):return no("未核本人已持武器。","weapon")
		piece=a.pieces[id].duplicate(true);var lost=int(piece.get("wear",0));var cap=int(facts.row(id).max)
		if lost<=0 or lost>cap:return no("该标记件未磨损或耐久状态异常。","durability")
		if op=="normal" and lost>=cap:return no("耐久为零，普通修理无效；到特殊修理处核对装备品质和工钱。","broken")
		if op=="special" and lost<cap:return no("非零耐久可普通修理；不多耗金矿。","not_broken")
		if op=="special":
			grade_terms=facts.special_grade(id,deep)
			if grade_terms.is_empty():return no("未核本版特修条款或此件的原生品质，不收银两或材料。","grade_source")
			if ore_id!="":
				local_ore=mineral.repair_check(p,ore_id,int(grade_terms.grade),deep)
				if not local_ore.ok:return no(local_ore.message,"ore")
			else:
				ore_count=0 if grade_terms.grade==0 else 1
				if ore_count>0 and int(a.get(State.REPAIR_SUPPLY,0))<ore_count:return no("此件为良品或以上。可用旧品质10金矿必成路线，或显式选择已核本机同类提纯矿。","ore")
		cost=ceili(lost/10.0)*int(policy.silver_per_point) if op=="normal" else int(policy.special_silver)
		piece.wear=0
		if not local_ore.is_empty():
			msg="本机对应矿特修标记件#%d（%s），实际消耗%s×1与%d银。成功率%d%%仅本机设定；成功耐久0→%.1f，失败本机仍消耗费用/矿、保留装备原耐久。不会改变原品级、等级、追加、孔或灵气。确认？"%[piece.uid,facts.row(id).name,local_ore.name,cost,local_ore.chance,cap/10.0]
		else:
			msg=("%s修理标记件#%d（%s），耐久 %.1f→%.1f，扣%d单机银两"%["普通" if op=="normal" else "特殊",piece.uid,facts.row(id).name,(cap-lost)/10.0,cap/10.0,cost])+("，并消耗一块品质10金矿，必成。" if ore_count else ("；凡品工钱，不收矿。本机直接修复。" if op=="special" else "。不改变原品质、等级、追加、宝石。"))
	else:return no("未知修理操作。")
	if int(p.gold)<cost:return no("需%d银，余额不足；没有支付。"%cost,"funds")
	var out={"ok":true,"message":msg,"op":op,"id":id,"cost":cost,"piece":piece,"ore_count":ore_count,"grade_terms":grade_terms}
	if not local_ore.is_empty():out.mineral=local_ore
	return out
func quote(p:Dictionary,op:String,id:String="",ore_id:String="")->Dictionary:
	cancel();var r=preview(p,op,id,false,ore_id)
	if not r.ok:return r
	serial+=1;bound=p;pending={"serial":serial,"snap":p.duplicate(true),"quote":r.duplicate(true)}
	r.token=serial;return r
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.serial!=token or not writer.is_valid():return no("修理确认已失效。","stale")
	var q=pending.quote;var before=pending.snap;cancel()
	if p!=before or not facts.current(true) or (q.op!="buy" and not facts.item_current(q.id,true)):return no("原表或档位已变；未支付。","stale")
	var fresh=preview(p,q.op,q.id,true,str(q.get("mineral",{}).get("id","")))
	if not fresh.ok or fresh!=q:return no("当前档位状态改变，重新核对。","changed")
	var c=p.duplicate(true);var a=State.inspect(c).duplicate(true);var ore=int(a.get(State.REPAIR_SUPPLY,0));c.gold=int(c.gold)-q.cost
	var result={}
	if q.op=="buy":ore+=1
	elif q.has("mineral"):
		result=mineral.stage_repair(c,str(q.mineral.id),str(q.id),int(q.piece.uid),int(q.grade_terms.grade),int(q.mineral.chance),int(q.cost))
		if not result.ok:return no(result.message,"ore")
		if result.success:a.pieces[q.id]=q.piece
	else:
		a.pieces[q.id]=q.piece
		ore-=int(q.ore_count)
	a[State.REPAIR_SUPPLY]=ore;c[State.KEY]=a
	if ore==0:c.inventory.erase(State.GOLD_ORE)
	else:c.inventory[State.GOLD_ORE]=ore
	if not State.valid_repair_material(c,State.inspect(c)):return no("候选材料/个体账本不合法。","stock")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return no("保存失败，耐久/银两/材料均未改。","disk")
	p.clear();p.merge(c,true)
	if not result.is_empty():
		return {"ok":true,"code":"special" if result.success else "special_failed","success":result.success,"roll":result.roll,"chance":result.chance,"message":("实际修复同一标记件，已保存。" if result.success else "本机特修未成功，已保存真实用料及工钱，装备耐久不变。")+"（本机成功率%d%%）"%result.chance}
	return {"ok":true,"code":q.op,"message":"已保存："+q.message}
