extends RefCounted
## Source-wide read-only catalog. One parse per original table, no executing
## server flags/scripts, no per-candidate source rereads, no output mutation.
const Src=preload("res://quests/hunt3557/source.gd")
const Codec=preload("res://runtime/content_db.gd")
const Prof=preload("res://game/harvest_profession.gd")
const Reader=preload("res://world/source_reader.gd")
const Registry=preload("res://quests/hunt3557/registry.gd")
const Review=preload("res://quests/bulk_native/reviewed_cemetery.gd")
const Dragon=preload("res://quests/bulk_native/reviewed_dragon_gate.gd")
const BASE="res://rules/bulk_native_quests.json"
const LOCAL="user://bulk_native_quests.local.json"
# Existing handwritten owners and old no-reward routes are never reissued
# by this consumer, even if their task row fits another literal shape.
const RESERVED=["3548","3549","3550","3551","3552","3553","3556","3557","3558","3559","3560","3561","3600","3601","3602","3603","3604","3605","3606","3607","3752","3753","3754","3755","3756","3757","3758","3759","3760","3761","3762","3763","3764","3765","3806","3807","5531","6131","6132","6133","6134","6135","6136","6137","6138","6139","6140","6141","6142","6175","6182","6184","3856","3857","3858","3859","3860","3776","3777","3778","3779","3780","5534","5535","3791","3792","3793","3794","3795","3796","3797","3798","3799","3800","3831","3832","3833","3834","3835","5536","5537","5538"]
const FIELDS=["type","name","canaccept","lv_min","lv_max","rank","auto","first","prequest","map","sex","beginnpcid","finishnpcid","prize","intentiondesp","intentamount","intention0","content","synopsis"]
var root=""
var extra=""
var src
var policy={}
var ready=false
var why=""
var rows={}
var source_rows={}
var items={}
var domains={}
var by_map={}
var reserved={}
var summary={}
static func number(x,lo:int,hi:int)->bool:
	return (x is int or x is float) and is_finite(float(x)) and x==floor(float(x)) and x>=lo and x<=hi
static func digit(s,lo:int,hi:int)->bool:
	return s is String and not s.is_empty() and s.length()<=9 and s.is_valid_int() and int(s)>=lo and int(s)<=hi and str(int(s))==s
static func config()->Dictionary:
	var raw=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not raw is Dictionary or raw.size()!=10 or raw.get("schema")!="kx.bulk-native-quests/1":return {}
	var ud=DirAccess.open("user://")
	if ud==null or ud.is_link(LOCAL.get_file()) or ud.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()<2 or f.get_length()>8192:return {}
		var text=f.get_as_text();var p=JSON.parse_string(text)
		if not p is Dictionary:return {}
		for k in p:
			if k=="schema" or not raw.has(k) or text.count('"'+k+'"')!=1:return {}
			raw[k]=p[k]
	for k in ["enabled","allow_auto16_manual","allow_closed_root_manual","local_task_satchel","reviewed_cemetery","reviewed_dragon_gate"]:
		if not raw.get(k) is bool:return {}
	if not number(raw.get("heart_units"),1,20):return {}
	raw.heart_units=int(raw.heart_units)
	for k in ["hero_xp_divisor","silver_divisor"]:
		if not number(raw.get(k),1,100000):return {}
		raw[k]=int(raw[k])
	return raw
func fail(s:String)->bool:why=s;ready=false;return false
func sections(rel:String,quest:bool)->Dictionary:
	var bytes=src._raw(rel,8*1024*1024)
	if bytes.is_empty():return {}
	var utf=Prof.utf8_all(bytes);var found={};var bad={};var key="";var at=0
	var rx=RegEx.new();rx.compile("^\\["+("quest_id:" if quest else "")+"([0-9]{1,9})\\]$")
	while at<bytes.size():
		var e=bytes.find(10,at);if e<0:e=bytes.size()
		var st=at;at=e+1
		if st==0 and bytes.slice(0,3)==PackedByteArray([239,187,191]):st+=3
		if st>=e:continue
		if e-st>32768:return {}
		var line=src._codec._decode(bytes.slice(st,e),utf).strip_edges()
		if line=="" or line.begins_with(";") or line.begins_with("//"):continue
		if line.begins_with("["):
			key="";var m=rx.search(line.to_lower())
			if m==null:continue
			var n=str(int(m.get_string(1)))
			if found.has(n):bad[n]=true;continue
			if found.size()>=20000:return {}
			key=n;found[key]={};continue
		if key=="":continue
		var eq=line.find("=")
		if eq<1:bad[key]=true;continue
		var k=line.left(eq).strip_edges().to_lower()
		if found[key].has(k):bad[key]=true;continue
		found[key][k]=line.substr(eq+1).strip_edges()
	for id in bad:found.erase(id)
	return {"rows":found,"bad":bad}
