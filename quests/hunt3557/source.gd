extends RefCounted
## Proof for a specific local, readable client record. No server flags, remote scripts, or name-only joins.
const Codec=preload("res://runtime/content_db.gd")
const SQ=preload("res://game/source_quest.gd")
const Images=preload("res://world/source_reader.gd")
const Models=preload("res://game/source_encounters.gd")
const Registry=preload("res://quests/hunt3557/registry.gd")
var contract:Dictionary={}
var root:=""
var error:=""
var data:Dictionary={}
var face:Texture2D
var item_icon:Texture2D
var _codec=Codec.new()
var _files=Images.new()
# Exact original source files used by 3560. The older contracts keep their
# save-compatible source records; the new one has no unstamped legacy state.
var fingerprints={}
func tracked()->bool:return contract.get("legacy",true)==false
func _remember(rel:String,sha:String)->bool:
	if not tracked():return true
	if sha.length()!=64 or (fingerprints.has(rel) and fingerprints[rel]!=sha):return false
	fingerprints[rel]=sha;return true
func _hash_bytes(b:PackedByteArray)->String:
	var h=HashingContext.new()
	if h.start(HashingContext.HASH_SHA256)!=OK or h.update(b)!=OK:return ""
	return h.finish().hex_encode()
func is_current()->bool:
	if not tracked():return not data.is_empty()
	if data.is_empty() or fingerprints.is_empty():return false
	# A new local file or a new ambiguous casing must be detected, not hidden by
	# the texture reader's directory cache. This runs only at explicit actions.
	var fresh=Images.new();fresh.open(root)
	for rel in fingerprints:
		var p=fresh.locate(rel);var proof=FileAccess.get_sha256(p) if p!="" else ""
		if proof!=fingerprints[rel]:return false
	return true
func _fail(s:String)->bool:
	error=s;data.clear();face=null;item_icon=null;return false
func _raw(rel:String,cap:int)->PackedByteArray:
	var f=FileAccess.open(_files.locate(rel),FileAccess.READ) if not _files.locate(rel).is_empty() else null
	if not f or f.get_length()<=0 or f.get_length()>cap:return PackedByteArray()
	var length=f.get_length();var b=f.get_buffer(length);f.close()
	if b.size()!=length or b.find(0)>=0:return PackedByteArray()
	if tracked() and not _remember(rel,_hash_bytes(b)):return PackedByteArray()
	return b
func _section(rel:String,key:String,cap:int)->Dictionary:
	var b=_raw(rel,cap);if b.is_empty():return {}
	var utf:bool=_codec._utf8_probe(b);var at=0;var inside=false;var seen=false;var fields={}
	while at<b.size():
		var e=b.find(10,at);if e<0:e=b.size()
		var a=at;at=e+1
		if a==0 and e>=3 and b.slice(0,3)==PackedByteArray([239,187,191]):a+=3
		if a>=e:continue
		if b[a]==91:
			inside=e-a<64 and b.slice(a,e).get_string_from_ascii().strip_edges().to_lower()=="["+key.to_lower()+"]"
			if inside and seen:return {}
			if inside:seen=true
			continue
		if not inside:continue
		if e-a>8192:return {}
		var line:String=_codec._decode(b.slice(a,e),utf).strip_edges();var ix=line.find("=")
		if ix<1:continue
		var k=line.left(ix).to_lower();if fields.has(k):return {}
		fields[k]=line.substr(ix+1).strip_edges()
	return fields
func _text(rel:String,cap:int)->String:
	var b=_raw(rel,cap);return _codec._decode(b,_codec._utf8_probe(b))
func _prize(s:String)->Array:
	var rx=RegEx.new();rx.compile("^经验[:：]\\s*([0-9]{1,8})\\s+元婴经验[:：]\\s*([0-9]{1,8})$")
	var m=rx.search(s)
	return [int(m.get_string(1)),int(m.get_string(2))] if m else []
func _item()->String:
	var rel="ini/sdb_tsv/ItemType.tsv";var n=_files.locate(rel);var f=FileAccess.open(n,FileAccess.READ) if n!="" else null
	if not f or f.get_length()>128*1024*1024:return ""
	var old_sha=FileAccess.get_sha256(n) if tracked() else ""
	var hdr=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var i=hdr.find("uID");var j=hdr.find("szName");if i<0 or j<0 or hdr.count("uID")!=1 or hdr.count("szName")!=1:return ""
	var name="";var found=false
	while f.get_position()<f.get_length():
		var l=f.get_line();if l.length()>32768:return ""
		if i==0 and not l.begins_with(str(contract.item)+"\t"):continue
		var c=l.split("\t");if c.size()<=maxi(i,j) or c[i]!=contract.item:continue
		if found:return ""
		found=true;name=c[j].strip_edges()
	f.close()
	if tracked() and (FileAccess.get_sha256(n)!=old_sha or not _remember(rel,old_sha)):return ""
	return name
