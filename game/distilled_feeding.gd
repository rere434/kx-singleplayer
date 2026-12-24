extends RefCounted
const Batch=preload("res://game/distilled_crystal.gd")
const Feed=preload("res://game/pet_feed.gd")
var batch=Batch.new();var food
var serial=0;var pending={};var bound:Dictionary={}
func setup(existing)->bool:
	cancel();food=existing;return food!=null and food.cfg.get("enabled",false) and batch.setup(food.base)
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
func preview(p:Dictionary,key:String,uid:String)->Dictionary:
	var l=Batch.inspect(p)
	if l.is_empty() or not l.pieces.has(uid):return no("请选带本机提炼记录的一颗；原有来历未知的同名物不消耗。")
	if batch.sha=="" or food==null or food.cfg.is_empty() or not food.cfg.enabled:return no("原魔晶或本机喂食规则不可用。")
	var who=food.subject(p,key)
	if who.is_empty() or not Feed.R._exact_int(p.get("level"),Feed.OWNER,100000) or int(who.pet.level)>int(p.level)+Feed.LEAD:return no("须本人有效幻兽，主人至少20级且喂前宠不超过主人3级。")
	var d=food.daily(who)
	if d.is_empty() or int(d.crystals)>=Feed.LIMIT or int(d.total)>=Feed.TOTAL:return no("个体今日魔晶/共享喂食次数已满，或日限记录异常。")
	var m=l.pieces[uid]
	if (m.has("top_grade_sha") and batch.top.stamp(batch.src,m.gear)!=m.top_grade_sha) or batch.gear_stamp(m.gear)!=m.row_sha256:return no("原提炼装备行不再一致；保留此颗魔晶。")
	var xp=floori(float(m.energy)/float(food.cfg.energy_divisor))
	var growth=Feed.Leveling.preview(who.pet,xp,food.values,p)
	if xp<1 or not growth.ok or int(growth.earned)<=0:return no("没有可实际接受的经验，未消费。")
	return {"ok":true,"crystal_uid":uid,"origin":m.duplicate(true),"key":key,"pet_uid":who.uid,"daily":d,"snapshot":who.pet.duplicate(true),"growth":growth,"owner":int(p.level),"stock":int(p.inventory[Batch.ITEM]),"message":"将圣兽魔晶 #%s（%d能量）喂给%s？实际经验 +%d；今日魔晶 %d→%d/2。"%[uid,int(m.energy),who.name,int(growth.earned),d.crystals,int(d.crystals)+1]}
func quote(p:Dictionary,key:String,uid:String)->Dictionary:
	cancel();var q=preview(p,key,uid)
	if not q.ok:return q
	serial+=1;pending=q.duplicate(true);pending.token=serial;bound=p;return pending.duplicate(true)
func cancel():pending={};bound={}
func commit(p:Dictionary,ticket:int,writer:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=ticket or not is_same(bound,p) or not writer.is_valid():return no("这颗魔晶的确认已经失效。")
	var q=pending.duplicate(true);q.erase("token");cancel()
	if not batch.current() or (q.origin.has("top_grade_sha") and batch.top.stamp(batch.src,q.origin.gear,true)!=q.origin.top_grade_sha) or food.rules()!=food.cfg or preview(p,q.key,q.crystal_uid)!=q:return no("原物品、日限、宠物或成长规则已变；未消费。")
	var c=p.duplicate(true);var pet:Dictionary=c.pets[q.key]
	var g=Feed.Leveling.gain(pet,int(q.growth.earned),food.values,c)
	if not g.ok or g!=q.growth or not Batch.consume(c,q.crystal_uid):return no("本机成长或逐颗记录不一致。")
	var d=q.daily.duplicate(true);d.crystals=int(d.crystals)+1;d.total=int(d.total)+1;pet[Feed.KEY]=d
	var r=writer.call(c.duplicate(true))
	if not r is Dictionary or r.get("ok")!=true:return no("写档失败；魔晶、经验和次数均未改变。")
	p.clear();p.merge(c,true);return {"ok":true,"message":"已使用魔晶 #%s，%s 经验 +%d；今日魔晶 %d/2。"%[q.crystal_uid,str(pet.name),int(g.earned),int(d.crystals)]}
