extends RefCounted
## Non-native, optional high-tier pet training using genuine local paid
## materials. A successful candidate is stored by the caller's ONE CAS.
const R=preload("res://game/pet_tempering_receipts.gd")
const Rating=preload("res://game/local_cultivation_rating.gd")
const Hub=preload("res://game/pet_paradise.gd")
const StoneLedger=preload("res://game/pet_stone_ledger.gd")
const Secret=preload("res://game/pet_expedition.gd")
const Forge=preload("res://game/pet_forging.gd")
const Rest=preload("res://game/local_rest.gd")
const Role=preload("res://game/role_creation.gd")
var source=""
var births
var settings={}
var facts={}
var rating
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
func setup(root:String,birth_ledger)->void:
	source=root;births=birth_ledger;settings=R.config();facts=R.context(source)
	rating=Rating.new();rating.setup(source,births)
func owner(p:Dictionary)->String:
	return Rest.owner(p) if Role.opening_mode(p)=="adventure" else ""
func materials(p:Dictionary)->Dictionary:
	# Existing library of source models, normal facility admission and actual
	# earned stone / picked gear accounts. No second reward publication.
	var h=Hub.shared(source)
	if h==null or not h.can_open(p,"3").ok or not h.can_open(p,"5").ok:return no("需本人已建并正常开放的真实飞升台和锻造坊。")
	if h.stone_source==null or h.forge_source==null or not h.stone_source.fresh() or not h.forge_source.fresh():return no("原材料台或锻造来源未核。")
	var stone=h.stone_source.ledger(p);var forge=h.forge_source.ledger(p)
	if stone.is_empty() or forge.is_empty() or stone.money!=forge.money:return no("实际石／锻件共同账户不合法，不消费。")
	# Do not backfill a stone operation from an unaudited old scalar.
	if not p.has(StoneLedger.KEY) or not stone.money.has("stone_history") or stone.record.receipts.is_empty():return no("请先完成真实原晶石提炼或原石合成，建立已核石仓收据。")
	return {"ok":true,"stone":stone,"forge":forge,"stone_source":h.stone_source.signature,"forge_source":h.forge_source.signature,"model":h}
func _identity(p:Dictionary,key:String)->Dictionary:
	if rating==null or owner(p)=="":return no("需要本人正式冒险随身幻兽。")
	var individual=rating.individual(p,key)
	if not individual.ok:return individual
	var eligible=facts.get("rows",{}).get(individual.pet.type_id,{})
	if eligible.is_empty() or not eligible.eligible:return no("物种的原可提升字段或真实个体资料缺失。")
	return {"ok":true,"uid":individual.uid,"type":individual.pet.type_id,"fp":individual.checked.rule_fingerprint,
		"species_proof":eligible.proof,"species":eligible,"pet":individual.pet}
func view(p:Dictionary,key:String)->Dictionary:
	var cfg=R.config();if cfg.is_empty() or cfg!=settings:return no("本机灵纹参数无效或已变；重开页面。")
	var who=_identity(p,key);if not who.ok:return who
	var a=R.state(p,owner(p))
	if a.is_empty():return no("独立真实材料收据损坏，保护原物件。")
	var prev=a.pets.get(who.uid,{})
	if not prev.is_empty() and (prev.type!=who.type or prev.pet_fp!=who.fp or prev.context!=facts.signature or prev.species_proof!=who.species_proof):return no("已付费个体来源变更；保留收据，不移植层数。")
	var rank=0 if prev.is_empty() else int(prev.tier)
	var policy=cfg if prev.is_empty() else R.norm(prev.policy)
	var record=[]
	for r in a.data.receipts:
		if r.pet_uid==who.uid:record.append(r)
	var out={"ok":true,"enabled":cfg.enabled,"rank":rank,"uid":who.uid,"type":who.type,"name":who.pet.name,"key":key,"policy":policy,
		"records":record,"raw_initial":who.species.raw_initial,"raw_growth":who.species.raw_growth,"can":false,"goods":[]}
	if not cfg.enabled:out.message="默认关闭；已付费灵纹收据保留，当前不施加本机战斗增益。";return out
	if rank>=3:out.message="本机三阶已完。不是原仙兽，也不授予旧装备位。";return out
	var q=rating.view(p,key)
	if not q.ok or not q.enrolled or not q.enabled:out.message="先明确启用并登记此同UID的独立本机培养，真实来源分值须可核。";return out
	var cost=R.require(policy,rank+1);out.cost=cost;out.score=int(q.score)
	out.next=rank+1
	if int(q.score)<cost.score:out.message="独立培养真实进度尚未到本机门槛，原90★不参与此规则。";return out
	if a.data.receipts.size()>=R.LIMIT:out.message="本机灵纹账户已达记录容量。";return out
	var money=materials(p)
	if not money.ok:out.message=money.message;return out
	if not prev.is_empty() and (prev.stone_source!=money.stone_source or prev.forge_source!=money.forge_source):return no("旧已付费材料源改变，保留记录；不继续消费。")
	out.stone_balance=int(money.stone.money.stones.get(str(cost.grade),0))
	for row in money.forge.held:
		var item=money.model.forge_source.equip.get(row.item,{})
		if item.is_empty() or int(item.grade)<cost.min_gear:continue
		out.goods.append({"uid":row.uid,"item":row.item,"name":item.name,"grade":int(item.grade),"quality":int(item.quality)})
	out.can=out.stone_balance>=cost.qty and not out.goods.is_empty()
	out.message="确认后消耗石及一件本人已领取的原锻件（材料，不穿戴、不可退）；仅本机战斗百分比。" if out.can else "实得石或未消耗已领取锻件不足。"
	return out
