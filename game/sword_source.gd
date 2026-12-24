extends RefCounted
## Only ordinary Shushan sword shelves; no guessed default look and no other weapon class.
const DB=preload("res://runtime/content_db.gd")
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const Reader=preload("res://units/c3_reader.gd")
const Look=preload("res://game/weapon_look_link.gd")
const TABLES=["ini/shop.dat","ini/sdb_tsv/ItemType.tsv"]
const ALLOWED_CHANGED=["uID","szName","strDesc","usRequiredLevel","uPrice","uAmountLimit","unAttrPercentAdd_2","unAttrValueAdd_2","uReqWeaponSkillLev"]
static func sword(id:Variant)->bool:
	return id is String and Look.six(id) and int(id)>=420000 and int(id)<=420060 and int(id)%10==0
static func item_id(id:Variant)->bool:
	return id is String and Look.six(id) and int(id)>=420000 and int(id)<=420000+Scope.MAX_WEAPON_SUFFIX and int(id)%10<=4
static func uint(v:String,lo:int,hi:int)->bool:
	return v.is_valid_int() and str(int(v))==v and int(v)>=lo and int(v)<=hi
static func failure(message:String)->Dictionary:return {"ok":false,"message":message}
static func stamp(db,rel:String,limit:int)->Array:
	var p=db._safe_file(Array(rel.split("/")))
	var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if not f or f.get_length()<1 or f.get_length()>limit:return []
	return [p,FileAccess.get_modified_time(p),f.get_length(),FileAccess.get_sha256(p),rel]
static func source_db(base:String):
	var db=DB.new();db.root_path=base;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));return db
static func catalog(base:String)->Dictionary:
	var db=source_db(base);var files=[]
	for i in TABLES.size():
		var s=stamp(db,TABLES[i],[2097152,33554432][i])
		if s.is_empty():return failure("缺少可读原表："+TABLES[i])
		files.append(s)
	var shop=db._decode(FileAccess.get_file_as_bytes(files[0][0]),false).replace("\r","")
	if shop.count("\n[Shop1]\n")!=1:return failure("原武器商段缺失或重复。")
	var row={}
	for line in shop.split("\n[Shop1]\n")[1].split("\n[")[0].split("\n",false):
		if line.strip_edges()=="":continue
		var k=line.get_slice("=",0)
		if line.count("=")!=1 or row.has(k):return failure("原货架有重复或无效字段。")
		row[k]=line.get_slice("=",1)
	if row.get("Name")!="武器商" or row.get("ID")!="2" or row.get("Type")!="1" or row.get("ItemAmount")!="56":return failure("武器商标识、币种或货位不符。")
	var ids=[]
	for i in 56:
		var id=row.get("Item%d"%i,"")
		if not Look.six(id) or id in ids:return failure("原武器店货位缺失/重复。")
		ids.append(id)
	var swords=[]
	for i in range(7,14):
		if not sword(ids[i]):return failure("原剑类货位发生变化。")
		swords.append(ids[i])
	var bytes=FileAccess.get_file_as_bytes(files[1][0])
	if bytes.size()!=files[1][2] or bytes.has(0):return failure("原物品表不完整。")
	var raw=bytes.get_string_from_utf8()
	if raw.to_utf8_buffer()!=bytes and raw.to_utf8_buffer()!=bytes.slice(3):return failure("物品表非无损UTF-8。")
	var lines=raw.split("\n",true);var header=lines[0].trim_suffix("\r").trim_prefix("\uFEFF").split("\t");var idx={}
	for c in header:
		if idx.has(c):return failure("原物品表重复列："+c)
		idx[c]=idx.size()
	var fixed_fields={"strTypeDesc":"剑","ucRequiredProfession":"1","ucRequiredSex":"0","unMonopoly":"0","uIDAction":"0","unReqStatus":"0","ucZhenFaEffect_0":"1","ucZhenFaEffect_1":"1","ucZhenFaEffect_2":"0","ucAddLevelLimit":"12"}
	# Remaining columns must be zero or a field already explicitly covered by this implementation.
	# Durability, enhancement limit and formation flags retain the existing Iron limitations; no new effects.
	for k in ALLOWED_CHANGED+fixed_fields.keys()+["uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uEmoneyPrice","uIntegralPrice","unExploitPrice","ucUseRule","uShape","uSeries","ucTypeMask","unAddBat","ucGem1","ucGem2","uRecoverWorth","ucPackNumLimit","ucOnSale","ucChangeMap"]:
		if not idx.has(k):return failure("物品表缺必要列："+k)
	for i in 5:
		if not idx.has("unAttrPercentAdd_%d"%i):return failure("物品表攻击/附带属性列不完整。")
	for i in 8:
		if not idx.has("unAttrValueAdd_%d"%i):return failure("物品表攻击/附带属性列不完整。")
	var rows={}
	for i in range(1,lines.size()):
		var line=lines[i].trim_suffix("\r");var id=line.get_slice("\t",idx.uID)
		if id not in swords:continue
		var fields=line.split("\t")
		if rows.has(id) or fields.size()!=header.size() or fields[idx.szName].is_empty():return failure("剑记录无效或重复："+id)
		var why=""
		for k in header:
			if k in ALLOWED_CHANGED:continue
			if fields[idx[k]]!=fixed_fields.get(k,"0"):why="存在未实现或与铁剑不一致的装备字段："+k;break
		var amounts={"usRequiredLevel":[1,999],"uPrice":[1,1000000],"uReqWeaponSkillLev":[1,7],"unAttrPercentAdd_2":[0,100],"unAttrValueAdd_2":[0,9999],"uAmountLimit":[1,999999]}
		for k in amounts:
			if not uint(fields[idx[k]],amounts[k][0],amounts[k][1]):why="不可靠的数值："+k;break
		if int(fields[idx.unAttrPercentAdd_2])+int(fields[idx.unAttrValueAdd_2])==0:why="无已支持攻击属性。"
		rows[id]={"item_id":id,"name":fields[idx.szName],"price":int(fields[idx.uPrice]),"level":int(fields[idx.usRequiredLevel]),"required_skill":int(fields[idx.uReqWeaponSkillLev]),"pct":int(fields[idx.unAttrPercentAdd_2]),"flat":int(fields[idx.unAttrValueAdd_2]),"reason":why,"uAmountLimit":fields[idx.uAmountLimit],"ucGem1":fields[idx.ucGem1],"ucGem2":fields[idx.ucGem2]}
	if rows.size()!=swords.size():return failure("原剑类货架条目不齐全。")
	return {"ok":true,"rows":rows,"ids":swords,"all_goods":ids,"files":files,"message":""}
