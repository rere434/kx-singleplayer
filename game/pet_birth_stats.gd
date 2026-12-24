extends RefCounted
## This is an offline individual record. The source table has species bounds, never a player's rolled value.
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
const LocalPath=preload("res://runtime/local_path.gd")
const REVIEW_SCHEMA="kx.reviewed-species-bridge/1"
const REVIEW_FILES={"version.dat":256,"ini/EudemonType.ini":4194304,"ini/SynPetEgg.ini":1048576,"ini/BuyEggType.ini":1048576,"ini/sdb_tsv/ItemType.tsv":16777216,"ini/monstertype.ini":8388608,"ani/EudemonFace.ani":4194304,"data/eudemonface/00442.dds":2097152}
const REVIEW_LOCAL={"hp":[8,280],"mp":[5,100],"atk":[3,100],"def":[1,54],"agi":[2,112],"luck":[0,100]}
const REVIEW_BOUNDS={"hp":[8,280],"mp":[5,100],"atk":[3,100],"def":[1,54],"agi":[1,77],"luck":[0,100]}
const REVIEW_AUTHORITY="宝典PID 15 优先（多源人工复核，非官网明确外键）；仅初始六维"
var review_cache={}
var codex_input=""
const Keys=["hp","mp","atk","def","agi","luck"]
const Titles={"hp":"生命","mp":"法力","atk":"攻击","def":"防御","agi":"敏捷","luck":"幸运"}
const Cols={"hp":2,"mp":5,"atk":8,"def":11,"agi":17,"luck":14}
const BASE="res://rules/pet_birth_policy.json"
const OVER="user://pet_birth.local.json"
const SCHEMA="kx.pet-individual/1"
var rows={};var root_path="";var version="";var policy={};var message=""
var rolls=RandomNumberGenerator.new()
func _init():rolls.randomize()
static func bad(s:String)->Dictionary:return {"ok":false,"message":s}
static func policy_for(base,patch):
	if not base is Dictionary or base.size()!=3 or base.get("schema")!="kx.pet-birth-policy/1" or not patch is Dictionary:return bad("个体初始参数格式不合法")
	var out={}
	for key in ["rate_weight_percent","combat_per_point"]:
		var limits=Keys if key=="rate_weight_percent" else ["hp","mp","atk","def","agi"]
		var orig=base.get(key)
		if not orig is Dictionary or orig.size()!=limits.size():return bad("个体初始参数缺项")
		out[key]=orig.duplicate()
		if patch.has(key):
			if not patch[key] is Dictionary:return bad("个体初始参数需为对象")
			for k in patch[key]:
				if not k in limits:return bad("不认识的个体参数："+str(k))
				out[key][k]=patch[key][k]
		for k in limits:
			if not Role._exact_int(out[key].get(k),0,100 if key=="rate_weight_percent" else 10):return bad("个体参数不在范围内："+k)
			out[key][k]=int(out[key][k])
	for key in patch:
		if not key in ["rate_weight_percent","combat_per_point"]:return bad("不认识的参数组："+str(key))
	return {"ok":true,"value":out}
