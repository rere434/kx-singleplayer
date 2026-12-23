extends RefCounted
## Original table identities and observed offline deeds; no unimplemented server claim.
const Reader=preload("res://world/source_reader.gd")
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Maps=preload("res://world/map_labels.gd")
const KEY="local_person_achievements"
const CFG="res://rules/person_achievements.json"
const LOCAL="user://person_achievements.local.json"
const TABLE="ini/HeroAchievementType.dat"
const STR="ini/StrRes.ini"
var root=""
var reader=Reader.new()
var settings={}
var rows={}
var groups=[]
var stamps={}
var why=""
var map_labels
var map_names={}
static func config()->Dictionary:
	var x=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not x is Dictionary or x.get("schema")!="kx.person-achievements/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if not x.has(k) or k=="schema":return {}
			x[k]=v[k]
	if not x.get("enabled") is bool or not Role._exact_int(x.get("reward_milli_per_ball"),1,100000) or not Role._exact_int(x.get("ball_exp_override"),0,1000000):return {}
	x.reward_milli_per_ball=int(x.reward_milli_per_ball);x.ball_exp_override=int(x.ball_exp_override)
	return x
static func fail(s:String)->Dictionary:return {"ok":false,"message":s}
func no(s:String)->bool:why=s;rows={};groups=[];return false
func read_file(rel:String,cap:int)->String:
	var b=reader._bytes(rel,cap);var path=reader.locate(rel)
	if path=="" or b.is_empty() or b.find(0)>=0:return ""
	var db=DB.new();db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var s=db._decode(b,db._utf8_probe(b))
	if s.contains("�"):return ""
	stamps[path]=FileAccess.get_sha256(path);return s
func prepare(source:String)->bool:
	root=source;reader.open(root);rows={};groups=[];stamps={};map_labels=null;map_names={};settings=config()
	if settings.is_empty() or not settings.enabled:return no("本机人物成就关闭或参数无效。")
	var raw=read_file(TABLE,2*1024*1024);var strres=read_file(STR,4*1024*1024)
	if raw=="" or strres=="":return no("缺原人物成就表/原奖励文本。")
	if not raw.contains("奖励类型(0：奖励点数1：奖励经验2：奖励物品") or not raw.contains("开放标志"):return no("原表列定义已变，不能认奖励。")
	var required={"258897":"成就","258898":"领取过","258899":"%d点可配属性点数","258900":"获得%s","258901":"%.3f个经验球","258905":"%.3f个经验球","215563":"物品、经验球、属性点"}
	var hits={}
	for local_s in strres.split("\n",false):
		var k=local_s.get_slice("=",0)
		if required.has(k):
			if hits.has(k) or not local_s.contains(required[k]):return no("原奖励类型的文本不一致。")
			hits[k]=true
	if hits.size()!=required.size():return no("原成就点、经验球、物品奖励语义不全。")
	var current="";var all={}
	for line in raw.split("\n",false):
		var s=line.strip_edges().replace("\t"," ")
		if s=="" or s.begins_with(";"):continue
		var a=s.split(" ",false)
		if a.size()!=14 or not a[0].is_valid_int() or all.has(a[0]) or rows.size()>2048:return no("原成就行、ID或数量异常。")
		for i in [0,1,2,3,4,7,8,9,10,12,13]:
			if not a[i].is_valid_int() or a[i].begins_with("-") or int(a[i])>1000000000:return no("原成就数字字段异常。")
		if int(a[7]) not in [0,1,2] or int(a[9]) not in [0,1] or int(a[10]) not in [0,1] or int(a[13]) not in [0,1] or a[5].is_empty() or a[6].is_empty() or a[5].length()>128 or a[6].length()>512 or not a[11].begins_with("Achieve"):return no("原成就字段边界异常。")
		all[a[0]]=true
		if int(a[1])==0:
			current=a[0];groups.append({"id":current,"name":a[5]});continue
		if current=="":return no("原成就缺分段标题。")
		var r={"id":a[0],"type":int(a[1]),"a":int(a[2]),"b":int(a[3]),"min":int(a[4]),"name":a[5],"description":a[6],"reward":int(a[7]),"raw":int(a[8]),"attribute":int(a[9]),"open":int(a[10])==1,"image":a[11],"order":a[12],"hidden":int(a[13])==1,"group":current,"fp":" ".join(a).sha256_text()}
		r.predicate=condition(r);rows[r.id]=r
	if rows.is_empty() or groups.is_empty():return no("原表无人物成就。")
	# Actual map names, not inferred from either filenames or reused logical domains.
	var names=reader._bytes("ini/map.dat",16*1024*1024)
	if not names.is_empty() and names.find(0)<0:
		stamps[reader.locate("ini/map.dat")]=FileAccess.get_sha256(reader.locate("ini/map.dat"))
		var codec=DB.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
		var duplicates={}
		for line in codec._decode(names,codec._utf8_probe(names)).split("\n",false):
			var a=line.strip_edges().replace("\t"," ").split(" ",false)
			if a.size()>1 and a[0].is_valid_int():
				if map_names.has(a[0]):duplicates[a[0]]=true
				else:map_names[a[0]]=a[1]
		for id in duplicates:map_names.erase(id)
	why="本机原成人物成就%d项、原分段%d个；仅有据谓词及可用奖生效。"%[rows.size(),groups.size()]
	return true
