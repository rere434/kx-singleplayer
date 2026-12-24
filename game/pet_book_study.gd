extends RefCounted
const Archive=preload("res://game/pet_book_archive.gd")
const S=preload("res://game/pet_book_source.gd")
const React=preload("res://game/pet_book_counter.gd")
const Double=preload("res://game/pet_book_double_strike.gd")
const N=preload("res://game/pet_nickname.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const KEY="local_pet_book_stock_v1"
const PaidGuard=preload("res://game/paid_pet_guard.gd")
const MARK="local_learned_books_v1"
const BASE="res://rules/pet_book_study.json"
const LOCAL="user://pet_book_study.local.json"
static var cached
var pending={};var serial=0;var bound={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=5 or p.get("schema")!="kx.native-pet-book/1":return {}
	p.erase("schema")
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		var d=JSON.parse_string(f.get_as_text());if not d is Dictionary:return {}
		for k in d:
			if not p.has(k):return {}
			p[k]=d[k]
	return p if p.enabled is bool and Role._exact_int(p.book_slots,1,6) and p.rounding in ["nearest","floor"] and p.mana_entry in ["keep_current","fill_only_when_full"] else {}
static func source(root:String):
	if cached==null or cached.root!=root or not cached.current():
		var c=S.new()
		if not c.prepare(root):return null
		cached=c
	return cached
static func hexkey(k)->bool:return k is String and k.length()==64 and k==k.to_lower() and k.is_valid_hex_number()
static func wallet(p:Dictionary)->Dictionary:
	var own=Rest.owner(p);if own=="" or not p.get("inventory") is Dictionary:return {}
	var d=p.get(KEY,{"version":1,"owner":own,"tickets":{}})
	if not d is Dictionary or d.size()!=3 or d.get("version")!=1 or d.get("owner")!=own or not d.get("tickets") is Dictionary or d.tickets.size()>4096:return {}
	var ar=Archive.index(p,d.tickets);if ar.is_empty():return {}
	var booked={};var onhand={};var unique={}
	for k in d.tickets:
		var t=d.tickets[k]
		if not hexkey(k) or not t is Dictionary or t.size()!=4 or t.get("book") not in S.REF or not Role._exact_int(t.get("purchase"),1,1000000000) or unique.has(str(int(t.purchase))) or not hexkey(t.get("sig")) or not t.get("recipient") is String or t.recipient.length()>160:return {}
		unique[str(int(t.purchase))]=true
		if ar.by.has(k):continue # consumed original receipt, deliberately not an available inventory item or live skill
		if t.recipient=="":onhand[t.book]=int(onhand.get(t.book,0))+1
		else:
			var target=t.book+"|"+t.recipient
			if booked.has(target):return {}
			booked[target]=true
	for bid in S.REF:
		if not Role._exact_int(p.inventory.get(bid,0),0,4096) or int(p.inventory.get(bid,0))!=int(onhand.get(bid,0)):return {}
	return d.duplicate(true)
static func register_after_debit(before:Dictionary,candidate:Dictionary,bid:String,src)->bool:
	var cfg=settings();var d=wallet(before);var rec=candidate.get("local_spirit_shop",{}).get("purchase",{})
	if cfg.is_empty() or not cfg.enabled or d.is_empty() or d.tickets.size()>=4096 or src==null or not src.current(true) or not src.facts.has(bid) or rec.get("id")!=bid or rec.get("price")!=src.facts[bid].price or not hexkey(rec.get("uid")) or d.tickets.has(rec.uid):return false
	d.tickets[rec.uid]={"book":bid,"sig":src.facts[bid].sig,"purchase":int(rec.serial),"recipient":""};candidate[KEY]=d
	return not wallet(candidate).is_empty()
static func learned(p:Dictionary,pet:Dictionary,s)->Dictionary:
	var m=pet.get(MARK,{});var uid=pet.get("birth6",{}).get("uid","");var stock=wallet(p)
	if not m is Dictionary or m.size()>S.REF.size() or not uid is String or uid=="" or stock.is_empty() or s==null:return {"ok":false}
	var ar=Archive.index(p,stock.tickets);if ar.is_empty():return {"ok":false}
	var result={}
	for bid in m:
		if not s.facts.has(bid) or not hexkey(m[bid]) or ar.by.has(m[bid]):return {"ok":false}
		var ticket=stock.tickets.get(m[bid],{})
		if ticket.get("book")!=bid or ticket.get("recipient")!=uid or ticket.get("sig")!=s.facts[bid].sig:return {"ok":false}
		result[bid]=s.facts[bid]
	for k in stock.tickets:
		var t=stock.tickets[k]
		if not ar.by.has(k) and t.recipient==uid and m.get(t.book,"")!=k:return {"ok":false}
	return {"ok":true,"rows":result}
func cancel():pending={};bound={}
static func action_enabled(id:String)->bool:
	if id==PaidGuard.SKU:return PaidGuard.settings().get("enabled",false)
	if id==Double.SKU:return Double.settings().get("enabled",false)
	if id==React.SKU:return React.settings().get("enabled",false)
	return true
static func core_conflict(core,p:Dictionary,key:String,pet:Dictionary,sid:String)->bool:
	if not pet.has("local_pet_core"):return false
	# Only trust the active rank for this exact individual, not an eventual species unlock.
	if core==null:return true
	return core.effects(p,key,pet).get("book_shared",{}).has(sid)
func quote(p:Dictionary,key:String,bid:String,root:String,ledger,core=null)->Dictionary:
	cancel();var cf=settings()
	if cf.is_empty() or not cf.enabled or not action_enabled(bid):return no("该兽诀学习关闭或规则无效。")
	var who=N.subject(p,key,ledger);if not who.ok:return who
	var src=source(root);if src==null or not src.facts.has(bid):return no("缺少已核实的原技能书→法术及原效果。")
	if bid==React.SKU and React.innate(root,who.type,React.Star.effective(p.pets[key]))!="":return no("当前物种星级已由原特性提供相同反击，不消耗兽诀。")
	if core_conflict(core,p,key,p.pets[key],src.facts[bid].skill):return no("当前内丹已提供同编号被动或尚未核实，不消耗兽诀。")
	var d=wallet(p);var actual=learned(p,p.pets[key],src)
	if d.is_empty() or not actual.ok:return no("本人兽诀取得、库存或学习收据不一致。")
	if actual.rows.has(bid) or actual.rows.size()>=int(cf.book_slots):return no("已经学会或已满本机兽诀空栏。不覆盖已学技能。")
	var k=""
	for uid in d.tickets:
		var t=d.tickets[uid];if t.book==bid and t.recipient=="" and t.sig==src.facts[bid].sig:k=uid;break
	if k=="":return no("背包没有可核对的对应兽诀；学习不会自动代购。")
	serial+=1;bound=p;pending={"n":serial,"snapshot":p.duplicate(true),"who":who,"bid":bid,"root":root,"native_core":core,"book_uid":k,"cfg":cf,"sig":src.facts[bid].sig}
	return {"ok":true,"token":serial,"message":"%s（原种%s）消耗1本%s，学习一级%s；不再扣灵石。"%[who.name,who.species,src.facts[bid].name,src.facts[bid].title]}
func commit(p:Dictionary,token:int,ledger,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(p,bound) or token!=pending.n or not writer.is_valid():return no("请重新预览。")
	var q=pending;cancel();var s=source(q.root);var d=wallet(p)
	if not action_enabled(q.bid) or s==null or not s.current(true) or not s.facts.has(q.bid) or s.facts[q.bid].sig!=q.sig or q.cfg!=settings() or p!=q.snapshot or q.who!=N.subject(p,q.who.key,ledger) or d.is_empty() or d.tickets.get(q.book_uid,{}).get("recipient")!="":return no("来源、配置、个体或书券已变化，未写入。")
	if q.bid==React.SKU and React.innate(q.root,q.who.type,React.Star.effective(p.pets[q.who.key]))!="":return no("当前原特性已提供同一个反击，未扣书。")
	if core_conflict(q.native_core,p,q.who.key,p.pets[q.who.key],s.facts[q.bid].skill):return no("同编号被动来源改变，不消耗兽诀。")
	var c=p.duplicate(true);var pet=c.pets[q.who.key];var m=pet.get(MARK,{}).duplicate(true)
	m[q.bid]=q.book_uid;pet[MARK]=m;d.tickets[q.book_uid].recipient=q.who.uid;c[KEY]=d
	var quantity=int(c.inventory[q.bid])-1
	if quantity==0:c.inventory.erase(q.bid)
	else:c.inventory[q.bid]=quantity
	if not learned(c,pet,s).get("ok"):return no("候选账本未守恒。")
	var saved=writer.call(c)
	if not saved is Dictionary or not saved.get("ok",false):return no("写盘失败，未扣书或学习。")
	p.assign(c);return {"ok":true,"message":"%s已学会一级%s；消耗1本兽诀。"%[q.who.name,s.facts[q.bid].title]}
static func apply_entry(u:Dictionary,p:Dictionary,key:String,pet:Dictionary,ledger,root:String)->void:
	if not pet.has(MARK) or not p.has(KEY) or u.has("book_passives") or u.has(Double.FLAG) or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or key=="" or not p.get("pets",{}).has(key) or not pet.get("deployed",false):return
	var cfg=settings();if cfg.is_empty() or not cfg.enabled:return
	var who=N.subject(p,key,ledger);if not who.ok or who.uid!=pet.get("birth6",{}).get("uid") or str(u.get("source_type",""))!=who.type:return
	var src=source(root);var eligible=learned(p,pet,src);if not eligible.ok:return
	var proof={}
	for bid in eligible.rows:
		var r=eligible.rows[bid]
		if u.get("native_shared_passives",{}).has(r.skill):continue # one actual spell, two provenance records, one application
		if bid==PaidGuard.SKU:
			PaidGuard.load_paid(u,pet,r,pet.get(MARK,{}).get(bid,""));continue
		if bid==React.SKU:
			React.attach(u,pet,r,pet.get(MARK,{}).get(bid,""));continue
		if bid==Double.SKU:
			Double.install(u,pet,eligible.rows,r);continue
		var attr_pct=int(r.percent);var rank=1
		if p.has(preload("res://game/pet_book_ranks.gd").KEY):
			var stages=preload("res://game/pet_book_ranks.gd");var result=stages.rank_effect(p,who.uid,src,bid)
			if not result.is_empty():attr_pct=int(result.value);rank=int(str(result.id).substr(1,1))
		var stat=str(r.attr)
		if not Role._exact_int(u.get(stat),0,1000000000):continue
		if stat=="max_mp" and not Role._exact_int(u.get("mp"),0,int(u[stat])):continue
		var start=int(u[stat]);var exact=float(start)*attr_pct/100.
		var delta=floori(exact) if cfg.rounding=="floor" else roundi(exact)
		u[stat]=start+delta
		if stat=="max_hp":u.hp=mini(int(u.max_hp),int(u.hp)+delta)
		# Increasing capacity is not a mana potion. Optionally scale ONLY an originally full pool.
		if stat=="max_mp" and cfg.mana_entry=="fill_only_when_full" and start>0 and int(u.mp)==start:u.mp=u.max_mp
		proof[r.skill]={"uid":who.uid,"book":bid,"before":start,"after":int(u[stat]),"percent":attr_pct,"rank":rank}
		if stat=="max_mp":proof[r.skill].current_mp=int(u.mp);proof[r.skill].policy=cfg.mana_entry
	if not proof.is_empty():u.book_passives=proof
