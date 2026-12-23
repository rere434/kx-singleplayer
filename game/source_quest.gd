extends RefCounted
## Read ONLY the two selected client quest entries. Never evaluate scripts, objective tokens or markup.
const CFG="res://rules/source_quest.json"
const Codec=preload("res://runtime/content_db.gd")
const SAVE_KEY="source_clue_earring"
const CAP=8*1024*1024
const FIELDS=["name","lv_min","lv_max","prequest","beginnpcid","finishnpcid","intentamount","intention0","intentiondesp","content","prize","canaccept","auto"]
var cfg:Dictionary={}
var rows:Dictionary={}
var error:=""
var _root_path:=""

func _bad(why:String)->Dictionary:
	rows.clear();error=why
	return {"ok":false,"message":why}

func load_local(base:String)->Dictionary:
	rows.clear();error="";_root_path=base
	var c=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not c is Dictionary or c.get("schema")!="kx.source-clue/1" or c.get("practice_only")!=true or not c.get("actors") is Array or c.actors.size()!=3 or not c.get("quest_ids") is Array or c.quest_ids.size()!=2:
		return _bad("本机线索规则不可用。")
	cfg=c
	var codec=Codec.new();codec.root_path=base
	var path=codec._safe_file(["ini","Questinfo.dat"])
	var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	if not f or f.get_length()>CAP:return _bad("原任务表缺失或超出大小上限，不以自编剧情代替。")
	var buf=f.get_buffer(f.get_length());f.close()
	if buf.find(0)>=0:return _bad("任务表不是本工具支持的明文格式。")
	var utf=codec._utf8_probe(buf)
	if not utf:codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var pos:=0;var iend:=0;var current:=""
	while pos<buf.size():
		iend=buf.find(10,pos)
		if iend<0:iend=buf.size()
		if pos==0 and iend>3 and buf[0]==239 and buf[1]==187 and buf[2]==191:pos+=3
		if iend>pos and buf[pos]==91:
			current=""
			if iend-pos<34:
				var hd=buf.slice(pos,iend).get_string_from_ascii().strip_edges()
				if hd.begins_with("[quest_id:") and hd.ends_with("]"):
					var id=hd.trim_prefix("[quest_id:").trim_suffix("]")
					if id in cfg.quest_ids:
						if rows.has(id):return _bad("任务编号重复：%s。"%id)
						current=id;rows[id]={}
		elif not current.is_empty() and iend>pos:
			if iend-pos>8192:return _bad("所选任务字段过长。")
			var line=codec._decode(buf.slice(pos,iend),utf).strip_edges()
			var eq=line.find("=")
			if eq>0:
				var key=line.left(eq).to_lower()
				if key in FIELDS:
					if rows[current].has(key):return _bad("任务同名字段重复。")
					rows[current][key]=line.substr(eq+1)
		pos=iend+1
	for i in cfg.quest_ids.size():
		var id:String=cfg.quest_ids[i]
		if not rows.has(id):return _bad("此版本缺少任务 "+id)
		var r:Dictionary=rows[id]
		for k in FIELDS:
			if str(r.get(k,"")).is_empty():return _bad("任务 %s 缺少 %s。"%[id,k])
		for k in ["lv_min","lv_max","intentamount"]:
			if not str(r[k]).is_valid_int():return _bad("任务数值格式不符。")
		if int(r.lv_min)<1 or int(r.lv_min)>int(r.lv_max) or int(r.intentamount)!=1:return _bad("不支持的等级区间或目标数。")
		var pre=str(cfg.first_predecessor) if i==0 else str(cfg.quest_ids[0])
		if r.prequest!=pre:return _bad("前置链和支持的资源版本不同。")
		r.start=_endpoint(r.beginnpcid);r.end=_endpoint(r.finishnpcid)
		if r.start.is_empty() or r.end.is_empty() or r.start.id!=cfg.actors[i] or r.end.id!=cfg.actors[i+1] or r.start.map!=cfg.logical_map or r.end.map!=cfg.logical_map:return _bad("起止NPC或地图不匹配。")
		var targets=_tags(r.intention0)
		if targets.size()!=2 or not targets[0].begins_with("npc ") or _endpoint("["+targets[0].trim_prefix("npc ")+"]")!=r.end:return _bad("不支持的任务目标或目标NPC坐标与交付端不符。")
		if i==0:
			var cond=targets[1].split(" ",false)
			if cond.size()!=4 or cond[0]!="chk_item" or cond[1]!="1" or cond[2]!=cfg.item_id or cond[3]!="1":return _bad("耳环交付目标已变更，不替代原条件。")
		else:
			if targets[1]!="chk_quest "+" ".join(cfg.opaque_check):return _bad("对话检查标识已变更，未模拟服务端旗标。")
		if i==1 and r.start!=rows[cfg.quest_ids[0]].end:return _bad("两步所指的NPC并非同一位置。")
	return {"ok":true,"count":rows.size()}