func fresh()->bool:
	if rows.is_empty() or config()!=settings:return false
	for p in stamps:
		if FileAccess.get_sha256(p)!=stamps[p]:return false
	return true
static func condition(r:Dictionary)->String:
	if not r.open:return ""
	match r.type:
		1:
			if r.a==0 and r.b==0 and r.id=="1" and r.name=="欢迎光临" and r.description.begins_with("初次进入开心"):return "welcome"
		2:
			if r.b==0 and r.a>=1 and r.a<=250 and r.description=="人物等级达到%d级"%r.a:return "level"
		7:
			if r.a>=1 and r.a<=12 and r.b>=1 and r.b<=12 and r.description.contains("技能") and (r.description.contains("学会") or r.description.contains("达到%d级"%r.a)):return "skill"
		8:
			if r.a>=1 and r.a<=4 and r.b>=1 and r.b<=10 and r.description.contains("穿戴") and r.description.contains(["","良品","上品","精品","仙品"][r.a]):return "quality"
		11:
			if r.a>=1 and r.a<=200 and r.b>=1 and r.b<=10 and r.description=="拥有%d只%d星以上幻兽"%[r.b,r.a]:return "petstar"
		41:
			if r.a>=1 and r.b==0 and r.description.begins_with("发现新地图："):return "map"
	return ""
static func record_ok(d)->bool:
	if not d is Dictionary or d.size()!=8 or not d.get("fp") is String or d.fp.length()!=64 or not d.fp.is_valid_hex_number() or d.get("state") not in ["ready","claimed"]:return false
	for q in [["kind",0,2],["raw",0,1000000000],["points",0,10000],["xp",0,100000000000],["observed",1,Rest.MAX_TIME],["claimed",0,Rest.MAX_TIME]]:
		if not Role._exact_int(d.get(q[0]),q[1],q[2]):return false
	if d.state=="ready":return d.points==0 and d.xp==0 and d.claimed==0
	if d.claimed<d.observed:return false
	return (d.kind==0 and d.points==d.raw and d.xp==0) or (d.kind==1 and d.points==0)
static func ledger(p:Dictionary,denom:int=1000)->Dictionary:
	var owner=Rest.owner(p)
	if owner=="":return {}
	if not p.has(KEY):return {"schema":1,"owner":owner,"denominator":denom,"remainder":0,"records":{}}
	var o=p[KEY]
	if not o is Dictionary or o.size()!=5 or o.get("schema")!=1 or o.get("owner")!=owner or not Role._exact_int(o.get("denominator"),1,100000) or not Role._exact_int(o.get("remainder"),0,int(o.denominator)-1) or not o.get("records") is Dictionary or o.records.size()>2048:return {}
	for id in o.records:
		if not id is String or not id.is_valid_int() or id.begins_with("-") or not record_ok(o.records[id]):return {}
	return o.duplicate(true)
