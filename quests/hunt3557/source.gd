extends RefCounted
## Proof for a specific local, readable client record. No server flags, remote scripts, or name-only joins.
const Codec=preload("res://runtime/content_db.gd")
const SQ=preload("res://game/source_quest.gd")
const Images=preload("res://world/source_reader.gd")
const Models=preload("res://game/source_encounters.gd")
const CONTRACTS={
 "3557":{"id":"3557","item":"2011206","item_name":"鲶鱼卫的鱼鳞","short":"鱼鳞","enemy":"鲶鱼卫","type":"101000","species":"鲶鱼卫","look":"478"},
 "3556":{"id":"3556","item":"2011205","item_name":"荧光结晶","short":"结晶","enemy":"荧光猫","type":"425200","species":"蝴蝶宠","look":"468"}
}
var contract:Dictionary={}
var root:=""
var error:=""
var data:Dictionary={}
var face:Texture2D
var item_icon:Texture2D
var _codec=Codec.new()
var _files=Images.new()
func _fail(s:String)->bool:
	error=s;data.clear();face=null;item_icon=null;return false
func _raw(rel:String,cap:int)->PackedByteArray:
	var f=FileAccess.open(_files.locate(rel),FileAccess.READ) if not _files.locate(rel).is_empty() else null
	if not f or f.get_length()<=0 or f.get_length()>cap:return PackedByteArray()
	var b=f.get_buffer(f.get_length())
	return b if b.find(0)<0 else PackedByteArray()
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
	var n=_files.locate("ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(n,FileAccess.READ) if n!="" else null
	if not f or f.get_length()>128*1024*1024:return ""
	var hdr=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var i=hdr.find("uID");var j=hdr.find("szName");if i<0 or j<0 or hdr.count("uID")!=1 or hdr.count("szName")!=1:return ""
	var name="";var found=false
	while f.get_position()<f.get_length():
		var l=f.get_line();if l.length()>32768:return ""
		if i==0 and not l.begins_with(str(contract.item)+"\t"):continue
		var c=l.split("\t");if c.size()<=maxi(i,j) or c[i]!=contract.item:continue
		if found:return ""
		found=true;name=c[j].strip_edges()
	return name
func load_local(path:String,quest_id:String="3557")->bool:
	contract=CONTRACTS.get(quest_id,{}).duplicate()
	if contract.is_empty():return _fail("未知狩猎委托；不会解释未支持的数据或脚本。")
	root=path;data.clear();error="";face=null;item_icon=null;_files.open(root);_codec.root_path=root
	_codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var q=_section("ini/Questinfo.dat","quest_id:"+quest_id,8*1024*1024)
	for field in SQ.FIELDS:
		if str(q.get(field,"")).is_empty():return _fail("缺少%s原任务记录或关键字段。"%quest_id)
	var sq=SQ.new();var a=sq._endpoint(q.beginnpcid);var b=sq._endpoint(q.finishnpcid)
	if a.is_empty() or a!=b or a.id!="4180" or a.map!="10089" or a.name!="仙婆婆":return _fail("受领人与交付人或逻辑地图不能核对。")
	var tags=sq._tags(q.intention0)
	if tags.size()!=2 or q.intentamount!="1" or q.prequest!="3546" or tags[1]!="chk_item 1 %s 5"%contract.item or not str(tags[0]).begins_with("map "):return _fail("前置、目标数量或原物品条件不同。")
	var pos=str(tags[0]).split(" ",false)
	if pos.size()!=5 or pos[2]!=a.map or not pos[3].is_valid_int() or not pos[4].is_valid_int():return _fail("无法核验原收集目标坐标。")
	var target=Vector2i(int(pos[3]),int(pos[4]));if target.x<0 or target.y<0 or target.x>8191 or target.y>8191:return _fail("原目标坐标异常。")
	var item=_item()
	if item!=contract.item_name or pos[1]!=item or not str(q.intentiondesp).contains(str(contract.enemy)) or not str(q.intentiondesp).contains("5"):return _fail("原任务表和道具表不指向同一个目标。")
	var maprow=_section("ini/GameMap.dat",a.map,8*1024*1024)
	if str(maprow.get("file","")).replace("\\","/").to_lower()!="map/map/5topure05-01.dmap" or _files.locate("map/map/5topure05-01.dmap").is_empty():return _fail("本机缺少对应的原物理地图。")
	var npc=_section("ini/MapFlagNPC.ini",a.id,8*1024*1024)
	if npc.get("mapid")!=a.map or str(npc.get("pos","")).replace(" ","")!="%d,%d"%[int(a.cell[0]),int(a.cell[1])] or npc.get("tips")!=a.name:return _fail("原NPC图标身份、地图或坐标不符。")
	var identity=_monster_identity();if identity.is_empty():return _fail(error)
	var ids=identity.ids;var native:bool=identity.native
	var icon=_section("ani/ItemMinIcon.Ani","Item"+str(contract.item),8*1024*1024)
	if str(icon.get("frame0","")).replace("\\","/").to_lower().begins_with("data/itemminicon/"):item_icon=_files.texture(_files.locate(icon.frame0))
	var p=_prize(q.prize)
	if p.is_empty() or not str(q.lv_min).is_valid_int() or not str(q.lv_max).is_valid_int() or int(q.lv_min)<1 or int(q.lv_min)>int(q.lv_max):return _fail("原报酬或等级字段不符。")
	data={"row":q,"npc":a,"target":target,"type":contract.type,"look":contract.look,"enemy":contract.enemy,"item":contract.item,"short":contract.short,"quest_id":quest_id,"item_name":item,"needed":5,"physical":"5topure05-01","monster_ids":ids,"presentation":"model" if native else "portrait","hero_xp":p[0],"yuan_xp":p[1]}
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
	var pic=_section("ani/EudemonFace.ani","Face"+str(contract.look),4*1024*1024)
	if str(pic.get("frame0","")).replace("\\","/").to_lower()=="data/eudemonface/%05d.dds"%int(contract.look):
		face=_files.texture(_files.locate(pic.frame0))
		if face!=null and (face.get_width()<1 or not face.get_image().get_used_rect().has_area()):face=null
	var mm=Models.new();mm._codec=_codec
	var native:bool=bool(mm._check_model(str(contract.look)).get("ok",false))
	if not native and face==null:return _monster_gap("缺原动作模型且同外观的源头像未能读取，不借其他单位。")
	return {"ids":ids,"native":native}
