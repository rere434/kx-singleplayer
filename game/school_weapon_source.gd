extends RefCounted
## Source-backed ordinary weapon goods. Explicit class/role identity, not name similarity.
const Src=preload("res://game/sword_source.gd")
const Link=preload("res://game/weapon_look_link.gd")
const Role=preload("res://game/role_creation.gd")
const Reader=preload("res://units/c3_reader.gd")
const CLASSES={
	"560":[2,"棍","棍"],"431":[3,"轮","飞刀"],"440":[3,"宝伞","宝伞"],
	"410":[4,"刀","短刀"],"561":[4,"禅杖","禅杖"],"500":[5,"弓","弓"],"570":[6,"匕首","匕首"]
}
const BASE_FILES=["version.dat","ini/shop.dat","ini/sdb_tsv/ItemType.tsv","ini/EquipmentName.ini","ini/WeaponSkillName.ini","ini/WeaponSkillLevelExp.dat","ini/RoleCreateSel.dat","ini/RoleDIYLook.dat","ini/weaponadjustbylook.ini"]
var root=""
var samples:Array=[]
var rows:Dictionary={}
var grade_rows:Dictionary={}
var error=""
var look:=0
var school:=0
static func weapon(id)->bool:
	return id is String and Link.six(id) and CLASSES.has(id.left(3)) and id.ends_with("0")
static func weapon_id(id)->bool:
	return id is String and Link.six(id) and CLASSES.has(id.left(3)) and int(id.right(3))<=124 and id.right(1) in ["0","1","2","3","4"]
static func shape(p:Dictionary)->int:
	var r=Role.get_role(p)
	return (1 if r.avatar=="player_0001" else 3) if not r.is_empty() and int(r.school_id) in [2,3,4,5,6] else 0
func reset(s:String)->bool:
	error=s;rows={};grade_rows={};samples=[];return false
func current(deep:=false,extra:Array=[])->bool:
	if samples.size()!=BASE_FILES.size():return false
	var db=Src.source_db(root)
	for stamp in samples+extra:
		var p=db._safe_file(Array(str(stamp[4]).split("/")))
		if p!=stamp[0] or p=="" or FileAccess.get_modified_time(p)!=stamp[1]:return false
		var f=FileAccess.open(p,FileAccess.READ)
		if f==null or f.get_length()!=stamp[2] or (deep and FileAccess.get_sha256(p)!=stamp[3]):return false
	return true