static func review(base:String,look:int,item:String,cat:Dictionary,proof=null)->Dictionary:
	if not item_id(item) or item=="420000" or not look in [1,3] or not cat.get("ok",false):return failure("未找到可核的进阶剑。")
	var rec={}
	var extra=[]
	if sword(item):
		if not cat.rows.has(item):return failure("原剑货位未核。")
		rec=cat.rows[item].duplicate(true)
		if rec.reason!="":return failure(rec.reason)
	else:
		var plain=str(int(item)-int(item)%10)
		if proof==null or proof.root!=base or not proof.current():
			proof=load("res://game/weapon_grade_source.gd").new();proof.load_local(base,cat.rows)
		if not proof.current() or not proof.has(item) or not proof.has(plain):return failure("原剑品质/高阶段资料未核。")
		var anchor="420060" if proof.advanced_rows.has(item) else plain
		if not cat.rows.has(anchor) or cat.rows[anchor].reason!="" or not proof.rows.has(anchor):return failure("原本族普通剑未核。")
		var origin=proof.rows[anchor];var old=cat.rows[anchor];rec=proof.row(item).duplicate(true)
		if origin.name!=old.name or origin.price!=old.price or origin.pct!=old.pct or origin.flat!=old.flat or origin.level!=old.level or origin.required_skill!=old.required_skill or origin.uAmountLimit!=old.uAmountLimit or rec.school!=1 or rec.class!="420":return failure("普通剑身份与品质原表不一致。")
		extra=proof.files;rec.reason=""
	var files:Array=cat.files.duplicate(true);var db=source_db(base)
	for rel in ["ini/weaponadjustbylook.ini","ini/RoleCreateSel.dat","ini/RoleDIYLook.dat","ini/WeaponSkillName.ini","ini/WeaponSkillLevelExp.dat"]:
		var s=stamp(db,rel,2097152)
		if s.is_empty():return failure("缺少："+rel)
		files.append(s)
	var link=Look.look_up(Look.file_map(db),item,look)
	if not link.ok:return failure(link.message)
	var sel=db._decode(FileAccess.get_file_as_bytes(files[3][0]),false)
	var shape=db._decode(FileAccess.get_file_as_bytes(files[4][0]),false)
	if not Look.section_value(sel,"[1]" if look==1 else "[0]","1",str(look)) or not Look.section_value(shape,"[@%d]"%look,"sex","2" if look==1 else "1"):return failure("蜀山原体形/性别记录不符。")
	var names=db._decode(FileAccess.get_file_as_bytes(files[5][0]),false).replace("\r","").split("\n",false)
	if names.count("420,剑")!=1:return failure("无法核对原剑熟练类别。")
	var exp=db._decode(FileAccess.get_file_as_bytes(files[6][0]),false);var cnt=0
	for line in exp.split("\n",false):
		var t=line.strip_edges().split(" ",false)
		if t.size()==4 and t[0]=="0" and t[1]==str(rec.required_skill) and uint(t[2],1,2147483647):cnt+=1
	if cnt!=1:return failure("无法核对原所需熟练等级存在。")
	var visual:String=link.id
	files.append_array(extra)
	if not visual.begins_with("420"):return failure("明确外观不属于已核剑造型类别。")
	# A supplied explicit override is necessary; no path guessing, no reuse of the old sword.
	# Verify all base meshes, textures and the action tracks the running avatar uses.
	var parts=["c3/body/100%d000100"%look,"c3/head/00%d%s"%[look,"117100" if look==1 else "117000"],"c3/hair/00%d119000"%look,"c3/weapon/"+visual]
	var tracks=[];var body_names:PackedStringArray=[]
	for i in parts.size():
		var pair=[]
		for extension in [".c3",".dds"]:
			var s=stamp(db,parts[i]+extension,8388608)
			if s.is_empty():return failure("缺少原部件："+parts[i]+extension)
			files.append(s);pair.append(s[0])
			# The current renderer requires those literal source paths; no success on case-only substitutes.
			if s[0]!=base.path_join(parts[i]+extension):return failure("原部件路径大小写不符："+parts[i]+extension)
		var lay=Reader.layout(pair[0])
		if lay.get("body",{}).is_empty():return failure("原网格不可解码："+parts[i])
		if i==0:body_names=lay.names
		var node="v_r_weapon" if i==3 else "v_body";var slot=body_names.find(node);var own=lay.names.find("v_body")
		var bind=Reader.block_for(lay,"v_body",own,0) if own>=0 else {}
		if slot<0 or bind.is_empty() or lay.body.max_bone>=bind.nb:return failure("原右手/骨骼绑定不匹配："+parts[i])
		var tex=Image.new();var blob=FileAccess.get_file_as_bytes(pair[1])
		if blob.size()<128 or blob.slice(0,4).get_string_from_ascii()!="DDS " or blob.decode_u32(12)>4096 or blob.decode_u32(16)>4096 or tex.load_dds_from_buffer(blob)!=OK or (tex.is_compressed() and tex.decompress()!=OK):return failure("原部件贴图不能解码："+parts[i])
		tracks.append([node,slot,bind.nb])
	for code in [100,110,120,401,320,330,520]:
		var rel="c3/%04d/420/%03d.c3"%[look,code];var stamp_=stamp(db,rel,8388608)
		if stamp_.is_empty() or stamp_[0]!=base.path_join(rel):return failure("缺少兼容动作："+rel)
		files.append(stamp_)
		var layout=Reader.layout(stamp_[0]);var frames=0
		for t in tracks:
			var b=Reader.block_for(layout,t[0],t[1],t[2])
			if b.is_empty() or (frames!=0 and frames!=b.frames):return failure("动作骨骼/帧数不匹配："+rel)
			frames=b.frames
	rec.merge({"verified":true,"look":look,"visual_id":visual},true)
	return {"ok":true,"record":rec,"files":files,"message":""}
