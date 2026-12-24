extends RefCounted
## Species/category evidence only; cannot mint pets, prices, receipts or stat bridges.
const P=preload("res://game/egg_package.gd")
const L=preload("res://runtime/local_path.gd")
const CATS=["人形系","野鬼系","海洋系","灵兽系"]
const STATS={"hp":"hp","mp":"mp","atk":"attack","def":"defense","agi":"agility","luck":"luck"}
const POLICY="res://rules/local_egg_family.json"
const OVERRIDE="user://egg_family_binding.local.json"
static func mode()->String:
	var base=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not base is Dictionary or base.size()!=2 or base.get("schema")!="kx.egg-family-policy/1":return ""
	var v=base.get("mode");var d=DirAccess.open("user://")
	if d==null or d.is_link(OVERRIDE.get_file()) or d.dir_exists(OVERRIDE.get_file()):return ""
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ);if not f or f.get_length()>512:return ""
		var r=JSON.parse_string(f.get_as_text());if not r is Dictionary or r.size()!=1:return ""
		v=r.get("mode")
	return v if v in ["local_and_reviewed","reviewed_only"] else ""
var rows={};var valid=false;var status="未提供已导入的本机宝典";var path="";var size_=-1;var mtime=0;var hash_=""
func pack_of(path_:String)->String:
	if path_=="":return ""
	var file=ProjectSettings.globalize_path(path_)
	if not file.is_absolute_path() or file.replace("\\","/").begins_with("//") or file.contains("://"):return ""
	return L.file(file.get_base_dir(),file.get_file())
static func references(s)->bool:
	if not s is Dictionary or s.is_empty():return false
	for key in s:
		if key not in ["xlsx","zip"] or not P.n(s[key],1,200000):return false
	return true
static func pair(r)->Dictionary:
	if not r is Dictionary or not r.get("initial") is Dictionary:return {}
	var b={}
	for k in STATS:
		var q=r.initial.get(STATS[k])
		if not q is Dictionary or not P.n(q.get("min"),0,100000) or not P.n(q.get("max"),int(q.min),100000):return {}
		b[k]=[int(q.min),int(q.max)]
	if b.hp[1]<1:return {}
	return b
func read(p:String)->bool:
	path=p;size_=-1;mtime=0;hash_="";rows={};valid=false;status="未提供已导入的本机宝典"
	var loc=pack_of(path)
	if loc=="":return false
	size_=FileAccess.get_size(loc);mtime=FileAccess.get_modified_time(loc);status="宝典索引过大或格式不符，本机自动分系未启用"
	if size_<1 or size_>24*1024*1024:return false
	var f=FileAccess.open(loc,FileAccess.READ)
	if f==null:return false
	var bytes=f.get_buffer(size_);if bytes.size()!=size_:return false
	hash_=P.digest(bytes);var json=JSON.parse_string(bytes.get_string_from_utf8())
	if not json is Dictionary or json.get("schema")!="kx.codex/1" or not P.n(json.get("pet_count"),1,10000) or not json.get("pets") is Array or json.pets.size()!=int(json.pet_count):return false
	if not json.get("source") is Array or json.source.is_empty() or json.source.size()>2:return false
	var kinds={}
	for ref in json.source:
		if not ref is Dictionary or ref.get("kind") not in ["xlsx","zip"] or kinds.has(ref.kind) or not ref.get("sha256") is String or ref.sha256.length()!=64 or not ref.sha256.is_valid_hex_number():return false
		kinds[ref.kind]=true
	if not P.n(json.get("conflict_count"),0,0):status="宝典导入报告有冲突；暂不自动增开物种";return false
	var pids={};var by={}
	for pet in json.pets:
		if not pet is Dictionary or not P.n(pet.get("pid"),1,100000) or pids.has(int(pet.pid)) or not pet.get("name") is String or pet.name=="" or pet.name.length()>256:return false
		pids[int(pet.pid)]=true
		var n=str(pet.name)
		if by.has(n):by[n]={"reason":"官网同名并非唯一"};continue
		var s=pet.get("sources",{})
		if not s is Dictionary or not references(s.get("overview")) or not references(s.get("initial")) or s.has("local"):
			by[n]={"reason":"缺独立宝典行号，或本机桥补过字段"};continue
		if pet.get("category") not in CATS:by[n]={"reason":"宝典未归入四系（例如原生宠）；不按外观或编号猜"};continue
		var b=pair(pet)
		if b.is_empty():by[n]={"reason":"宝典12项初始范围不齐或为占位"};continue
		by[n]={"family":pet.category,"pid":int(pet.pid),"bounds":b}
	rows=by;valid=true;status="本机宝典 %d PID"%pids.size();return true
func current(deep:bool=false)->bool:
	var loc=pack_of(path)
	if size_<0:return loc==""
	return loc!="" and FileAccess.get_size(loc)==size_ and FileAccess.get_modified_time(loc)==mtime and (not deep or hash_=="" or FileAccess.get_sha256(loc)==hash_)
