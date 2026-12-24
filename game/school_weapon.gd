extends RefCounted
## Non-Shushan right-hand equipment; verified numeric data are separated from optional original art.
const Src=preload("res://game/school_weapon_source.gd")
const Role=preload("res://game/role_creation.gd")
const Policy=preload("res://game/iron_weapon_policy.gd")
const KEY="singleplayer_right_hand"
const RECEIPTS="singleplayer_school_weapon_receipts_v1"
const RANK="singleplayer_school_weapon_training_v1"
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const BASE="res://rules/school_weapon_policy.json"
const LOCAL="user://school_weapon.local.json"
var facts=Src.new()
var policy={}
var entries={}
var grade_entries={}
var members={}
var record={}
var item_id=""
var why=""
var quoted={}
var bound:Dictionary={}
static func eligible(p:Dictionary)->bool:return Src.shape(p)!=0
static func integer(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func settings()->Dictionary:
	var a=JSON.parse_string(FileAccess.get_file_as_string(BASE));if not a is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>4096:return {}
		var b=JSON.parse_string(f.get_as_text());if not b is Dictionary:return {}
		for k in b:
			if not a.has(k):return {}
			a[k]=b[k]
	if not a.get("enabled") is bool or not a.get("allow_stats_only") is bool or not integer(a.get("initial_rank"),0,1) or not integer(a.get("silver_per_current_rank"),1,999) or not integer(a.get("wins_per_rank"),1,999) or a.get("apply_order") not in Policy.ORDERS or a.get("rounding") not in Policy.ROUNDS:return {}
	return a
static func issued(p:Dictionary,id)->bool:
	if not Src.weapon_id(id) or not eligible(p):return false
	var r=p.get(RECEIPTS,{})
	return Src.CLASSES[id.left(3)][0]==int(Role.get_role(p).school_id) and r is Dictionary and (integer(r.get(id),1,1) or preload("res://game/premium_weapon_title.gd").issued(p,id))
static func hand(p:Dictionary)->String:
	var id=p.get(KEY,"")
	return id if id is String and (id=="" or issued(p,id)) else "invalid"
static func available(p:Dictionary,id)->bool:
	return issued(p,id) and p.get("inventory") is Dictionary and integer(p.inventory.get(id),1,1)
static func skill(p:Dictionary,cls:String,config:Dictionary)->int:
	if not eligible(p) or not Src.CLASSES.has(cls) or Src.CLASSES[cls][0]!=int(Role.get_role(p).school_id) or config.is_empty():return -1
	var initial=int(config.get("initial_rank",0))
	var state=p.get(RANK,{"ranks":{},"wins_used":0})
	if not state is Dictionary or state.size()!=2 or not state.get("ranks") is Dictionary or not integer(state.get("wins_used"),0,1000000000) or not integer(p.get("wins"),int(state.wins_used),1000000000):return -1
	var count=0
	for k in state.ranks:
		if not Src.CLASSES.has(k) or Src.CLASSES[k][0]!=int(Role.get_role(p).school_id) or not integer(state.ranks[k],2,Scope.MAX_WEAPON_RANK):return -1
		count+=int(state.ranks[k])-1
	if count>int(state.wins_used):return -1
	return 0 if initial==0 else int(state.ranks.get(cls,initial))
static func mode(p:Dictionary,f:Dictionary)->String:
	if f.is_empty() or not f.get("verified",false) or not eligible(p) or not f.get("local_rules",{}).get("enabled",false):return ""
	var id=f.get("item_id","")
	if not available(p,id) or hand(p)!=id or f.get("school")!=int(Role.get_role(p).school_id) or f.get("look")!=Src.shape(p) or not integer(p.get("level"),int(f.get("level",999)),9999) or skill(p,str(f.get("class","")),f.local_rules)<int(f.get("required_skill",999)):return ""
	if f.get("visual","")=="" and not f.local_rules.allow_stats_only:return ""
	return id
func reply(ok:bool,msg:String,code:String="")->Dictionary:return {"ok":ok,"message":msg,"code":code}
func load_catalog(base:String,p:Dictionary,proof=null)->bool:
	policy=settings();entries={};grade_entries={};members={};record={};quoted={};bound={}
	var ok=facts.load_local(base,p,proof)
	why=facts.error if not ok else ""
	if not ok:return false
	for id in facts.rows:
		var e=facts.rows[id].duplicate(true);e.ready=not policy.is_empty() and policy.enabled and (e.visual!="" or policy.allow_stats_only);e.local_rules=policy.duplicate(true)
		entries[id]=e;members[id]=true
	for id in facts.grade_rows:
		var e=facts.grade_rows[id].duplicate(true);e.ready=not policy.is_empty() and policy.enabled and (e.visual!="" or policy.allow_stats_only);e.local_rules=policy.duplicate(true)
		grade_entries[id]=e
		if issued(p,id):entries[id]=e;members[id]=true
	select_item(hand(p) if entries.has(hand(p)) else entries.keys()[0])
	return true
func select_item(id:String)->bool:
	quoted={};bound={}
	var e=entries.get(id,grade_entries.get(id,{}))
	if e.is_empty():return false
	item_id=id;record=e if e.ready else {};why="" if not record.is_empty() else "策略关闭，或原外形不齐且禁用仅属性。"
	return true
func facts_for(id:String)->Dictionary:
	var e=entries.get(id,grade_entries.get(id,{}))
	if e.is_empty() or not e.ready or not facts.current(false,e.files):return {}
	return e
func equipped_state(p:Dictionary,deep:=true)->Dictionary:
	var id=hand(p)
	if id=="":return reply(true,"未佩戴本门武器。","empty")
	if id=="invalid":return reply(false,"右手记录与本门武器身份不一致，未清除。","unknown")
	var f=facts_for(id)
	if f.is_empty() or policy!=settings() or not facts.current(deep,f.get("files",[])) or mode(p,f)!=id:return reply(false,"已佩武器的表、规则、身份或熟练条件未通过，未改档。","source")
	return reply(true,"已核实本门武器："+str(f.name),"equipped")
func _can_clear(p:Dictionary)->bool:return eligible(p) and hand(p) not in ["","invalid"]
func check_for(p:Dictionary,id:String,op:String)->Dictionary:
	if op=="wear" and preload("res://game/second_weapon_guard.gd").held(p,id):return reply(false,"先解除第二武器位，不能同一件同时用于两个槽。")
	var f=facts_for(id)
	if not eligible(p) or not p.get("inventory") is Dictionary or not integer(p.get("gold"),0,1000000000) or hand(p)=="invalid" or policy!=settings() or f.is_empty() or facts.school!=int(Role.get_role(p).school_id) or f.look!=Src.shape(p):return reply(false,"来源、人物或已确认身份未就绪。")
	if hand(p)!="" and not equipped_state(p,false).ok:return reply(false,"请先恢复缺失来源，或核对后卸除无效右手记录。")
	if op=="remove":return reply(hand(p)==id,"卸下只留在背包。")
	if op not in ["buy","wear"] or not integer(p.get("level"),f.level,9999) or skill(p,f.class,policy)<f.required_skill:return reply(false,"需要Lv.%d、%s熟练%d级。"%[f.level,f.class_name,f.required_skill])
	if op=="buy":
		if int(f.get("quality_rank",0))>0 or f.get("advanced",false):return reply(false,"此武器只能由真实改良或等级锻造取得，非货架售品。")
		if not integer(p.inventory.get(id,0),0,0) or not p.get(RECEIPTS,{}) is Dictionary or p.get(RECEIPTS,{}).has(id):return reply(false,"每种武器仅可合法购一把。")
		return reply(p.gold>=f.price,"售价%d两。"%f.price if p.gold>=f.price else "银两不足。")
	if not preload("res://game/addition_state.gd").usable(p,id,f):return reply(false,"武器耐久为零或来源未核，需先修复。")
	return reply(available(p,id) and hand(p)!=id,"佩戴只改变本人右手。")
func check(p:Dictionary,op:String,_unused=null)->Dictionary:return check_for(p,item_id,op)
func training_offer(p:Dictionary)->Dictionary:
	if not equipped_state(p,false).ok or hand(p)=="":return reply(false,"先佩戴已核实的本门武器。")
	var f=facts_for(hand(p));var rank=skill(p,f.class,policy)
	if rank<1 or rank>=Scope.MAX_WEAPON_RANK:return reply(false,"已达本次核实等级谱的熟练上限或熟练未启用。")
	var target=""
	var candidates=entries.duplicate();candidates.merge(grade_entries)
	for id in candidates:
		var e=candidates[id]
		if int(e.get("quality_rank",0))==0 and e.class==f.class and e.required_skill==rank+1 and e.ready and integer(p.get("level"),e.level,9999) and not facts_for(id).is_empty():target=id;break
	if target=="":return reply(false,"下一阶本类武器未就绪，或人物等级不足；不收费。")
	var old=p.get(RANK,{"ranks":{},"wins_used":0});var used=int(old.wins_used)+int(policy.wins_per_rank);var cost=rank*int(policy.silver_per_current_rank)
	if not integer(p.get("wins"),used,1000000000) or not integer(p.get("gold"),cost,1000000000):return reply(false,"需%d个未消费普通胜场凭据、%d银。"%[policy.wins_per_rank,cost])
	return {"ok":true,"message":"%s 熟练%d→%d：使用%d个普通胜场凭据、%d银，非原服熟练经验公式。"%[f.class_name,rank,rank+1,policy.wins_per_rank,cost],"class":f.class,"target":target,"rank":rank+1,"used":used,"cost":cost}
func quote(p:Dictionary,op:String)->Dictionary:
	quoted={};bound={}
	var r={}
	if op=="train":r=training_offer(p)
	elif op=="clear_invalid":
		var s=equipped_state(p)
		r=reply(_can_clear(p) and not s.ok,"只清除已保存右手记录，不增减背包、熟练或银两。",s.code)
	else:r=check(p,op)
	if r.ok:quoted={"op":op,"id":item_id,"snapshot":p.duplicate(true),"offer":r.duplicate(true)};bound=p
	return r
func commit(p:Dictionary,writer:Callable)->Dictionary:
	var q=quoted;quoted={}
	var owner=bound;bound={}
	if q.is_empty() or not is_same(owner,p) or p!=q.snapshot or not writer.is_valid():return reply(false,"原确认已失效。")
	var c=p.duplicate(true);var op=q.op;var msg=""
	if op=="clear_invalid":
		var s=equipped_state(p)
		if not _can_clear(p) or s.ok or s.code!=q.offer.code:return reply(false,"右手现状已改变。")
		c[KEY]="";msg="已只清槽，原库存保留。"
	elif op=="train":
		var next=training_offer(p)
		if not next.ok or next!=q.offer:return reply(false,"熟练确认已过期。")
		var target_fact=facts_for(next.target);var active_fact=facts_for(hand(p))
		if target_fact.is_empty() or active_fact.is_empty() or not facts.current(true,target_fact.get("files",[])) or not facts.current(true,active_fact.get("files",[])):return reply(false,"熟练原资料已变，未扣银。")
		var t=c.get(RANK,{"ranks":{},"wins_used":0});t.ranks[next.class]=next.rank;t.wins_used=next.used;c[RANK]=t;c.gold=int(c.gold)-next.cost;msg="本类熟练已提高至%d。"%next.rank
	else:
		if not check_for(p,q.id,op).ok or not facts.current(true,facts_for(q.id).get("files",[])) or (hand(p)!="" and not equipped_state(p,true).ok):return reply(false,"武器条目、佩戴或确认已不一致。")
		if op=="buy":
			var rec=c.get(RECEIPTS,{});rec[q.id]=1;c[RECEIPTS]=rec;c.inventory[q.id]=1;c.gold=int(c.gold)-entries[q.id].price;msg="已购："+entries[q.id].name+"；请另行佩戴。"
		else:c[KEY]="" if op=="remove" else q.id;msg="已卸下，保留背包。" if op=="remove" else "已佩戴本门武器。"
	var done=writer.call(c.duplicate(true))
	if not done is Dictionary or done.get("ok")!=true:return reply(false,"写档失败，未扣款、未改背包。"+(str(done.get("message","")) if done is Dictionary else ""))
	p.clear();p.merge(c,true);return reply(true,msg)