## Previously earned source-verified receipts remain vested even if the original root is temporarily unavailable or replaced.
## The receipt IDs cannot be issued again from a changed source; no retraction/regrant of settled points.
static func points(p:Dictionary)->int:
	if not p.has(KEY):return 0
	var o=ledger(p)
	if o.is_empty():return -1
	var sum=0
	for d in o.records.values():
		if d.state=="claimed" and d.kind==0:sum+=int(d.points)
	return sum if sum<=20000 else -1
func real_domain(w)->String:
	if not is_instance_valid(w) or not w.state().external or w.state().tour or w.state().source!=root or not w.has_viewable_source_terrain():return ""
	if map_labels==null:
		map_labels=Maps.new();map_labels.scan(root)
	var a=map_labels.domains(w)
	if a.size()!=1 or not map_labels.fresh() or not map_names.has(a[0]):return ""
	return str(a[0])
func context_facts(p:Dictionary,book,domain:String="")->Dictionary:
	var stats={"level":int(p.level),"skill":[],"quality":[],"petstar":[],"map":domain}
	if book==null:return stats
	var role=Role.get_role(p);var school=int(role.get("school_id",0))
	var svc=book.school_training if school==2 else book.combat_school_advanced.get(school)
	if svc!=null:
		var r=svc.read(p)
		if r.ok:
			for id in svc.granted(p):
				if Role._exact_int(r.known.get(id),1,12):stats.skill.append(int(r.known[id]))
	var worn=[]
	for slot in Gear.SLOTS:
		var id=Gear.worn(p,slot)
		if id!="":worn.append(id)
	for slot in book.armor.LABEL:
		var id=book.armor.worn(p,slot)
		if id!="":worn.append(id)
	var hand=Iron.hand(p)
	if hand!="" and hand==Iron.mode(p,book.iron_weapon_facts):worn.append(hand)
	var unique={}
	for id in worn:
		if unique.has(id) or not p.inventory.has(id) or not Role._exact_int(p.inventory[id],1,999999):continue
		var rec=book.quality_source.entry(id)
		if rec.is_empty() or not book.quality_source.entry_current(id) or not Role._exact_int(rec.get("quality_rank"),0,4):continue
		unique[id]=true;stats.quality.append(int(rec.quality_rank))
	var individuals={}
	for pet in p.get("pets",{}).values():
		if not pet is Dictionary or not pet.get("birth6") is Dictionary or pet.birth6.get("type_id")!=pet.get("type_id") or not pet.birth6.get("uid") is String or not Role._exact_int(pet.get("total_stars"),0,10000):continue
		var uid=pet.birth6.uid
		if uid=="" or individuals.has(uid):continue
		individuals[uid]=true;stats.petstar.append(int(pet.total_stars))
	return stats
func achieved(r:Dictionary,f:Dictionary)->bool:
	if r.predicate=="" or int(f.level)<r.min:return false
	match r.predicate:
		"welcome":return true
		"level":return int(f.level)>=r.a
		"map":return r.description=="发现新地图："+str(map_names.get(str(r.a),"")) and f.map==str(r.a)
		"skill","quality","petstar":
			if r.predicate=="quality" and r.b>8:return false # unverified missing original slots, never count repeated same item
			var ct=0
			for n in f[r.predicate]:
				if int(n)>=r.a:ct+=1
			return ct>=r.b
	return false
func observe(p:Dictionary,book,domain:String="")->Dictionary:
	if not fresh() or not Role._exact_int(p.get("level"),1,1000000):return {}
	var d=ledger(p,int(settings.reward_milli_per_ball))
	if d.is_empty():return {}
	var facts=context_facts(p,book,domain)
	for id in rows:
		var r=rows[id]
		if d.records.has(id) or not achieved(r,facts):continue
		d.records[id]={"fp":r.fp,"kind":r.reward,"raw":r.raw,"state":"ready","points":0,"xp":0,"observed":Rest.now(),"claimed":0}
	return d