func _tags(s:String)->Array:
	var out=[];var re=RegEx.new();re.compile("\\[([^\\[\\]]+)\\]")
	for m in re.search_all(s):out.append(m.get_string(1))
	return out

func _endpoint(s:String)->Dictionary:
	if not s.begins_with("[") or not s.ends_with("]"):return {}
	var a=s.trim_prefix("[").trim_suffix("]").split(" ",false)
	if a.size()!=5:return {}
	for i in range(1,5):
		if not a[i].is_valid_int() or int(a[i])<0:return {}
	if int(a[3])>8191 or int(a[4])>8191:return {}
	return {"name":a[0],"id":a[1],"map":a[2],"cell":[int(a[3]),int(a[4])]}

func _ret(code:String,msg:String,ok:bool=false)->Dictionary:return {"ok":ok,"code":code,"message":msg}
func _phase(p:Dictionary)->int:
	if not p.has(SAVE_KEY):return 0
	var v=p[SAVE_KEY]
	if not v is Dictionary or v.get("version")!=1 or not typeof(v.get("phase")) in [TYPE_INT,TYPE_FLOAT] or not typeof(v.get("earring")) in [TYPE_INT,TYPE_FLOAT]:return -1
	if not is_finite(float(v.phase)) or v.phase!=floor(v.phase) or v.phase<0 or v.phase>4:return -1
	if v.earring!=(1 if v.phase==1 else 0):return -1
	return int(v.phase)

func _node_for(phase:int)->Dictionary:
	var first:Dictionary=rows[cfg.quest_ids[0]];var second:Dictionary=rows[cfg.quest_ids[1]]
	return [first.start,first.end,second.start,second.end,second.end][phase]

func describe(p:Dictionary,w:Dictionary,logical:String,npc:String,original:Vector2i)->Dictionary:
	if not error.is_empty() or rows.size()!=2:return _ret("source",error if not error.is_empty() else "尚未读取本机任务表。")
	if not bool(w.get("external",false)) or w.get("source","")!=_root_path or w.get("map","")!=cfg.physical_map or str(w.get("poi_domain",""))!=cfg.logical_map or logical!=cfg.logical_map:return _ret("map","请选择本机原图中的正确逻辑地图和该NPC路标。")
	if str(w.get("poi_npc_id",""))!=npc:return _ret("npc_marker","路标已变更，请在原图中重新标出目标NPC。")
	var here=w.get("cell",[]);var marked=w.get("poi_cell",[])
	if not here is Array or here.size()!=2 or marked!=[original.x,original.y] or int(w.get("steps_left",0))!=0 or bool(w.get("engaged",false)):
		return _ret("marker","须结束移动并在所选NPC脚格或相邻格交互。")
	var delta=Vector2i(int(here[0]),int(here[1]))-original
	if maxi(absi(delta.x),absi(delta.y))>1:return _ret("range","人还没走到NPC身边；选择路标不等于抵达。")
	var phase=_phase(p)
	if phase<0:return _ret("save","线索档版本或物品记录异常，保留原档。")
	var target=_node_for(phase)
	if npc!=target.id or [original.x,original.y]!=target.cell:
		return _ret("next","当前应找%s（%s，%d,%d）。"%[target.name,target.id,target.cell[0],target.cell[1]])
	var id:String=cfg.quest_ids[0 if phase<2 else 1];var row:Dictionary=rows[id]
	var r=_ret("ready" if phase<4 else "finished","" if phase<4 else "两条任务的可证线索已走完；不代表原作任务已完成。",phase<4)
	r.phase=phase;r.quest_id=id;r.title=row.name;r.npc=target.name;r.level_min=int(row.lv_min);r.level_max=int(row.lv_max);r.prerequisite=row.prequest
	r.goal=row.intentiondesp;r.check=_tags(row.intention0)[1];r.prize=row.prize;r.description=row.content.replace("\\n","\n")
	r.earring=(1 if phase==1 else 0)
	r.button=["接过线索耳环","把线索耳环交给花花","听花花托付下一件事","向花管家询问","已完成线索探索"][phase]
	return r

func step(p:Dictionary,w:Dictionary,logical:String,npc:String,cell:Vector2i,expected_phase:int)->Dictionary:
	var r=describe(p,w,logical,npc,cell)
	if not r.ok:return r
	if r.phase!=expected_phase:return _ret("stale","线索状态已变化，请重读当前NPC。")
	var n:int=r.phase+1
	p[SAVE_KEY]={"version":1,"phase":n,"earring":1 if n==1 else 0}
	var next=_node_for(n)
	r.code="observed";r.changed=true;r.next=next
	r.message=["已从落难强盗处接过一件线索耳环，去找花花。","已交给花花。再和她说话，听下一条线索。","花花让你去问花管家。","已问到花管家；客户端旗标解释不完整，不发原版任务经验。"][n-1]
	return r
