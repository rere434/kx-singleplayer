extends RefCounted
## Original read-only information tables; no grant, server clock, path, or task state is provided by this class.
const Reader=preload("res://world/source_reader.gd")
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const ZONE=8
const GROUPS={"Taskprogress":"p","tasktoday":"t","Flashgame":"F","Well-being":"W"}
const SCHOOL_CODE={1:11,2:21,3:31,4:41,5:51}
var files=[]
var reader=Reader.new()
var codec=DB.new()
var rows={}
var order=[]
var recommends=[]
var activities=[]
var awards={}
var layout={}
var error=""
func stop(s:String)->bool:
	error=s;rows={};order=[];recommends=[];activities=[];awards={};layout={};return false
func data(rel:String,cap:int)->String:
	var path=reader.locate(rel);var b=reader._bytes(rel,cap)
	if b.is_empty() or b.has(0):return ""
	files.append({"path":path,"len":b.size(),"mtime":FileAccess.get_modified_time(path),"sha":FileAccess.get_sha256(path)})
	return codec._decode(b,codec._utf8_probe(b)).trim_prefix("\uFEFF")
static func number(s,lo:int,hi:int)->bool:
	return s is String and s.is_valid_int() and int(s)>=lo and int(s)<=hi
static func sections(raw:String,only:Array=[])->Dictionary:
	var out={};var current=""
	for ln in raw.split("\n",false):
		var l=ln.strip_edges()
		if l.is_empty() or l.begins_with(";") or l.begins_with("//"):continue
		if l.begins_with("[") and l.ends_with("]"):
			current=l.substr(1,l.length()-2)
			if not only.is_empty() and not current in only:current="";continue
			if out.has(current):return {}
			out[current]={};continue
		if current=="":continue
		var a=l.split("=",true,1)
		if a.size()!=2 or out[current].has(a[0]):return {}
		out[current][a[0]]=a[1]
	return out
static func minutes(s:String)->int:
	var a=s.split(":",true)
	if a.size()!=2 or a[0].length()!=2 or a[1].length()!=2 or not number(a[0],0,23) or not number(a[1],0,59):return -1
	return int(a[0])*60+int(a[1])
static func windows(s:String)->Array:
	var out=[]
	for slot in s.split("|",false):
		var a=slot.split("~",true)
		if a.size()!=2:return []
		var start=minutes(a[0]);var end=minutes(a[1])
		if start<0 or end<start:return []
		out.append([start,end])
	return out
