extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Original guide rules; UI art and XP conversion are explicitly native-local reconstructions.
## Never execute/read old Flash bytecode. Source table binds the named game and its canvas.
const Role=preload("res://game/role_creation.gd")
const Reader=preload("res://world/source_reader.gd")
const Db=preload("res://runtime/content_db.gd")
const KEY="singleplayer_balloon"
const CFG="res://rules/local_balloon.json"
const LOCAL="user://local_balloon.local.json"
const TABLE="ini/MiniFlashGameType.ini"
const DURATION=30000
const STEP=950
const SPEED=112.0
const RADIUS=34.0
const TYPES=4
const FIELD=Vector2(800,506)
const MAX_CLICKS=180
const DAY_ZONE=8
var reader=Reader.new()
var settings={}
var raw={}
var signature=""
var reason=""
var flash_present=false
var active=false
var practice=false
var started=-1
var started_wall=0
var nonce=""
var target=0
var preview_target=-1
var correct=0
var wrong=0
var combo=0
var best=0
var round_seed=0
var receipt={}
var popped={}
var popped_effects=[]
var next_row=-4
var live=[]
var issued={}
var rng=RandomNumberGenerator.new()
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.local-balloon/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not b.has(k) or k=="schema":return {}
			b[k]=o[k]
	if not b.get("enabled") is bool:return {}
	for q in [["xp_per_10_score",0,10000],["combo_threshold",1,100],["combo_bonus_xp",0,10000],["xp_cap",0,100000],["level_cap",1,100000]]:
		if not Role._exact_int(b.get(q[0]),q[1],q[2]):return {}
		b[q[0]]=int(b[q[0]])
	return b
func nope(s:String)->Dictionary:return {"ok":false,"message":s}
func fail(s:String)->bool:reason=s;signature="";return false
func prepare(root:String)->bool:
	reader.open(root);settings=config();raw={};signature="";flash_present=false
	if settings.is_empty() or not settings.enabled:return fail("本机小游戏规则无效或已关闭。")
	var fn=reader.locate(TABLE);var f=FileAccess.open(fn,FileAccess.READ) if fn!="" else null
	if f==null or f.get_length()>65536:return fail("缺原小游戏类型表。")
	var b=f.get_buffer(f.get_length())
	if b.find(0)>=0:return fail("原小游戏表含异常二进制。")
	var db=Db.new();db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var lines=db._decode(b,db._utf8_probe(b)).trim_prefix("\uFEFF").split("\n",false)
	var in_section=false;var sections=0
	for ln in lines:
		var s=ln.strip_edges()
		if s.begins_with("["):
			in_section=s=="[1]"
			if in_section:sections+=1
			continue
		if not in_section or s.is_empty() or s.begins_with(";"):continue
		var a=s.split("=",true,1)
		if a.size()!=2 or raw.has(a[0]):return fail("原小游戏字段冲突。")
		raw[a[0]]=a[1]
	if sections!=1 or raw.get("GameName")!="打气球" or raw.get("Width")!="800" or raw.get("Height")!="600" or raw.get("FilePath")!="data2/main/balloon.dat":return fail("原打气球记录或画布不吻合。")
	for k in ["ConvertRate","MaxScore","MaxExtScore","RankLowBound"]:
		if not str(raw.get(k,"")).is_valid_int() or int(raw[k])<0:return fail("原小游戏奖励字段不可核。")
	flash_present=reader.locate("data2/main/balloon.dat")!=""
	rng.randomize();preview_target=rng.randi_range(0,TYPES-1)
	signature=FileAccess.get_sha256(fn);reason="原名称、画布和评分字段已核；旧程序不运行。"
	return signature!=""
func fresh()->bool:
	var fn=reader.locate(TABLE)
	return signature!="" and config()==settings and fn!="" and FileAccess.get_sha256(fn)==signature
static func owner(p:Dictionary)->String:
	var role=Role.get_role(p)
	return "" if role.is_empty() else "%s|%d|%s|%s|%s"%[role.name,int(role.school_id),role.avatar,role.starter_type,Role.opening_mode(p)]
