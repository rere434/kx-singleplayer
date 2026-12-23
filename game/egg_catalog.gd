extends RefCounted
## The original tables are discovery data, not a license to create any pet.
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
const Pool=preload("res://game/native_roster_discovery.gd")
const SEA="100110"
const PetArts=preload("res://game/pet_arts.gd")
const MAX_ITEMS=24*1024*1024
var pool=Pool.new()
var lessons=PetArts.new()
var ledger
var root_path=""
var error=""
var phase="new"
var entries={}
var by_type={}
var skills={}
var buy_rows={}
var syn_rows={}
var syn_types={}
var item_rows={}
var linked=false
var allow=[]
var catalog={}
var raw_species_sha={}
var syn_count=0
var buy_count=0
func configure(root:String,births)->void:
	root_path=root;ledger=births;phase="new"
static func digits(s,n:int=9)->bool:
	if not s is String or s.length()<1 or s.length()>n:return false
	for c in s.to_ascii_buffer():
		if c<48 or c>57:return false
	return true
static func add(d:Dictionary,key,row):
	if not d.has(key):d[key]=[]
	d[key].append(row)
func begin(root:String,births,allowed:Array=[],use_cache:bool=true)->bool:
	root_path=root;ledger=births;allow=allowed.duplicate();error="";phase="tables";linked=false
	entries={};by_type={};skills={};buy_rows={};syn_rows={};syn_types={};item_rows={};raw_species_sha={};syn_count=0;buy_count=0
	if ledger==null or ledger.root_path!=root or ledger.version!="5670" or ledger.rows.is_empty():return fail("当前物种初始六维资料未核。")
	var db=Codec.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var syn=Role._read(db,"ini/SynPetEgg.ini",1024*1024);var buy=Role._read(db,"ini/BuyEggType.ini",1024*1024)
	var heading=db._decode(syn,false)
	if not heading.contains("幻兽类型ID") or not heading.contains("对应的幻兽蛋礼包"):return fail("原工坊字段语义未证。")
	var active=false
	for line in heading.split("\n",false):
		var l=line.strip_edges()
		if l.begins_with("["):active=l=="[Main]";continue
		if not active or l.is_empty() or l.begins_with(";"):continue
		var v=l.split("\t",false)
		if v.size()==4 and digits(v[0]) and digits(v[3]):
			syn_count+=1;add(syn_rows,v[3],Array(v));add(syn_types,v[0],Array(v))
	for ln in db._decode(buy,false).split("\n",false):
		var v=ln.strip_edges().split(" ",false)
		if v.size()==3 and digits(v[1]) and digits(v[2]):
			buy_count+=1;add(buy_rows,v[1],Array(v))
	if buy_rows.is_empty() or syn_rows.is_empty():return fail("缺真实购蛋或工坊记录。")
	# Validate the currently read Eudemon row against the ledger's exact fingerprint,
	# including an explicitly imported codex bridge. A rescan never silently uses stale bounds.
	var types=Role._read(db,"ini/EudemonType.ini",8*1024*1024);var off=0
	while off<types.size():
		var end=types.find(10,off);if end<0:end=types.size()
		var first=types.find(9,off)
		if first>=off and first<end:
			var sid=types.slice(off,first).get_string_from_ascii()
			if syn_types.has(sid):
				var hc=HashingContext.new();hc.start(HashingContext.HASH_SHA256);hc.update(types.slice(off,end))
				add(raw_species_sha,sid,hc.finish().hex_encode())
		off=end+1
	var items=Role._read(db,"ini/sdb_tsv/ItemType.tsv",MAX_ITEMS)
	var lines=items.get_string_from_utf8().split("\n",false)
	if lines.is_empty():return fail("缺物品表。")
	var cols=lines[0].strip_edges().trim_prefix("\ufeff").split("\t",true)
	for k in ["uID","szName","uPrice","uEmoneyPrice"]:
		if cols.count(k)!=1:return fail("物品表列定义不兼容。")
	if cols[0]!="uID":return fail("物品ID列位置不兼容。")
	for ln in lines:
		var index=ln.get_slice("\t",0)
		if buy_rows.has(index) or syn_rows.has(index):
			var row=ln.strip_edges().split("\t",true)
			if row.size()==cols.size():add(item_rows,index,Array(row))
	# All raw item and shop prices are reported as such, never copied into a local fee rule.
	var keys=buy_rows.keys();for k in syn_rows:
		if not k in keys:keys.append(k)
	for egg in keys:
		var b=buy_rows.get(egg,[]);var i=item_rows.get(egg,[]);var x={"egg":egg,"name":str(b[0][0]) if not b.is_empty() else ("物品 "+egg if i.size()!=1 else str(i[0][cols.find("szName")])),"state":"unmapped","reason":"没有工坊明确物种ID桥","type_id":"","avatar":"","skill":"","bridge":false,"fingerprint":"","buy_raw":b[0][2] if not b.is_empty() else "","raw_silver":"","raw_emoney":""}
		if i.size()==1:
			x.raw_silver=i[0][cols.find("uPrice")];x.raw_emoney=i[0][cols.find("uEmoneyPrice")]
		var so=syn_rows.get(egg,[])
		if not so.is_empty():
			x.state="conflict";x.reason="工坊、购蛋名录、物品表无法唯一核对"
			if b.size()==1 and i.size()==1 and so.size()==1 and syn_types.get(so[0][0],[]).size()==1 and digits(so[0][1]) and digits(so[0][2]) and i[0][cols.find("szName")]==x.name+"蛋":
				x.type_id=so[0][0];x.workshop_level=int(so[0][1]);x.contribution_per_min=int(so[0][2]);x.reason="待核物种表同一ID"
		entries[egg]=x
	catalog=JSON.parse_string(FileAccess.get_file_as_string("res://rules/source_catalog.json"))
	var magic=Role._read(db,"ini/sdb_tsv/MagicType.tsv",8*1024*1024).get_string_from_utf8().split("\n",false)
	if not magic.is_empty() and catalog is Dictionary and catalog.get("skills") is Dictionary:
		var mc=magic[0].strip_edges().trim_prefix("\ufeff").split("\t",true)
		var mrows={}
		if mc.count("idType")==1 and mc.count("uLevel")==1 and mc[0]=="idType":
			for ln in magic:
				var id=ln.get_slice("\t",0)
				if catalog.skills.has(id):
					var f=ln.strip_edges().split("\t",true)
					if f.size()==mc.size() and f[mc.find("uLevel")]=="1":add(mrows,id,Array(f))
			for id in mrows:
				var old=catalog.skills[id].get("source",{})
				if mrows[id].size()!=1 or not old is Dictionary or old.is_empty():continue
				var ok=true
				for k in old:
					if mc.count(k)!=1 or mrows[id][0][mc.find(k)]!=str(old[k]):ok=false
				if ok:skills[id]=true
	lessons.load_local(root)
	var p=pool.begin(root,use_cache)
	if not p.ok:return fail(p.message)
	phase="index";return true
