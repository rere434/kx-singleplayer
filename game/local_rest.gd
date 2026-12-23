extends RefCounted
## Historical sleep bonus, voluntary offline rule. No unverified original bed/pose.
const Role=preload("res://game/role_creation.gd")
const Reader=preload("res://world/source_reader.gd")
const KEY="singleplayer_rest"
const CFG="res://rules/local_rest.json"
const LOCAL="user://local_rest.local.json"
const MAX_TIME=4102444800
const BED_IDS=[8016000,8016030,8016040,8016020,8016010,8016050]
var source=""
var signature=""
var reason=""
var settings={}
var frames:Array[String]=[]
var beds:Array[String]=[]
var reader=Reader.new()
var receipt={}
var started=-1
static func config()->Dictionary:
	var v=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not v is Dictionary or v.get("schema")!="kx.local-rest/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not v.has(k) or k=="schema":return {}
			v[k]=o[k]
	for k in ["enabled","apply_yuan_hero_share"]:
		if not v.get(k) is bool:return {}
	for q in [["rest_seconds",1,600],["buff_seconds",1,86400],["cooldown_seconds",1,604800],["bonus_pct",0,400]]:
		if not Role._exact_int(v.get(q[0]),q[1],q[2]):return {}
		v[q[0]]=int(v[q[0]])
	if v.cooldown_seconds<v.buff_seconds:return {}
	return v
static func owner(p:Dictionary)->String:
	var r=Role.get_role(p)
	return "" if r.is_empty() else "%s|%d|%s|%s|%s"%[r.name,int(r.school_id),r.avatar,r.starter_type,Role.opening_mode(p)]
static func now()->int:return int(Time.get_unix_time_from_system())
static func fail(s:String)->Dictionary:return {"ok":false,"message":s}
func prepare(root:String)->bool:
	source=root;reader.open(root);settings=config();signature="";frames=[];beds=[];reason="休息表缺失或不符。"
	if settings.is_empty() or not settings.enabled:reason="本机休息参数无效或已关闭。";return false
	var ani=reader._bytes("ani/Control.Ani",8*1024*1024)
	var bed=reader._bytes("ini/sleepbedinfo.ini",65536)
	if ani.is_empty() or bed.is_empty() or bed.find(0)>=0:return false
	var wanted=["main_sleepico"]
	for i in 6:wanted.append("sleep_bed%02d"%(i+1))
	var rows={};var section=""
	for raw in ani.get_string_from_ascii().split("\n",false):
		var s=raw.strip_edges()
		if s.begins_with("[") and s.ends_with("]"):
			section=s.substr(1,s.length()-2).to_lower()
			if section in wanted:
				if rows.has(section):return false
				rows[section]={}
		elif section in wanted and s.contains("=") and not s.begins_with("//"):
			var at=s.find("=");var key=s.left(at).strip_edges().to_lower()
			if rows[section].has(key):return false
			rows[section][key]=s.substr(at+1).strip_edges().replace("\\","/").to_lower()
	if rows.size()!=7 or rows.main_sleepico.get("frameamount")!="8":return false
	for i in 8:
		var f="data/interface/main/flash/sleep%dico.dds"%(i+1)
		if rows.main_sleepico.get("frame"+str(i))!=f:return false
		frames.append(f)
	for i in 6:
		var f="data/map/scene/bed/bed%02d.dds"%(i+1)
		var row=rows["sleep_bed%02d"%(i+1)]
		if row.get("frameamount")!="1" or row.get("frame0")!=f:return false
		beds.append(f)
	var checked={}
	for raw in bed.get_string_from_ascii().split("\n",false):
		var s=raw.strip_edges()
		if s=="" or s.begins_with("//"):continue
		var a=s.split(" ",false)
		if a.size()!=9 or not a[0].is_valid_int() or not a[2].is_valid_int():return false
		var i=BED_IDS.find(int(a[0]));var body=int(a[2])
		if i<0 or a[1].to_lower()!="sleep_bed%02d"%(i+1) or not body in [1,2,3,4,5,91,92]:return false
		var key="%d/%d"%[i,body]
		if checked.has(key):return false
		checked[key]=true
	if checked.size()!=42:return false
	# Bind only the exact used source records; adding unrelated resources won't invalidate a rest.
	signature=JSON.stringify([frames,beds,BED_IDS]).sha256_text()
	reason="原休眠菜单8帧与6类床表已核。床及睡姿未验，采用本机自愿休息。"
	return true
func fresh()->bool:
	var n=get_script().new()
	return n.prepare(source) and n.settings==settings and n.signature==signature
