extends RefCounted
## Imported client 5670 equipment seal tables, not the separate PetSeal.ini system.
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const PATHS=[["version.dat"],["ini","Seal.ini"],["ini","EudemonType.ini"]]
const STAT=["atk","spd","def","hp","mp"]
const SLOTS={"atk":["weapon","wrist"],"spd":["boots"],"def":["robe","belt","boots"],"hp":["ear"]}
# Category/slot meaning is verified for the five named original examples on the
# official guide. Same-category additional species use explicitly local policy.
var root=""
var rows={}
var species={}
var ranges=[]
var fees={}
var files=[]
var error=""
func fail(note:String)->bool:
	error=note;rows={};species={};ranges=[];fees={};files=[];return false
func current(deep:=false)->bool:
	if files.size()!=PATHS.size():return false
	var db=DB.new();db.root_path=root
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
static func integer(s:String,cap:=1000000000)->bool:return s.is_valid_int() and str(int(s))==s and int(s)>=0 and int(s)<=cap
func load_local(path:String)->bool:
	root=path;rows={};species={};ranges=[];fees={};files=[];error=""
	if not root.is_absolute_path():return fail("缺少本机原资料。")
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var data=[]
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,4194304][i]:return fail("缺少原封印资料：" + "/".join(PATHS[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
		data.append(f.get_buffer(f.get_length()))
	if data[0].get_string_from_ascii().strip_edges()!="5670":return fail("仅核对客户端5670封印表。")
	var section="";var count=0
	for l in db._decode(data[1],false).split("\n",false):
		var ln=l.strip_edges()
		if ln.begins_with("["):section=ln;continue
		if ln.is_empty() or ln.begins_with(";"):continue
		if section=="[Other]":
			var f=ln.split("=",true)
			if f.size()==2 and f[0] in ["MoveSealOutMoney","MoveSealOutShiMen","MoveSealInMoney","MoveSealInShiMen"] and integer(f[1]) and not fees.has(f[0]):fees[f[0]]=int(f[1])
		elif section=="[OpenHoleEquipRange]":
			var f=ln.replace("\t"," ").split(" ",false)
			if f.size()!=2 or not integer(f[0]) or not integer(f[1]) or int(f[0])>int(f[1]):return fail("原装备封印ID范围异常。")
			ranges.append([int(f[0]),int(f[1])])
		elif section=="[SealEffectGen_Equip]":
			var f=ln.replace("\t"," ").split(" ",false)
			if f.size()!=23:return fail("封印原属性列数异常。")
			for v in f:
				if not integer(v):return fail("封印原数值异常。")
			var sid=f[0];var stars=int(f[1]);var category=int(f[12]);var stat="";var value=0
			if stars<30 or stars>150 or category<1 or category>4:return fail("未知原封印类别/星级。")
			for i in 5:
				var a=int(f[2+2*i]);var b=int(f[3+2*i])
				if a!=b:return fail("未确证的上下限变化，不擅取平均。")
				if a>0:
					if stat!="" or i+1!=category:return fail("未确证的多属性/分类冲突。")
					stat=STAT[i];value=a
			if stat.is_empty() or value>1000000:return fail("原属性异常。")
			for i in range(13,23):
				if int(f[i])!=0:return fail("发现未识别的封印扩展列；原档不变。")
			if not rows.has(sid):rows[sid]={}
			if rows[sid].has(stars):return fail("同物种星级原行重复。")
			rows[sid][stars]={"type":sid,"stars":stars,"stat":stat,"value":value,"row_sha":" ".join(f).sha256_text()}
			count+=1
	if fees!={"MoveSealOutMoney":100000,"MoveSealOutShiMen":10,"MoveSealInMoney":10000,"MoveSealInShiMen":1} or ranges.is_empty() or rows.is_empty():return fail("原封印流程费用或范围与已核版本不同。")
	for l in db._decode(data[2],false).split("\n",false):
		var f=l.strip_edges().replace("\t"," ").split(" ",false)
		if f.size()<81 or not rows.has(f[0]):continue
		if species.has(f[0]) or not integer(f[79]) or f[79]!=f[80]:return fail("封印物种或原双外观链接异常。")
		species[f[0]]={"name":f[1],"look":f[79],"stat":rows[f[0]].get(30,{}).get("stat","")}
	if species.size()!=rows.size():return fail("封印物种身份不全。")
	for sid in rows:
		if rows[sid].size()!=121:return fail("物种星级原行有缺失。")
		for stars in range(30,151):
			if not rows[sid].has(stars) or rows[sid][stars].stat!=species[sid].stat:return fail("原星级谱缺失或属性类别改变。")
	return current(true) or fail("原封印表读取期间发生变化。")
static func slot(id:String)->String:
	if id.length()!=6 or not integer(id):return ""
	var typ=id.left(3)
	if typ in ["120","121"]:return "wrist"
	if typ in ["150","151"]:return "ear"
	if typ in ["180","181"]:return "boots"
	if typ in ["160","161"]:return "belt"
	if typ in ["131","132","133","134","135"]:return "robe"
	if typ in ["410","420","431","440","500","510","511","512","560","561","564"]:return "weapon"
	return ""
func allowed(id:String,stat:String)->bool:
	if not slot(id) in SLOTS.get(stat,[]):return false
	for bounds in ranges:
		if int(id)>=bounds[0] and int(id)<=bounds[1]:return true
	return false
func effect(sid:String,stars:int,id:String)->Dictionary:
	var r=rows.get(sid,{}).get(stars,{})
	return r if not r.is_empty() and allowed(id,r.stat) else {}
func piece_ok(id:String,seal:Dictionary)->bool:
	var r=effect(str(seal.get("pet",{}).get("type_id","")),int(seal.get("stars",0)),id)
	return not r.is_empty() and r.stat==seal.get("stat") and r.value==seal.get("value") and r.row_sha==seal.get("row_sha")
