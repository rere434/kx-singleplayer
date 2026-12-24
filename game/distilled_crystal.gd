extends RefCounted
## One receipt for each privately produced native 8003033. A naked stack or a task item is not edible.
const ITEM="8003033"
const KEY="local_distilled_crystals_v1"
const ENERGY={"1":100,"2":300,"3":1800,"4":18000}
var top=preload("res://game/refinery_top_grade.gd").new()
const Check=preload("res://game/role_creation.gd")
const DB=preload("res://runtime/content_db.gd")
var src=""
var file=""
var sha=""
var normalized_rows=""
var gear_stamps={}
func setup(path:String)->bool:
	src=path;file="";sha="";normalized_rows="";gear_stamps.clear();top=preload("res://game/refinery_top_grade.gd").new()
	var d=DB.new();d.root_path=path
	var ver=d._safe_file(["version.dat"])
	if ver=="" or FileAccess.get_size(ver)>128 or FileAccess.get_file_as_string(ver).strip_edges()!="5670":return false
	var f=d._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	if f=="" or FileAccess.get_size(f)<80 or FileAccess.get_size(f)>67108864:return false
	var bs=FileAccess.get_file_as_bytes(f);if bs.has(0):return false
	var text=bs.get_string_from_utf8().trim_prefix("\uFEFF");var lines=text.split("\n");var h=lines[0].trim_suffix("\r").split("\t");var col={}
	var vals={"uID":ITEM,"szName":"圣兽魔晶","strTypeDesc":"增值物品","uPrice":"2500","uEmoneyPrice":"0","uIDAction":"0","ucUseRule":"4","uAmountLimit":"1","unMonopoly":"96","usRequiredLevel":"0","ucRequiredProfession":"0","ucRequiredSex":"0"}
	for k in vals.keys()+["strDesc"]:
		if h.count(k)!=1:return false
		col[k]=h.find(k)
	var n=0
	for raw in lines:
		if raw.get_slice("\t",col.uID)!=ITEM:continue
		n+=1;var a=raw.trim_suffix("\r").split("\t")
		if a.size()!=h.size():return false
		for k in vals:
			if a[col[k]]!=vals[k]:return false
		if not a[col.strDesc].contains("右键点击使用") or not a[col.strDesc].contains("对其进行喂食") or a[col.strDesc].contains("任务"):return false
	if n!=1:return false
	if h[0]!="uID":return false
	normalized_rows=text;file=f;var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(bs);sha=ctx.finish().hex_encode();return true
func gear_stamp(id:String)->String:
	if gear_stamps.has(id):return gear_stamps[id]
	if normalized_rows=="" or id.length()!=6 or not id.is_valid_int() or str(int(id))!=id:return ""
	var marker="\n"+id+"\t"
	var start=normalized_rows.find(marker);var result=""
	if start>=0 and normalized_rows.find(marker,start+1)<0:
		var finish=normalized_rows.find("\n",start+1)
		var line=normalized_rows.substr(start+1,finish-start-1 if finish>=0 else -1).trim_suffix("\r")
		result=line.sha256_text()
	gear_stamps[id]=result
	return result
func current()->bool:
	if file=="":return false
	var d=DB.new();d.root_path=src
	var v=d._safe_file(["version.dat"])
	return v!="" and FileAccess.get_size(v)<=128 and FileAccess.get_file_as_string(v).strip_edges()=="5670" and d._safe_file(["ini","sdb_tsv","ItemType.tsv"])==file and FileAccess.get_size(file)<=67108864 and FileAccess.get_sha256(file)==sha
## A two-hole piece is worth 12000 for sockets TOTAL, not two first-hole awards.
const SOCKET_ENERGY=[0,1200,12000]
static func yield_for(grade:int,rank:int=0,holes:int=0)->int:
	if not ENERGY.has(str(grade)) or rank<0 or rank>7 or holes<0 or holes>=SOCKET_ENERGY.size():return 0
	return int(ENERGY[str(grade)])+rank*100+int(SOCKET_ENERGY[holes])
