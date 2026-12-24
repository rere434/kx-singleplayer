extends RefCounted
const DB=preload("res://runtime/content_db.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Quality=preload("res://game/quality_source.gd")
const State=preload("res://game/addition_state.gd")
const Dagger=preload("res://game/dagger_ordinary_addition_review.gd")
const Paths=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"],["ini","ItemAdd.ini"],["ini","ItemAdditionExp.ini"],["ini","ItemAdditionLimit.ini"]]
var root=""
var files=[]
var thresholds:Dictionary={}
var contributions={}
var material_tiers={}
var rows:Dictionary={} # Original accessory vectors remain separately compatible.
var advanced_rows:Dictionary={}
var converted_rows={}
var armor_rows:Dictionary={}
var weapon_rows:Dictionary={}
var dagger_review_enabled:=false
var reviewed_dagger_bases={} # Only local ordinary cap; never enters the native limits table.
var armor=preload("res://game/local_loadout.gd").new()
var weapons=preload("res://game/weapon_socket_source.gd").new()
var materials:Dictionary={}
var quality=Quality.new()
var error=""
func fail(s:String)->bool:
	error=s;files=[];rows={};advanced_rows={};converted_rows={};armor_rows={};weapon_rows={};reviewed_dagger_bases={};materials={};thresholds={};contributions={};material_tiers={};return false
func uint(s:String,cap:int)->bool:return Quality.uint_text(s,cap)
func current(deep:=false)->bool:
	if files.size()!=Paths.size():return false
	var db=DB.new();db.root_path=root
	for i in Paths.size():
		var p=db._safe_file(Paths[i]);var old=files[i]
		var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String,proof=null)->bool:
	root=path;files=[];rows={};advanced_rows={};converted_rows={};armor_rows={};weapon_rows={};dagger_review_enabled=Dagger.enabled();reviewed_dagger_bases={};materials={};thresholds={};contributions={};material_tiers={};quality=Quality.new();armor=preload("res://game/local_loadout.gd").new();weapons=preload("res://game/weapon_socket_source.gd").new();error=""
	if not path.is_absolute_path():return fail("缺少展开原资料。")
	var db=DB.new();db.root_path=path
	for i in Paths.size():
		var p=db._safe_file(Paths[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,33554432,4194304,8192,2097152][i]:return fail("缺原表："+"/".join(Paths[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	if FileAccess.get_file_as_string(files[0].path).strip_edges()!="5670":return fail("仅核5670。")
	var base=Gear.read_external(path)
	if not base.ok:return fail("原普通饰品目录无效。")
	var grades=false
	if proof!=null and proof.source==path and proof.current():
		quality=proof;grades=true
	else:grades=quality.load_local(path,base.items)
	# Reuse the genuine grade facts if available; the ordinary sources remain distinct.
	armor.load_local(path,quality.armor_grade);weapons.load_local(path,true,quality.weapon_grade)
	var new_base={};var variants={};var accessory_bases=base.items.duplicate()
	if grades:
		accessory_bases.merge(quality.conversion_bases)
		for id in quality.advanced_items:
			if id.ends_with("0"):accessory_bases[id]=quality.advanced_items[id]
	for id in armor.rows:
		var a=armor.rows[id]
		if a.get("reason","")!="":continue
		var kind=int(a.get("quality_rank",0))
		if kind==0:
			# In ItemAdd the fifth fixed stat (agility) is physically the last of the
			# eight flat columns, not immediately after the fourth (defense).
			new_base[id]={"type":"armor","stat":a.stat,"pct_ix":3 if a.stat=="def" else 4,"flat_ix":8 if a.stat=="def" else 12}
		variants[id]=a
	for id in weapons.rows:
		new_base[id]={"type":"weapon","stat":"atk","pct_ix":2,"flat_ix":7};variants[id]=weapons.rows[id]
	for id in weapons.grade_rows:variants[id]=weapons.grade_rows[id]
	for id in weapons.advanced_rows:
		variants[id]=weapons.advanced_rows[id]
		if id.ends_with("0"):new_base[id]={"type":"weapon","stat":"atk","pct_ix":2,"flat_ix":7}
	var candidates={}
	for id in accessory_bases:candidates[id]=true
	for id in new_base:candidates[id]=true
	var raw=FileAccess.get_file_as_bytes(files[2].path);var decoded=raw.get_string_from_utf8()
	if raw.has(0) or (decoded.to_utf8_buffer()!=raw and not (raw.slice(0,3)==PackedByteArray([239,187,191]) and decoded.to_utf8_buffer()==raw.slice(3))):return fail("物表编码不完整。")
	var lines=decoded.split("\n",false);if lines.is_empty():return fail("缺物表。")
	var head=lines[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t");var idx={}
	for k in head:
		if idx.has(k):return fail("重名字段。")
		idx[k]=idx.size()
	for k in ["uID","szName","strDesc","strTypeDesc","uAmountLimit","ucUseRule","unMonopoly","uIDAction","ucAddLevelLimit","ucGem1","ucGem2"]:
		if not idx.has(k):return fail("缺原材料字段。")
	var wanted=[State.STONE];var found={}
	for rank in range(1,12):wanted.append(State.pack_id(rank))
	for i in range(1,lines.size()):
		var l=lines[i].trim_suffix("\r");var id=l.get_slice("\t",idx.uID)
		if id not in wanted and not accessory_bases.has(id) and not variants.has(id):continue
		var a=l.split("\t");var r={}
		if a.size()!=head.size() or found.has(id):
			if id in [State.PACK,State.STONE] or id in Gear.IDS:return fail("原材料或普通饰品条目重号/残缺。")
			found[id]={};continue
		for k in idx:r[k]=a[idx[k]]
		found[id]=r
	var pack=found.get(State.PACK,{});var stone=found.get(State.STONE,{})
	if pack.get("szName")!="+1补天石礼包" or not str(pack.get("strDesc","")).contains("获得+1补天石") or pack.get("uIDAction")!="8000930" or pack.get("ucUseRule")!="4" or pack.get("unMonopoly")!="96" or pack.get("uAmountLimit")!="1" or stone.get("szName")!="补天石" or stone.get("strDesc")!="装备追加通用道具" or stone.get("ucUseRule")!="4" or stone.get("unMonopoly")!="96" or stone.get("uAmountLimit")!="1":return fail("未获两件明确原追加材料。")
	materials={State.PACK:pack.szName,State.STONE:stone.szName}
	var exp={};var repeats={}
	for ln in FileAccess.get_file_as_string(files[4].path).split("\n",false):
		var a=ln.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty() or not uint(a[0],12):continue
		if a.size()!=3 or exp.has(a[0]) or repeats.has(a[0]) or not uint(a[1],144000) or not uint(a[2],144000):exp.erase(a[0]);repeats[a[0]]=true;continue
		exp[a[0]]=[int(a[1]),int(a[2])]
	# Original screenshot anchors +0 -> +1 at 20 points. Preserve old rows;
	# further column values are used as a local interpretation only if every
	# consecutive second-column value equals the accumulated original thresholds.
	if exp.get("0",[])!=[20,0] or exp.get("1",[])!=[40,20] or exp.get("2",[])!=[120,60]:return fail("追加低阶字段与核版不符。")
	thresholds={"0":20,"1":40,"2":120};contributions={"1":20,"2":60,"3":180};var cumulative=180
	for rank in range(3,State.NORMAL_MAX):
		var current_row=exp.get(str(rank),[]);var next_row=exp.get(str(rank+1),[])
		var threshold=State.THRESHOLDS[rank]
		if current_row!=[threshold,cumulative] or next_row.size()!=2 or next_row[1]!=cumulative+threshold:break
		thresholds[str(rank)]=threshold;cumulative+=threshold;contributions[str(rank+1)]=cumulative
	material_tiers["1"]={"pack":State.PACK,"name":pack.szName,"points":20}
	for rank in range(2,12):
		var id=State.pack_id(rank);var data=found.get(id,{});var name="+%d补天石礼包"%rank
		if not contributions.has(str(rank)) or data.get("szName")!=name or data.get("strTypeDesc")!=name or data.get("uPrice")!="0" or data.get("uIDAction")!=str(8000929+rank) or data.get("ucUseRule")!="4" or data.get("unMonopoly")!="96" or data.get("uAmountLimit")!="1" or not str(data.get("strDesc","")).contains("获得+%d补天石"%rank):continue
		# Confirm the corresponding original cumulative value as well (including
		# the old rank2/3 path). Never assign a grade to generic unreceipted stone.
		var info=exp.get(str(rank),[])
		if info.size()!=2 or info[1]!=contributions[str(rank)]:continue
		materials[id]=name;material_tiers[str(rank)]={"pack":id,"name":name,"points":int(contributions[str(rank)])}
	var limits={};var reg={}
	for ln in FileAccess.get_file_as_string(files[5].path).split("\n",false):
		var a=ln.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty() or not candidates.has(a[0]):continue
		limits[a[0]]=int(a[1]) if not limits.has(a[0]) and a.size()==2 and uint(a[1],100) and int(a[1])>=3 else 0
	for ln in FileAccess.get_file_as_string(files[3].path).split("\n",false):
		var a=ln.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<2 or not candidates.has(a[0]) or not uint(a[1],State.HIGH_MAX) or int(a[1])<1:continue
		var key=a[0]+"/"+a[1]
		if reg.has(key):reg[key]=[];continue
		var k=0 if a[0].left(3) in ["111","120","150"] else (1 if a[0].left(3) in ["110","151"] else 2)
		var v=[0,0,0,0,0,0];var valid=a.size()==15
		var secondary=quality.conversion_bases.get(a[0],{}).get("paired_secondary","")=="spd"
		var meta=new_base.get(a[0],{});var pc=2+k if meta.is_empty() else 2+int(meta.pct_ix);var flat=7+k if meta.is_empty() else 2+int(meta.flat_ix)
		if secondary:pc=6;flat=14
		if valid:
			for j in range(2,15):
				if not uint(a[j],10000) or (j not in [pc,flat] and a[j]!="0"):valid=false;break
		if valid:
			if meta.is_empty() and not secondary:v[k]=int(a[pc]);v[3+k]=int(a[flat])
			else:v=[int(a[pc]),int(a[flat])]
			valid=int(a[pc])>0 and int(a[pc])<=100 and int(a[flat])>0
		reg[key]=v if valid else []
	if base.items.is_empty():return fail("普通物品版本不符。")
	for id in accessory_bases:
		if not limits.get(id,false) or found.get(id,{}).get("ucAddLevelLimit")!="12" or found[id].ucGem1!="0" or found[id].ucGem2!="0":continue
		var b=accessory_bases[id];var hist={}
		for rank in range(1,mini(int(limits.get(id,0)),State.HIGH_MAX)+1):
			var data=reg.get(id+"/"+str(rank),[])
			if data.is_empty() or (rank>1 and not hist.has(str(rank-1))):break
			if rank>1:
				var prev=hist[str(rank-1)];var ok=true
				for j in data.size():
					if data[j]<prev[j]:ok=false
				if not ok or prev==data:break
			hist[str(rank)]=data
		if hist.size()<3:continue
		if quality.conversion_bases.has(id):
			for target in [str(int(id)+4),str(int(id)+3)]:
				var q=quality.converted.get(target,quality.shop_alternates.get(target,{}))
				if not q.is_empty() and q.ucAddLevelLimit=="12":converted_rows[target]={"id":target,"name":q.szName,"level":int(q.usRequiredLevel),"uAmountLimit":q.uAmountLimit,"bonus":hist}
			continue
		var catalog=rows if id in Gear.IDS else advanced_rows
		catalog[id]={"id":id,"name":b.szName,"level":int(b.usRequiredLevel),"uAmountLimit":b.uAmountLimit,"bonus":hist}
		if grades:
			for rank in range(1,5):
				var member=str(int(id)+rank);var r=quality.accessory_row(member)
				if r.get("ucAddLevelLimit","")=="12":
					catalog[member]={"id":member,"name":r.szName,"level":int(r.usRequiredLevel),"uAmountLimit":r.uAmountLimit,"bonus":hist}
	# Additional classes only use their own verified base ID and actual known variants.
	for id in new_base:
		var m=new_base[id];var a=found.get(id,{})
		var dagger=id.begins_with("570")
		# Do not turn an absent native limit into a fabricated +14. Even if a
		# different/corrupt sample adds a 570 native-limit line, this distinct
		# reviewed route cannot grant it. Only verified ordinary ItemType cap12
		# and all five concrete original grades qualify for this class.
		var reviewed=dagger and dagger_review_enabled and m.type=="weapon" and not limits.has(id) and Dagger.all_grades(id,variants,found)
		if (dagger and not reviewed) or (not dagger and not limits.get(id,false)) or not allowed_item(a):continue
		var cap=State.NORMAL_MAX if reviewed else mini(int(limits.get(id,0)),State.HIGH_MAX)
		var hist={}
		for rank in range(1,cap+1):
			var v=reg.get(id+"/"+str(rank),[])
			if v.size()!=2:break
			if rank>1:
				var old=hist.get(str(rank-1),[])
				if old.size()!=2 or v[0]<old[0] or v[1]<old[1] or v==old:break
			hist[str(rank)]=v
		if hist.size()<(State.NORMAL_MAX if reviewed else 3):continue
		if reviewed:reviewed_dagger_bases[id]=State.NORMAL_MAX
		for grade in 5:
			var item=str(int(id)+grade);var r=variants.get(item,{});var info=found.get(item,{})
			if r.is_empty() or not allowed_item(info) or info.szName!=r.name or info.uAmountLimit!=r.uAmountLimit:continue
			var entry={"id":item,"name":r.name,"level":int(r.get("usRequiredLevel",r.get("level",0))),"uAmountLimit":r.uAmountLimit,"bonus":hist,"stat":m.stat,"kind":m.type,"quality_rank":grade}
			if m.type=="armor":armor_rows[item]=entry
			else:weapon_rows[item]=entry
	if rows.is_empty() or not current(true):return fail("没有完整低追加谱。")
	return true
func allowed_item(r:Dictionary)->bool:
	return r.get("ucAddLevelLimit")=="12" and r.get("ucGem1")=="0" and r.get("ucGem2")=="0"
func all_accessory_rows()->Dictionary:
	var out=rows.duplicate();out.merge(advanced_rows);out.merge(converted_rows);return out
func row(id:String)->Dictionary:return rows.get(id,advanced_rows.get(id,converted_rows.get(id,armor_rows.get(id,weapon_rows.get(id,{})))))
func has(id:String)->bool:return item_current(id,false)
func review_current()->bool:return dagger_review_enabled==Dagger.enabled()
func item_current(id:String,deep:=false)->bool:
	if not current(deep):return false
	if id.begins_with("570") and (not dagger_review_enabled or not review_current() or not reviewed_dagger_bases.has(id.left(5)+"0")):return false
	if advanced_rows.has(id) or converted_rows.has(id):return quality.entry_current(id,deep)
	if rows.has(id):return id in Gear.IDS or quality.current(deep)
	if armor_rows.has(id):return armor.catalog(id).row_current(id,deep)
	if weapon_rows.has(id):return weapons.item_current(id,deep)
	return false
func role_issue(p:Dictionary,id:String,deep:=false)->String:
	if armor_rows.has(id):return armor.catalog(id).role_issue(p,id)
	if weapon_rows.has(id) and not weapons.equipped(p,id,deep):return "仅能追加实际本人已核主手武器；当前来源、身份、熟练或外观模式不足。"
	return ""
## Battle snapshots use only the checked data already loaded; no filesystem IO in a combat action.
func extra(p:Dictionary,id:String,stat:String)->Array:
	var r=armor_rows.get(id,weapon_rows.get(id,{}));var rec=State.record(p,id)
	if r.get("stat","")!=stat or rec.is_empty() or int(rec.rank)==0:return [0,0]
	var a=r.bonus.get(str(int(rec.rank)),[])
	return a if a.size()==2 else [0,0]
func supports_piece(id:String,piece:Dictionary)->bool:
	if not has(id):return false
	var rank=int(piece.get("rank",0));var pts=int(piece.get("points",0));var bonus=row(id).get("bonus",{})
	return (rank==0 or bonus.has(str(rank))) and (pts==0 or (bonus.has(str(rank+1)) and thresholds.has(str(rank)) and pts<int(thresholds[str(rank)])))
func tier_current(rank:int,deep:=false)->bool:return current(deep) and material_tiers.has(str(rank))
func transfer_issue(p:Dictionary,src:String,dest:String)->String:
	var issue=State.move_issue(p,src,dest)
	if issue!="":return issue
	if State.record(p,src).is_empty():return ""
	if not item_current(src,true) or not item_current(dest,true) or not supports_piece(src,State.record(p,src)) or not supports_piece(dest,State.record(p,src)):return "追加状态或本件实际追加阶原谱未核，不能迁移此标记个体。"
	if row(src).get("kind","accessory")!=row(dest).get("kind","accessory") or row(src).get("stat","")!=row(dest).get("stat",""):return "追加属性种类不一致，不能转入另一部位。"
	return ""
## Source snapshots are scoped to the current transaction window. Each transfer_issue still
## checks the full deep source stamp before allowing a quote or confirmation.
static func source_for(path:String,kind:String,cache):
	if cache is Dictionary:
		if cache.get("root","")!=path:cache.clear();cache.root=path
		if cache.has(kind):return cache[kind]
	var service=load(kind).new()
	if not service.load_local(path):return null
	if cache is Dictionary:cache[kind]=service
	return service
static func check_transfer(p:Dictionary,src:String,dest:String,path:String,cache=null)->String:
	var issue=State.move_issue(p,src,dest)
	if issue!="" or State.record(p,src).is_empty():return issue
	var piece=State.record(p,src)
	if piece.has("advanced_add"):
		var hs=source_for(path,"res://game/equipment_high_add_source.gd",cache)
		if hs==null or not hs.current(true) or not hs.piece_ok(src,piece) or not hs.piece_ok(dest,piece):return "高追加原阶、祈祷或当前限制未核，标记件不迁移。"
	if piece.has("soul_offer"):return "尚有已付费附灵待选择；先确认保留或新属性，不吞个体。"
	if piece.has("soul"):
		var spirit=source_for(path,"res://game/equipment_attach_source.gd",cache)
		if spirit==null or not spirit.current(true) or not spirit.piece_ok(piece.soul) or src.left(3)!=dest.left(3):return "原附灵材料来源或既得本机结果未核，不能迁移。"
	if piece.has("dragon"):
		var soul=source_for(path,"res://game/equipment_dragon_source.gd",cache)
		if soul==null or not soul.current(true) or not soul.piece_ok(piece.dragon) or src.left(3)!=dest.left(3):return "原龙魂标记或目标同类未核，不迁移。"
	if piece.has("refine"):
		var refine=source_for(path,"res://game/equipment_refine_source.gd",cache)
		if refine==null or not refine.current(true) or not refine.piece_ok(src,piece.refine) or not refine.piece_ok(dest,piece.refine):return "精炼原属性与目标原阶未核，不消耗标记件。"
	if piece.has("nimbus"):
		var nimbus=source_for(path,"res://game/equipment_nimbus_source.gd",cache)
		if nimbus==null or not nimbus.current(true) or src.left(3)!=dest.left(3):return "当前灵气原谱或同类迁移未核，不消耗标记件。"
	if piece.has("seal"):
		var seal_source=source_for(path,"res://game/equipment_seal_source.gd",cache)
		if seal_source==null or not seal_source.current(true) or not seal_source.piece_ok(src,piece.seal) or not seal_source.piece_ok(dest,piece.seal):return "封印原谱或目标部位未核，不吞已封幻兽。"
	if int(piece.rank)>0 or int(piece.points)>0:
		var source=source_for(path,"res://game/addition_source.gd",cache)
		if source==null:return "追加原资料暂不能核验；不消耗该件。"
		issue=source.transfer_issue(p,src,dest)
		if issue!="":return issue
	if piece.has("socket"):
		var socket=source_for(path,"res://game/socket_source.gd",cache)
		if socket==null:return "镶嵌资料暂不能核验；不消耗该件。"
		issue=socket.transfer_issue(src,dest,piece)
		if issue!="":return issue
	if piece.has("wear"):
		var wear=source_for(path,"res://game/durability_source.gd",cache)
		if wear==null:return "原耐久谱缺失，不消耗该标记装备。"
		return wear.transfer_issue(src,dest,int(piece.wear))
	return ""
