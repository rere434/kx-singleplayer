extends RefCounted
## Local activity increment; original Grade bands and item doses remain separate source facts.
const Role=preload("res://game/role_creation.gd")
const Journal=preload("res://game/pet_journal.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Db=preload("res://runtime/content_db.gd")
const FIELD="local_hygiene_activity_v1";const OLD="local_hygiene_v1"
const RULE="res://rules/pet_hygiene.json";const OVER="user://pet_hygiene.local.json"
const LIMIT=10000
const GRADES=["焕然一新","洁净无瑕","清爽利落","干干净净","白璧染尘","风尘仆仆","邋邋遢遢","灰头土脸","蓬头垢面","肮脏狼藉","臭气熏天"]
const IDS=["1100011","1100012","1100013"]
const FACTS={"1100011":["流珠丹",1000,"服用一日，藏于毛发之中虫毒便可杀尽。作用于幻兽，使用可补充其1000点清洁度。"],"1100012":["艮雪丹",2000,"服用数日，可除螨、清虫毒、顺滑毛发等。作用于幻兽，使用可补充其2000点清洁度。"],"1100013":["艮雪流珠丹",3000,"仅服一次，便可清虫毒，还能治尽瘟疟。作用于幻兽，使用可补充其3000点清洁度。"]}
var base="";var items={};var item_sha="";var cfg={};var ticket={};var bound={};var serial=0;var birth;var why=""
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(RULE))
	if not c is Dictionary or c.size()!=6 or c.get("schema")!="kx.pet-hygiene/1":return {}
	var d=DirAccess.open("user://");if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>1024:return {}
		var raw=f.get_as_text();var o=JSON.parse_string(raw)
		if not o is Dictionary or o.is_empty():return {}
		for k in o:
			if k=="schema" or not c.has(k) or raw.count('"'+str(k)+'"')!=1:return {}
			c[k]=o[k]
	if not c.get("activity_enabled") is bool or not c.get("historical_guide_dose") is bool or not Role._exact_int(c.get("dirty_per_ordinary_win"),0,5000) or not Role._exact_int(c.get("loyalty_per_win"),0,5) or not Role._exact_int(c.get("loyalty_per_bath"),0,5):return {}
	return c
