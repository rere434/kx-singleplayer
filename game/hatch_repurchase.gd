extends RefCounted
## NOT the undocumented original reincarnation price. One unrelated old individual
## is retired and one ordinary, real dedicated-shop purchase is issued atomically.
const App=preload("res://game/hatch_appraisal.gd")
const Family=App.Hub
const P=App.Packs
const KEY="local_same_species_retirements"
const OVER="user://hatch_repurchase.local.json"
const LIMIT=512
const INPUT_KEYS=["attrs","avatar","birth6","contract_mp","deployed","level","loyalty","name","origin","total_stars","type_id","xp"]
const MEANINGS={"161293":["轮回","灵石","金币","功德"],"161299":["宝宝","减半"],"161366":["至尊"],"205449":["未鉴定","不会"],"258320":["幸运星"]}
var hub
var appraisal=App.new()
var original_ok=false
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func mode()->String:
	var v=JSON.parse_string(FileAccess.get_file_as_string("res://rules/hatch_repurchase.json"))
	if not v is Dictionary or v.size()!=2 or v.get("schema")!="kx.hatch-repurchase/1":return ""
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return ""
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>512:return ""
		var over=JSON.parse_string(f.get_as_text())
		if not over is Dictionary or over.size()!=1 or not over.has("mode"):return ""
		v.mode=over.mode
	return str(v.mode) if v.mode in ["reference_only","local_same_species_repurchase"] else ""
func open(h)->bool:
	hub=h;original_ok=false
	if not appraisal.open(h):return false
	var db=P.DB.new();db.root_path=hub.model.root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));var raw=P.Role._read(db,"ini/StrRes.ini",1048576)
	var ids={}
	for line in db._decode(raw,db._utf8_probe(raw)).split("\n"):
		var k=line.get_slice("=",0).strip_edges()
		if k not in MEANINGS:continue
		if ids.has(k):return false
		for part in MEANINGS[k]:
			if not line.contains(part):return false
		ids[k]=true
	original_ok=ids.size()==MEANINGS.size()
	return original_ok
static func uid_ok(v)->bool:return v is String and v.length()==68 and v.begins_with("egg-") and v.substr(4).is_valid_hex_number()
static func id_ok(v)->bool:return v is String and v.begins_with("hatched_") and v.substr(8).is_valid_int() and int(v.substr(8))>0 and v=="hatched_"+str(int(v.substr(8)))
func archive(p)->Dictionary:
	var owner=P.Rest.owner(p);var all=p.get(KEY,{"owner":owner,"version":1,"entries":{}})
	if owner=="" or not all is Dictionary or all.size()!=3 or all.get("version")!=1 or all.get("owner")!=owner or not all.get("entries") is Dictionary or all.entries.size()>LIMIT:return {}
	if all.entries.is_empty():return all.duplicate(true)
	var used=p.get(P.KEY,{}).get("receipts",{});var bought=p.get(P.DIRECT_KEY,{}).get("receipts",{});var spent={}
	if not used is Dictionary or not bought is Dictionary:return {}
	for uid in all.entries:
		var r=all.entries[uid]
		if not uid_ok(uid) or not r is Dictionary or r.size()!=11 or not r.has_all(["old_id","new_id","new_uid","original_pet","slot","wallet_serial","price","time","egg","binding","payment_uid"]) or not id_ok(r.get("old_id")) or not id_ok(r.get("new_id")) or not uid_ok(r.get("new_uid")) or r.new_uid==uid or not P.n(r.get("wallet_serial"),1,1000000000) or not r.get("original_pet") is Dictionary or not r.get("slot") is String or not P.n(r.get("time"),1,Family.H.MAX_TIME) or not P.n(r.get("price"),1,1000000):return {}
		if not Family.H.valid_pet(r.original_pet,r.old_id) or r.original_pet.birth6.uid!=uid or r.egg!=r.original_pet.birth6.acquired.egg_item_id or not r.get("binding") is String or r.binding!=r.original_pet.birth6.acquired.egg_binding:return {}
		var purchase=bought.get(str(int(r.wallet_serial)),{});var old=used.get(r.old_id.substr(8),{});var next=used.get(r.new_id.substr(8),{})
		if spent.has(r.wallet_serial) or purchase.get("uid")!=r.get("payment_uid") or purchase.get("id")!=r.egg or purchase.get("price")!=r.price or old.get("uid")!=uid or next.get("uid")!=r.new_uid or next.get("egg")!=r.egg or next.get("binding")!=r.binding:return {}
		spent[r.wallet_serial]=true
	return all.duplicate(true)