static func day(now:int)->int:return floori(float(now+DAY_ZONE*3600)/86400.0)
func ledger(p:Dictionary)->Dictionary:
	var own=owner(p)
	if signature=="" or own=="" or not Role._exact_int(p.get("level"),1,100000):return {}
	var d=p.get(KEY,{"schema":1,"owner":own,"source":signature,"day":-1,"last":0,"nonce":"","state":"empty","xp":0,"correct":0,"wrong":0,"best":0})
	if not d is Dictionary or d.size()!=11 or not Role._exact_int(d.get("schema"),1,1) or d.get("owner")!=own or d.get("source")!=signature or not Role._exact_int(d.get("day"),-1,60000) or not Role._exact_int(d.get("last"),0,4102444800) or not d.get("state") in ["empty","started","finished"] or not d.get("nonce") is String:return {}
	for k in ["correct","wrong","best"]:
		if not Role._exact_int(d.get(k),0,MAX_CLICKS):return {}
	if not Role._exact_int(d.get("xp"),0,100000) or int(d.correct)+int(d.wrong)>MAX_CLICKS or d.best>d.correct:return {}
	if d.state=="empty":
		if d.day!=-1 or d.last!=0 or d.nonce!="" or d.xp!=0 or d.correct!=0 or d.wrong!=0 or d.best!=0:return {}
	elif d.nonce.length()!=64 or not d.nonce.is_valid_hex_number() or d.day<0 or day(int(d.last))<int(d.day):return {}
	if d.state=="started" and (d.xp!=0 or d.correct!=0 or d.wrong!=0 or d.best!=0):return {}
	return d.duplicate(true)
func availability(p:Dictionary,now:int)->Dictionary:
	if not fresh():return nope("小游戏表/调参已变化，重新打开。")
	var d=ledger(p)
	if d.is_empty():return nope("人物或旧小游戏存档不吻合。")
	if now<d.last:return nope("本机时钟回拨，拒绝刷新次数。")
	if now>4102444800 or now<=0:return nope("本机时钟不在支持范围。")
	if day(now)<=d.day:return nope("今日正式轮次已使用。可练习，不再奖经验。")
	return {"ok":true}
func reserve(p:Dictionary,now:int)->Dictionary:
	var check=availability(p,now)
	if not check.ok:return check
	var n=p.duplicate(true);var d=ledger(p)
	var token=Crypto.new().generate_random_bytes(32).hex_encode()
	if token.length()!=64:return nope("无法生成本地轮次收据。")
	d.day=day(now);d.last=now;d.nonce=token;d.state="started";d.xp=0;d.correct=0;d.wrong=0;d.best=0
	n[KEY]=d
	return {"ok":true,"profile":n,"nonce":token}
func begin(p:Dictionary,now:int,is_practice:bool,token:String="")->bool:
	if active or not fresh():return false
	var d=ledger(p)
	if d.is_empty() or now<d.last:return false
	if not is_practice and (token=="" or token!=d.nonce or d.state!="started" or d.last!=now):return false
	practice=is_practice;nonce=token;receipt={} if practice else d.duplicate(true)
	rng.randomize();round_seed=rng.randi();rng.seed=round_seed
	started=Time.get_ticks_msec();started_wall=now;active=true;target=preview_target;correct=0;wrong=0;combo=0;best=0;popped={};popped_effects=[];next_row=-4;live=[];issued={}
	advance()
	return true
func elapsed()->int:return clampi(Time.get_ticks_msec()-started,0,DURATION) if started>=0 else 0
func _row(number:int):
	# Four distinct spaced lanes; two match target. Original frequency not recovered.
	var lanes=[0,1,2,3,4,5,6,7,8];var local=RandomNumberGenerator.new();local.seed=round_seed+number+4
	for i in range(lanes.size()-1,0,-1):
		var j=local.randi_range(0,i);var t=lanes[i];lanes[i]=lanes[j];lanes[j]=t
	for i in 4:
		var k=target if i<2 else (target+1+local.randi_range(0,TYPES-2))%TYPES
		var id="%d/%d"%[number,i]
		issued[id]=k;live.append({"id":id,"kind":k,"x":48.+88.*lanes[i],"birth":number*STEP,"phase":local.randf_range(0,TAU),"jitter":local.randf_range(-8.,8.)})