func can_claim(r:Dictionary,d:Dictionary)->bool:
	var got=d.get("records",{}).get(r.id,{})
	if got.is_empty() or got.state!="ready" or got.fp!=r.fp or got.kind!=r.reward or got.raw!=r.raw or not r.open or r.predicate=="":return false
	return (r.reward==0 and r.raw>0 and r.raw<=10000) or (r.reward==1 and r.raw>0)
func ball_exp()->int:
	if int(settings.get("ball_exp_override",0))>0:return int(settings.ball_exp_override)
	var cfg=load("res://game/body_expball.gd").rules()
	return int(cfg.get("hero_xp",0))
func reward_text(r:Dictionary,d:Dictionary)->String:
	if r.reward==0:return "自由属性点 +"+str(r.raw)
	if r.reward==2:return "原物品 "+str(r.raw)+" · 礼包领取待核"
	var denominator=int(d.get("denominator",settings.get("reward_milli_per_ball",1000)))
	if int(d.get("remainder",0))==0:denominator=int(settings.get("reward_milli_per_ball",denominator))
	var base=ball_exp();var sum=int(r.raw)*base+int(d.get("remainder",0))
	return ("%.3f球 · 本机+%d经验%s"%[float(r.raw)/denominator,floori(float(sum)/denominator),"（余数留存）" if sum%denominator!=0 else ""]) if base>0 else "原经验份数%d · 本机球收益未核"%r.raw
func claim(p:Dictionary,id:String,book)->Dictionary:
	if not fresh() or not rows.has(id):return fail("原表或参数已经变化，请重开。")
	var d=ledger(p,int(settings.reward_milli_per_ball))
	var r=rows[id]
	if d.is_empty() or not can_claim(r,d):return fail("成就未达成、已领、原资料变化或奖励尚未接入。")
	var record=d.records[id]
	var next=p.duplicate(true);var gain=0
	if r.reward==0:
		var before=points(p)
		if before<0 or before+r.raw>20000:return fail("原自由点记录无效或超过守护上限。")
		# Actual ability to use the new pool must be verified before consuming claim.
		if book==null or not book.hero_training.status(p).ok:return fail("本机自由配点资料未核，先恢复原表。")
		record.points=r.raw
	elif r.reward==1:
		var base=ball_exp();var denom=int(settings.reward_milli_per_ball)
		if base<=0:return fail("本机人物经验球收益未配置。")
		if d.denominator!=denom:
			if d.remainder!=0:return fail("先保留原分母以兑现既有经验小数余量；没有领取。")
			d.denominator=denom
		var units=int(r.raw)*base+int(d.remainder)
		@warning_ignore("integer_division")
		gain=units/denom
		d.remainder=units%denom
		var legacy=int(book.values.level_xp)
		if ResourceLoader.exists("res://game/experience_progression.gd"):
			var xp=load("res://game/experience_progression.gd").apply_hero(next,gain,legacy)
			if not xp.ok or int(xp.get("discarded",0))>0:return fail("人物已达本机经验上限或曲线无效；保留可领奖。")
		else:
			# Compatibility on the pre-M42 baseline; a source-curve marker can never fall through here.
			if p.has("experience_curve_v1") or not Role._exact_int(p.get("xp"),0,100000000000) or legacy<=0 or int(p.xp)>=legacy:return fail("人物经验曲线未核。")
			var sum=int(next.xp)+gain
			@warning_ignore("integer_division")
			next.level+=sum/legacy
			next.xp=sum%legacy
		record.xp=gain
	record.state="claimed";record.claimed=Rest.now()
	if record.claimed<record.observed:return fail("本机时钟回拨，保留未领取。")
	d.records[id]=record;next[KEY]=d
	return {"ok":true,"profile":next,"points":int(record.points),"xp":gain,"message":"本机领取："+r.name+"。"+("自由属性点 +"+str(record.points) if r.reward==0 else "人物经验 +"+str(gain)+"，小数余量保留。")}
