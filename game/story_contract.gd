extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Three distinct, optional single-player contracts. The two read-only/practice quest records are never read as proof of completion.
const Source=preload("res://game/source_quest.gd")
const Codec=preload("res://runtime/content_db.gd")
const KEY="source_story_contract"
const IDS=["3548","3549","3550"]
const ITEM="2011200"
const MAP="10089"
const PHYSICAL="5topure05-01"
const BASE="res://rules/story_contract.json"
const LOCAL="user://story_contract.local.json"
var rules:Dictionary={}
var rows:Dictionary={}
var root_path:=""
var item_name:=""
var why=""
var level_step=100
func _num(n,lo:int,hi:int)->bool:return (n is int or n is float) and is_finite(float(n)) and n==floor(n) and n>=lo and n<=hi
func _bad(m:String)->bool:why=m;rows.clear();return false
func _cfg(overlay:Dictionary)->bool:
	var b=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not b is Dictionary or b.get("schema")!="kx.story-contract-policy/1":return _bad("单机任务规则缺失。")
	for k in overlay:
		if k not in ["local_min_level","entry_gate","server_dialog_check","hero_xp_divisor","yuanying_policy"]:return _bad("未知单机覆盖字段："+str(k))
		b[k]=overlay[k]
	if not _num(b.get("local_min_level"),1,300) or not _num(b.get("hero_xp_divisor"),1,10000) or b.get("entry_gate") not in ["begin_with_3548","disabled_without_3547"] or b.get("server_dialog_check") not in ["talk_at_original_npc","disabled_without_server"] or b.get("yuanying_policy")!="not_awarded":return _bad("单机剧情规则包含不支持的门槛、经验或旗标选项。")
	rules=b;return true