func unique_in_other(quest_id:String,primary:String="Questinfo.dat")->bool:
	if primary not in ["Questinfo.dat","QuestInfo2.dat"]:error="未知原任务表。";return false
	var rel="ini/QuestInfo2.dat" if primary=="Questinfo.dat" else "ini/Questinfo.dat";var path=_files.locate(rel)
	var other=_raw(rel,8*1024*1024) if path!="" else PackedByteArray()
	if path!="" and other.is_empty():error="第二原任务表不可核对。";return false
	if tracked() and path=="":fingerprints[rel]=""
	var at=0
	while at<other.size():
		var end=other.find(10,at);if end<0:end=other.size()
		var line=other.slice(at+3 if at==0 and other.slice(0,3)==PackedByteArray([239,187,191]) else at,end);at=end+1
		while not line.is_empty() and line[0] in [9,32]:line=line.slice(1)
		if not line.is_empty() and line[0]==91 and line.size()<64 and line.get_string_from_ascii().strip_edges().to_lower()=="[quest_id:"+quest_id+"]":
			error="两份原任务表重复"+quest_id+"，拒绝选择其一。";return false
	return true
func load_local(path:String,quest_id:String="3557")->bool:
	contract=Registry.find(quest_id)
	if contract.is_empty():return _fail("未知狩猎委托；不会解释未支持的数据或脚本。")
	root=path;data.clear();error="";face=null;item_icon=null;fingerprints.clear();_files=Images.new();_files.open(root);_codec.root_path=root
	_codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var primary=str(contract.get("book","Questinfo.dat"));var q=_section("ini/"+primary,"quest_id:"+quest_id,8*1024*1024)
	for field in SQ.FIELDS:
		if str(q.get(field,"")).is_empty():return _fail("缺少%s原任务记录或关键字段。"%quest_id)
	if tracked():
		if q.get("type")!="31" or q.lv_min!=str(int(contract.lv_min)) or q.lv_max!=str(int(contract.lv_max)) or q.get("canaccept")!="0" or q.get("auto")!="2" or q.get("first")!="1" or q.get("rank")!="1" or q.get("sex")!="0" or q.get("map")!="0":return _fail("原修真循环类型、额外条件或等级边界不符。")
		if not unique_in_other(quest_id,primary):return _fail(error)
	var sq=SQ.new();var a=sq._endpoint(q.beginnpcid);var b=sq._endpoint(q.finishnpcid)
	if a.is_empty() or a!=b or a.id!="4180" or a.map!="10089" or a.name!="仙婆婆":return _fail("受领人与交付人或逻辑地图不能核对。")
	var tags=sq._tags(q.intention0)
	if tags.size()!=2 or q.intentamount!="1" or q.prequest!="3546" or tags[1]!="chk_item 1 %s 5"%contract.item or not str(tags[0]).begins_with("map "):return _fail("前置、目标数量或原物品条件不同。")
	var pos=str(tags[0]).split(" ",false)
	if pos.size()!=5 or pos[2]!=a.map or not pos[3].is_valid_int() or not pos[4].is_valid_int():return _fail("无法核验原收集目标坐标。")
	var target=Vector2i(int(pos[3]),int(pos[4]));if target.x<0 or target.y<0 or target.x>8191 or target.y>8191:return _fail("原目标坐标异常。")
	if tracked() and q.intention0!="收集[map %s %s %d %d][chk_item 1 %s 5]"%[pos[1],a.map,target.x,target.y,contract.item]:return _fail("原收集动作包含未支持的其他指令。")
	var item=_item()
	if item!=contract.item_name or pos[1]!=item or not str(q.intentiondesp).contains(str(contract.enemy)) or not str(q.intentiondesp).contains("5"):return _fail("原任务表和道具表不指向同一个目标。")
	var maprow=_section("ini/GameMap.dat",a.map,8*1024*1024)
	if str(maprow.get("file","")).replace("\\","/").to_lower()!="map/map/5topure05-01.dmap" or _files.locate("map/map/5topure05-01.dmap").is_empty():return _fail("本机缺少对应的原物理地图。")
	if tracked():
		var map_path="map/map/5topure05-01.dmap"
		if not _remember(map_path,FileAccess.get_sha256(_files.locate(map_path))):return _fail("原物理图文件无法核对。")
	var npc=_section("ini/MapFlagNPC.ini",a.id,8*1024*1024)
	if npc.get("mapid")!=a.map or str(npc.get("pos","")).replace(" ","")!="%d,%d"%[int(a.cell[0]),int(a.cell[1])] or npc.get("tips")!=a.name:return _fail("原NPC图标身份、地图或坐标不符。")
	var identity=_monster_identity();if identity.is_empty():return _fail(error)
	var ids=identity.ids;var native:bool=identity.native
	var icon=_section("ani/ItemMinIcon.Ani","Item"+str(contract.item),8*1024*1024)
	var icon_ref=str(icon.get("frame0","")).replace("\\","/").to_lower()
	if icon_ref.begins_with("data/itemminicon/"):
		var ip=_files.locate(icon_ref);var ih=FileAccess.get_sha256(ip) if tracked() and ip!="" else ""
		item_icon=_files.texture(ip)
		if tracked() and item_icon!=null and (FileAccess.get_sha256(ip)!=ih or not _remember(icon_ref,ih)):return _fail("原物品图在读取期间发生变化。")
	var p=_prize(q.prize)
	if p.is_empty() or not str(q.lv_min).is_valid_int() or not str(q.lv_max).is_valid_int() or int(q.lv_min)<1 or int(q.lv_min)>int(q.lv_max):return _fail("原报酬或等级字段不符。")
	data={"row":q,"npc":a,"target":target,"type":contract.type,"look":contract.look,"enemy":contract.enemy,"item":contract.item,"short":contract.short,"quest_id":quest_id,"item_name":item,"needed":5,"physical":"5topure05-01","monster_ids":ids,"presentation":"model" if native else "portrait","hero_xp":p[0],"yuan_xp":p[1]}
	if tracked():
		if icon_ref.begins_with("data/itemminicon/") and _files.locate(icon_ref)=="":fingerprints[icon_ref]=""
		data.template=contract.template;data.face_ref=contract.face_rel;data.item_icon_ref=icon_ref
		if not is_current():return _fail("原任务来源未能完整绑定，或在读取期间变化。")
	return true

