extends RefCounted
## Pure local material-account consumer. Independent per-UID progression;
## no original ordinary stars, skill/profession, model, or native equip slot.
const Role=preload("res://game/role_creation.gd")
const Reader=preload("res://world/source_reader.gd")
const KEY="local_pet_tempering_v1"
const SCHEMA="kx.local-pet-tempering/1"
const BASE="res://rules/local_pet_tempering.json"
const LOCAL="user://local_pet_tempering.local.json"
const LIMITS={"score1":[1,1000000],"score2":[1,1000000],"score3":[1,1000000],
	"stone_grade1":[0,8],"stone_grade2":[0,8],"stone_grade3":[0,8],
	"stone_qty1":[1,20],"stone_qty2":[1,20],"stone_qty3":[1,20],
	"gear_grade1":[1,12],"gear_grade2":[1,12],"gear_grade3":[1,12],
	"hp_bp":[0,2000],"atk_bp":[0,2000],"def_bp":[0,2000],"spd_bp":[0,2000]}
const LIMIT=1000
static func norm(v)->Dictionary:
	if not v is Dictionary or v.size()!=LIMITS.size()+2 or v.get("schema")!=SCHEMA or not v.get("enabled") is bool:return {}
	var d=v.duplicate(true)
	for k in LIMITS:
		if not Role._exact_int(d.get(k),LIMITS[k][0],LIMITS[k][1]):return {}
		d[k]=int(d[k])
	for prefix in ["score","stone_grade","gear_grade"]:
		if d[prefix+"1"]>d[prefix+"2"] or d[prefix+"2"]>d[prefix+"3"]:return {}
	return d
static func config()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if norm(d).is_empty():return {}
	var dir=DirAccess.open("user://")
	if not dir or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var a=JSON.parse_string(f.get_as_text());f.close()
		if not a is Dictionary:return {}
		for k in a:
			if k!="enabled" and not LIMITS.has(k):return {}
			d[k]=a[k]
	return norm(d)
static func hash_ok(s)->bool:return s is String and s.length()==64 and s.is_valid_hex_number()
static func uid_ok(s)->bool:return s is String and not s.is_empty() and s.length()<=160
static func id_ok(s)->bool:return s is String and s.length()<=8 and s.is_valid_int() and int(s)>0 and str(int(s))==s
static func require(policy:Dictionary,tier:int)->Dictionary:
	var t=str(tier)
	return {"score":int(policy["score"+t]),"grade":int(policy["stone_grade"+t]),"qty":int(policy["stone_qty"+t]),"min_gear":int(policy["gear_grade"+t])}
static func canonical_policy(policy:Dictionary)->Array:
	var p=norm(policy);var keys=LIMITS.keys();keys.sort()
	var a=[SCHEMA,p.enabled]
	for k in keys:a.append(p[k])
	return a
static func seal(r:Dictionary)->String:
	return JSON.stringify([r.uid,r.pet_uid,r.type,r.pet_fp,r.species_proof,int(r.tier),int(r.at),int(r.score),int(r.grade),int(r.qty),
		r.gear_uid,r.gear_item,int(r.gear_grade),r.context,r.stone_source,r.forge_source,canonical_policy(r.policy)]).sha256_text()