func prepare(path:String)->bool:
	reader.open(path);files=[];rows={};order=[];recommends=[];activities=[];awards={};layout={}
	codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if data("version.dat",64).strip_edges()!="5670":return stop("未核版本。")
	var d=sections(data("ini/TodayTaskInfo.ini",1048576))
	if d.is_empty():return stop("原今日任务表缺失或重复。")
	for group in GROUPS:
		if not number(d.get(group,{}).get("Num"),1,1000):return stop("原日常分类数量未核。")
		for i in range(1,int(d[group].Num)+1):
			var key=GROUPS[group]+str(i);var r=d.get(key,{}).duplicate(true)
			if str(r.get("Name","")).is_empty() or str(r.get("Tipshow","")).is_empty():return stop("原日常行缺失。")
			r.group=group;r.key=key
			if group=="tasktoday":
				if not number(r.get("Type"),1,2) or not number(r.get("Task_id"),1,99999999):return stop("原日历编号异常。")
				r.slots=windows(str(r.get("Time","")));r.days=[]
				if r.slots.is_empty():return stop("原日历时段异常。")
				if r.Type=="1":
					for day in str(r.get("Date","")).split("|",false):
						if not number(day,1,7) or int(day) in r.days:return stop("原每周日期异常。")
						r.days.append(int(day))
					if r.days.is_empty():return stop("原每周日期缺。")
				else:
					for span in str(r.get("Date","")).split("|",false):
						var a=span.split("-",true)
						if a.size()!=2 or not number(a[0],0,999999) or not number(a[1],int(a[0]),999999):return stop("原历史日期异常。")
			else:
				if not number(r.get("Level"),0,250) or not number(r.get("Sex"),0,2):return stop("原任务等级/性别异常。")
				var c=str(r.get("Content","")).split(" ",false)
				if c.size()!=3 or not number(c[0],1,99999999) or not number(c[1],0,100000) or not number(c[2],0,100000):return stop("原地图坐标异常。")
				r.map=c[0];r.cell=Vector2i(int(c[1]),int(c[2]))
				if group=="Taskprogress" and (not number(r.get("Task_id"),1,99999999) or not number(r.get("Profession"),0,9999) or not number(r.get("Tasknum"),0,99999)):return stop("原任务类别/次数异常。")
			rows[key]=r;order.append(key)
	if order.size()!=d.size()-GROUPS.size():return stop("原日常表存在未识别段。")
	if not balloon_source():return stop("原乐陶陶打气球身份不合。")
	var rec=sections(data("ini/Recommend.ini",1048576));var count=rec.get("Recommend",{}).get("Num")
	if not number(count,1,1000):return stop("原等级推荐表无效。")
	for i in range(1,int(count)+1):
		var r=rec.get("R"+str(i),{})
		if not number(r.get("Levmin"),1,1000) or not number(r.get("Levmax"),int(r.Levmin),1000) or str(r.get("Content","")).is_empty():return stop("原等级推荐条目异常。")
		if not recommends.is_empty() and int(r.Levmin)<=int(recommends[-1].Levmax):return stop("原等级推荐区间重合。")
		recommends.append(r.duplicate(true))
	var raw=data("ini/DailyTasks.ini",1048576);var section="";var ids={};var wanted={}
	for ln in raw.split("\n",false):
		var l=ln.strip_edges()
		if l.is_empty() or l.begins_with(";"):continue
		if l.begins_with("["):section=l;continue
		if section=="[ActivityTime]":continue # original separate time-code semantics unknown; never grant or assert live
		var a=l.replace("\t"," ").split(" ",false);var activity=section=="[Activity]"
		if (section!="[Duplicate]" and not activity) or a.size()!=(13 if activity else 11) or not number(a[0],1,99999999) or not number(a[2],0,250):return stop("原副本/活动表格式不合。")
		var start=7 if activity else 5;var prizes=[]
		for i in range(start,start+5):
			if not number(a[i],0,999999999):return stop("原宣传物品编号异常。")
			if a[i]!="0":prizes.append(a[i]);wanted[a[i]]=true
		# Source duplicates can have split dates or categories; keep them as individually indexed rows.
		activities.append({"key":"A"+str(activities.size()+1),"group":"activity" if activity else "raid","id":a[0],"name":a[1],"level":int(a[2]),"time":a[3] if activity else "未提供开放时刻","rank":0 if activity else int(a[3]),"icon":a[start-1],"prizes":prizes,"help":a[-1]})
	if activities.is_empty():return stop("原副本活动目录缺失。")
	var item_path=reader.locate("ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(item_path,FileAccess.READ)
	if f!=null and f.get_length()<64*1024*1024:
		var hdr=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix=hdr.find("uID");var ni=hdr.find("szName")
		if ix>=0 and ni>=0:
			while f.get_position()<f.get_length():
				var line=f.get_line();var id=line.get_slice("\t",ix)
				if wanted.has(id):
					var name_=line.get_slice("\t",ni)
					if awards.has(id) and awards[id]!=name_:awards[id]=""
					else:awards[id]=name_
	var sections_wanted=["0-1116","0-1117","0-1118","0-1119","1116-2005","1116-2006","1116-2007","1116-2008","1116-2010"]
	layout=sections(data("ini/skin/default/GUI.ini",4*1024*1024),sections_wanted)
	if layout.size()!=sections_wanted.size() or layout["0-1116"].get("w")!="751" or layout["0-1116"].get("h")!="512" or layout["1116-2005"].get("AniSection")!="Info_TodayCommendBtn":return stop("原综合信息布局未核。")
	error="";return true
func fresh()->bool:
	if rows.is_empty() or files.size()<5:return false
	for r in files:
		if FileAccess.get_size(r.path)!=r.len or FileAccess.get_modified_time(r.path)!=r.mtime:return false
	return true
func balloon_source()->bool:
	var r=rows.get("F1",{})
	return r.get("group")=="Flashgame" and r.get("Name")=="打气球" and r.get("Level")=="20" and r.get("Sex")=="0" and r.get("map")=="1000" and r.get("cell")==Vector2i(357,252) and r.get("Tipshow","").contains("乐陶陶")
func recommendation(level:int)->String:
	for r in recommends:
		if level>=int(r.Levmin) and level<=int(r.Levmax):return r.Content
	return "原等级区间未列。"
func eligible(r:Dictionary,p:Dictionary)->bool:
	var role=Role.get_role(p)
	if role.is_empty() or not r.has("Level") or not Role._exact_int(p.get("level"),1,250):return false
	if p.level<int(r.Level):return false
	# Source all rows Sex=0. Other source requirements remain read-only; don't guess coding.
	if r.get("Sex")!="0":return false
	var code=int(r.get("Profession","0"))
	return code==0 or SCHOOL_CODE.get(int(role.school_id),-1)==code
static func scheduled(r:Dictionary,t:int)->String:
	if r.get("Type")!="1":return "历史指定日期（不按本机开放）"
	var dt=Time.get_datetime_dict_from_unix_time(t+ZONE*3600);var week=7 if dt.weekday==0 else int(dt.weekday)
	if not week in r.get("days",[]):return "原星期不符"
	for a in r.get("slots",[]):
		if int(dt.hour)*60+int(dt.minute)>=int(a[0]) and int(dt.hour)*60+int(dt.minute)<=int(a[1]):return "原周表时段吻合"
	return "原周表时段未到"
func prize_summary(r:Dictionary)->String:
	var out=[]
	for id in r.get("prizes",[]):
		var name_=str(awards.get(id,""));out.append(id if name_.is_empty() else name_+" ("+id+")")
	return "原宣传奖励： "+("、".join(out) if not out.is_empty() else "无列明")+"\n仅来源预览，不可领取。"