# Unknown active save fields are deliberately scanned rather than permitting new
# equipment, locks, offices, teams etc. to be lost after another subsystem ships.
static func referenced(v,id,uid,depth:int,remaining:Array)->bool:
	remaining[0]-=1
	if depth>16 or remaining[0]<0:return true
	if v is Dictionary:
		for k in v:
			if k==id or k==uid or referenced(v[k],id,uid,depth+1,remaining):return true
	elif v is Array:
		for x in v:
			if referenced(x,id,uid,depth+1,remaining):return true
	elif v is String:return v==id or v==uid
	return false
func protection(p,j:Dictionary)->String:
	var t=j.pet;var b=t.birth6
	if t.size()!=INPUT_KEYS.size() or not t.has_all(INPUT_KEYS) or t.deployed!=false or t.level!=1 or t.xp!=0 or t.total_stars!=0 or b.born!=b.current:return "带保护、培养、装备或不可识别标记，不能换蛋。"
	var native_rules=Family.H.rules()
	if native_rules.is_empty() or t.loyalty!=native_rules.loyalty or b.size()!=10 or b.acquired.size()!=7 or not hub.model.births.inspect(t).ok:return "原始出生记录不符，不能换蛋。"
	var expected={};for attr in ["hp","atk","def","spd"]:
		var native="agi" if attr=="spd" else attr;expected[attr]=int(native_rules.base[native])+int(b.born[native])
	for attr in expected:
		if t.attrs.get(attr)!=expected[attr]:return "成长、装备或配置与这枚普通出生蛋不同，保护不换。"
	if t.contract_mp!=mini(500,int(native_rules.base.mp)+int(b.born.mp)):return "法力与普通出生值不符，保护不换。"
	var budget=[100000]
	for key in p:
		# Immutable transaction journals reference the UID or are independently
		# protected/validated. No mutable selection, roster, equipment or lock is skipped.
		if key in [Family.KEY,P.KEY,P.DIRECT_KEY,App.KEY,KEY]:continue
		if referenced(p[key],j.id,b.uid,0,budget):return "该个体仍被其他名册、装备、任职或绑定记录引用。"
	var highs=0
	for k in App.FIELDS:
		var span=b.source.get("used_bounds",{}).get(k)
		if not span is Array or span.size()!=2 or not P.n(b.born.get(k),int(span[0]),int(span[1])):return "原始六维区间缺失。"
		var value=int(b.born[k]);var lo=int(span[0]);var hi=int(span[1])
		if hi<=lo:return "固定或未辨明区间，保护不换。"
		if value==hi:return "至少一项出生值达到原表上限，保护不换。"
		if 10*(value-lo)>=9*(hi-lo):highs+=1
	if highs>=2:return "两项以上接近上限，按本机保护不换。"
	return ""
func cleared(p:Dictionary,d:Dictionary,sk:String)->Dictionary:
	var base=p.duplicate(true);var next=d.duplicate(true);next.slots.erase(sk);next.rev=int(next.rev)+1;base[Family.KEY]=next;return base