static func grade_text(n:int)->String:return GRADES[clampi(floori(float(n)/1000.0),0,10)]+" · "+str(n)
static func grade_source(root:String)->bool:
	var db=Db.new();db.root_path=root
	var version=db._safe_file(["version.dat"])
	var vf=FileAccess.open(version,FileAccess.READ) if version!="" else null
	if vf==null or vf.get_length()>128 or vf.get_as_text().strip_edges()!="5670":return false
	var path=db._safe_file(["ini","Grade.ini"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()>1048576:return false
	var b=f.get_buffer(f.get_length());if b.has(0):return false
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var section="";var seen=false;var rows=[]
	for l in db._decode(b,db._utf8_probe(b)).split("\n"):
		var t=l.strip_edges()
		if t.begins_with("["):
			if t=="[Clean]":
				if seen:return false
				seen=true
			section=t
		elif section=="[Clean]" and not t.is_empty() and not t.begins_with(";"):
			rows.append(t)
	if rows.size()!=11:return false
	for i in 11:
		if rows[i]!=str(i*1000)+" "+GRADES[i]:return false
	return true
static func old_row(pet:Dictionary)->Dictionary:
	var uid=str(pet.get("birth6",{}).get("uid","")) if pet.get("birth6") is Dictionary else ""
	if not pet.has(OLD):return {"ok":true,"known":false,"uid":uid,"value":0,"batch":0,"text":"未记录"}
	var x=pet[OLD]
	if not x is Dictionary or x.size()!=4 or not Role._exact_int(x.get("v"),1,1) or uid=="" or x.get("uid")!=uid or not Role._exact_int(x.get("value"),0,0) or not Role._exact_int(x.get("batch"),1,100000000):return no("清洁记录与个体不一致")
	return {"ok":true,"known":true,"uid":uid,"value":0,"batch":int(x.batch),"text":grade_text(0)}
static func observe(pet:Dictionary)->Dictionary:
	var old=old_row(pet);if not old.ok or not pet.has(FIELD):return old
	var x=pet[FIELD];var fp=pet.get("birth6",{}).get("row_sha256","") if pet.get("birth6") is Dictionary else ""
	if not x is Dictionary or x.size()!=11 or not Role._exact_int(x.get("v"),1,1) or old.uid=="" or x.get("uid")!=old.uid or not fp is String or fp.length()!=64 or x.get("fp")!=fp or not Role._exact_int(x.get("dirty"),0,LIMIT) or not Role._exact_int(x.get("added"),0,2100000000) or not Role._exact_int(x.get("cleansed"),0,int(x.added)) or int(x.added)-int(x.cleansed)!=int(x.dirty) or not Role._exact_int(x.get("events"),1,100000000) or not Role._exact_int(x.get("last_journal"),int(x.events),100000000) or not Journal.text_ok(x.get("last_battle")) or not Role._exact_int(x.get("wash_batch"),old.batch,old.batch) or not x.get("pills") is Dictionary or x.pills.size()>3:return no("本机活动清洁记录与个体不一致")
	var total=0
	for id in x.pills:
		if id not in IDS or not Role._exact_int(x.pills[id],1,2100000000):return no("清洁用药记录不合法")
		total+=int(x.pills[id])
	if total>int(x.cleansed):return no("清洁用药与累计清洁量不符")
	return {"ok":true,"known":true,"uid":old.uid,"value":int(x.dirty),"batch":old.batch,"text":grade_text(int(x.dirty))}
static func loyalty(pet:Dictionary,n:int)->void:
	# Existing client stores a local loyalty scale. Do not reduce old values or invent a historical base.
	if n>0 and Role._exact_int(pet.get("loyalty"),0,100):pet.loyalty=mini(100,int(pet.loyalty)+n)
static func stage(before:Dictionary,after:Dictionary,snap:Dictionary,root:String,ledger,ordinary_native:bool)->int:
	var c=config()
	if not ordinary_native or c.is_empty() or not c.activity_enabled or snap.get("result")!="win" or not Journal.text_ok(snap.get("battle_id")) or snap.battle_id in before.get("claimed",[]) or not snap.battle_id in after.get("claimed",[]) or ledger==null or not grade_source(root):return 0
	var b=before.get(Journal.KEY,Journal.fresh());var a=after.get(Journal.KEY)
	if not Journal.valid(b) or not Journal.valid(a):return 0
	var count=0
	for key in Journal.participants(after,snap):
		if not before.get("pets",{}).has(key):continue
		var old=before.pets[key];var new=after.pets[key]
		var prev=ledger.inspect(old);var next=ledger.inspect(new);var h=observe(old)
		if not prev.ok or not next.ok or prev.uid!=next.uid or prev.rule_fingerprint!=next.rule_fingerprint or not h.ok or Custody.conflict(after,key,next.uid,"roster",key)!="":continue
		var j=a.individuals.get(next.uid,{})
		var prior=b.individuals.get(next.uid,{})
		var wins=int(prior.get("wins",0))
		if j.is_empty() or j.get("type")!=new.type_id or j.get("fp")!=new.birth6.row_sha256 or j.get("key")!=key or not j.released or not j.entered or int(j.wins)!=wins+1:continue
		var x=old.get(FIELD,{"v":1,"uid":next.uid,"fp":next.rule_fingerprint,"dirty":0,"added":0,"cleansed":0,"events":0,"last_journal":0,"last_battle":"","wash_batch":h.batch,"pills":{}}).duplicate(true)
		if x.last_battle==snap.battle_id or int(x.last_journal)>wins or int(x.events)>=100000000:continue
		var delta=mini(LIMIT-int(x.dirty),int(c.dirty_per_ordinary_win));if int(x.added)>2100000000-delta:continue
		x.dirty=int(x.dirty)+delta;x.added=int(x.added)+delta;x.events=int(x.events)+1;x.last_journal=int(j.wins);x.last_battle=snap.battle_id
		new[FIELD]=x;loyalty(new,int(c.loyalty_per_win));count+=1
	return count
static func washed(pet:Dictionary,batch:int,c:Dictionary)->void:
	# Called only after Bath preflight and inside its actual single save candidate.
	if pet.has(FIELD):
		var r=pet[FIELD];r.cleansed=int(r.cleansed)+int(r.dirty);r.dirty=0;r.wash_batch=batch
	loyalty(pet,int(c.get("loyalty_per_bath",0)))
func cancel()->void:ticket={};bound={}
func load_source(root:String,ledger=null)->bool:
	base=root;birth=ledger;cfg=config();items={};item_sha="";why="";cancel()
	if cfg.is_empty() or not grade_source(base):why="本机清洁参数或原脏度等级表未核";return false
	var db=Db.new();db.root_path=root
	var path=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()>64*1024*1024:why="缺原清洁丹物品表";return false
	var bytes=f.get_buffer(f.get_length());if bytes.size()!=f.get_length() or bytes.is_empty() or bytes.has(0):why="原清洁丹物品表非明文或不完整";return false
	var digest=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(bytes);item_sha=digest.finish().hex_encode()
	var lines=bytes.get_string_from_utf8().trim_prefix("\uFEFF").split("\n");var h=lines[0].trim_suffix("\r").split("\t");var cols={}
	var zeros=["ucRequiredProfession","usRequiredLevel","ucRequiredSex","unReqStatus","uIDAction","ucUseRule","uPrice","uEmoneyPrice"]
	for k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit","unMonopoly"]+zeros:
		if h.count(k)!=1:why="原清洁丹表头未核";return false
		cols[k]=h.find(k)
	var seen={};var bad={}
	for i in range(1,lines.size()):
		var ln=lines[i].trim_suffix("\r")
		if cols.uID==0 and ln.get_slice("\t",0) not in IDS:continue
		var a=ln.split("\t");if a.size()<=cols.uID or a[cols.uID] not in IDS:continue
		var id=a[cols.uID]
		if seen.has(id):bad[id]=true;continue
		seen[id]=true;var fact=FACTS[id]
		if a.size()!=h.size() or a[cols.szName]!=fact[0] or a[cols.strTypeDesc]!="丹药" or a[cols.strDesc]!=fact[2] or a[cols.uAmountLimit]!="1" or a[cols.unMonopoly]!="96":bad[id]=true;continue
		var good=true;for k in zeros:good=good and a[cols[k]]=="0"
		if not good:bad[id]=true;continue
		items[id]={"name":fact[0],"stat":"cleanliness","amount":1000 if cfg.historical_guide_dose else fact[1],"native_amount":fact[1]}
	for id in bad:items.erase(id)
	if items.is_empty():why="未核原清洁丹";return not items.is_empty()
	return true
func check(p:Dictionary,key:String,id:String)->Dictionary:
	if birth==null or not items.has(id) or cfg.is_empty():return no("当前原清洁丹未核")
	if Role.get_role(p).is_empty() or not p.get("pets",{}).has(key):return no("需选择实际随身幻兽")
	var pet=p.pets[key];var b=birth.inspect(pet);var h=observe(pet)
	if not b.ok or not h.ok or not h.known or h.uid!=b.uid or Custody.conflict(p,key,b.uid,"roster",key)!="":return no("未核实有效个体清洁记录")
	if h.value==0:return no("已焕然一新，无需服用")
	if not Role._exact_int(p.get("inventory",{}).get(id),1,999999):return no("背包无实物；炼丹或从实际仓库取出后再用")
	if not pet.has(FIELD):return no("缺本机活动账，保留原档")
	var amount=int(items[id].amount);var removed=mini(amount,int(h.value))
	if int(pet[FIELD].pills.get(id,0))>=2100000000:return no("用药账已满")
	return {"ok":true,"uid":b.uid,"before":h.value,"after":int(h.value)-removed,"removed":removed,"message":"%s：脏度%d → %d，实际消耗%s×1？"%[pet.name,h.value,int(h.value)-removed,items[id].name]}
func quote(p:Dictionary,key:String,id:String)->Dictionary:
	cancel();var q=check(p,key,id);if not q.ok:return q
	serial+=1;bound=p;ticket={"token":serial,"key":key,"id":id,"before":p.duplicate(true),"cfg":cfg.duplicate(true),"sha":item_sha,"check":q.duplicate(true)}
	q.token=serial;return q
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if ticket.is_empty() or ticket.token!=token or not is_same(p,bound) or not writer.is_valid():return no("没有有效确认")
	var t=ticket;cancel()
	if p!=t.before or not load_source(base,birth) or item_sha!=t.sha or cfg!=t.cfg:return no("来源、参数或个体已变，未耗丹药")
	var q=check(p,t.key,t.id);if q!=t.check:return no("状态已变，未耗丹药")
	var d=p.duplicate(true);var x=d.pets[t.key][FIELD]
	x.dirty=q.after;x.cleansed=int(x.cleansed)+q.removed;x.pills[t.id]=int(x.pills.get(t.id,0))+1
	d.inventory[t.id]=int(d.inventory[t.id])-1
	if d.inventory[t.id]==0:d.inventory.erase(t.id)
	if not observe(d.pets[t.key]).ok:return no("清洁记录验证失败，未耗丹药")
	var saved=writer.call(d);if not saved is Dictionary or not saved.get("ok",false):return no("保存失败，未耗丹药")
	p.assign(d);return {"ok":true,"message":"清洁丹已服用，脏度%d → %d，实际消耗一枚。"%[q.before,q.after]}