static func endpoint(text:String)->Dictionary:
	var rx=RegEx.new();rx.compile("^\\[([^ \\[\\]]+) ([0-9]{1,9}) ([0-9]{1,9}) ([0-9]{1,4}) ([0-9]{1,4})\\]$")
	var m=rx.search(text)
	if m==null or int(m.get_string(2))<1 or int(m.get_string(3))<1 or int(m.get_string(4))>8191 or int(m.get_string(5))>8191:return {}
	return {"name":m.get_string(1),"id":str(int(m.get_string(2))),"domain":str(int(m.get_string(3))),"cell":[int(m.get_string(4)),int(m.get_string(5))]}
static func reward(text:String)->Dictionary:
	# No conditional bonus or item prize; never extrapolate a numeric prefix.
	var rx=RegEx.new();rx.compile("^经验[:：]\\s*([0-9]{1,9})(?:\\s+元婴经验[:：]\\s*([0-9]{1,9}))?(?:\\s+金币[:：]\\s*([0-9]{1,9}))?$")
	var m=rx.search(text)
	if m==null:return {}
	return {"hero":int(m.get_string(1)),"yuan":int(m.get_string(2)),"gold":int(m.get_string(3))}
func item_rows(wanted:Dictionary)->bool:
	var rel="ini/sdb_tsv/ItemType.tsv";var fpath=src._files.locate(rel)
	var f=FileAccess.open(fpath,FileAccess.READ) if fpath!="" else null
	if not f or f.get_length()<1 or f.get_length()>128*1024*1024:return false
	var sha=FileAccess.get_sha256(fpath);var header=f.get_line().trim_prefix("\uFEFF").split("\t")
	var cols={};var maximum=0
	for k in ["uID","szName","strTypeDesc","uPrice","uIDAction","uAmountLimit","ucUseRule"]:
		if header.count(k)!=1:return false
		cols[k]=header.find(k);maximum=maxi(maximum,cols[k])
	var duplicates={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>65536:return false
		if cols.uID==0 and not wanted.has(line.get_slice("\t",0)):continue
		var a=line.split("\t")
		if a.size()<=cols.uID or not wanted.has(a[cols.uID]):continue
		var id=a[cols.uID]
		if items.has(id):duplicates[id]=true;continue
		if a.size()<=maximum:continue
		var d={}
		for k in cols:d[k]=a[cols[k]].strip_edges()
		items[id]=d
	f.close()
	for id in duplicates:items.erase(id)
	return FileAccess.get_sha256(fpath)==sha and src._remember(rel,sha)
func point(ep:Dictionary,flags:Dictionary,nicks:Dictionary)->Dictionary:
	if ep.is_empty() or not domains.has(ep.domain):return {}
	var f=flags.get(ep.id,{});var n=nicks.get(ep.id,{})
	var v=str(f.get("pos","")).split(",")
	if v.size()!=2 or not v[0].is_valid_int() or not v[1].is_valid_int() or str(f.get("mapid",""))!=ep.domain or [int(v[0]),int(v[1])]!=ep.cell:return {}
	# Four exact numeric keys plus an original name/tip match, not generic
	# NPC nearest-neighbor. Old aliases remain on their owned task path.
	if str(n.get("nickname",""))!=ep.name and str(f.get("tips",""))!=ep.name:return {}
	var d=ep.duplicate(true);d["physical"]=domains[ep.domain];d["flag"]=f;d["nick"]=str(n.get("nickname",""))
	return d
func prepare(path:String,supplement:String="")->bool:
	root=path;extra=supplement;ready=false;rows.clear();source_rows.clear();items.clear();domains.clear();by_map.clear();reserved.clear();summary={"source_rows":0,"types":0,"exact_literal":0,"reserved":0,"metadata_ready":0,"source_rejected":0,"reviewed_rows":0,"reviewed_ready":0}
	policy=config();if policy.is_empty():return fail("批量原任务参数无效。")
	src=Src.new();src.root=root;src.contract={"legacy":false};src._files.open(root);src._codec.root_path=root;src._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if src._raw("version.dat",128).get_string_from_ascii().strip_edges()!="5670":return fail("仅核当前5670原明文版本。")
	for id in RESERVED:reserved[id]=true
	for z in Registry.all_hunts(Registry.load_rows()):reserved[str(z.id)]=true
	var types_={};var duplicates={}
	for book in ["Questinfo.dat","QuestInfo2.dat"]:
		var q=sections("ini/"+book,true);if q.is_empty():return fail("两份原任务表须同时可靠读取。")
		for id in q.bad:duplicates[id]=true
		for id in q.rows:
			if source_rows.has(id):duplicates[id]=true;continue
			source_rows[id]={"book":book,"fields":q.rows[id]}
	for id in duplicates:source_rows.erase(id)
	summary.source_rows=source_rows.size()
	var fm=sections("ini/GameMap.dat",false);var fg=sections("ini/MapFlagNPC.ini",false);var nn=sections("ini/NpcID.dat",false)
	if fm.is_empty() or fg.is_empty() or nn.is_empty():return fail("地图/NPC原表不能核。")
	var path_rx=RegEx.new();path_rx.compile("^map/map/([a-z0-9_-]{1,100})\\.dmap$")
	for id in fm.rows:
		var m=path_rx.search(str(fm.rows[id].get("file","")).replace("\\","/").to_lower())
		if m==null:continue
		var stem=m.get_string(1);domains[id]=stem
		if not by_map.has(stem):by_map[stem]=[]
		by_map[stem].append(id)
	var wanted={};var handoff=RegEx.new();handoff.compile("^将([^\\[\\]]+)带给\\[npc ([^\\[\\]]+)\\]\\[chk_item 1 ([0-9]{1,9}) 1\\]$")
	for id in source_rows:
		var q=source_rows[id].fields;var typ=str(q.get("type",""));types_[typ]=true
		if typ not in ["6","31"]:continue
		var end=str(q.get("finishnpcid","")).trim_prefix("[").trim_suffix("]")
		var obj=str(q.get("intention0",""));var kind="";var item="";var label=""
		if obj=="与[npc %s]对话[chk_quest 4979 0 1 1]"%end:kind="dialogue"
		else:
			var m=handoff.search(obj)
			if m!=null and m.get_string(2)==end:kind="handoff";item=m.get_string(3);label=m.get_string(1);wanted[item]=true
		var special={}
		if id in Review.REVIEWED:
			if id in Review.FIELD_IDS:special=Review.field(id,q)
			elif id in Review.ALT_IDS:special=Review.manual_alt(id,q,end)
			elif kind=="dialogue":special=Review.heart(id,q)
		elif id in Dragon.IDS:special=Dragon.describe(id,q)
		if kind!="":summary.exact_literal+=1
		if not special.is_empty():
			kind=special.kind;summary.reviewed_rows+=1
			for n in special.goals:wanted[n.item]=true
			if special.tool!="":wanted[special.tool]=true
			if special.heart:wanted[Review.HEART]=true
			if special.has("supply"):
				item=special.supply.item;label=special.supply.name;wanted[item]=true
		if kind=="":continue
		var r={"id":id,"book":source_rows[id].book,"type":typ,"name":str(q.get("name",id)),"kind":kind,"item":item,"item_name":label,"start":{},"end":{},"previous":str(q.get("prequest","0")),"reward":{},"lv_min":str(q.get("lv_min","")),"lv_max":str(q.get("lv_max","")),"auto":str(q.get("auto","")),"canaccept":str(q.get("canaccept","")),"blocked":[],"stamp":""}
		if not special.is_empty():
			r["reviewed"]=special
			if special.get("region","")=="dragon_gate":
				if not policy.reviewed_dragon_gate:r.blocked.append("龙门关四条原线索/NPC明确本机任务补完默认关闭")
			elif not policy.reviewed_cemetery:r.blocked.append("墓地原固定实地行动/明确本机心奖补完默认关闭")
			if not policy.local_task_satchel and kind=="field":r.blocked.append("实地任务物仅在明确本机任务袋中使用")
		if reserved.has(id):r.blocked.append("既有专线领取权保留")
		for k in q:
			if k not in FIELDS and not (kind=="field" and k in ["useitem","intention1","intention2"] and ((k=="useitem" and special.tool!="") or (k=="intention1" and special.goals.size()>=2) or (k=="intention2" and special.goals.size()==3))):r.blocked.append("未确认的原字段 "+str(k))
		for k in FIELDS:
			if k!="prequest" and str(q.get(k,"")).is_empty():r.blocked.append("缺原固定字段 "+k)
		if q.get("rank")!="1" or q.get("map")!="0" or q.get("sex")!="0" or q.get("intentamount")!=(str(special.goals.size()) if kind=="field" else "1") or q.get("canaccept") not in ["0","1"] or not digit(str(q.get("first","")),1,99999):r.blocked.append("原特殊门槛/非单任务组")
		if not digit(r.lv_min,1,300) or not digit(r.lv_max,1,300) or int(r.lv_min)>int(r.lv_max):r.blocked.append("原等级范围异常")
		if r.auto not in ["2","16"]:r.blocked.append("原Auto类型未核")
		elif r.auto=="16" and not policy.allow_auto16_manual:r.blocked.append("原Auto16未知；本机手动替代默认锁")
		if r.previous=="":r.previous="0"
		if r.previous!="0" and (not source_rows.has(r.previous) or r.previous==id):r.blocked.append("原前置唯一任务未核")
		if r.previous=="0" and r.canaccept=="0" and not policy.allow_closed_root_manual:r.blocked.append("原CanAccept=0无前置；本机手动首接默认关闭")
		r.start=point(endpoint(str(q.get("beginnpcid",""))),fg.rows,nn.rows)
		r.end=point(endpoint(str(q.get("finishnpcid",""))),fg.rows,nn.rows)
		if r.start.is_empty() or r.end.is_empty():r.blocked.append("原NPC四键/真实原名证据不吻合")
		if not special.is_empty():
			var desert=special.get("region","")=="dragon_gate"
			var dom=Dragon.DOMAIN if desert else Review.DOMAIN;var phys=Dragon.MAP if desert else Review.MAP
			if r.start.get("domain")!=dom or r.end.get("domain")!=dom or r.start.get("physical")!=phys or r.end.get("physical")!=phys:r.blocked.append("原明确区域/同图身份不吻合")
			if (desert and r.previous!=Dragon.PRIOR.get(id)) or (not desert and (id not in Review.CHAIN or not digit(r.previous,1,999999999))):r.blocked.append("明确原前序未核")
		r.reward=reward(str(q.get("prize","")).get_slice("\\n",0) if special.get("heart",false) else str(q.get("prize","")))
		if r.reward.is_empty():r.blocked.append("原奖非纯固定数字或含额外物品")
		rows[id]=r
	if not wanted.is_empty() and not item_rows(wanted):return fail("原任务物品表不可可靠读取。")
	for id in rows:
		var r=rows[id]
		if r.kind=="handoff":
			var it=items.get(r.item,{})
			# Only a real zero-price single inert quest token can be supplied
			# into a SEPARATE local task satchel. No ordinary inventory, gear,
			# consumable, live quest item or player resource is fabricated.
			if it.is_empty() or it.get("szName")!=r.item_name or it.get("strTypeDesc")!="任务物品" or it.get("uPrice")!="0" or it.get("uIDAction")!="0" or it.get("uAmountLimit")!="1" or it.get("ucUseRule")!="0":r.blocked.append("不是原确切单个零价安全任务物品")
			elif not policy.local_task_satchel:r.blocked.append("原取得过程未知；本机独立任务袋默认锁")
		var q=source_rows[id]
		var proof=[q,r.start,r.end,items.get(r.item,{})]
		if r.has("reviewed"):
			var special=r.reviewed;var used={}
			for n in special.goals:
				var obj=items.get(n.item,{})
				if not Review.item_ok(obj,n.item_name):r.blocked.append("原实地任务物字段不匹配 "+n.item)
				used[n.item]=obj
			if special.tool!="":
				var t=items.get(special.tool,{})
				if not Review.item_ok(t,"旋风铲","9200000"):r.blocked.append("原旋风铲精确物品/动作字段不吻合")
				used[special.tool]=t
			if special.heart:
				var h=items.get(Review.HEART,{})
				if not Review.item_ok(h,"蛋宠之心"):r.blocked.append("原单个蛋宠之心物品字段不吻合")
				used[Review.HEART]=h
			proof.append(special);proof.append(used)
			if r.blocked.is_empty():summary.reviewed_ready+=1
		r.stamp=JSON.stringify(proof,"",true).sha256_text()
		if reserved.has(id):summary.reserved+=1
		elif r.blocked.is_empty():summary.metadata_ready+=1
		else:summary.source_rejected+=1
	summary.types=types_.size();src.data={"bulk":true}
	if not src.is_current():return fail("原来源读取时改变。")
	ready=true;why="原目录已读；元数据就绪不等于实际原图、角色、前置或领取可用。";return true
func current()->bool:return ready and config()==policy and src!=null and src.is_current()
func physical_present(stem:String)->bool:
	return src!=null and src._files.locate("map/map/"+stem+".dmap")!=""
