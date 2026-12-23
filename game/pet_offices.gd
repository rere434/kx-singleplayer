extends RefCounted
## Original 5670 officer catalogue with two bounded local routes. Never grants a pet.
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Journal=preload("res://game/pet_journal.gd")
const KEY="local_pet_offices"
const SCHEMA="kx.pet-offices/1"
const POLICY="res://rules/pet_offices.json"
const LOCAL="user://pet_offices.local.json"
const FILES=["EudemonOfficial.ini","EudemonOfficialGui.ini","EudemonOfficialTypeInfo.ini"]
const VERIFIED={"3":{"name":"法泉军师","species":{"200110":"火云老道","311500":"法狮"},"hero":25,"pet":20,"side":"Civil"},"7":{"name":"益战军师","species":{"401800":"酋长","111300":"伏水麒麟"},"hero":70,"pet":65,"side":"Civil"}}
var root_path=""
var rows={}
var positions=[]
var names={}
var hashes={}
var invalid_rows=[]
var admitted={}
var births
var issue=""
static func exact(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not p is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if not p.has(k):return {}
			p[k]=q[k]
	if p.size()!=5 or p.get("schema")!=SCHEMA or not p.get("enabled") is bool or not p.get("power_extended_source") is bool or p.get("mana_rounding") not in ["nearest","floor","ceil"] or p.get("mana_high_mode") not in ["incremental","current_band"]:return {}
	return p
func fail(msg:String)->bool:
	issue=msg;admitted.clear();return false
func load_original(path:String,ledger)->bool:
	root_path=path;births=ledger;rows={};positions=[];names={};hashes={};invalid_rows=[];admitted={};issue=""
	var c=Codec.new();c.root_path=path;c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if Role._read(c,"version.dat",128).get_string_from_ascii().strip_edges()!="5670":return fail("需已核本机5670官职源表。")
	var texts=[]
	for f in FILES:
		var raw=Role._read(c,"ini/"+f,1024*1024)
		if raw.is_empty() or raw.find(0)>=0:return fail("原官职表缺失："+f)
		var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(raw);hashes[f]=h.finish().hex_encode();texts.append(c._decode(raw,c._utf8_probe(raw)))
	var seen={}
	for line in texts[0].split("\n",false):
		var a=line.strip_edges().split(" ",false)
		if a.is_empty():continue
		if a.size()!=5 or not a[0].is_valid_int() or not a[1].is_valid_int() or not a[2].is_valid_int() or not a[4].is_valid_int() or int(a[2])!=int(a[4]) or not exact(int(a[2]),0,1000):return fail("源官职行键异常。")
		var k="%s/%s/%s"%[a[1],a[0],a[2]]
		if seen.has(k):return fail("源官职行重复。")
		seen[k]=true;var v=[]
		for n in a[3].split(",",true):
			if not n.is_valid_int() or not exact(int(n),0,100000000):v=[];break
			v.append(int(n))
		if v.is_empty():invalid_rows.append(k);continue
		if not rows.has(a[1]):rows[a[1]]={}
		if not rows[a[1]].has(a[0]):rows[a[1]][a[0]]={}
		rows[a[1]][a[0]][int(a[2])]=v
	var section=""
	for line in texts[1].split("\n",false):
		var s=line.strip_edges()
		if s.is_empty() or s.begins_with(";") or s.begins_with("Amount="):continue
		if s.begins_with("[") and s.ends_with("]"):section=s.substr(1,s.length()-2);continue
		var a=s.split(" ",false)
		if a.size()!=6 or section not in ["Arm","Civil"] or Array(a).any(func(t):return not t.is_valid_int()):return fail("原官职UI位置异常。")
		positions.append({"side":section,"position":int(a[0]),"id":a[1],"hero":int(a[2]),"school":int(a[3]),"pet":int(a[4]),"raw_flag":int(a[5])})
	section=""
	for line in texts[2].split("\n",false):
		var s=line.strip_edges()
		if s.begins_with("[") and s.ends_with("]"):section=s.substr(1,s.length()-2);continue
		if s.begins_with("Name=") and section.is_valid_int():
			if names.has(section):return fail("原官职名称重复。")
			names[section]=s.trim_prefix("Name=")
	for id in VERIFIED:
		var f=VERIFIED[id]
		if names.get(id)!=f.name or not rows.has(id):continue
		var pos=positions.filter(func(x):return x.id==id and x.side==f.side and x.hero==f.hero and x.pet==f.pet and x.school==0)
		if pos.size()!=1:continue
		var valid_species={}
		for sid in f.species:
			if ledger==null or ledger.version!="5670" or ledger.rows.get(sid,{}).get("name")!=f.species[sid] or not rows[id].has(sid):continue
			var ranks=rows[id][sid]
			var anchors={0:5,10:15,20:25,30:40,40:60,50:90,60:120,70:150} if id=="3" else {5:1,10:2,15:3,20:4,25:5,30:6}
			var good=true
			for n in anchors:
				if ranks.get(n,[]).is_empty() or int(ranks[n][0])!=int(anchors[n]):good=false
			if good:valid_species[sid]=true
		if not valid_species.is_empty():admitted[id]=valid_species
	return not admitted.is_empty()
func fresh()->bool:
	if hashes.size()!=FILES.size():return false
	var c=Codec.new();c.root_path=root_path
	for f in FILES:
		var path=c._safe_file(["ini",f])
		if path.is_empty() or FileAccess.get_size(path)>1024*1024 or FileAccess.get_sha256(path)!=hashes[f]:return false
	return true
static func records(p:Dictionary)->Dictionary:
	var state=p.get(KEY,{"schema":SCHEMA,"roles":{}})
	if not state is Dictionary or state.size()!=2 or state.get("schema")!=SCHEMA or not state.get("roles") is Dictionary:return {}
	var used={}
	for id in state.roles:
		var r=state.roles[id]
		if not VERIFIED.has(id) or not r is Dictionary or r.size()!=3 or not r.get("key") is String or str(r.key).is_empty() or not r.get("uid") is String or str(r.uid).is_empty() or used.has(r.uid) or not VERIFIED[id].species.has(r.get("type")):return {}
		used[r.uid]=true
	return state
func candidate(p:Dictionary,id:String,key:String,projection:Dictionary={}) -> Dictionary:
	var settings=cfg()
	if settings.is_empty() or not settings.enabled or not admitted.has(id) or Role.get_role(p).is_empty() or records(p).is_empty() or not exact(p.get("level"),VERIFIED[id].hero,9999):return {}
	if not p.get("pets") is Dictionary or not p.pets.has(key):return {}
	var pet=p.pets[key]
	if not pet is Dictionary or not admitted[id].has(pet.get("type_id")) or not exact(pet.get("level"),VERIFIED[id].pet,9999):return {}
	var uid=births.inspect(pet)
	if not uid.get("ok",false):return {}
	var proof=Journal.proof(pet)
	if proof.get("route") not in ["ordinary_local","bamboo_field_contract","contract","local_egg_hatch"]:return {}
	var projected=Journal.project(p,births) if projection.is_empty() else projection
	if not projected.get("intact",false):return {}
	var individuals=projected.get("individuals",[])
	# Journal projects every roster/cage/home/sealed location and invalidates duplicate UIDs.
	if not individuals is Array:return {}
	var picked=individuals.filter(func(v):return v.get("uid")==uid.uid and v.get("location")=="roster" and v.get("key")==key and v.get("verified")==true)
	if picked.size()!=1:return {}
	for other in records(p).roles:
		if other!=id and records(p).roles[other].uid==uid.uid:return {}
	var rank=Star.effective(pet)
	if rank<0:return {}
	return {"key":key,"uid":uid.uid,"type":pet.type_id,"stars":rank,"name":str(pet.get("name",""))}
func effect(id:String,r:Dictionary,settings:Dictionary)->Dictionary:
	if r.is_empty():return {}
	var stars=int(r.stars);var ranks=rows.get(id,{}).get(r.type,{})
	var use_stars=mini(stars,70) if id=="3" else (mini(stars,30) if not settings.power_extended_source else stars)
	var best=-1
	for n in ranks:
		if int(n)<=use_stars:best=maxi(best,int(n))
	var delta=0 if best<0 else int(ranks[best][0])
	var flat=0
	if id=="3" and stars>70:
		# The guide lists 50/65/100 per star after 70/80/90; the boundary accumulation
		# is not recovered, so both explicit local interpretations are configurable.
		flat=mini(stars-70,10)*50+clampi(stars-80,0,10)*65+maxi(0,stars-90)*100
		if settings.mana_high_mode=="current_band":flat=(stars-70)*(100 if stars>90 else (65 if stars>80 else 50))
	return {"rank":best,"stars":stars,"mana_bp":delta*10 if id=="3" else 0,"mana_flat":flat,"power":delta if id=="7" else 0}
func bonuses(p:Dictionary,base_mp:int)->Dictionary:
	var out={"mp":0,"power":0,"parts":[]}
	var state=records(p);var settings=cfg()
	if state.is_empty() or settings.is_empty() or not settings.enabled or state.roles.is_empty() or not fresh():return out
	var j=Journal.project(p,births)
	for id in state.roles:
		var r=state.roles[id];var active=candidate(p,id,r.key,j)
		if active.is_empty() or active.uid!=r.uid or active.type!=r.type:continue
		var e=effect(id,active,settings)
		if e.is_empty():continue
		var ratio=float(base_mp)*float(e.mana_bp)/10000.0
		var gain=int(e.mana_flat)+(floori(ratio) if settings.mana_rounding=="floor" else (ceili(ratio) if settings.mana_rounding=="ceil" else roundi(ratio)))
		out.mp+=gain;out.power+=int(e.power);e.merge(active);e.role=id;e.actual_mp=gain;out.parts.append(e)
	return out
func plan(p:Dictionary,id:String,key:String)->Dictionary:
	var state=records(p)
	if state.is_empty() or not VERIFIED.has(id) or not fresh() or Role.get_role(p).is_empty():return {}
	var next=p.duplicate(true);var dest=state.duplicate(true)
	if key.is_empty():
		if not dest.roles.has(id):return {}
		dest.roles.erase(id)
	else:
		var r=candidate(p,id,key)
		if r.is_empty():return {}
		var old={"key":key,"uid":r.uid,"type":r.type}
		if dest.roles.get(id)==old:return {}
		dest.roles[id]=old
	next[KEY]=dest
	return {"before":JSON.stringify(p).sha256_text(),"root":root_path,"id":id,"key":key,"next":next}
func commit(p:Dictionary,pending:Dictionary,persist:Callable)->Dictionary:
	if pending.is_empty() or pending.get("root")!=root_path or pending.get("before")!=JSON.stringify(p).sha256_text() or not persist.is_valid():return {"ok":false,"message":"选择/资源/存档已改变，无改动。"}
	var now=plan(p,pending.id,pending.key)
	if now.is_empty() or now.next!=pending.next:return {"ok":false,"message":"原资格改变或任职计划失效，无改动。"}
	var r=persist.call(now.next)
	if not r.get("ok",false):return r
	p.clear();p.merge(now.next,true)
	return {"ok":true,"message":"原官职更改已写入本机。"}