func open(source:String,codex_path:String="user://kx_codex/catalog.json")->Dictionary:
	codex_input=codex_path
	rows={};policy={};root_path=source;version="";message="";review_cache={}
	var patch={}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>16384:message="无法读取个体本机配置";return bad(message)
		patch=JSON.parse_string(f.get_as_text())
	var pp=policy_for(JSON.parse_string(FileAccess.get_file_as_string(BASE)),patch)
	if not pp.ok:message=pp.message;return pp
	policy=pp.value
	if not source.is_absolute_path():message="缺少本机资料目录";return bad(message)
	var c=Codec.new();c.root_path=source
	var ver=Role._read(c,"version.dat",128).get_string_from_ascii().strip_edges()
	if ver!="5670":message="当前客户端版本没有核对过初始范围列，仍保留旧记录。";return bad(message)
	version=ver
	var data:PackedByteArray=Role._read(c,"ini/EudemonType.ini",4*1024*1024)
	var dup={};var pos=0;c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	while pos<data.size():
		var end=data.find(10,pos);if end<0:end=data.size()
		var raw=data.slice(pos,end);pos=end+1
		if raw.size()<16 or raw.size()>8192:continue
		# Only numeric cells. Decode ASCII identically regardless of the GBK pet name.
		var fields=raw.get_string_from_ascii().strip_edges().split("\t",true)
		if fields.size()<81 or not fields[0].is_valid_int():continue
		var id=fields[0]
		if rows.has(id) or dup.has(id):rows.erase(id);dup[id]=true;continue
		var bounds={};var ok=true
		for k in Keys:
			var col=int(Cols[k]);var lo=fields[col].strip_edges();var hi=fields[col+1].strip_edges()
			if not lo.is_valid_int() or not hi.is_valid_int() or int(lo)<0 or int(hi)<int(lo) or int(hi)>100000:ok=false;break
			bounds[k]=[int(lo),int(hi)]
		if not ok:continue
		# Hash numeric row+name bytes rather than a filesystem location or opaque account identifier.
		var hc=HashingContext.new();hc.start(HashingContext.HASH_SHA256);hc.update(raw)
		var start=raw.find(9)+1;var stop=raw.find(9,start)
		var name=c._decode(raw.slice(start,stop),false)
		var fingerprint=hc.finish().hex_encode()
		rows[id]={"name":name,"bounds":bounds,"local_bounds":bounds.duplicate(true),"fingerprint":fingerprint,"base_fingerprint":fingerprint,"authority":"客户端5670物种行（无已核实宝典桥）","conflicts":{},"bridge":{}}
	if rows.is_empty():message="本机物种明文表缺失或没有有效行";return bad(message)
	var bridges=load_codex(codex_path)
	return {"ok":true,"rows":rows.size(),"bridges":bridges}
func _review_valid(proof,id:String,row:Dictionary)->bool:
	# Reviewed identities are deliberately a narrow, versioned local contract,
	# not a new name-matching engine. Exactly one independently adjudicated pair.
	if not proof is Dictionary or proof.size()!=12 or id!="100700" or row.name!="魔灯" or row.local_bounds!=REVIEW_LOCAL or version!="5670":return false
	if proof.get("schema")!=REVIEW_SCHEMA or proof.get("kind")!="reviewed_multisource" or not Role._exact_int(proof.get("official_pid"),15,15) or proof.get("client_type")!=id or proof.get("client_version")!=version or proof.get("official_foreign_key")!=false or proof.get("placeholder_excluded")!="424100":return false
	if proof.get("client_row_sha256")!=row.base_fingerprint or proof.get("official_portrait_url")!="https://img8.99.com/kx/images/guide/hsbd/head/head15.jpg" or proof.get("official_portrait_sha256")!="e8d92effea64eeb1fd401ca6f957dd23406724a310897031593b2efd21bb50bf":return false
	if not proof.get("source_ref") is String or proof.source_ref.length()>512 or not proof.source_ref.contains("非官网PID外键"):return false
	var hashes=proof.get("source_hashes")
	if not hashes is Dictionary or hashes.size()!=REVIEW_FILES.size() or hashes.get("data/eudemonface/00442.dds")!="28c36d9a06b3c51563304f92b08b48f317f52f85b226dbceeb1ce3b5d32bfe97":return false
	var key=JSON.stringify(proof,"",true).sha256_text()
	if review_cache.has(key):return review_cache[key]
	for rel in REVIEW_FILES:
		var digest=hashes.get(rel)
		if not digest is String or digest.length()!=64 or not digest.is_valid_hex_number():review_cache[key]=false;return false
		var file=LocalPath.file(root_path,rel)
		if file.is_empty():review_cache[key]=false;return false
		var f=FileAccess.open(file,FileAccess.READ)
		if f==null or f.get_length()>REVIEW_FILES[rel]:review_cache[key]=false;return false
		f=null
		if FileAccess.get_sha256(file)!=digest:review_cache[key]=false;return false
	review_cache[key]=true;return true