static func inspect(p:Dictionary)->Dictionary:
	if not p.get("inventory") is Dictionary:return {}
	var held=p.inventory.get(ITEM,0)
	if not Check._exact_int(held,0,999999):return {}
	var state=p.get(KEY,{"v":1,"next":1,"pieces":{}})
	if not state is Dictionary or state.size()!=3 or not Check._exact_int(state.get("v"),1,1) or not Check._exact_int(state.get("next"),1,1000000000) or not state.get("pieces") is Dictionary or state.pieces.size()>4096 or state.pieces.size()>held:return {}
	var destroyed={};var used={};var next_gear=0
	for uid in state.pieces:
		var r=state.pieces[uid]
		if not uid is String or uid!=str(int(uid)) or not Check._exact_int(int(uid),1,int(state.next)-1) or not r is Dictionary or (r.size()!=4+int(r.has("enhancement"))+int(r.has("top_grade_sha"))):return {}
		var witness=r.get("row_sha256");if not witness is String or witness.length()!=64 or not witness.is_valid_hex_number(false):return {}
		var id=r.get("gear");var grade=r.get("grade");var energy=r.get("energy")
		if not id is String or id.length()!=6 or not id.is_valid_int() or str(int(id))!=id or not Check._exact_int(grade,1,4) or int(id.right(1))!=int(grade):return {}
		if int(grade)==4:
			var top_sha=r.get("top_grade_sha")
			if not r.has("enhancement") or not top_sha is String or top_sha.length()!=64 or not top_sha.is_valid_hex_number(false):return {}
		elif r.has("top_grade_sha"):return {}
		var rank=0;var holes=0
		if r.has("enhancement"):
			var e=r.enhancement
			if not e is Dictionary or e.size()!=3 or not Check._exact_int(e.get("uid"),1,999999999) or not Check._exact_int(e.get("rank"),0,7) or not Check._exact_int(e.get("holes"),0,2):return {}
			if next_gear==0:
				var marks=preload("res://game/addition_state.gd").inspect(p);var twin=preload("res://game/paired_reserve.gd").inspect(p)
				if marks.is_empty() or twin.is_empty():return {}
				next_gear=int(marks.next)
				var live=marks.pieces.values()
				for v in twin.pieces.values():used[int(v.uid)]=true;live.append(v.get("mark",{}))
				for v in live:
					if v.has("uid"):used[int(v.uid)]=true
					var promo=v.get("advanced_add",{}).get("promotion",{})
					if promo.has("donor_uid"):used[int(promo.donor_uid)]=true
			var who=int(e.uid);rank=int(e.rank);holes=int(e.holes)
			if who>=next_gear or used.has(who) or destroyed.has(who) or (rank==0 and holes==0 and int(grade)!=4):return {}
			destroyed[who]=true
		var expected=yield_for(int(grade),rank,holes)
		if not Check._exact_int(energy,expected,expected):return {}
	return state
func mint(p:Dictionary,id:String,grade:int,mark:Dictionary={})->Dictionary:
	var l=inspect(p);if l.is_empty() or gear_stamp(id)=="" or l.pieces.size()>=4096 or int(l.next)>=1000000000 or int(p.inventory.get(ITEM,0))>=999999 or not ENERGY.has(str(grade)):return {}
	var witness=top.stamp(src,id,true) if grade==4 else ""
	if grade==4 and (witness=="" or mark.is_empty()):return {}
	var uid=str(int(l.next));var ledger=l.duplicate(true)
	ledger.next=int(l.next)+1;ledger.pieces[uid]={"gear":id,"grade":grade,"energy":yield_for(grade,int(mark.get("rank",0)),int(mark.get("holes",0))),"row_sha256":gear_stamp(id)}
	if not mark.is_empty():ledger.pieces[uid].enhancement=mark.duplicate(true)
	if grade==4:ledger.pieces[uid].top_grade_sha=witness
	p[KEY]=ledger;p.inventory[ITEM]=int(p.inventory.get(ITEM,0))+1
	return {"uid":uid,"piece":ledger.pieces[uid]}
static func consume(p:Dictionary,uid:String)->bool:
	var l=inspect(p)
	if l.is_empty() or not l.pieces.has(uid):return false
	var ledger=l.duplicate(true);ledger.pieces.erase(uid);p[KEY]=ledger
	var count_=int(p.inventory[ITEM])-1
	if count_>0:p.inventory[ITEM]=count_
	else:p.inventory.erase(ITEM)
	return true