func ledger(p:Dictionary)->Dictionary:
	if signature=="" or owner(p)=="" or not Role._exact_int(p.get("level"),1,100000):return {}
	if not p.has(KEY):return {"schema":1,"owner":owner(p),"source":signature,"state":"empty","nonce":"","last":0,"started_at":0,"completed_at":0,"active_until":0,"next_allowed":0,"bonus_pct":0,"yuan_share":false}
	var d=p[KEY]
	if not d is Dictionary or d.size()!=12 or not Role._exact_int(d.get("schema"),1,1) or d.get("owner")!=owner(p) or d.get("source")!=signature or d.get("state") not in ["pending","finished"] or not d.get("nonce") is String or d.nonce.length()!=64 or not d.nonce.is_valid_hex_number() or not d.get("yuan_share") is bool:return {}
	for k in ["last","started_at","completed_at","active_until","next_allowed"]:
		if not Role._exact_int(d.get(k),0,MAX_TIME):return {}
	if not Role._exact_int(d.get("bonus_pct"),0,400) or d.started_at<=0 or d.started_at>d.last:return {}
	if d.state=="pending":
		if d.completed_at!=0 or d.active_until!=0 or d.next_allowed!=0 or d.bonus_pct!=0 or d.yuan_share:return {}
	elif d.completed_at<=d.started_at or d.last<d.completed_at or d.active_until<=d.completed_at or d.next_allowed<d.active_until or d.active_until-d.completed_at>86400 or d.next_allowed-d.completed_at>604800:return {}
	return d.duplicate(true)
func status(p:Dictionary,t:int)->Dictionary:
	var d=ledger(p)
	if d.is_empty():return fail(reason+" 人物或存档不吻合。")
	if t<d.last or t<=0 or t>MAX_TIME-604800:return fail("本机时钟异常或回拨，不刷新休息。")
	return {"ok":true,"pending":d.state=="pending","remain":maxi(0,int(d.active_until)-t),"wait":maxi(0,int(d.next_allowed)-t),"bonus_pct":int(d.bonus_pct),"record":d}
func reserve(p:Dictionary,t:int)->Dictionary:
	if not fresh():return fail("休息原表或本机参数已变，重新打开。")
	var s=status(p,t)
	if not s.ok:return s
	if s.wait>0:return fail("精神恢复冷却还有%d秒。"%s.wait)
	var token=Crypto.new().generate_random_bytes(32).hex_encode()
	if token.length()!=64:return fail("无法建立本机休息收据。")
	var d=s.record;d.state="pending";d.nonce=token;d.last=t;d.started_at=t;d.completed_at=0;d.active_until=0;d.next_allowed=0;d.bonus_pct=0;d.yuan_share=false
	var n=p.duplicate(true);n[KEY]=d
	return {"ok":true,"profile":n,"nonce":token}
func begin(p:Dictionary,t:int,token:String)->bool:
	if started>=0 or not fresh():return false
	var d=ledger(p)
	if d.is_empty() or d.state!="pending" or d.nonce!=token or d.last!=t:return false
	receipt=d;started=Time.get_ticks_msec();return true
func elapsed()->int:return maxi(0,Time.get_ticks_msec()-started) if started>=0 else 0
func finish(p:Dictionary,t:int)->Dictionary:
	if started<0 or elapsed()<int(settings.get("rest_seconds",1))*1000:return fail("尚未亲自完成本轮休息，不能领取。")
	if not fresh():return fail("休息参数或原表已变，本轮未领取。")
	var d=ledger(p)
	if d.is_empty() or d!=receipt or d.state!="pending" or t<d.started_at+int(settings.rest_seconds) or t>MAX_TIME-604800:return fail("持续时间、角色、收据或本机时钟不吻合。")
	d.state="finished";d.last=t;d.completed_at=t;d.active_until=t+int(settings.buff_seconds);d.next_allowed=t+int(settings.cooldown_seconds);d.bonus_pct=int(settings.bonus_pct);d.yuan_share=settings.apply_yuan_hero_share
	var n=p.duplicate(true);n[KEY]=d
	return {"ok":true,"profile":n,"remain":settings.buff_seconds}
func cancel():
	started=-1;receipt={}
## Only the normal formal hero share, after Tianji and mode splitting. Stage within the same battle reward.
static func stage_bonus(p:Dictionary,root:String,ordinary:bool,hero:int,diverted:bool,yuan_bound:bool,completed_at:int=-1)->int:
	if not ordinary or not p.has(KEY) or root=="" or owner(p)=="" or hero<0:return 0
	var rest=load("res://game/local_rest.gd").new()
	if not rest.prepare(root):return 0
	var wall=now();var t=wall if completed_at==-1 else completed_at
	var s=rest.status(p,t)
	if not s.ok or t>wall:return 0
	var d=s.record
	# Observe time only atomically with a real ordinary victory; this reduces casual wall rollback abuse.
	d.last=t;p[KEY]=d
	if d.state!="finished" or s.remain<=0 or diverted or (yuan_bound and not d.yuan_share):return 0
	return floori(float(hero)*float(d.bonus_pct)/100.0)