func load_codex(path:String)->int:
	# catalog is created by our explicit local import. It is not a remote URL or a model lookup.
	if path.is_empty() or not FileAccess.file_exists(path):return 0
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>24*1024*1024:return 0
	var j=JSON.parse_string(f.get_as_text());f=null
	if not j is Dictionary or j.get("schema")!="kx.codex/1" or not j.get("pets") is Array or not Role._exact_int(j.get("pet_count"),1,10000) or j.pets.size()!=int(j.pet_count):return 0
	var mappings={};var seen={};var pids={}
	for p in j.pets:
		if not p is Dictionary or not Role._exact_int(p.get("pid"),1,100000) or pids.has(int(p.pid)):return 0
		pids[int(p.pid)]=true
		var src=p.get("sources",{})
		var br=src.get("species_bound_bridge") if src is Dictionary else null
		if not br is Dictionary:continue
		var t=br.get("type_id")
		if not t is String or not rows.has(t):continue
		if seen.has(t):mappings.erase(t);continue
		seen[t]=true
		if p.get("name")!=rows[t].name or br.get("client_version")!=version or br.get("bound_semantics")!="individual_initial_integer_points" or not br.get("source_ref") is String or br.source_ref.strip_edges().is_empty() or br.source_ref.length()>512 or not br.get("codex_fields") is Array or not p.get("initial") is Dictionary:continue
		mappings[t]=p
	var linked=0
	var conv={"hp":"hp","mp":"mp","atk":"attack","def":"defense","agi":"agility","luck":"luck"}
	for t in mappings:
		var p=mappings[t];var br=p.sources.species_bound_bridge;var row=rows[t];var use=row.local_bounds.duplicate(true);var cf={};var used=[]
		var reviewed=br.has("reviewed")
		if reviewed and (not _review_valid(br.reviewed,t,row) or int(p.pid)!=15 or br.source_ref!=br.reviewed.source_ref):continue
		for k in Keys:
			var sk=conv[k]
			var edges=br.get("codex_bounds",{}).get(sk,["min","max"] if sk in br.codex_fields else []) if br.get("codex_bounds",{}) is Dictionary else []
			if not edges is Array or edges.is_empty():continue
			var q=p.initial.get(sk);if not q is Dictionary:continue
			var pair=use[k].duplicate()
			for edge in ["min","max"]:
				if edge in edges and Role._exact_int(q.get(edge),0,100000):pair[0 if edge=="min" else 1]=int(q[edge])
			if pair[0]>pair[1]:continue
			used.append(k)
			if row.local_bounds[k]!=pair:cf[k]={"client":row.local_bounds[k].duplicate(),"codex":pair.duplicate()}
			use[k]=pair
		if used.is_empty() or (reviewed and (used.size()!=Keys.size() or use!=REVIEW_BOUNDS)):continue
		row.bounds=use;row.conflicts=cf;row.bridge={"pid":int(p.pid),"source_ref":br.source_ref,"fields":used}
		row.authority="宝典PID %d 优先（明确同义物种桥）；其它项沿用客户端5670"%int(p.pid)
		if reviewed:
			row.bridge.reviewed=br.reviewed.duplicate(true);row.authority=REVIEW_AUTHORITY
		row.fingerprint=(row.base_fingerprint+"|"+JSON.stringify([use,row.bridge], "",true)).sha256_text()
		linked+=1
	return linked
func assign_new(pet:Dictionary,seat:String,independent_rng=null,receipt_uid:String="")->bool:
	var id=str(pet.get("type_id",""))
	if not rows.has(id) or pet.has("birth6"):return false
	var meta:Dictionary=rows[id];var stats={}
	var rng=rolls if independent_rng==null else independent_rng
	for key in Keys:stats[key]=rng.randi_range(int(meta.bounds[key][0]),int(meta.bounds[key][1]))
	pet.birth6={"schema":SCHEMA,"type_id":id,"client":version,"row_sha256":meta.fingerprint,"method":"local_uniform_in_species_range","uid":receipt_uid if not receipt_uid.is_empty() else seat+"-"+str(Time.get_ticks_usec())+"-"+str(rolls.randi()),"born":stats.duplicate(),"current":stats.duplicate(),"source":{"client_bounds":meta.local_bounds.duplicate(true),"used_bounds":meta.bounds.duplicate(true),"authority":meta.authority,"bridge":meta.bridge.duplicate(true),"conflicts":meta.conflicts.duplicate(true)}}
	return true