func fail(s:String)->bool:
	error=s;phase="error";return false
func step(budget:int=6)->Dictionary:
	if phase=="index":
		pool.step(budget)
		if pool.phase=="error":fail(pool.error)
		elif pool.phase=="ready" and not linked:finish_links()
	elif phase=="ready" and pool.phase=="verify":pool.step(budget)
	return summary()
func finish_links():
	linked=true;phase="ready"
	for egg in entries:
		var row:Dictionary=entries[egg];var sid:String=row.type_id
		if sid.is_empty() or row.state!="conflict":continue
		var t=pool.source_types.get(sid,{});var initial=ledger.rows.get(sid,{})
		if t.is_empty() or pool.duplicate_types.has(sid) or initial.is_empty() or t.name!=row.name or initial.name!=row.name or t.second_look!=t.look:
			row.reason="物种表、同一名称、初始六维或双外观号不一致";continue
		var raw=raw_species_sha.get(sid,[])
		var authoritative=str(raw[0]) if raw.size()==1 else ""
		if not authoritative.is_empty() and not initial.bridge.is_empty():authoritative=(authoritative+"|"+JSON.stringify([initial.bounds,initial.bridge],"",true)).sha256_text()
		if authoritative.is_empty() or authoritative!=initial.fingerprint:row.reason="物种原行与当前六维登记哈希不同；先重新扫描本机资源";continue
		row.bridge=true;row.look=t.look;row.skill=t.associated_field;row.avatar="monster_"+t.look;by_type[sid]=egg
		# Same construction as M20: a saved sea lion has precisely the same fingerprint.
		row.fingerprint=JSON.stringify([syn_rows[egg],buy_rows[egg],item_rows[egg][0],initial.fingerprint]).sha256_text()
		row.state="mapped";row.reason=""
		if not pool.linked.has(sid):row.state="missing_monster_link";row.reason="没有该ID的怪物表连接"