func quote(p:Dictionary,sk:String)->Dictionary:
	var policy=mode()
	if policy!="local_same_species_repurchase":return no("默认仅查看。原轮回费用与功德未核，不消费。" if policy=="reference_only" else "本机换蛋参数无效，不消费。")
	if not original_ok or not appraisal.current() or not hub.families.current():return no("缺原轮回、原物种或鉴定资料。")
	var d=hub.state(p);var a=archive(p)
	if d.is_empty() or a.is_empty() or a.entries.size()>=LIMIT or int(d.rev)>999999997 or not d.slots.has(sk):return no("所选格位或个体归档不完整。")
	var job=d.slots[sk];var uid=job.pet.birth6.uid;var e=str(job.pet.birth6.acquired.egg_item_id)
	if int(job.due)>hub.now() or not hub.model.receipt_valid(p,job) or a.entries.has(uid):return no("非已付、已孵出的在格个体，或该个体已替换。")
	var subjects=appraisal.subjects(p);var subject=subjects.get(uid,{})
	if subject.get("where")!="cell" or subject.get("key")!=sk or not App.known(appraisal.record(p),subject):return no("仅能选择已鉴定的本格个体，身上、仓库、未鉴定不能换。")
	var blocked=protection(p,job);if blocked!="":return no(blocked)
	var staged=cleared(p,d,sk)
	var buy=hub.quote(staged,sk.get_slice(":",0),e,1,"exchange")
	if not buy.ok:return no(buy.message)
	return {"ok":true,"owner":d.owner,"revision":int(d.rev),"archive_count":a.entries.size(),"old_id":job.id,"uid":uid,"slot":sk,"buy":buy,"name":job.pet.name,"species":job.pet.type_id,"message":"仅此一只%s（%s）将永久退出；实际购同种新蛋另付%d灵石，重新孵化、重新鉴定。不获功德。"%[job.pet.name,job.id,buy.total]}
func exchange(p:Dictionary,q:Dictionary)->Dictionary:
	if not q.get("ok") or not q.get("slot") is String or not original_ok or not appraisal.current(true):return no("不是有效的本机单只替换确认。")
	var cur=quote(p,q.slot)
	if not cur.ok:return cur
	if cur!=q:return no("个体、付款或格子已有变动，请重新选择。")
	var d=hub.state(p);var old=d.slots[q.slot];var a=archive(p)
	var bought=hub.place(cleared(p,d,q.slot),q.buy)
	if not bought.ok:return bought
	var c=bought.profile;var fresh=hub.state(c);var src=bought.slots[0];var job=fresh.slots[src]
	if src!=q.slot:
		if fresh.slots.has(q.slot):return no("原格被占，整笔未执行。")
		fresh.slots.erase(src);fresh.slots[q.slot]=job;c[Family.KEY]=fresh
	var w=load(P.SPIRIT).ledger(c);var before=load(P.SPIRIT).ledger(p);var tx=c[P.DIRECT_KEY].receipts.get(str(int(w.count)),{})
	if job.id==old.id or not uid_ok(job.pet.birth6.uid) or job.pet.birth6.uid==q.uid or job.pet.type_id!=q.species or tx.get("id")!=q.buy.egg or int(before.balance)-int(w.balance)!=int(q.buy.total) or old.pet.birth6.acquired.egg_item_id!=tx.id:return no("同种/实付费用/新生UID未能对应，保留旧个体。")
	a.entries[q.uid]={"old_id":old.id,"original_pet":old.pet.duplicate(true),"slot":q.slot,"new_id":job.id,"new_uid":job.pet.birth6.uid,"egg":tx.id,"price":tx.price,"binding":job.fingerprint,"wallet_serial":w.count,"payment_uid":tx.uid,"time":job.started};c[KEY]=a
	if archive(c).is_empty() or hub.state(c).is_empty() or not hub.model.receipt_valid(c,job):return no("归档或新蛋的实付收据无效，整笔未提交。")
	return {"ok":true,"profile":c,"new_uid":job.pet.birth6.uid,"new_id":job.id,"message":"旧个体%s已永久退出并归档，新个体%s进入原格；新付%d灵石，无银两及功德变化。"%[old.id,job.id,q.buy.total]}
