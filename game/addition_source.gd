extends RefCounted
const DB=preload("res://runtime/content_db.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Quality=preload("res://game/quality_source.gd")
const State=preload("res://game/addition_state.gd")
const Paths=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"],["ini","ItemAdd.ini"],["ini","ItemAdditionExp.ini"],["ini","ItemAdditionLimit.ini"]]
var root=""
var files=[]
var thresholds:Dictionary={}
var rows:Dictionary={}
var materials:Dictionary={}
var quality=Quality.new()
var error=""
func fail(s:String)->bool:
	error=s;files=[];rows={};materials={};thresholds={};return false
func uint(s:String,cap:int)->bool:return Quality.uint_text(s,cap)
func current(deep:=false)->bool:
	if files.size()!=Paths.size():return false
	var db=DB.new();db.root_path=root
	for i in Paths.size():
		var p=db._safe_file(Paths[i]);var old=files[i]
		var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];rows={};materials={};thresholds={};quality=Quality.new();error=""
	if not path.is_absolute_path():return fail("缺少展开原资料。")
	var db=DB.new();db.root_path=path
	for i in Paths.size():
		var p=db._safe_file(Paths[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,33554432,4194304,8192,2097152][i]:return fail("缺原表："+"/".join(Paths[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	if FileAccess.get_file_as_string(files[0].path).strip_edges()!="5670":return fail("仅核5670。")
	var base=Gear.read_external(path)
	if not base.ok:return fail("原普通饰品目录无效。")
	var grades=quality.load_local(path,base.items,false,false)
	var raw=FileAccess.get_file_as_bytes(files[2].path);var decoded=raw.get_string_from_utf8()
	if raw.has(0) or (decoded.to_utf8_buffer()!=raw and not (raw.slice(0,3)==PackedByteArray([239,187,191]) and decoded.to_utf8_buffer()==raw.slice(3))):return fail("物表编码不完整。")
	var lines=decoded.split("\n",false);if lines.is_empty():return fail("缺物表。")
	var head=lines[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t");var idx={}
	for k in head:
		if idx.has(k):return fail("重名字段。")
		idx[k]=idx.size()
	for k in ["uID","szName","strDesc","strTypeDesc","uAmountLimit","ucUseRule","unMonopoly","uIDAction","ucAddLevelLimit","ucGem1","ucGem2"]:
		if not idx.has(k):return fail("缺原材料字段。")
	var wanted=[State.PACK,State.STONE];var found={}
	for i in range(1,lines.size()):
		var l=lines[i].trim_suffix("\r");var id=l.get_slice("\t",idx.uID)
		if id not in wanted and id not in Gear.IDS:continue
		var a=l.split("\t");var r={}
		if a.size()!=head.size() or found.has(id):return fail("原材料或普通装备条目重号/残缺。")
		for k in idx:r[k]=a[idx[k]]
		found[id]=r
	var pack=found.get(State.PACK,{});var stone=found.get(State.STONE,{})
	if pack.get("szName")!="+1补天石礼包" or not str(pack.get("strDesc","")).contains("获得+1补天石") or pack.get("uIDAction")!="8000930" or pack.get("ucUseRule")!="4" or pack.get("unMonopoly")!="96" or pack.get("uAmountLimit")!="1" or stone.get("szName")!="补天石" or stone.get("strDesc")!="装备追加通用道具" or stone.get("ucUseRule")!="4" or stone.get("unMonopoly")!="96" or stone.get("uAmountLimit")!="1":return fail("未获两件明确原追加材料。")
	materials={State.PACK:pack.szName,State.STONE:stone.szName}
	var exp={}
	for ln in FileAccess.get_file_as_string(files[4].path).split("\n",false):
		var a=ln.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()!=3 or a[0] not in ["0","1","2"]:continue
		if exp.has(a[0]) or not uint(a[1],120) or not uint(a[2],120):return fail("低阶追加经验表异常。")
		exp[a[0]]=[int(a[1]),int(a[2])]
	# Cross-checked source image explicitly shows +0 at 0/20. Later columns are interpreted locally.
	if exp!={"0":[20,0],"1":[40,20],"2":[120,60]}:return fail("追加低阶字段与核版不符。")
	thresholds={"0":20,"1":40,"2":120}
	var limits={};var reg={}
	for ln in FileAccess.get_file_as_string(files[5].path).split("\n",false):
		var a=ln.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty() or a[0] not in Gear.IDS:continue
		limits[a[0]]=not limits.has(a[0]) and a.size()==2 and uint(a[1],100) and int(a[1])>=3
	for ln in FileAccess.get_file_as_string(files[3].path).split("\n",false):
		var a=ln.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<2 or a[0] not in Gear.IDS or a[1] not in ["1","2","3"]:continue
		var key=a[0]+"/"+a[1]
		if reg.has(key):reg[key]=[];continue
		var k=0 if a[0].left(3) in ["111","120","150"] else (1 if a[0].left(3)=="110" else 2)
		var v=[0,0,0,0,0,0];var valid=a.size()==15
		if valid:
			for j in range(2,15):
				if not uint(a[j],10000) or (j not in [2+k,7+k] and a[j]!="0"):valid=false;break
		if valid:
			v[k]=int(a[2+k]);v[3+k]=int(a[7+k])
			valid=v[k]>0 and v[k]<=100 and v[3+k]>0
		reg[key]=v if valid else []
	if base.items.is_empty():return fail("普通物品版本不符。")
	for id in Gear.IDS:
		if not limits.get(id,false) or found.get(id,{}).get("ucAddLevelLimit")!="12" or found[id].ucGem1!="0" or found[id].ucGem2!="0":continue
		var b=base.items[id];var hist={}
		for rank in range(1,4):
			var data=reg.get(id+"/"+str(rank),[])
			if data.is_empty() or (rank>1 and not hist.has(str(rank-1))):break
			if rank>1:
				var prev=hist[str(rank-1)];var ok=true
				for j in 6:
					if data[j]<prev[j]:ok=false
				if not ok or prev==data:break
			hist[str(rank)]=data
		if hist.size()!=3:continue
		rows[id]={"id":id,"name":b.szName,"level":int(b.usRequiredLevel),"uAmountLimit":b.uAmountLimit,"bonus":hist}
		if grades:
			for rank in range(1,5):
				var member=str(int(id)+rank);var r=quality.items.get(member,{})
				if r.get("ucAddLevelLimit","")=="12":
					rows[member]={"id":member,"name":r.szName,"level":int(r.usRequiredLevel),"uAmountLimit":r.uAmountLimit,"bonus":hist}
	if rows.is_empty() or not current(true):return fail("没有完整低追加谱。")
	return true
func has(id:String)->bool:
	return rows.has(id) and (id in Gear.IDS or quality.current())
func transfer_issue(p:Dictionary,src:String,dest:String)->String:
	var issue=State.move_issue(p,src,dest)
	if issue!="":return issue
	if State.record(p,src).is_empty():return ""
	if not current(true) or not has(src) or not has(dest) or ((src not in Gear.IDS or dest not in Gear.IDS) and not quality.current(true)):return "追加状态原谱未核，不能迁移此标记个体。"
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