func detail(sid:String)->Dictionary:
	var row=entries.get(by_type.get(sid,""),{}).duplicate(true)
	if row.is_empty():return {}
	if not row.bridge or row.state=="missing_monster_link":return row
	var look=str(row.look)
	var group=pool.local_groups.get(look,{})
	if group.is_empty():row.state="missing_model";row.reason="没有该外观的本机原目录";return row
	row.folder=group.folder
	if not pool.checked.has(look):row.state="pending_model";row.reason="原目录存在，待核原贴图、蒙皮和七动作";return row
	row.actions=group.actions.duplicate()
	if not group.can_battle or not pool.rows.has(sid):row.state="incomplete_model";row.reason="原贴图/七动作/唯一外观未通过："+str(group.get("why",""))+" "+str(group.missing);return row
	row.avatar=pool.rows[sid].avatar
	var lesson=lessons.rows.get(row.skill,{})
	if pool.rows[sid].practice_skill==row.skill and skills.has(row.skill):row.skill_mode="innate"
	elif not lesson.is_empty() and lesson.species_id==sid and lesson.appearance==row.avatar:row.skill_mode="lesson"
	else:row.state="unsupported_skill";row.reason="关联原技能 "+row.skill+" 未接入或同阶源字段未过核对";return row
	row.state="ready" if sid in allow else "not_allowed";row.reason=("已核原物种、蛋ID、外观、动作；神技须另行研习" if row.skill_mode=="lesson" else "已核原物种、蛋ID、外观、动作、已接术法") if sid in allow else "原资料可用；单机允许名单尚未授权"
	return row
func verify(sid:String)->bool:
	var d=detail(sid)
	return not d.is_empty() and d.state=="pending_model" and pool.enqueue(d.look)
func verify_available()->int:
	var n=0
	for sid in by_type:
		if verify(sid):n+=1
	return n
func ensure(sid:String)->Dictionary:
	if phase=="new" and not begin(root_path,ledger,allow):return {}
	# Cold battle only: verify the one actually owned/selected species, not all local models.
	while phase=="index":step(10)
	verify(sid)
	while phase=="ready" and pool.phase=="verify":step(10)
	return detail(sid)
func combat_pet(p:Dictionary,slot:String="")->Dictionary:
	if p.get("origin")!="local_egg_hatch" or ledger==null or not ledger.inspect(p).ok:return {}
	var sid=p.get("type_id")
	if not digits(sid,8):return {}
	var e=ensure(sid)
	if e.is_empty() or e.state not in ["ready","not_allowed"] or p.get("avatar")!=e.avatar:return {}
	var a=p.birth6.get("acquired",{})
	if not a is Dictionary or a.get("type_id")!=sid or a.get("route")!="local_egg_hatch" or a.get("avatar")!=e.avatar or a.get("egg_item_id")!=e.egg:return {}
	var receipt=str(a.get("receipt",""));var serial=receipt.trim_prefix("egg:hatched_")
	if not receipt.begins_with("egg:hatched_") or not digits(serial,9) or int(serial)<1 or str(int(serial))!=serial:return {}
	if a.has("egg_binding"):
		if a.egg_binding!=e.fingerprint:return {}
	elif sid!="100110" or e.egg!="10100110" or e.avatar!="monster_400":return {}
	if not Role._exact_int(p.get("contract_mp"),1,500):return {}
	return {"name":str(p.get("name","")),"source_type":sid,"source_appearance":e.avatar,"skills":[e.skill] if e.skill_mode=="innate" else [],"mp":int(p.contract_mp),"auto_template":"hatched_catalog","id":slot}
func summary()->Dictionary:
	var counts={};var mapped=0
	for e in entries.values():
		var d=detail(e.type_id) if e.bridge else e;var st=d.get("state",e.state)
		counts[st]=int(counts.get(st,0))+1
		if e.bridge:mapped+=1
	return {"phase":phase,"error":error,"buy_rows":buy_count,"unique_egg_ids":entries.size(),"explicit_bridge_rows":syn_count,"mapped":mapped,"states":counts,"verified_skills":skills.keys()}
func list_rows()->Array:
	var out=[]
	for e in entries.values():out.append(detail(e.type_id) if e.bridge else e.duplicate(true))
	out.sort_custom(func(a,b):return a.egg<b.egg);return out