## Shared original monster template → species → appearance and asset proof.
func _monster_gap(why:String)->Dictionary:
	error=why;return {}
func _monster_identity()->Dictionary:
	var ids=[];var all_ids={}
	for l in _text("ini/monstertype.ini",4*1024*1024).split("\n",false):
		var c=l.strip_edges().replace("\t"," ").split(" ",false)
		if c.size()<3 or not c[0].is_valid_int():continue
		all_ids[c[0]]=1+int(all_ids.get(c[0],0))
		if c[1]!=contract.enemy:continue
		if not c[0].is_valid_int() or c[2]!=contract.type or c[0] in ids:return _monster_gap("怪物模板重名、类型冲突或编号重复。")
		ids.append(c[0])
	if ids.is_empty():return _monster_gap("本机怪物表没有该名称的原模板。")
	for id in ids:
		if all_ids[id]!=1:return _monster_gap("原目标模板编号也被另一行使用。")
	var seen=false
	for l in _text("ini/EudemonType.ini",3*1024*1024).split("\n",false):
		var c=l.strip_edges().split("\t",true)
		if c[0]!=contract.type:continue
		if seen or c.size()<81 or c[1]!=contract.species or c[79]!=contract.look or c[80]!=contract.look:return _monster_gap("原物种名称、外观字段或唯一性不符。")
		seen=true
	if not seen:return _monster_gap("幻兽类型表缺少该物种。")
	if contract.has("template") and ids!=[str(contract.template)]:return _monster_gap("原怪物模板编号不是唯一已核对的目标。")
	var face_ref=str(contract.get("face_rel","data/eudemonface/%05d.dds"%int(contract.look)))
	var pic=_section("ani/EudemonFace.ani","Face"+str(contract.look),4*1024*1024)
	# Face481's ORIGINAL Frame0 is 10481.dds (not 00481.dds). Only the
	# explicit declared path of this source species is eligible.
	if str(pic.get("frame0","")).replace("\\","/").to_lower()==face_ref and (not tracked() or pic.get("frameamount")==str(int(contract.face_amount))):
		var fp=_files.locate(face_ref);var initial=FileAccess.get_sha256(fp) if fp!="" and tracked() else ""
		face=_files.texture(fp)
		if face!=null and (face.get_width()<1 or not face.get_image().get_used_rect().has_area()):face=null
		if tracked() and face!=null and (FileAccess.get_sha256(fp)!=initial or not _remember(face_ref,initial)):return _monster_gap("原头像在读取期间发生变化。")
	var mm=Models.new();mm._codec=_codec
	var originals={}
	if tracked():
		var folder="c3/monster/"+str(contract.look)+"/";var names=["1.c3","1.dds"]
		for k in Models.CODES.values():names.append(str(k)+".c3")
		for name in names:
			var rel=folder+name;var path=_files.locate(rel)
			if path!="":originals[rel]=FileAccess.get_sha256(path)
			else:fingerprints[rel]=""
	var checked=mm._check_model(str(contract.look));var native:bool=bool(checked.get("ok",false))
	if tracked():
		for rel in originals:
			var path=_files.locate(rel)
			if path=="" or FileAccess.get_sha256(path)!=originals[rel] or not _remember(rel,originals[rel]):return _monster_gap("原主体或动作在读取期间变化。")
	if tracked() and native:
		var folder="c3/monster/"+str(contract.look)+"/"
		for name in ["1.c3","1.dds","100.c3","401.c3","320.c3","330.c3"]:
			if not originals.has(folder+name):return _monster_gap("原身体或必需动作未取得同一次完整核对。")
	if not native and face==null:return _monster_gap("缺原动作模型且同外观的源头像未能读取，不借其他单位。")
	return {"ids":ids,"native":native}