static func state(p:Dictionary,owner:String)->Dictionary:
	var out={"data":{"schema":SCHEMA,"owner":owner,"receipts":[]},"pets":{},"gear":{},"stones":{},"last":0}
	if owner=="":return {}
	if not p.has(KEY):return out
	var d=p[KEY]
	if not d is Dictionary or d.size()!=3 or d.get("schema")!=SCHEMA or d.get("owner")!=owner or not d.get("receipts") is Array or d.receipts.is_empty() or d.receipts.size()>LIMIT:return {}
	var seen={}
	for r in d.receipts:
		if not r is Dictionary or r.size()!=18 or not hash_ok(r.get("uid")) or seen.has(r.uid) or not uid_ok(r.get("pet_uid")) or not id_ok(r.get("type")) or not hash_ok(r.get("pet_fp")) or not hash_ok(r.get("species_proof")) or not hash_ok(r.get("context")) or not hash_ok(r.get("stone_source")) or not hash_ok(r.get("forge_source")) or not hash_ok(r.get("gear_uid")) or out.gear.has(r.gear_uid) or not id_ok(r.get("gear_item")) or not hash_ok(r.get("seal")):return {}
		var prev=out.pets.get(r.pet_uid,{})
		var wanted=1 if prev.is_empty() else int(prev.tier)+1
		var policy=norm(r.get("policy"))
		if policy.is_empty() or not policy.enabled or not Role._exact_int(r.get("tier"),wanted,wanted) or wanted>3 or not Role._exact_int(r.get("at"),maxi(1,int(out.last)),99999999999):return {}
		if not prev.is_empty() and (prev.type!=r.type or prev.pet_fp!=r.pet_fp or prev.species_proof!=r.species_proof or prev.context!=r.context or prev.stone_source!=r.stone_source or prev.forge_source!=r.forge_source or norm(prev.policy)!=policy):return {}
		var cost=require(policy,wanted)
		var gear_grade=int(int(r.gear_item)%1000/10)
		if not Role._exact_int(r.get("score"),cost.score,1000000) or not Role._exact_int(r.get("grade"),cost.grade,cost.grade) or not Role._exact_int(r.get("qty"),cost.qty,cost.qty) or not Role._exact_int(r.get("gear_grade"),cost.min_gear,12) or gear_grade!=int(r.gear_grade) or seal(r)!=r.seal:return {}
		out.gear[r.gear_uid]=r.duplicate(true)
		var k=str(int(r.grade));out.stones[k]=int(out.stones.get(k,0))+int(r.qty)
		out.pets[r.pet_uid]=r.duplicate(true);out.last=int(r.at);seen[r.uid]=true
	out.data=d.duplicate(true)
	return out
static func context(source:String)->Dictionary:
	# Only original local-source eligibility and exact raw file identities.
	# Unknown _0..4 field meanings never become original combat values.
	if source=="":return {}
	var rd=Reader.new();rd.open(source)
	var signs={}
	for rel in ["version.dat","ini/sdb_tsv/EudemonExceedAttr.tsv","ini/PetParadise.dat","ini/sdb_tsv/ItemType.tsv"]:
		var path=rd.locate(rel);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if not f or f.get_length()<1 or f.get_length()>67108864:return {}
		var digest=FileAccess.get_sha256(path);f.close()
		if not hash_ok(digest):return {}
		signs[rel]=digest
	if FileAccess.get_file_as_string(rd.locate("version.dat")).strip_edges()!="5670":return {}
	var p=rd.locate("ini/sdb_tsv/EudemonExceedAttr.tsv")
	var raw=FileAccess.get_file_as_bytes(p)
	if raw.size()>1048576 or raw.has(0):return {}
	var t=raw.get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	var wanted=["uTypeID","ucCanBeImprove"]
	for i in range(5):wanted.append("ucInitAddValue_%d"%i)
	for i in range(5):wanted.append("ucGrowAddValue_%d"%i)
	if t.is_empty() or Array(t[0].strip_edges().split("\t",true))!=wanted:return {}
	var rows={}
	for i in range(1,t.size()):
		var a=t[i].strip_edges().split("\t",true)
		if a.size()!=12 or not id_ok(a[0]) or rows.has(a[0]) or a[1] not in ["0","1"]:return {}
		var r=[]
		for j in range(2,12):
			if not a[j].is_valid_int() or int(a[j])<0 or int(a[j])>10000000:return {}
			r.append(int(a[j]))
		rows[a[0]]={"eligible":a[1]=="1","raw_initial":r.slice(0,5),"raw_growth":r.slice(5,10),"proof":JSON.stringify([a[0],a[1],r]).sha256_text()}
	if rows.size()!=124:return {}
	return {"signature":JSON.stringify(signs,"",true).sha256_text(),"rows":rows}