func load_local(base:String,xp_step:int=100,override_path:String=LOCAL)->bool:
	root_path=base;level_step=xp_step;why="";rows.clear();rules.clear();item_name=""
	if not _num(xp_step,1,1000000):return _bad("人物升级曲线不可用。")
	var ov={}
	if override_path!="" and FileAccess.file_exists(override_path):
		var f=FileAccess.open(override_path,FileAccess.READ)
		if not f or f.get_length()>16384:return _bad("剧情规则覆盖不可读或过大。")
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return _bad("剧情规则覆盖不是合法对象。")
		ov=j.data
	if not _cfg(ov):return false
	var codec=Codec.new();codec.root_path=base
	var p=codec._safe_file(["ini","Questinfo.dat"]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if not f or f.get_length()>8*1024*1024:return _bad("缺少适用的本机原任务表。")
	var raw=f.get_buffer(f.get_length());f.close()
	if raw.find(0)>=0:return _bad("任务表不是明文。")
	var utf=codec._utf8_probe(raw);var at=0;var selected="";var sq=Source.new()
	if not utf:codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var item_ref=RegEx.new();item_ref.compile("^经验[:：]\\s*([0-9]{1,8})\\s+元婴经验[:：]\\s*([0-9]{1,8})$")
	while at<raw.size():
		var e=raw.find(10,at);if e<0:e=raw.size()
		var a=at;at=e+1
		if a==0 and e>3 and raw.slice(0,3)==PackedByteArray([239,187,191]):a+=3
		if a>=e:continue
		if raw[a]==91:
			selected=""
			if e-a<35:
				var h=raw.slice(a,e).get_string_from_ascii().strip_edges()
				if h.begins_with("[quest_id:") and h.ends_with("]"):
					var num=h.trim_prefix("[quest_id:").trim_suffix("]")
					if num in IDS:
						if rows.has(num):return _bad("重复任务："+num)
						selected=num;rows[num]={}
		elif selected!="":
			if e-a>8000:return _bad("选中的任务行过长。")
			var line=codec._decode(raw.slice(a,e),utf);var eq=line.find("=")
			if eq<1:continue
			var k=line.left(eq).to_lower()
			if k not in Source.FIELDS:continue
			if rows[selected].has(k):return _bad("重复字段："+selected+"/"+k)
			rows[selected][k]=line.substr(eq+1).strip_edges()
	if rows.size()!=IDS.size():return _bad("缺少三段原任务中的某段。")
	for i in 3:
		var id=IDS[i];var r=rows[id];r.id=id
		for k in Source.FIELDS:
			if str(r.get(k,"")).is_empty():return _bad("任务字段缺失："+id+"/"+k)
		if r.intentamount!="1" or r.prequest!=["3547","3548","3549"][i] or not r.lv_min.is_valid_int() or not r.lv_max.is_valid_int() or not _num(int(r.lv_min),1,300) or not _num(int(r.lv_max),int(r.lv_min),300):return _bad("前置、等级或目标数量不匹配："+id)
		r.start=sq._endpoint(r.beginnpcid);r.end=sq._endpoint(r.finishnpcid)
		if r.start.is_empty() or r.end.is_empty() or r.start.map!=MAP or r.end.map!=MAP or r.start.id!=["4176","4175","4177"][i] or r.end.id!=["4175","4177","4176"][i]:return _bad("源NPC或逻辑地图不匹配："+id)
		if i>0 and r.start!=rows[IDS[i-1]].end:return _bad("两段的交接位置不能对上。")
		var tag=sq._tags(r.intention0)
		if tag.size()!=2 or not tag[0].begins_with("npc ") or sq._endpoint("["+tag[0].trim_prefix("npc ")+"]")!=r.end or tag[1]!=("chk_item 1 "+ITEM+" 1" if i==0 else "chk_quest 4979 0 1 1"):return _bad("原任务目标/服务器旗标不匹配："+id)
		var prize=item_ref.search(r.prize)
		if not prize:return _bad("不能安全拆分原任务奖励："+id)
		r.orig_xp=int(prize.get_string(1));r.orig_yuan=int(prize.get_string(2))
		r.actual_xp=floori(float(r.orig_xp)/int(rules.hero_xp_divisor))
	var path=codec._safe_file(["ini","sdb_tsv","ItemType.tsv"]);var items=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not items or items.get_length()>128*1024*1024:return _bad("任务物品表缺失或过大。")
	var hdr=items.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var idcol=hdr.find("uID");var namecol=hdr.find("szName")
	if idcol<0 or namecol<0:return _bad("道具表字段不同。")
	while items.get_position()<items.get_length():
		var text=items.get_line()
		if text.length()>32000:return _bad("道具行过长。")
		if idcol==0 and not text.begins_with(ITEM+"\t"):continue
		var cols=text.split("\t")
		if cols.size()<=maxi(idcol,namecol) or cols[idcol]!=ITEM:continue
		if item_name!="" or cols[namecol].strip_edges()=="":return _bad("任务道具名称未能唯一匹配。")
		item_name=cols[namecol].strip_edges()
	if item_name=="":return _bad("本机原表没有对应的任务物品。")
	return true

func _default()->Dictionary:return {"version":1,"stage":0,"bag":{},"receipts":[]}
func _state(p:Dictionary)->Dictionary:
	if not p.has(KEY):return _default()
	var s=p[KEY]
	if not s is Dictionary or s.get("version")!=1 or not _num(s.get("stage"),0,6) or not s.get("bag") is Dictionary or not s.get("receipts") is Array:return {}
	var stage=int(s.stage)
	if stage==1 and (s.bag.size()!=1 or not _num(s.bag.get(ITEM),1,1)):return {}
	if stage!=1 and not s.bag.is_empty():return {}
	if s.receipts.size()!=floori(stage*0.5):return {}
	for i in s.receipts.size():
		var r=s.receipts[i]
		if not r is Dictionary or r.get("id")!=IDS[i] or not _num(r.get("xp"),0,99999999) or r.get("yuanying")!=0:return {}
	return s
func status(p:Dictionary)->Dictionary:
	if why!="" or rows.size()!=3:return {"ok":false,"message":why if why!="" else "没有可核对的三段原始资料。"}
	var s=_state(p)
	if s.is_empty():return {"ok":false,"message":"剧情记录损坏；未改动进度或补发奖励。"}
	if not _num(p.get("level"),1,10000000) or not _num(p.get("xp"),0,XPProgress.threshold(p,"hero",int(p.level),level_step)-1):return {"ok":false,"message":"当前角色经验/等级与本机曲线不符。"}
	var phase=int(s.stage)
	var brief={"ok":true,"stage":phase,"total":6,"bag":s.bag.duplicate(true),"receipts":s.receipts.duplicate(true),"done":phase==6}
	if phase==6:return brief
	var r=rows[IDS[floori(phase*0.5)]]
	brief["row"]=r;brief["accept"]=phase%2==0;brief["destination"]=r.start if brief.accept else r.end
	if phase==0 and rules.entry_gate=="disabled_without_3547":brief["blocked"]="本机未实装前置3547；当前规则不允许替代。"
	elif int(p.level)<int(rules.local_min_level):brief["blocked"]="本机要求角色等级至少%d。"%int(rules.local_min_level)
	elif phase>=2 and rules.server_dialog_check=="disabled_without_server":brief["blocked"]="服务器旗标无法验证；当前规则未启用本机当面对话替代。"
	return brief
func advance(p:Dictionary,w:Dictionary,map_id:String,npc:String,cell:Vector2i,expected:int,persist:Callable)->Dictionary:
	var now=status(p)
	if not now.ok:return now
	if int(now.stage)!=expected or now.done or now.has("blocked"):return {"ok":false,"message":str(now.get("blocked","本步已办理或过期。"))}
	var d:Dictionary=now.destination
	if not w.get("external",false) or w.get("source","")!=root_path or w.get("map","")!=PHYSICAL or w.get("poi_domain","")!=MAP or map_id!=MAP or w.get("engaged",false) or w.get("steps_left",-1)!=0 or npc!=d.id or w.get("poi_npc_id","")!=npc or d.cell!=[cell.x,cell.y] or w.get("poi_cell",[])!=d.cell:return {"ok":false,"message":"须在对应原图路标找到当前NPC，不在战斗或赶路中。"}
	var here=w.get("cell",[])
	if not here is Array or here.size()!=2 or not _num(here[0],0,8191) or not _num(here[1],0,8191):return {"ok":false,"message":"当前位置无效。"}
	if maxi(absi(int(here[0])-cell.x),absi(int(here[1])-cell.y))>1:return {"ok":false,"message":"请走到目标NPC身边。"}
	if not persist.is_valid():return {"ok":false,"message":"无有效本机存档写入器；没有受领/发奖。"}
	var candidate=p.duplicate(true);var s:Dictionary=_state(candidate).duplicate(true);var r:Dictionary=now.row
	if expected==0:s.bag[ITEM]=1
	if expected==1:s.bag.erase(ITEM)
	if not now.accept:
		var award=int(r.actual_xp)
		if candidate.has(XPProgress.KEY):
			var acc=XPProgress.apply_hero(candidate,award,level_step,250)
			if not acc.ok:return acc
			award=acc.accepted
		else:
			var add=int(candidate.xp)+award
			candidate.level=int(candidate.level)+floori(float(add)/level_step);candidate.xp=add%level_step
		s.receipts.append({"id":r.id,"xp":award,"yuanying":0})
	s.stage=expected+1;candidate[KEY]=s
	var out=persist.call(candidate)
	if not out is Dictionary or out.get("ok")!=true:return {"ok":false,"message":"存档写入失败；本次未扣物品、未收取/领取奖励。"}
	p[KEY]=s;p.level=candidate.level;p.xp=candidate.xp
	return {"ok":true,"stage":s.stage,"message":("已受领："+str(r.name)+("，任务袋获得"+item_name+" ×1。" if expected==0 else "。")) if now.accept else ("已交付："+str(r.name)+"。人物经验 +%d；元婴经验未发。"%int(r.actual_xp))}