func inspect(pet:Dictionary)->Dictionary:
	var rec=pet.get("birth6");var id=pet.get("type_id")
	if not rec is Dictionary:return bad("无此个体出生记录：不从战斗面板、物种上下限或成长率反推。")
	if not rows.has(id):return bad(message if not message.is_empty() else "当前本机物种表缺少此种。")
	var row=rows[id]
	if rec.get("schema")!=SCHEMA or rec.get("method")!="local_uniform_in_species_range" or rec.get("type_id")!=id or rec.get("client")!=version:return bad("个体与本机物种/版本/源行不一致；原档不变。")
	var bounds=row.bounds;var authority=row.authority;var bridge=row.bridge;var conflicts=row.conflicts
	if rec.get("row_sha256")!=row.fingerprint:
		# The optional reviewed bridge must not invalidate or reroll already
		# acquired original individuals. Preserve their pre-bridge contract.
		var src=rec.get("source")
		if not row.bridge.has("reviewed") or rec.get("row_sha256")!=row.base_fingerprint or not src is Dictionary or src.get("client_bounds")!=row.local_bounds or src.get("used_bounds")!=row.local_bounds or src.get("bridge")!={} or src.get("conflicts")!={}:return bad("个体与本机物种/版本/源行不一致；原档不变。")
		bounds=row.local_bounds;authority="客户端5670原出生范围（保留旧个体）";bridge={};conflicts={}
	if not rec.get("uid") is String or str(rec.uid).is_empty() or str(rec.uid).length()>160 or not rec.get("born") is Dictionary or not rec.get("current") is Dictionary or rec.born.size()!=Keys.size() or rec.current.size()!=Keys.size():return bad("个体初始记录不完整；原档不变。")
	var before={}
	for k in Keys:
		var b=bounds[k]
		if not Role._exact_int(rec.born.get(k),b[0],b[1]) or not Role._exact_int(rec.current.get(k),int(rec.born[k]),b[1]):return bad("个体"+Titles[k]+"记录超出该物种已核实范围")
		before[k]=int(rec.current[k])
	return {"ok":true,"uid":rec.uid,"born":rec.born.duplicate(),"values":before,"bounds":bounds.duplicate(true),"authority":authority,"bridge":bridge.duplicate(true),"conflicts":conflicts.duplicate(true),"rule_fingerprint":rec.row_sha256}
func preview(primary:Dictionary,inputs:Array,values:Dictionary)->Dictionary:
	var m=inspect(primary);if not m.ok:return m
	var before:Dictionary=m["values"];var best={};var seen={};seen[str(m.uid)]=true
	for pet in inputs:
		if pet.get("type_id")!=primary.get("type_id"):return bad("仅处理物种号一致的两只个体。")
		var s=inspect(pet);if not s.ok:return s
		if s.rule_fingerprint!=m.rule_fingerprint:return bad("主副宠的出生依据不同（原客户端或宝典复核）；保留旧个体，不混算。")
		if seen.has(s.uid):return bad("主副宠或两副宠为同一出生记录。")
		seen[s.uid]=true
		for k in Keys:best[k]=maxi(int(best.get(k,0)),int(s["values"][k]))
	var gains={};var after={};var combat={};var rates={};var total=0
	for k in Keys:
		var delta=maxi(0,int(best.get(k,before[k]))-int(before[k]));var ratio=float(values.fusion_rate)*float(policy.rate_weight_percent[k])/100.;rates[k]=ratio
		var n:float=float(delta)*ratio
		if values.fusion_formula=="diminishing":n/=1.+delta/float(values.fusion_curve_scale)
		var gain=floori(n)
		if values.fusion_rounding=="nearest":gain=roundi(n)
		elif values.fusion_rounding=="ceil":gain=ceili(n)
		gains[k]=clampi(gain,0,delta);after[k]=int(before[k])+int(gains[k]);total+=int(gains[k])
		if k!="luck":combat[k]=int(gains[k])*int(policy.combat_per_point[k])
	return {"ok":true,"basis":"individual6","before":before,"best":best,"after":after,"gains":gains,"rates":rates,"combat_gains":combat,"total":total,"born":m.born,"authority":m.authority,"conflicts":m.conflicts}
func apply_confirmed(main:Dictionary,r:Dictionary):
	main.birth6.current=r.after.duplicate()
	for k in ["hp","atk","def"]:main.attrs[k]=int(main.attrs[k])+int(r.combat_gains[k])
	main.attrs.spd=int(main.attrs.spd)+int(r.combat_gains.agi)
	main["birth_mana_gain"]=int(main.get("birth_mana_gain",0))+int(r.combat_gains.mp)
