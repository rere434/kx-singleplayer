extends RefCounted
## Read-only: audit the actual original dedicated list, including rows the shop refuses.
const Packs=preload("res://game/egg_package.gd")
const Links=preload("res://game/direct_egg_sources.gd")
const Role=preload("res://game/role_creation.gd")
const DB=preload("res://runtime/content_db.gd")
const Roster=preload("res://game/native_roster_discovery.gd")
const S=preload("res://game/source_encounters.gd")
const FIELDS=["uID","szName","strTypeDesc","strDesc","uEmoneyPrice","uPrice","uGodBillPrice","uIDAction","uAmountLimit","ucPackNumLimit","unMonopoly","ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]
const EXPLAIN={
 "admitted":"本次原件核对允许出售","unreadable_bridge":"整份工坊表缺失或不可读，无法断言原版没有外键","missing_bridge":"没有确定的蛋→物种外键","ambiguous":"重复、缺字段或不唯一","price_diff":"两表灵石价不同","zero":"原表标零；不作免费","item":"物品类别、名称、其他货币或用途不符","limit":"包含不适用普通自动规则的原物品限制（可能另有缺项）","limit_only":"其余资料已对齐；单因未实现的原限制暂停","initial":"出生六维缺失或占位","species":"物种名称或双外观不一致","portrait":"原头像缺失或解码失败","no_art":"原体／动作文件不齐","nine":"九个文件在盘（不等于已验证可出战）","unknown_art":"无可信物种外观，无法判断原体","hold":"当前来源未通过交易规则","policy":"本机参数停新购","optional_source":"原旗1身份已逐项复核，仅本机可选补完（非原已证限购）","optional_hold":"原特殊身份或用途仍待验证，不进入可购货架"}
var rows={}
var counts={}
var error=""
var captured={}
var root_path=""
var source_db
var bodies
var paths={}
var dup_dirs={}
var checked_visual={}
var unkeyed=0
var source_notes=[]
static func price(s)->int:
	if s=="0":return 0
	if not Links.digits(s,8) or int(s)>1000000:return -1
	return int(s)
static func note(row:Dictionary,k:String)->void:
	if not row.tags.has(k):row.tags.append(k)
func raw(rel:String,cap:int)->PackedByteArray:return Role._read(source_db,rel,cap)
func txt(rel:String,cap:int)->String:
	var data=raw(rel,cap)
	return "" if data.is_empty() or data.has(0) else source_db._decode(data,source_db._utf8_probe(data))
static func snapshot(source_model)->Dictionary:
	if source_model==null or source_model.births==null:return {}
	# Immutable plain metadata, no live scene nodes, save profile or wallet passed to a worker.
	var reviewed=source_model.reviewed_links.duplicate(true);var optional={}
	for e in source_model.limited_reviewed:
		var q=source_model.limited_reviewed[e]
		reviewed[e]=q.duplicate(true)
		optional[e]={"kind":q.kind,"eligible":source_model.limited_rows.has(e),"reason":source_model.limited_reason(e),"mount":q.mount}
	return {"root":source_model.root,"version":source_model.births.version,"birth_rows":source_model.births.rows.duplicate(true),"approved":source_model.direct_rows.duplicate(true),"reviewed":reviewed,"optional":optional,"mode":Links.policy()}
func init(source_model)->bool:return build(snapshot(source_model))
func build(evidence:Dictionary)->bool:
	captured=evidence;root_path=str(evidence.get("root",""));rows={};counts={};paths={};dup_dirs={};checked_visual={};bodies=null;error="";unkeyed=0;source_notes=[]
	if captured.get("version","")!="5670":error="未载入支持的5670原物种资料。";return false
	source_db=DB.new();source_db.root_path=root_path;source_db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var buy=txt("ini/BuyEggType.ini",1<<20);var syn=txt("ini/SynPetEgg.ini",1<<20)
	if buy=="":error="原专用购蛋名录缺失、不可读或超限。";return false
	if syn=="":source_notes.append("工坊表 SynPetEgg.ini 缺失或不可读；不要把未能检查解释为原版没有映射。")
	var links={};var seen_sid={}
	for ln in syn.split("\n",false):
		var a=ln.strip_edges().split("\t",true)
		if a.size() and Links.digits(a[0],8):seen_sid[a[0]]=int(seen_sid.get(a[0],0))+1
		if a.size()>=4 and Links.digits(a[3],9):
			if links.has(a[3]):links[a[3]]=[]
			else:links[a[3]]=Array(a)
	for ln in buy.split("\n",false):
		var line=ln.strip_edges()
		if line=="" or line.begins_with(";") or line.begins_with("#") or line.begins_with("["):continue
		var a=line.replace("\t"," ").split(" ",false)
		if a.size()<2 or not Links.digits(a[1],9):unkeyed+=1;continue
		var id=str(a[1])
		if rows.has(id):rows[id].duplicate_list=true;continue
		if rows.size()>=4096:error="专用名录超过安全上限，未展示截短数据。";rows={};return false
		rows[id]={"id":id,"name":str(a[0]).left(128),"list_price":price(a[2]) if a.size()==3 else -1,"item_price":-1,"duplicate_list":false,"link":"none","sid":"","look":"","bounds":{},"face":false,"stock_source":false,"buy":false,"amount":"","limit_info":[],"item_info":[],"optional":{},"art":"unmapped","folder":"","missing":[],"tags":[]}
	var item_data=raw("ini/sdb_tsv/ItemType.tsv",24<<20);var items={};var pos={};var bad_header=false
	if not item_data.is_empty() and not item_data.has(0):
		var lines=item_data.get_string_from_utf8().split("\n",false)
		if not lines.is_empty():
			var h=lines[0].trim_suffix("\r").trim_prefix("\ufeff").split("\t",true)
			for k in FIELDS:
				if h.count(k)!=1:bad_header=true;break
				pos[k]=h.find(k)
			if not bad_header and pos.uID==0:
				for ln in lines:
					var id=ln.get_slice("\t",0);if not rows.has(id):continue
					var a=ln.trim_suffix("\r").split("\t",true)
					if items.has(id) or a.size()!=h.size():items[id]={};continue
					var v={};for k in FIELDS:v[k]=a[pos[k]]
					items[id]=v
	if item_data.is_empty() or bad_header or pos.get("uID",-1)!=0:source_notes.append("ItemType.tsv 缺失、不可读或关键表头不唯一。")
	var wanted={}
	for id in rows:
		var r=rows[id];var ext=links.get(id,[])
		if links.has(id):
			if ext.size()==4 and Links.digits(ext[0],8) and Links.digits(ext[1],5) and Links.digits(ext[2],8) and seen_sid.get(ext[0])==1:
				r.sid=ext[0];r.link="explicit"
			else:r.link="ambiguous";note(r,"ambiguous")
		elif id in Packs.DIRECT_RESERVE:
			r.sid=Packs.EGGS[id].type;r.link="reviewed"
		elif captured.get("reviewed",{}).has(id):
			r.sid=captured.reviewed[id].type;r.link="reviewed"
		elif syn=="":r.link="unknown_source";note(r,"unreadable_bridge")
		else:note(r,"missing_bridge")
		if r.sid!="":wanted[r.sid]=true
	var pets={}
	var pet_text=txt("ini/EudemonType.ini",8<<20)
	if pet_text=="":source_notes.append("EudemonType.ini 不可读；未重证原种双外观。")
	for ln in pet_text.split("\n",false):
		var sid=ln.get_slice("\t",0);if not wanted.has(sid):continue
		var cells=ln.trim_suffix("\r").split("\t",true)
		if pets.has(sid):pets[sid]=[]
		else:pets[sid]=Array(cells)
	var faces=raw("ani/EudemonFace.ani",8<<20).get_string_from_ascii()
	if faces=="":source_notes.append("原头像索引不可读；不使用替代头像。")
	var portraits={}
	_index_folders()
	for id in rows:
		var r=rows[id];var item=items.get(id,{})
		r.optional=captured.get("optional",{}).get(id,{})
		if r.duplicate_list or r.list_price<0 or item.is_empty():note(r,"ambiguous")
		if not item.is_empty():
			r.amount=item.uAmountLimit;r.item_price=price(item.uEmoneyPrice)
			if r.item_price<0:note(r,"ambiguous")
			elif r.list_price>=0:
				if r.item_price!=r.list_price:note(r,"price_diff")
				elif r.item_price==0:note(r,"zero")
			for k in ["szName","strTypeDesc","strDesc","uPrice","uGodBillPrice","uIDAction"]:
				var expected={"szName":r.name+"蛋","strTypeDesc":"宠物蛋","strDesc":"无","uPrice":"0","uGodBillPrice":"0","uIDAction":"0"}
				if item[k]!=expected[k]:note(r,"item");r.item_info.append(k+"="+str(item[k]).left(48))
			for k in ["uAmountLimit","ucPackNumLimit","unMonopoly","ucUseRule","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:
				var special_amount=r.sid=="312000" or (id=="10413500" and r.sid=="413500" and captured.approved.has(id)) or not r.optional.is_empty()
				var expected="16" if k=="unMonopoly" else ("1" if (k=="uAmountLimit" and special_amount) else "0")
				if item[k]!=expected:note(r,"limit");r.limit_info.append(k+"="+str(item[k]).left(48))
		if r.sid!="":
			var initial=captured.birth_rows.get(r.sid,{});var cells=pets.get(r.sid,[])
			if initial.is_empty() or initial.local_bounds.get("hp",[0,0])[1]<=0:note(r,"initial")
			else:r.bounds=initial.local_bounds.duplicate(true)
			if cells.size()<81 or cells[1]!=r.name or not Links.digits(cells[79],4) or cells[79]!=cells[80]:note(r,"species")
			else:
				r.look=cells[79];var rel=Packs.face_path(faces,r.look)
				if rel!="" and not portraits.has(rel):
					var data=raw(rel,1<<20);var img=Image.new()
					portraits[rel]=data.size()>128 and data.slice(0,4).get_string_from_ascii()=="DDS " and data.decode_u32(12) in range(1,513) and data.decode_u32(16) in range(1,513) and img.load_dds_from_buffer(data)==OK and (not img.is_compressed() or img.decompress()==OK) and img.get_used_rect().has_area()
				r.face=portraits.get(rel,false)
				if not r.face:note(r,"portrait")
		_art_status(r)
		if r.link in ["explicit","reviewed"] and not captured.approved.has(id) and r.face and not r.bounds.is_empty() and "limit" in r.tags and r.tags.all(func(k):return k in ["limit","no_art","nine"]):note(r,"limit_only")
		var legacy=captured.approved.has(id)
		var optional_ready=r.optional.get("eligible",false)==true
		r.stock_source=legacy or optional_ready
		r.buy=(legacy or (optional_ready and r.optional.get("reason")=="")) and (captured.mode=="explicit_and_reviewed" or (captured.mode=="reviewed_only" and id in Packs.DIRECT_CHOICES))
		if not r.optional.is_empty():note(r,"optional_source" if optional_ready else "optional_hold")
		if legacy or r.buy:note(r,"admitted")
		if r.stock_source and not r.buy:note(r,"policy")
		if not r.stock_source and r.tags.all(func(k):return k in ["no_art","nine","unknown_art"]):note(r,"hold")
		for tag in r.tags:counts[tag]=int(counts.get(tag,0))+1
	return not rows.is_empty()
func _index_folders():
	var top=DirAccess.open(root_path)
	if top==null or top.is_link("c3"):return
	var c=DirAccess.open(root_path.path_join("c3"));if c==null or c.is_link("monster"):return
	var d=DirAccess.open(root_path.path_join("c3/monster"));if d==null:return
	for n in d.get_directories():
		if d.is_link(n) or n.length()>8 or not n.is_valid_int() or n.begins_with("+") or int(n)<=0:continue
		var key=str(int(n))
		if paths.has(key):dup_dirs[key]=true
		else:paths[key]=n
func _art_status(r):
	if r.look=="":note(r,"unknown_art");return
	if dup_dirs.has(r.look):r.art="ambiguous";note(r,"ambiguous");return
	var expected=["1.c3","1.dds"];for a in S.CODES:expected.append(str(S.CODES[a])+".c3")
	var folder=paths.get(r.look,"");r.folder=folder if folder!="" else r.look;var d=DirAccess.open(root_path.path_join("c3/monster").path_join(folder)) if folder!="" else null
	for n in expected:
		if d==null or d.is_link(n) or not d.file_exists(n) or FileAccess.get_size(root_path.path_join("c3/monster").path_join(folder).path_join(n))<=0:r.missing.append(n)
	r.art="nine" if r.missing.is_empty() else "missing";note(r,"nine" if r.art=="nine" else "no_art")
func inspect_body(id:String)->String:
	var r=rows.get(id,{})
	if r.is_empty():return "没有选中原名录条目。"
	if r.art!="nine":return "未具备九件原文件；没有借用其他模型。" if r.look!="" else "无已核外键或外观，不猜模型。"
	if bodies==null:
		bodies=Roster.new()
		var opened=bodies.begin(root_path,false,false)
		if not opened.ok:return "原体读取器未能启动。"
		while bodies.phase in ["types","monsters"]:bodies.step(12)
	if not bodies.local_groups.has(r.look):return "未建立唯一原模型组。"
	bodies.prioritize(r.look)
	while bodies.phase=="verify" and not bodies.checked.has(r.look):bodies.step(12)
	if not bodies.source_current(r.look):checked_visual[id]="blocked";return "九件已在盘，但原体/蒙皮/原动作完整性未通过。"
	var body=bodies.rows.get(r.sid,{})
	if body.is_empty() or body.name!=r.name or body.look!=r.look or body.second_look!=r.look:
		checked_visual[id]="blocked";return "九件已在盘，但无法把原怪物/物种唯一接到这一个体。"
	checked_visual[id]="verified"
	return "已实际解析并复核原体、贴图与七动作；只是模型核验，不发宠或自动出战。"
