extends RefCounted
## Source-backed once-per-body free-point medicine. No permanent combat injection,
## no pet birth edits. Actual allocation uses the original existing growth models.
const Facts=preload("res://game/attribute_draught_facts.gd")
const FACTS=Facts.FACTS
const PAUSED_PET=Facts.PAUSED_PET
const Role=preload("res://game/role_creation.gd")
const Db=preload("res://runtime/content_db.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Dev=preload("res://game/yuanying_growth.gd")
const CFG="res://rules/permanent_draughts.json"
const LOCAL="user://permanent_draughts.local.json"
var items={};var cfg={};var root="";var path="";var version_path="";var source_sha="";var stamp=[];var why="";var pending={};var serial=0;var hero_model
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func settings()->Dictionary:
	var r=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not r is Dictionary or r.size()!=2 or r.get("schema")!="kx.permanent-draughts/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary or v.keys().any(func(k):return k!="enabled"):return {}
		r.merge(v,true)
	return r if r.get("enabled") is bool else {}
func failed(s:String)->bool:why=s;items.clear();pending.clear();return false
func load_source(base:String,hero=null)->bool:
	root=base;hero_model=hero;cfg=settings();items={};path="";source_sha="";stamp=[];why="";pending={}
	if cfg.is_empty() or not cfg.enabled:return failed("本机永久属性丹规则关闭或无效。")
	var db=Db.new();db.root_path=base;path=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var ver=db._safe_file(["version.dat"]);version_path=ver
	if ver.is_empty() or FileAccess.get_size(ver)>256 or FileAccess.get_file_as_string(ver).strip_edges()!="5670":return failed("永久丹仅核实当前5670明文原表。")
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<1 or f.get_length()>64*1024*1024:return failed("缺已核原永久丹物品表。")
	var n=f.get_length();var data=f.get_buffer(n)
	if data.size()!=n or data.has(0):return failed("原表不完整或非明文。")
	var raw=data.get_string_from_utf8()
	if raw.to_utf8_buffer()!=data and not (data.slice(0,3)==PackedByteArray([239,187,191]) and raw.to_utf8_buffer()==data.slice(3)):return failed("物品表编码有损。")
	var hc=HashingContext.new();hc.start(HashingContext.HASH_SHA256);hc.update(data);source_sha=hc.finish().hex_encode();stamp=[FileAccess.get_modified_time(path),n]
	var lines=raw.trim_prefix("\uFEFF").split("\n");var h=lines[0].trim_suffix("\r").split("\t");var col={}
	var zeros=["ucUseRule","uIDAction","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus","unAttrValueAdd_0","unAttrValueAdd_1"]
	for k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit"]+zeros:
		if h.count(k)!=1:return failed("原永久丹物品列不匹配。")
		col[k]=h.find(k)
	var seen={};var reject={}
	for i in range(1,lines.size()):
		var ln=lines[i].trim_suffix("\r")
		if col.uID==0 and not FACTS.has(ln.get_slice("\t",0)):continue
		if ln.length()>32000:return failed("原物品行超限。")
		var a=ln.split("\t")
		if a.size()<=col.uID or not FACTS.has(a[col.uID]):continue
		var id=a[col.uID];var d=FACTS[id];var ok=a.size()==h.size() and not seen.has(id) and a[col.szName]==d[0] and a[col.strTypeDesc]=="丹药" and a[col.uAmountLimit]=="1" and a[col.strDesc]==d[3]
		for k in zeros:ok=ok and a[col[k]]=="0"
		if not ok:reject[id]=true;continue
		seen[id]={"name":d[0],"level":d[1],"scope":d[2],"amount":1,"stat":"permanent_point"}
	for id in seen:
		if not reject.has(id):items[id]=seen[id]
	return not items.is_empty() or failed("未核实任何原人物永久丹。")
func available_item(id:String)->bool:return items.has(id) and cfg==settings() and cfg.get("enabled",false) and not stamp.is_empty() and FileAccess.file_exists(version_path) and FileAccess.get_size(version_path)<=256 and FileAccess.get_file_as_string(version_path).strip_edges()=="5670" and FileAccess.file_exists(path) and FileAccess.get_modified_time(path)==stamp[0] and FileAccess.get_size(path)==stamp[1]
func target(p:Dictionary,body:String)->Dictionary:
	if Facts.owner(p).is_empty():return no("需已建立真实人物。")
	if body=="hero":
		if hero_model==null or hero_model.source!=root:return no("缺本机人物原配点模型。")
		var st=hero_model.status(p)
		if not st.ok or not st.enabled:return no("请先启用/恢复人物原配点。")
		var q=Facts.read(p.get(hero_model.KEY,{}),Facts.owner(p),body)
		if not q.ok:return q
		return {"ok":true,"name":Facts.owner(p).name,"used":q.used,"free":int(st.reserve),"total":q.used.size()}
	if body=="yuan":
		var st=Yuan.status(p);var policy=Yuan.policy()
		if not st.ok or not st.get("exists",false) or policy.is_empty() or not policy.enabled or not Yuan.source_ok(root):return no("还未建立可核验的真实独立元婴。")
		var view=Dev.view(st.data)
		if not view.ok:return view
		var r=Facts.read(view.data,st.data.owner,body)
		if not r.ok:return r
		return {"ok":true,"name":"元婴","used":r.used,"free":int(view.remaining),"total":r.used.size()}
	return no("不支持该身体（原九种幻兽永久丹暂停）。")
func check(p:Dictionary,body:String,id:String)->Dictionary:
	if not available_item(id):return no("该原丹药未核、规则关闭，或原资料改变。")
	if not Facts.allowed(id,body):return no("原用途不允许给该身体。低阶四种仅人物；原幻兽九种暂停。")
	var who=target(p,body)
	if not who.ok:return who
	if id in who.used:return no("此身体已经服过该原丹一次；不会重复消耗或增点。")
	if not p.get("inventory") is Dictionary or not Role._exact_int(p.inventory.get(id),1,999999):return no("实际背包没有该枚原丹药或库存无效。")
	return {"ok":true,"body":body,"id":id,"name":items[id].name,"who":who,"count":int(p.inventory[id]),"message":"给%s服%s（每种限一次）：永久自由点%d→%d，消耗1枚，随后通过原配点页分配。"%[who.name,items[id].name,who.free,who.free+1]}
func quote(p:Dictionary,body:String,id:String)->Dictionary:
	pending={};var q=check(p,body,id)
	if not q.ok:return q
	serial+=1;pending={"token":serial,"quote":q.duplicate(true),"before":p.duplicate(true)};q.token=serial;return q
func cancel()->void:pending={}
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=token:return no("预览取消、过期或已结算。")
	var own=pending;pending={};var q=own.quote
	if p!=own.before or not writer.is_valid() or not available_item(q.id) or FileAccess.get_sha256(path)!=source_sha:return no("真实物资、来源或记录改变，请重新预览。")
	if check(p,q.body,q.id)!=q:return no("目标/库存/自由点变化，请重新预览。")
	var next={};var grant={}
	if q.body=="hero":
		grant=hero_model.permanent_draught(p,q.id)
		if not grant.ok:return grant
		next=grant.profile
	else:
		var st=Yuan.status(p)
		if not st.ok or not st.exists:return no("元婴状态变化。")
		grant=Dev.permanent_draught(st.data,q.id)
		if not grant.ok:return grant
		next=p.duplicate(true);next[Yuan.KEY]=grant.record
	if q.count==1:next.inventory.erase(q.id)
	else:next.inventory[q.id]=q.count-1
	if grant.reserve!=q.who.free+1:return no("实际新增自由点数量不符，未扣药。")
	var saved=writer.call(next)
	if not saved is Dictionary or not saved.get("ok",false):return no("保存失败：该丹及自由点均未改变。")
	p.inventory=next.inventory
	if q.body=="hero":p[hero_model.KEY]=next[hero_model.KEY]
	else:p[Yuan.KEY]=next[Yuan.KEY]
	return {"ok":true,"message":"已给%s永久增加1自由点。去%s配点；自动模式可切手动。"%[q.who.name,"人物" if q.body=="hero" else "元婴"]}