func quote(p:Dictionary,key:String,gear_uid:String)->Dictionary:
	# A deliberate quote records exact source choices and current balances.
	# The final apply re-reads source/birth/config and repeats this quote.
	if facts.is_empty() or R.context(source)!=facts:return no("原物种提升表/材料原表已变；重开。")
	var v=view(p,key)
	if not v.ok or not v.get("can",false):return no(str(v.get("message","当前未允许。")))
	var chosen=v.goods.filter(func(g):return g.uid==gear_uid)
	if chosen.size()!=1:return no("只可消耗当前唯一本人已领取锻件。")
	var who=_identity(p,key);var money=materials(p);var a=R.state(p,owner(p))
	if not who.ok or not money.ok or a.is_empty() or a.gear.has(gear_uid):return no("真实源个体或材料账户改变。")
	var old=a.pets.get(who.uid,{})
	if not old.is_empty() and (int(old.tier)+1!=v.next or old.context!=facts.signature):return no("本人灵纹层数已改变。")
	return {"ok":true,"key":key,"who":{"uid":who.uid,"type":who.type,"fp":who.fp,"species_proof":who.species_proof},
		"tier":v.next,"score":v.score,"cost":v.cost,"gear":chosen[0],"policy":v.policy,"context":facts.signature,
		"stone":money.stone,"forge":money.forge,"stone_source":money.stone_source,"forge_source":money.forge_source,
		"state":a.data,"last":int(a.last)}
func apply(p:Dictionary,q:Dictionary,writer:Callable,t:int)->Dictionary:
	if not writer.is_valid() or not q.get("ok",false) or not Role._exact_int(t,1,Rest.MAX_TIME):return no("没有明确确认真实材料消耗。")
	setup(source,births)
	var old=quote(p,str(q.get("key","")),str(q.get("gear",{}).get("uid","")))
	if not old.ok or old!=q or t<int(q.last):return no("材料、源、规则或真实UID变化；没有消费。")
	var uid=Crypto.new().generate_random_bytes(32).hex_encode()
	if not R.hash_ok(uid):return no("不能产生唯一操作号。")
	var d=q.stone.money.duplicate(true);var history=d.stone_history;var key=str(int(q.cost.grade))
	if int(d.stones.get(key,0))<int(q.cost.qty) or int(history.used.get(key,0))+int(q.cost.qty)>StoneLedger.LIMIT:return no("实际石账容量或余额改变。")
	StoneLedger.balance_add(d.stones,key,-int(q.cost.qty));StoneLedger.add(history.used,key,int(q.cost.qty))
	var a={"uid":uid,"pet_uid":q.who.uid,"type":q.who.type,"pet_fp":q.who.fp,"species_proof":q.who.species_proof,
		"tier":int(q.tier),"at":t,"score":int(q.score),"grade":int(q.cost.grade),"qty":int(q.cost.qty),
		"gear_uid":q.gear.uid,"gear_item":q.gear.item,"gear_grade":int(q.gear.grade),
		"context":q.context,"stone_source":q.stone_source,"forge_source":q.forge_source,"policy":q.policy.duplicate(true)}
	a.seal=R.seal(a)
	var record=q.state.duplicate(true);record.receipts.append(a)
	var next=p.duplicate(true);next[R.KEY]=record;next[Secret.KEY]=d
	# Original Forge.KEY records unchanged; its new sink validator filters
	# this exact held UID, checks same original item and source and paid history.
	var h=Hub.shared(source)
	if R.state(next,owner(next)).is_empty() or h.stone_source.ledger(next).is_empty() or h.forge_source.ledger(next).is_empty():return no("同一候选的石消耗/原锻件UID/独立账不守恒；不存。")
	var saved=writer.call(next)
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，原石、锻件和灵纹层数均未改变。")
	p.assign(next)
	return {"ok":true,"receipt":a,"message":"本机灵纹%d阶已实付原石/原锻件；同一UID，普通星不变，无原装备位或神技。"%int(a.tier)}
