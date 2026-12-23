extends RefCounted
## One verified egg; one local incubator. No server exchange, online rewards or re-rolling.
const Cap=preload("res://game/capture_system.gd")
const Role=preload("res://game/role_creation.gd")
const Acq=preload("res://game/pet_acquisition.gd")
const Codec=preload("res://runtime/content_db.gd")
const KEY="egg_hatch"
const SPEC="100110"
const EGG="10100110"
const NAME="海狮"
const LOOK="monster_400"
const POLICY="res://rules/hatch_policy.json"
const OVER="user://egg_hatch.local.json"
const MAX_TIME=4102444800
var cfg={}
var profile:Dictionary={}
var ledger
var writer:Callable
var clock:Callable
var evidence={}
var error=""

static func no(s:String,code:String="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
static func uint(v,hi:int,lo:int=0)->bool:return Role._exact_int(v,lo,hi)
static func valid_cfg(d)->bool:
	if not d is Dictionary or d.size()!=7 or d.get("schema")!="kx.egg-hatch/1" or not d.get("enabled") is bool or not uint(d.get("price_silver"),1000000,1) or not uint(d.get("seconds"),86400*30,1) or not uint(d.get("first_level"),20,1) or not uint(d.get("loyalty"),100,20):return false
	var b=d.get("base")
	if not b is Dictionary or b.size()!=5:return false
	for k in ["hp","mp","atk","def","agi"]:
		if not uint(b.get(k),400 if k=="mp" else 5000,1):return false
	return true
static func rules()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not valid_cfg(d):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if not d.has(k) or k=="schema":return {}
			d[k]=patch[k]
	return d if valid_cfg(d) else {}
func setup(root:String,p:Dictionary,births,sink:Callable,local_clock:Callable=Callable())->bool:
	profile=p;ledger=births;writer=sink;clock=local_clock;cfg=rules();evidence={};error=""
	if not writer.is_valid() or not valid_save(p) or Role.get_role(p).is_empty():error="只支持已正式建角、可原子保存的有效本地存档。";return false
	if ledger==null or ledger.root_path!=root or ledger.version!="5670" or p.get("pet_individual_schema")!=ledger.SCHEMA or not ledger.rows.has(SPEC):error="缺少可信物种/六维来源；不购买伪造蛋。";return false
	var db=Codec.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var syn=Role._read(db,"ini/SynPetEgg.ini",256*1024);var buy=Role._read(db,"ini/BuyEggType.ini",256*1024);var items=Role._read(db,"ini/sdb_tsv/ItemType.tsv",12*1024*1024)
	# The SynPetEgg header in 5670 explicitly maps species to egg package ID.
	var heading=db._decode(syn,false)
	var srows=[];var active=false
	for line in heading.split("\n",false):
		var l=line.strip_edges()
		if l.begins_with("["):active=l=="[Main]";continue
		if active:
			var v=l.split("\t",false)
			if v.size()>=1 and (v[0]==SPEC or v[-1]==EGG):srows.append(Array(v))
	if not heading.contains("幻兽类型ID") or not heading.contains("对应的幻兽蛋礼包") or srows.size()!=1 or srows[0].size()!=4 or srows[0][0]!=SPEC or srows[0][3]!=EGG:error="蛋宠工坊没有唯一明确的物种→蛋物品ID。";return false
	var brows=[]
	for ln in db._decode(buy,false).split("\n",false):
		var v=ln.strip_edges().split(" ",false)
		if v.size()>=2 and (v[0]==NAME or v[1]==EGG):brows.append(Array(v))
	if brows.size()!=1 or brows[0].size()!=3 or brows[0][0]!=NAME or brows[0][1]!=EGG:error="原购蛋名录未互证。";return false
	var lines=items.get_string_from_utf8().split("\n",false)
	if lines.is_empty():error="缺物品表。";return false
	var cols=lines[0].strip_edges().trim_prefix("\ufeff").split("\t",true)
	var ii=cols.find("uID");var ni=cols.find("szName")
	if ii!=0 or ni<1:error="物品表列定义不兼容。";return false
	var item=[]
	for ln in lines:
		if ln.begins_with(EGG+"\t"):item.append(ln.strip_edges().split("\t",true))
	if item.size()!=1 or item[0].size()!=cols.size() or item[0][ni]!=NAME+"蛋":error="物品表没有唯一真实海狮蛋。";return false
	var a=Acq.new();if not a.setup(root,ledger) or not a.verified.has(SPEC):error="物种与实际怪物外观连接未互证。";return false
	if a.verified[SPEC].avatar!=LOOK or a.verified[SPEC].name!=NAME:error="海狮原物种或外观版本不一致。";return false
	# Record precisely which real rows permit a job; root paths never stored in the pet.
	var fp=JSON.stringify([srows,brows,Array(item[0]),ledger.rows[SPEC].fingerprint]).sha256_text()
	evidence={"species":SPEC,"item":EGG,"avatar":LOOK,"sha256":fp}
	return true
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
	if j.size()!=6 or not uint(d.serial,100000000,1) or j.get("id")!="hatched_"+str(int(d.serial)) or not uint(j.get("started"),MAX_TIME,1) or not uint(j.get("due"),MAX_TIME,1) or int(j.due)<=int(j.started) or int(j.due)-int(j.started)>86400*30 or not uint(j.get("paid"),1000000,1) or not j.get("fingerprint") is String or str(j.fingerprint).length()!=64 or not j.get("pet") is Dictionary or p.pets.has(j.id):return false
	return valid_pet(j.pet,j.id)
static func valid_pet(p:Dictionary,id:String)->bool:
	if p.get("name")!=NAME or p.get("type_id")!=SPEC or p.get("avatar")!=LOOK or p.get("origin")!="local_egg_hatch" or not uint(p.get("level"),20,1) or not uint(p.get("loyalty"),100,20) or p.get("deployed")!=false or p.get("total_stars")!=0 or p.get("xp")!=0 or not uint(p.get("contract_mp"),500,1) or not p.get("attrs") is Dictionary or p.attrs.size()!=4:return false
	for k in ["hp","atk","def","spd"]:
		if not uint(p.attrs.get(k),1000000,1):return false
	var b=p.get("birth6")
	if not b is Dictionary or not b.get("acquired") is Dictionary:return false
	var a=b.acquired
	return a.get("route")=="local_egg_hatch" and a.get("egg_item_id")==EGG and a.get("type_id")==SPEC and a.get("avatar")==LOOK and a.get("receipt")=="egg:"+id and b.get("type_id")==SPEC
func state()->Dictionary:
	if not valid_save(profile):return {}
	return profile.get(KEY,{"version":1,"serial":0,"job":{}})
func quote()->Dictionary:
	var d=state()
	if d.is_empty() or not error.is_empty() or evidence.is_empty():return no(error if error!="" else "存档或实际物种资料不兼容。","source")
	var t=now();if t==0:return no("本机时钟异常；未消耗。","clock")
	if not d.job.is_empty():return no("孵化槽已有一枚蛋。","busy")
	if cfg.is_empty() or not cfg.enabled:return no("本机购蛋规则已禁用或无效。","config")
	if int(d.serial)>=100000000 or t+int(cfg.seconds)>MAX_TIME:return no("孵化序号或时间超限。")
	if int(profile.gold)<int(cfg.price_silver):return no("银两不足。","gold")
	return {"ok":true,"message":"确认购蛋后进入本地孵化槽。","price":int(cfg.price_silver),"seconds":int(cfg.seconds)}
func job()->Dictionary:
	return state().get("job",{}).duplicate(true)
func remaining()->int:
	var j=job();var t=now()
	# Clock rollback never yields negative time/early claim; real time is deliberately local.
	return maxi(0,int(j.due)-t) if not j.is_empty() and t>0 else -1
func can_claim()->Dictionary:
	var j=job()
	if j.is_empty():return no("没有待领取的蛋。","empty")
	if not error.is_empty() or evidence.is_empty() or j.fingerprint!=evidence.sha256 or ledger==null or not ledger.inspect(j.pet).ok:return no("原物种或六维资料已变，保留原蛋与出生记录。","source")
	if now()<int(j.due):return no("仍在孵化。","wait")
	var c=Cap.new();var p=profile.duplicate(true)
	if not c.attach_profile(p).ok:return no("幻兽档异常，未领取。","save")
	if p.pets.size()>=int(c.cfg.local.pet_capacity):return no("随身幻兽已满；蛋会保留。","full")
	return {"ok":true,"message":"孵化完成，可领取真实个体。"}
func commit(p:Dictionary)->bool:
	if not writer.is_valid() or not valid_save(p):return false
	var r=writer.call(p.duplicate(true))
	if not r is Dictionary or r.get("ok")!=true:return false
	profile.clear();profile.merge(p,true);return true
func buy(expected_price:int,expected_seconds:int)->Dictionary:
	var q=quote()
	if not q.ok:return q
	if q.price!=expected_price or q.seconds!=expected_seconds:return no("报价变化，请重新确认。")
	var p=profile.duplicate(true);var d=state().duplicate(true)
	var n=int(d.serial)+1;var id="hatched_"+str(n)
	if p.pets.has(id):return no("个体编号已经存在。")
	var pet={"name":NAME,"type_id":SPEC,"avatar":LOOK,"origin":"local_egg_hatch","level":int(cfg.first_level),"loyalty":int(cfg.loyalty),"total_stars":0,"xp":0,"deployed":false}
	var role=Role.get_role(p);var digest=JSON.stringify([role.name,role.school_id,role.leader,id,SPEC,evidence.sha256]).sha256_text()
	var rng=RandomNumberGenerator.new();rng.seed=digest.left(15).hex_to_int()
	if not ledger.assign_new(pet,id,rng,"egg-"+digest):return no("未能产生可信出生记录。")
	pet.birth6.acquired={"route":"local_egg_hatch","egg_item_id":EGG,"type_id":SPEC,"avatar":LOOK,"receipt":"egg:"+id}
	var b=pet.birth6.born
	pet.attrs={"hp":int(cfg.base.hp)+int(b.hp),"atk":int(cfg.base.atk)+int(b.atk),"def":int(cfg.base.def)+int(b.def),"spd":int(cfg.base.agi)+int(b.agi)}
	pet.contract_mp=mini(500,int(cfg.base.mp)+int(b.mp))
	var t=now();if t==0 or t+q.seconds>MAX_TIME:return no("时钟异常。")
	d.serial=n;d.job={"id":id,"started":t,"due":t+q.seconds,"paid":q.price,"fingerprint":evidence.sha256,"pet":pet}
	p[KEY]=d;p.gold=int(p.gold)-q.price
	if not commit(p):return no("保存失败，未扣银或开始孵化。","disk")
	return {"ok":true,"code":"bought","message":"海狮蛋已开始孵化；离线时间也计入。"}
func claim()->Dictionary:
	var v=can_claim()
	if not v.ok:return v
	var p=profile.duplicate(true);var d=p[KEY];var j=d.job;var id=j.id
	p.pets[id]=j.pet.duplicate(true);d.job={}
	# Append a true acquisition only inside the same candidate write; never as a wild sighting.
	preload("res://game/pet_journal.gd").released(p,id,ledger)
	if not commit(p):return no("保存失败，保留完成孵化的蛋。","disk")
	return {"ok":true,"code":"claimed","pet_id":id,"message":"海狮已领取到随身幻兽名单，还未出征。"}