func pos(b:Dictionary,t:int)->Vector2:
	var a=float(t-int(b.birth))/1000.
	return Vector2(float(b.x)+sin(a*1.8+float(b.phase))*7.,FIELD.y+RADIUS*.45-a*SPEED+float(b.jitter))
func advance():
	if not active:return
	var t=elapsed()
	while next_row*STEP<=t:
		_row(next_row);next_row+=1
	live=live.filter(func(b):return pos(b,t).y>-RADIUS and not popped.has(b.id))
	popped_effects=popped_effects.filter(func(e):return t-int(e.when)<460)
func display_snapshot(t:int)->Array:
	var a=[]
	for b in live:
		if not popped.has(b.id):a.append({"id":b.id,"kind":b.kind,"p":pos(b,t)})
	return a
func hit_display(point:Vector2,frame:Array)->int:
	# Physical hit against the actual last painted positions, not where the ball would
	# be now after an overloaded frame. The round clock still strictly expires.
	if not active or elapsed()>=DURATION or not Rect2(Vector2.ZERO,FIELD).has_point(point) or correct+wrong>=MAX_CLICKS:return 0
	var t=elapsed()
	for i in range(frame.size()-1,-1,-1):
		var b=frame[i];var p:Vector2=b.p
		if Vector2((p.x-point.x)/RADIUS,(p.y-point.y)/(RADIUS*1.16)).length_squared()>1.:continue
		if popped.has(b.id) or not issued.has(b.id) or issued[b.id]!=b.kind:return 0
		popped[b.id]=true;live=live.filter(func(x):return x.id!=b.id);var matches=b.kind==target
		popped_effects.append({"p":p,"when":t,"good":matches,"kind":b.kind})
		if matches:correct+=1;combo+=1;best=maxi(best,combo)
		else:wrong+=1;combo=0
		return 1 if matches else -1
	return 0

func score()->int:return correct*10-wrong*8
func award()->Dictionary:
	var base=floori(float(maxi(0,score()))*int(settings.xp_per_10_score)/10.)
	var bonus=int(settings.combo_bonus_xp) if best>=int(settings.combo_threshold) else 0
	return {"base":base,"bonus":bonus,"xp":mini(int(settings.xp_cap),base+bonus)}
func settle(p:Dictionary,now:int,level_xp:int)->Dictionary:
	if not active or practice or elapsed()<DURATION or not fresh():return nope("本机正式局未到30秒、不是正式局或源变更。")
	var d=ledger(p)
	if d.is_empty() or d!=receipt or d.nonce!=nonce or d.state!="started" or now<started_wall or now<d.last or now>4102444800:return nope("轮次收据已更换或本机时钟异常。")
	if not Role._exact_int(level_xp,1,100000000) or not Role._exact_int(p.get("xp"),0,XPProgress.threshold(p,"hero",int(p.level),level_xp)-1):return nope("人物经验值无效。")
	var n=p.duplicate(true);var a=award();var gain=0
	if n.has(XPProgress.KEY) and int(n.level)<int(settings.level_cap):
		var result=XPProgress.apply_hero(n,int(a.xp),level_xp,int(settings.level_cap))
		if not result.ok:return nope(result.message)
		gain=result.accepted
	elif int(n.level)<int(settings.level_cap):
		var room=(int(settings.level_cap)-int(n.level))*level_xp-int(n.xp)
		gain=mini(int(a.xp),maxi(0,room));var total=int(n.xp)+gain
		n.level=mini(int(settings.level_cap),int(n.level)+int(total/level_xp));n.xp=total%level_xp
	d.state="finished";d.last=now;d.correct=correct;d.wrong=wrong;d.best=best;d.xp=gain;n[KEY]=d
	return {"ok":true,"profile":n,"xp":gain,"award":a}
