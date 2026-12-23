extends RefCounted
## Verified ordinary boots/belts. Never treats merchant ID, thumbnail or current mesh as a wearable model.
const Db=preload("res://runtime/content_db.gd")
const Mark=preload("res://game/addition_state.gd")
const TYPES={"181":["防御型鞋子类","boots","def"],"180":["敏捷型鞋子类","boots","spd"],"160":["防御型腰带类","belt","def"],"161":["敏捷型腰带类","belt","spd"]}
const LABEL={"boots":"鞋子","belt":"腰带"}
const KEY="armor_worn_v1"
const ALT=["uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uEmoneyPrice","uIntegralPrice","unExploitPrice","ucRequiredProfession","ucRequiredSex","unReqStatus","uReqWeaponSkillLev","unMonopoly","uIDAction","ucUseRule","uShape","ucTypeMask","unAddBat"]
var root=""
var rows={}
var ids=[]
var sources=[]
var error=""
var grade_source=null
static func uint_ok(v:Variant,limit:int=999999)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=0 and v<=limit
static func number(v:String,max_value:int)->bool:return v.length()>0 and v.length()<=10 and v.is_valid_int() and str(int(v))==v and uint_ok(int(v),max_value)
func merchant()->Array:return ["[Shop4]","5","防具商",20]
func categories()->Dictionary:return TYPES
func extra_columns()->Array:return []
func accepted_restrictions()->Array:return []
func check_row(_row:Dictionary,_fields:PackedStringArray,_col:Dictionary)->void:pass
func role_issue(_p:Dictionary,_id:String)->String:return ""
func fail(s:String)->bool:error=s;rows={};ids=[];sources=[];return false
func load_local(base:String)->bool:
	root=base;rows={};ids=[];sources=[];error="";grade_source=null
	if root=="" or not root.is_absolute_path():return fail("未选本机已展开资料目录。")
	var db=Db.new();db.root_path=root
	var rels=[["ini","shop.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"]]
	for i in rels.size():
		var path=db._safe_file(rels[i]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[2097152,2097152,33554432][i]:return fail("缺少可读原表：" + "/".join(rels[i]))
		sources.append([path,FileAccess.get_modified_time(path),f.get_length(),FileAccess.get_sha256(path),rels[i]])
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var types={};var categories_=categories();var shop=merchant();var marker:String=shop[0]
	for l in db._decode(FileAccess.get_file_as_bytes(sources[1][0]),false).split("\n"):
		var p=l.strip_edges().split(",")
		if p.size()==2 and categories_.has(p[0]):
			if types.has(p[0]) or p[1]!=categories_[p[0]][0]:return fail("装备类别冲突，不能推定部位。")
			types[p[0]]=true
	if types.size()!=categories_.size():return fail("装备类别映射不完整。")
	var data=FileAccess.get_file_as_bytes(sources[0][0]);var asc=data.get_string_from_ascii()
	var k=asc.find(marker);var e=asc.find("\n[",k)
	if k<0 or (k>0 and asc.unicode_at(k-1)!=10) or asc.find(marker,k+marker.length())>=0:return fail("未找到唯一的"+str(shop[2])+"货架。")
	var d={}
	for ln in db._decode(data.slice(k,e if e>k else data.size()),false).split("\n"):
		var l=ln.strip_edges()
		if l=="" or l==marker:continue
		var at=l.find("=")
		if at<1 or d.has(l.left(at)):return fail("防具货架字段损坏或重复。")
		d[l.left(at)]=l.substr(at+1)
	if d.get("ID")!=shop[1] or d.get("Type")!="1" or d.get("Name")!=shop[2] or not number(d.get("ItemAmount",""),shop[3]) or int(d.ItemAmount)<1:return fail("普通商店的名称、总数或编号不符。")
	for j in int(d.ItemAmount):
		var id=str(d.get("Item"+str(j),""))
		if id.length()!=6 or not number(id,999999) or not categories_.has(id.left(3)) or id in ids:return fail("未知类别或重复的防具货位："+id)
		ids.append(id)
	var f=FileAccess.open(sources[2][0],FileAccess.READ)
	if not f or f.get_length()!=sources[2][2] or f.get_length()>33554432:return fail("物品表不可读或长度发生变化。")
	var size=f.get_length();var bytes=f.get_buffer(size)
	if bytes.size()!=size or bytes.has(0):return fail("物品表有损或包含空字节。")
	var decoded=bytes.get_string_from_utf8()
	var raw=decoded.to_utf8_buffer()
	if raw!=bytes and not (bytes.slice(0,3)==PackedByteArray([239,187,191]) and raw==bytes.slice(3)):return fail("物品表 UTF-8 有损。")
	var lines=decoded.split("\n",true)
	if lines.is_empty():return fail("物品表没有列头。")
	var head=lines[0].strip_edges().trim_prefix("\uFEFF").split("\t");var col={};var attrs=[]
	for i in 5:attrs.append("unAttrPercentAdd_"+str(i))
	for i in 8:attrs.append("unAttrValueAdd_"+str(i))
	for field in ["uID","szName","uPrice","usRequiredLevel"]+ALT+attrs+extra_columns():
		if head.count(field)!=1:return fail("原物品表缺列或重复："+field)
		col[field]=head.find(field)
	for f_ in ["uAmountLimit","ucGem1","ucGem2"]:
		if head.count(f_)==1:col[f_]=head.find(f_)
	for index in range(1,lines.size()):
		var line=lines[index].trim_suffix("\r");var id=line.get_slice("\t",col.uID)
		if id not in ids:continue
		var fields=line.split("\t")
		if rows.has(id) or fields.size()!=head.size() or fields[col.szName]=="":return fail("原物品记录损坏或重复："+id)
		var a=categories_[id.left(3)];var stat=a[2];var pc="unAttrPercentAdd_"+("3" if stat=="def" else "4");var va="unAttrValueAdd_"+("3" if stat=="def" else "7")
		var reason=""
		for field in ALT+attrs:
			if field not in accepted_restrictions() and field not in [pc,va] and fields[col[field]]!="0":reason="仅陈列：存在未接的限制、币种、造型或属性。"
		if not number(fields[col[pc]],100) or not number(fields[col[va]],9999) or not number(fields[col.uPrice],1000000) or not number(fields[col.usRequiredLevel],999) or int(fields[col.uPrice])<1 or int(fields[col.usRequiredLevel])<1 or (int(fields[col[pc]])==0 and int(fields[col[va]])==0):reason="仅陈列：数值或价格不明确。"
		rows[id]={"id":id,"name":fields[col.szName],"slot":a[1],"stat":stat,"pct":int(fields[col[pc]]),"fixed":int(fields[col[va]]),"usRequiredLevel":int(fields[col.usRequiredLevel]),"uPrice":int(fields[col.uPrice]),"reason":reason}
		for f_ in ["uAmountLimit","ucGem1","ucGem2"]:
			if col.has(f_):rows[id][f_]=fields[col[f_]]
		check_row(rows[id],fields,col)
	if rows.size()!=ids.size() or not current(true):return fail("原物品或对应的防具货架不完整或发生变化。")
	return true
func current(deep:=false)->bool:
	if rows.is_empty() or sources.size()!=3:return false
	var db=Db.new();db.root_path=root
	for s in sources:
		var p=db._safe_file(s[4]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if p!=s[0] or f==null or FileAccess.get_modified_time(p)!=s[1] or f.get_length()!=s[2] or (deep and FileAccess.get_sha256(p)!=s[3]):return false
	return true
## Only explicit callers attach the independent grade catalog. Merchant IDs remain white.
func attach_grades(facts)->void:
	for prior in rows.keys():
		if int(rows[prior].get("quality_rank",0))>0 or rows[prior].get("advanced",false):rows.erase(prior)
	grade_source=facts
	if facts==null or facts.root!=root or not facts.current():return
	var catalog=facts.all_items()
	for id in catalog:
		var row=catalog[id];var plain=str(int(id)-int(row.quality_rank))
		if row.get("advanced",false) and categories().has(id.left(3)):
			rows[id]=row.duplicate(true)
		elif int(row.quality_rank)>0 and rows.has(plain) and rows[plain].reason=="" and row.slot==rows[plain].slot and row.name==rows[plain].name:
			rows[id]=row.duplicate(true)
func row_current(id:String,deep:=false)->bool:
	return rows.has(id) and current(deep) and ((int(rows[id].get("quality_rank",0))==0 and not rows[id].get("advanced",false)) or (grade_source!=null and grade_source.has(id) and grade_source.current(deep)))
func worn(p:Dictionary,slot:String)->String:
	var v=p.get(KEY,{})
	if not v is Dictionary:return ""
	var id=v.get(slot,"")
	return id if id is String and row_current(id) and rows[id].slot==slot and rows[id].reason=="" and role_issue(p,id)=="" and held(p,id) and uint_ok(p.get("level"),9999) and p.level>=rows[id].usRequiredLevel else ""
func held(p:Dictionary,id:String)->bool:return p.get("inventory") is Dictionary and uint_ok(p.inventory.get(id)) and p.inventory[id]>0
func supported_slots()->Array:return LABEL.keys()
func stats(p:Dictionary,defense:int,speed:int)->Array:
	var pc={"def":0,"spd":0};var fixed={"def":0,"spd":0}
	for slot in supported_slots():
		var id=worn(p,slot)
		if id!="" and Mark.usable(p,id,rows[id]):
			var r=rows[id];pc[r.stat]+=r.pct;fixed[r.stat]+=r.fixed
	return [defense+roundi(defense*pc.def*.01)+fixed.def,speed+roundi(speed*pc.spd*.01)+fixed.spd]
func display(id:String)->String:
	if not rows.has(id):return ""
	var r=rows[id];return "%s +%d%%、+%d"%["防御" if r.stat=="def" else "敏捷",r.pct,r.fixed]
func can_wear(p:Dictionary,id:String)->String:
	if not row_current(id) or rows[id].reason!="":return "没有可验证的装备资料。"
	var who=role_issue(p,id)
	if who!="":return who
	if not p.get(KEY,{}) is Dictionary:return "当前防具档异常，不改档。"
	if not held(p,id):return "背包没有该件防具。"
	if not uint_ok(p.get("level"),9999) or p.level<rows[id].usRequiredLevel:return "需 Lv.%d 才可穿。"%rows[id].usRequiredLevel
	var old=p.get(KEY,{}).get(rows[id].slot,"")
	if not old is String or (old!="" and worn(p,rows[id].slot)!=old):return "当前防具槽来源或持有状态不符，不能自动覆盖。"
	if worn(p,rows[id].slot)==id:return "已佩戴"
	if not Mark.usable(p,id,rows[id]):return "防具耐久为零或原资料未核；请先完成特修。"
	return ""
func change(p:Dictionary,id:String,remove:bool,save:Callable)->Dictionary:
	var why=can_wear(p,id)
	if not row_current(id,true):return {"ok":false,"message":"原表已改变或未读到，未改档。"}
	if (not remove and why!="") or (remove and why!="已佩戴"):return {"ok":false,"message":why if why!="" else "未佩戴此件。"}
	var q=p.duplicate(true);var slots=q.get(KEY,{}).duplicate();var slot=rows[id].slot
	if remove:slots.erase(slot)
	else:slots[slot]=id
	q[KEY]=slots
	var saved:Variant=save.call(q) if save.is_valid() else null
	if not saved is Dictionary or saved.get("ok")!=true:return {"ok":false,"message":"本机存档失败；原穿戴和背包未动。"}
	p[KEY]=slots
	return {"ok":true,"changed":true,"message":"已卸下，仍在背包。" if remove else "第一主角已佩戴"+str(rows[id].name)+"；下场战斗生效。"}