func load_local(base:String,p:Dictionary,proof=null)->bool:
	root=base;rows={};grade_rows={};samples=[];error="";look=shape(p);school=int(Role.get_role(p).get("school_id",0))
	if look==0 or not base.is_absolute_path():return reset("仅已创建的其他五门派可用。")
	var db=Src.source_db(base);var t={}
	for i in BASE_FILES.size():
		var rel=BASE_FILES[i];var s=Src.stamp(db,rel,33554432 if i==2 else 2097152)
		if s.is_empty():return reset("缺原表："+rel)
		samples.append(s)
		if i!=2:t[rel]=db._decode(FileAccess.get_file_as_bytes(s[0]),false).replace("\r","")
	if t["version.dat"].strip_edges()!="5670":return reset("本版仅核5670。")
	if not Link.section_value(t["ini/RoleCreateSel.dat"],"[1]" if look==1 else "[0]",str(school),str(look)) or not Link.section_value(t["ini/RoleDIYLook.dat"],"[@%d]"%look,"sex","2" if look==1 else "1"):return reset("人物原门派或体形不符。")
	var shop=t["ini/shop.dat"]
	if shop.count("\n[Shop1]\n")!=1:return reset("缺唯一武器商。")
	var flags={}
	for ln in shop.split("\n[Shop1]\n")[1].split("\n[")[0].split("\n",false):
		var k=ln.get_slice("=",0)
		if ln.count("=")!=1 or flags.has(k):return reset("原货架重复或无效。")
		flags[k]=ln.get_slice("=",1)
	if flags.get("ID")!="2" or flags.get("Type")!="1" or flags.get("Name")!="武器商" or flags.get("ItemAmount")!="56":return reset("原武器店身份或币种不符。")
	var ids=[];var seen=[]
	for i in 56:
		var id=flags.get("Item%d"%i,"")
		if not Link.six(id) or id in seen:return reset("原货位不唯一。")
		seen.append(id)
		if weapon(id) and CLASSES[id.left(3)][0]==school:ids.append(id)
	if ids.is_empty():return reset("原店没有本门派低级武器。")
	var exp={}
	for ln in t["ini/WeaponSkillLevelExp.dat"].split("\n",false):
		var a=ln.strip_edges().split(" ",false)
		if a.size()!=4 or a[0]!="0" or not Src.uint(a[1],1,29):continue
		var k=a[1]
		exp[k]=not exp.has(k) and Src.uint(a[2],1,2147483647) and Src.uint(a[3],1,1000000)
	var eq=t["ini/EquipmentName.ini"].split("\n",false);var skills=t["ini/WeaponSkillName.ini"].split("\n",false)
	var blob=FileAccess.get_file_as_bytes(samples[2][0]);var decoded=blob.get_string_from_utf8()
	if blob.has(0) or (decoded.to_utf8_buffer()!=blob and not (blob.slice(0,3)==PackedByteArray([239,187,191]) and decoded.to_utf8_buffer()==blob.slice(3))):return reset("原物表非无损UTF-8。")
	var lines=decoded.split("\n",false)
	if lines.is_empty():return reset("原物表没有列头。")
	var head=lines[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t");var h={}
	for k in head:
		if h.has(k):return reset("原物表列重名。")
		h[k]=h.size()
	var allowed=Src.ALLOWED_CHANGED
	var fixed={"ucRequiredSex":"0","ucZhenFaEffect_0":"1","ucZhenFaEffect_1":"1","ucAddLevelLimit":"12"}
	for k in allowed+fixed.keys()+["ucRequiredProfession","strTypeDesc","uIDAction","unReqStatus","unMonopoly","uEmoneyPrice","uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice","uShape","ucUseRule","ucChangeMap","ucGem1","ucGem2","uRecoverWorth"]:
		if not h.has(k):return reset("缺关键物品字段："+k)
	for i in 5:
		if not h.has("unAttrPercentAdd_%d"%i):return reset("缺百分比属性。")
	for i in 8:
		if not h.has("unAttrValueAdd_%d"%i):return reset("缺固定属性。")
	var found={}
	for i in range(1,lines.size()):
		var ln=lines[i].trim_suffix("\r");var id=ln.get_slice("\t",h.uID)
		if id not in ids:continue
		var a=ln.split("\t")
		if found.has(id) or a.size()!=head.size():return reset("武器条目残缺或重复："+id)
		found[id]=true
		var cls=id.left(3);var meta=CLASSES[cls]
		if eq.count(cls+","+meta[1])!=1 or skills.count(cls+","+meta[1])!=1:continue
		var expected=fixed.duplicate();expected.ucRequiredProfession=str(school);expected.strTypeDesc=meta[2];var valid=true
		for k in head:
			if k not in allowed and a[h[k]]!=expected.get(k,"0"):valid=false;break
		var limits={"usRequiredLevel":[1,999],"uPrice":[1,1000000],"uReqWeaponSkillLev":[1,7],"unAttrPercentAdd_2":[0,100],"unAttrValueAdd_2":[0,9999],"uAmountLimit":[1,999999]}
		for k in limits:
			if not Src.uint(a[h[k]],limits[k][0],limits[k][1]):valid=false;break
		if not valid or not exp.get(a[h.uReqWeaponSkillLev],false) or a[h.szName].strip_edges()=="" or int(a[h.unAttrPercentAdd_2])+int(a[h.unAttrValueAdd_2])==0:continue
		var visual=visual_proof(db,id,Link.index(t["ini/weaponadjustbylook.ini"]))
		# A contradictory mapping is not equivalent to missing art.
		if visual.code=="ambiguous":continue
		rows[id]={"item_id":id,"name":a[h.szName],"price":int(a[h.uPrice]),"level":int(a[h.usRequiredLevel]),"required_skill":int(a[h.uReqWeaponSkillLev]),"pct":int(a[h.unAttrPercentAdd_2]),"flat":int(a[h.unAttrValueAdd_2]),"class":cls,"class_name":meta[1],"school":school,"look":look,"visual":str(visual.get("mode","")),"visual_reason":visual.message,"files":visual.get("files",[]),"verified":true,"uAmountLimit":a[h.uAmountLimit],"ucGem1":a[h.ucGem1],"ucGem2":a[h.ucGem2]}
	if rows.is_empty() or not current(true):return reset("没有可核同门派白品武器，或本机表已变化。")
	if proof==null or proof.root!=root or not proof.current():
		proof=load("res://game/weapon_grade_source.gd").new();proof.load_local(root,rows)
	if proof.current():
		var links=Link.index(t["ini/weaponadjustbylook.ini"])
		for id in proof.rows:
			var g=proof.rows[id];var plain=str(int(id)-int(g.quality_rank))
			if g.quality_rank==0 or not rows.has(plain):continue
			var a=rows[plain];var origin=proof.rows[plain]
			if a.school!=g.school or a.class!=g.class or a.name!=g.name or a.level!=g.level or a.required_skill!=g.required_skill or a.pct!=origin.pct or a.flat!=origin.flat or a.price!=origin.price or a.uAmountLimit!=origin.uAmountLimit:continue
			var v=visual_proof(db,id,links)
			if v.code=="ambiguous":continue
			grade_rows[id]={"item_id":id,"name":g.name,"price":g.price,"level":g.level,"required_skill":g.required_skill,"pct":g.pct,"flat":g.flat,"class":g.class,"class_name":g.class_name,"school":school,"look":look,"visual":str(v.get("mode","")),"visual_reason":v.message,"files":proof.files+v.get("files",[]),"verified":true,"uAmountLimit":g.uAmountLimit,"ucGem1":"0","ucGem2":"0","quality_rank":g.quality_rank}
		# High white and improved items are progression endpoints, never retail.
		for id in proof.advanced_rows:
			var g=proof.advanced_rows[id]
			if int(g.school)!=school or not CLASSES.has(g.class) or not exp.get(str(g.required_skill),false):continue
			var anchor=g.class+"060";var a=rows.get(anchor,{});var origin=proof.rows.get(anchor,{})
			if a.is_empty() or origin.is_empty() or a.school!=origin.school or a.class!=origin.class or a.name!=origin.name or a.level!=origin.level or a.required_skill!=origin.required_skill or a.pct!=origin.pct or a.flat!=origin.flat or a.price!=origin.price or a.uAmountLimit!=origin.uAmountLimit:continue
			var v=visual_proof(db,id,links)
			if v.code=="ambiguous":continue
			grade_rows[id]={"item_id":id,"name":g.name,"price":g.price,"level":g.level,"required_skill":g.required_skill,"pct":g.pct,"flat":g.flat,"class":g.class,"class_name":g.class_name,"school":school,"look":look,"visual":str(v.get("mode","")),"visual_reason":v.message,"files":proof.files+v.get("files",[]),"verified":true,"uAmountLimit":g.uAmountLimit,"ucGem1":"0","ucGem2":"0","quality_rank":g.quality_rank,"advanced":true}
	return true

func visual_proof(db,id:String,links:Dictionary)->Dictionary:
	var lk=Link.look_up(links,id,look);var cls=id.left(3)
	if not lk.ok:return {"code":lk.code,"message":lk.message}
	var visual=lk.id
	if not visual.begins_with(cls):return {"code":"ambiguous","message":"外观与武器分类不符。"}
	var files=[];var tracks=[];var names:PackedStringArray=[]
	var paths=["c3/body/100%d000100"%look,"c3/head/00%d%s"%[look,"117100" if look==1 else "117000"],"c3/hair/00%d119000"%look,"c3/weapon/"+visual]
	for i in paths.size():
		var mesh_path="";var data=Image.new()
		for ext in [".c3",".dds"]:
			var f=Src.stamp(db,paths[i]+ext,8388608)
			if f.is_empty() or f[0]!=root.path_join(paths[i]+ext):return {"code":"missing","message":"缺对应原部件："+paths[i]+ext}
			files.append(f)
			if ext==".c3":mesh_path=f[0]
			else:
				var raw=FileAccess.get_file_as_bytes(f[0])
				if raw.size()<128 or raw.slice(0,4).get_string_from_ascii()!="DDS " or raw.decode_u32(12)>4096 or raw.decode_u32(16)>4096 or data.load_dds_from_buffer(raw)!=OK or (data.is_compressed() and data.decompress()!=OK):return {"code":"missing","message":"原贴图不可解码："+paths[i]}
		var mesh=Reader.layout(mesh_path)
		if mesh.get("body",{}).is_empty():return {"code":"missing","message":"原部件网格未支持。"}
		if i==0:names=mesh.names
		var node="v_r_weapon" if i==3 else "v_body";var slot=names.find(node);var own=mesh.names.find("v_body")
		var bind=Reader.block_for(mesh,"v_body",own,0) if own>=0 else {}
		if slot<0 or bind.is_empty() or mesh.body.max_bone>=bind.nb:return {"code":"missing","message":"原动作/骨骼挂接未支持。"}
		tracks.append([node,slot,bind.nb])
	for act in [100,110,120,401,320,330,520]:
		var rel="c3/%04d/%s/%03d.c3"%[look,cls,act];var f=Src.stamp(db,rel,8388608)
		if f.is_empty() or f[0]!=root.path_join(rel):return {"code":"missing","message":"缺对应武器动作："+rel}
		files.append(f);var layout=Reader.layout(f[0]);var count=0
		for track in tracks:
			var m=Reader.block_for(layout,track[0],track[1],track[2])
			if m.is_empty() or (count!=0 and count!=m.frames):return {"code":"missing","message":"原动作骨骼或帧数不匹配："+rel}
			count=m.frames
	return {"code":"verified","message":"原挂点、网格、贴图与七类动作齐全。","mode":"school/%d/%s/%s"%[look,id,visual],"files":files}
