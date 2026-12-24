extends RefCounted
## Local portrait service: exact original ChangeLook/PlayerFace join.
## Hair/color/body data are read-only previews until their actual C3 bindings are known.
const Role=preload("res://game/role_creation.gd")
const DB=preload("res://runtime/content_db.gd")
const Rest=preload("res://game/local_rest.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
const KEY="local_native_appearance_v1"
const CFG="res://rules/local_appearance.json"
const LOCAL="user://local_appearance.local.json"
var db=DB.new()
var root=""
var owner=""
var look=0
var gender=0
var prices={}
var faces={}
var hair={}
var colors=[]
var stamps={}
var policy={}
var error=""
static func no(message:String)->Dictionary:return {"ok":false,"message":message}
static func _int(s:String,lo:int,hi:int)->bool:return s.is_valid_int() and str(int(s))==s and int(s)>=lo and int(s)<=hi
static func _num(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func settings()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.size()!=2 or b.get("schema")!="kx.local-appearance/1" or not b.get("enabled") is bool:return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()<2 or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary or o.keys().any(func(k):return k!="enabled") or (o.has("enabled") and not o.enabled is bool):return {}
		b.merge(o,true)
	return b
func _read(rel:String,cap:int)->PackedByteArray:
	var path:String=db._safe_file(Array(rel.split("/")))
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<1 or f.get_length()>cap:return PackedByteArray()
	var blob=f.get_buffer(f.get_length());f.close()
	var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(blob);var stamp=h.finish().hex_encode()
	if FileAccess.get_sha256(path)!=stamp:return PackedByteArray()
	stamps[rel]={"path":path,"sha":stamp}
	return blob
func _txt(rel:String,cap:int)->String:
	var raw=_read(rel,cap)
	return "" if raw.is_empty() or raw.find(0)>=0 else db._decode(raw,db._utf8_probe(raw))
static func _plain_lines(s:String)->Array:
	var out=[]
	for raw in s.split("\n",false):
		var ln=raw.strip_edges()
		if not ln.is_empty() and not ln.begins_with(";") and not ln.begins_with("//"):out.append(ln)
	return out
func _price_table(text:String)->bool:
	var section="";var seen={};var list={}
	for ln in _plain_lines(text):
		if ln.begins_with("[") and ln.ends_with("]"):
			section=ln.to_lower()
			if section not in ["[price]","[face]"] or seen.has(section):return false
			seen[section]=true;continue
		var f=ln.split("\t",false)
		if f.size()!=3:return false
		for v in f:
			if v!=v.strip_edges() or not _int(v,0,99999999):return false
		if section=="[price]":
			if not prices.is_empty() or int(f[2])<1:return false
			prices={"look":int(f[0]),"eyes":int(f[1]),"face":int(f[2])}
		elif section=="[face]":
			var sex=int(f[0]);var show=int(f[1]);var id=int(f[2])
			if sex not in [1,2] or show not in [0,1] or id<1 or id>99999:return false
			# Original 5670 has Face13 twice, same male portrait but two different
			# creation-visibility flags. This service doesn't implement creation.
			# Order/flag ambiguity is kept, not duplicated as another paid choice.
			if list.has(id):
				if list[id].gender!=sex or show in list[id].creation_flags:return false
				list[id].creation_flags.append(show)
			else:list[id]={"id":id,"gender":sex,"creation_flags":[show]}
		else:return false
	if prices.is_empty() or list.is_empty():return false
	for id in list:
		if list[id].gender==gender:faces[id]=list[id]
	return not faces.is_empty()
func _sex_matches(text:String)->bool:
	var section="";var total=0;var sex=0
	for ln in _plain_lines(text):
		if ln.begins_with("[") and ln.ends_with("]"):
			section=ln.to_lower()
			if section=="[@%d]"%look:total+=1
		elif section=="[@%d]"%look and ln.begins_with("sex="):
			if sex!=0:return false
			var n=ln.trim_prefix("sex=")
			if not _int(n,1,2):return false
			sex=int(n)
	return total==1 and sex==gender
func _hair_table(text:String)->void:
	var section="";var seen={};var row={}
	for ln in _plain_lines(text):
		if ln.begins_with("[") and ln.ends_with("]"):section=ln.to_lower();continue
		if section not in ["[colororder]","[look%d]"%look]:continue
		var f=ln.split("=",true)
		if f.size()!=2:hair.clear();colors.clear();return
		var key="%s/%s"%[section,f[0]]
		if seen.has(key):hair.clear();colors.clear();return
		seen[key]=true
		if section=="[colororder]":
			var group=[]
			for raw in f[1].replace("\t"," ").strip_edges().split(" ",false):
				if raw.length()!=8 or not raw.is_valid_hex_number():hair.clear();colors.clear();return
				group.append(raw)
			if group.is_empty():hair.clear();colors.clear();return
			row[f[0]]=group
		else:
			var fields=f[1].split(",",true)
			if not _int(f[0],0,99) or fields.size()!=3 or fields[0].is_empty() or not _int(fields[1],0,99999999) or not _int(fields[2],0,99999999):hair.clear();colors.clear();return
			hair[int(f[0])]={"name":fields[0],"gold":int(fields[1]),"spirit":int(fields[2])}
	for k in ["row1","row2","row3","row4"]:
		if not row.has(k):colors.clear();return
		colors.append(row[k])
func _face_paths(text:String)->void:
	var id=-1;var rows={};var dup={}
	for ln in _plain_lines(text):
		if ln.begins_with("[") and ln.ends_with("]"):
			var s=ln.to_lower().trim_prefix("[face").trim_suffix("]")
			id=int(s) if _int(s,1,99999) else -1
			if not faces.has(id):id=-1
			if id<0:continue
			if rows.has(id):dup[id]=true
			rows[id]={}
		elif id>0:
			var f=ln.split("=",true)
			if f.size()!=2 or f[0].to_lower() in rows[id]:dup[id]=true;continue
			rows[id][f[0].to_lower()]=f[1].replace("\\","/").to_lower()
	for k in faces:
		var r=rows.get(k,{})
		var rel="data/playerface/%d.dds"%k
		if dup.has(k) or r.size()!=3 or r.get("frameamount")!="2" or r.get("frame0")!=rel or r.get("frame1") not in ["data/playerface/%dgrey.dds"%k,"data/playerface/%dgray.dds"%k]:
			faces[k].error="原头像 ANI 未唯一匹配";continue
		faces[k].path=rel;faces[k]["grey_declared_path"]=r.frame1
func _portrait(id:int)->Texture2D:
	var row=faces.get(id,{})
	if row.get("path","")=="":return null
	var blob=_read(row.path,1024*1024)
	if blob.size()<128 or blob.slice(0,4).get_string_from_ascii()!="DDS " or blob.decode_u32(12)>512 or blob.decode_u32(16)>512:return null
	var im=Image.new()
	if im.load_dds_from_buffer(blob)!=OK or im.is_empty() or (im.is_compressed() and im.decompress()!=OK) or not im.get_used_rect().has_area():return null
	var tex=ImageTexture.create_from_image(im);tex.set_meta("source_face_id",id);tex.set_meta("source_sha256",stamps[row.path].sha)
	return tex
func fail(msg:String)->bool:error=msg;return false
func load_local(path:String,p:Dictionary,one_id:int=-1)->bool:
	root=path;db=DB.new();db.root_path=path;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	prices.clear();faces.clear();hair.clear();colors.clear();stamps.clear();error=""
	policy=settings();owner=Rest.owner(p);var r=Role.get_role(p)
	if policy.is_empty() or not policy.enabled or owner=="" or r.is_empty() or not path.is_absolute_path():return fail("仅正式本机角色可使用，或本机形象参数已关闭。")
	look=1 if int(r.leader)==0 else 3;gender=2 if look==1 else 1
	if _txt("version.dat",128).strip_edges()!="5670":return fail("尚未核对该客户端版本的形象费用。")
	if not _sex_matches(_txt("ini/RoleDIYLook.dat",1024*1024)) or not _price_table(_txt("ini/ChangeLook.ini",65536)):return fail("原体型性别、头像名单或费用表不符。")
	_face_paths(_txt("ani/PlayerFace.Ani",1024*1024))
	# Decode only eligible exact rows. Failed source media is never chargeable.
	for id in faces:
		if one_id>=0 and id!=one_id:continue
		var tex=_portrait(id)
		faces[id].texture=tex
		if tex==null:faces[id].error="原头像 DDS 未通过实际解码"
	if one_id<0:_hair_table(_txt("ini/HairBuyInfo.dat",65536))
	return true
static func state(p:Dictionary)->Dictionary:
	var s=p.get(KEY,{})
	if Rest.owner(p)=="" or not s is Dictionary or s.size()!=5 or s.get("v")!=1 or s.get("owner")!=Rest.owner(p) or not _num(s.get("face"),1,99999) or not s.get("path") is String or s.path!="data/playerface/%d.dds"%int(s.face) or s.get("source_version")!="5670":return {}
	return s
static func saved_texture(path:String,p:Dictionary,actor:int)->Texture2D:
	var s=state(p);var r=Role.get_role(p)
	if s.is_empty() or r.is_empty() or int(r.leader)!=actor:return null
	var m=load("res://game/appearance_design.gd").new()
	if not m.load_local(path,p,int(s.face)):return null
	return m.faces.get(int(s.face),{}).get("texture")
func fresh(id:int)->bool:
	if policy!=settings() or not faces.has(id) or faces[id].get("texture")==null:return false
	for rel in ["version.dat","ini/RoleDIYLook.dat","ini/ChangeLook.ini","ani/PlayerFace.Ani",faces[id].path]:
		if not stamps.has(rel):return false
		var s=stamps[rel];var path=db._safe_file(Array(rel.split("/")))
		if path!=s.path or FileAccess.get_sha256(path)!=s.sha:return false
	return true
func quote(p:Dictionary,id:int)->Dictionary:
	if owner=="" or Rest.owner(p)!=owner or not fresh(id):return no("原人物、费用或头像文件已经变化，重读资料。")
	var old=state(p)
	if p.has(KEY) and old.is_empty():return no("旧本机形象收据不符，原档保持不变。")
	if old.get("face")==id:return no("已使用此头像，不重复收费。")
	var wallet=Wallet.ledger(p);var price=int(prices.face)
	if wallet.is_empty() or wallet.balance<price or Rest.now()<wallet.last:return no("原头像需灵石 %d；已赚余额不足或收据无效。"%price)
	return {"ok":true,"face":id,"price":price,"owner":owner,"previous":old.duplicate(true),"old_balance":int(wallet.balance),"old_count":int(wallet.count),"old_last":int(wallet.last),"image_sha":stamps[faces[id].path].sha}
func apply(p:Dictionary,q:Dictionary,writer:Callable)->Dictionary:
	if not q.get("ok",false) or not _num(q.get("face"),1,99999) or not writer.is_valid() or quote(p,int(q.face))!=q:return no("形象报价或当前资源/余额已变化，未扣灵石。")
	var tx=Wallet.debit_verified(p,str(int(q.face)),int(q.price),Rest.now())
	if not tx.ok:return tx
	# Non-item service receipt: actual numeric Face ID, explicitly distinguished.
	tx.record.purchase["kind"]="appearance_portrait"
	var candidate=p.duplicate(true);candidate[Wallet.KEY]=tx.record
	candidate[KEY]={"v":1,"owner":owner,"face":int(q.face),"path":faces[int(q.face)].path,"source_version":"5670"}
	if Wallet.ledger(candidate).is_empty() or state(candidate).is_empty():return no("本机形象及灵石候选收据不合法。")
	var saved=writer.call(candidate)
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，灵石及头像未更改。")
	p.assign(candidate);return {"ok":true,"face":int(q.face),"price":int(q.price),"remaining":int(tx.record.balance)}
